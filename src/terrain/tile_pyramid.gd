class_name TilePyramid
extends RefCounted

## The terrain export's tile pyramid: the drawn substrate at native resolution.
##
## SIX LEVELS, 100 m TO 3200 m, AND `z = 0` IS THE FINEST. That is inverted
## from the web-map convention where zero is the whole world in one tile, and
## getting it backwards loads the coarsest tiles into the near field -- which
## looks exactly like the blocker the pyramid exists to remove, so it would be
## read as the pyramid not working rather than as being read upside down. The
## levels are READ from the pin, never assumed.
##
## THE TILES DO NOT DECODE WITH THE OVERVIEW'S CONSTANTS, and this is the one
## mistake here that is silent. Both grids resample with `average`, which pulls
## extremes in by an amount that depends on pixel footprint; the native grid
## measures about 53 m higher at the top. Decode a tile with the overview's
## `offset_m` / `scale_m_per_step` and the basin's real peaks are clipped, with
## nothing to report it, because a clipped code is a valid code. So the
## encoding comes from the TILES' own pin and this class refuses to run without
## it rather than falling back on the pair it can see.
##
## READ AS PNG BYTES, NOT AS A RESOURCE. `assets/terrain/tiles/` carries a
## `.gdignore`, so the engine never scans or imports these files -- which is
## deliberate twice over. They are fetched artefacts and absent in a fresh
## clone, so an importer would have nothing to import; and the overview needed
## a hand-kept `.import` to stop VRAM compression corrupting height that is
## encoded IN the RGB bytes. Decoding the PNG in memory sidesteps the import
## pipeline entirely, so there is no setting anyone can get wrong.
##
## THREE ABSENCES, and §5.1a's distinction is the whole reason the pin lists
## keys at all:
##
##   EMPTY_GROUND -- no tile was ever written here. 254 of 600 at z=0 are
##                   entirely nodata and the emitter skips them, so this is
##                   measured absence and the correct answer is NAN.
##   NOT_FETCHED  -- the pin keys it and the file is not on disk. A working
##                   clone, and the checks that need it must say so rather
##                   than read it as empty ground.
##   PRESENT      -- it is here and it decoded.

const PIN_PATH := "res://assets/terrain/tiles/PIN"
const DIR := "res://assets/terrain/tiles/"
const TILE_PX := 512

const EMPTY_GROUND := "EMPTY_GROUND"
const NOT_FETCHED := "NOT_FETCHED"
const PRESENT := "PRESENT"
## A fourth value, for a texel off the level's own raster. See
## `availability_at_texel` for why it is not folded into `EMPTY_GROUND`.
const OUTSIDE_GRID := "OUTSIDE_GRID"

## How many decoded tiles to hold. Each is a 512x512 code plane plus its
## validity mask, about 1.3 MB, and a walk crosses a handful.
##
## A DEFAULT AND NOT A POLICY. Which tiles are worth holding is a question
## about where a body is standing and how fast it is moving, and this class
## does not know either -- `TileResidency` does, and raises this to whatever
## its own footprint needs. Left here as the number a measurement gets when
## nothing is streaming.
const CACHE_TILES := 8

var levels: Array = []               ## [{z, pixel_size_m, tiles_x, tiles_y, written}]
var origin: Vector2 = Vector2.ZERO   ## world position of the grid's top-left CORNER
## THE SAME CORNER IN DOUBLE PRECISION, and it is not a convenience. These
## eastings pass 1.8 million metres, where a float32 step is 0.125 m, so
## `origin` is the corner rounded to the nearest eighth of a metre. A consumer
## that derives a texel CENTRE from it -- and the near-field patch does, then
## compares that position against the one `DetailField.parent_node` computes
## from the overview's float64 corner -- gets a different float from the same
## grid. Two names because both are wanted: the Vector2 for arithmetic that
## ends up on screen, these for arithmetic that has to agree with someone
## else's.
var origin_x: float = 0.0
var origin_y: float = 0.0
var offset_m: float = 0.0
var scale_m: float = 0.0
var keys: Dictionary = {}            ## "z/x_y.png" -> true, from the pin
var host_base: String = ""
var why_absent: String = ""

var _cache: Dictionary = {}          ## key -> {"codes":.., "valid":..}
var _order: Array = []
var _capacity: int = CACHE_TILES
## How many tiles this pyramid has decoded since it was loaded. Decoding is
## the expensive half -- 262,144 per-pixel reads through GDScript -- so a
## streaming layer that wants to spend a bounded amount per rebuild needs to
## know how much it actually spent rather than how much it asked for.
var decodes: int = 0


## Read the pin. The pin is the manifest; nothing here walks a directory,
## because a walk answers "what is on this disk" and the question is "what did
## the producing run write" -- and telling those apart is what makes a missing
## tile a missing tile rather than empty ground.
static func load_from(pin_path: String = PIN_PATH) -> TilePyramid:
    var tp := TilePyramid.new()
    if not FileAccess.file_exists(pin_path):
        tp.why_absent = ("no tile pin at %s. The pyramid is fetched, not committed "
                + "(decision 948); run tools/vendor_tiles.py against a host to write one.")\
                % pin_path
        return tp
    var f := FileAccess.open(pin_path, FileAccess.READ)
    var parsed = JSON.parse_string(f.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        tp.why_absent = "%s is not a JSON object" % pin_path
        return tp
    var pin: Dictionary = parsed
    var grid: Dictionary = pin.get("grid", {})
    tp.levels = grid.get("levels", [])
    var o: Array = grid.get("origin", [])
    if o.size() >= 2:
        tp.origin_x = float(o[0])
        tp.origin_y = float(o[1])
        tp.origin = Vector2(tp.origin_x, tp.origin_y)
    var enc: Dictionary = pin.get("encoding", {})
    tp.offset_m = float(enc.get("offset_m", NAN))
    tp.scale_m = float(enc.get("scale_m_per_step", NAN))
    if is_nan(tp.offset_m) or is_nan(tp.scale_m) or tp.scale_m <= 0.0:
        tp.why_absent = ("the tile pin carries no encoding. These do not decode with the "
                + "overview's constants and this class will not guess at them: a wrong pair "
                + "clips the real peaks silently.")
        return tp
    for k in pin.get("files", {}):
        tp.keys[str(k)] = true
    tp.host_base = str((pin.get("fetched", {}) as Dictionary).get("host_base", ""))
    return tp


func is_loaded() -> bool:
    return not levels.is_empty() and not keys.is_empty() and scale_m > 0.0


## The pixel size of one level, in metres. NAN for a level that does not exist.
func pixel_size_of(z: int) -> float:
    for lv in levels:
        if int((lv as Dictionary)["z"]) == z:
            return float((lv as Dictionary)["pixel_size_m"])
    return NAN


func finest_pixel_size_m() -> float:
    return pixel_size_of(0)


## Which tile a world position falls in at level `z`, and where inside it.
##
## The texel coordinate names a CENTRE, the same convention `Heightfield` uses,
## so the two grids agree about what "the height at this point" means and a
## comparison between them is a comparison of the data rather than of two
## offsets by half a pixel.
func locate(wx: float, wy: float, z: int = 0) -> Dictionary:
    var px_m := pixel_size_of(z)
    if is_nan(px_m):
        return {"ok": false, "why": "no level %d" % z}
    var at := on_grid(origin_x, origin_y, px_m, wx, wy)
    if not bool(at["ok"]):
        return at
    var tile: Vector2i = at["tile"]
    at["z"] = z
    at["key"] = "%d/%d_%d.png" % [z, tile.x, tile.y]
    return at


## WHICH TILE AND TEXEL A WORLD POSITION FALLS IN, ON ANY GRID OF THIS SHAPE.
##
## STATIC, AND SHARED WITH `TerrainLayers` RATHER THAN COPIED INTO IT. The
## layers are emitted on this grid deliberately -- the producer reads the height
## export to get it -- and the half texel below is the difference between a
## texel's corner and its CENTRE. A second copy of that half is a second place
## for it to go missing, which is exactly how `mesh_to_world` once put every
## recovered world position 500 m off the texel it was built from.
##
## The KEY is not built here, because the two artefacts name their tiles
## differently: `{z}/{x}_{y}.png` against `<layer>/{z}/{x}_{y}.png`. Everything
## upstream of the name is one implementation.
static func on_grid(ox: float, oy: float, px_m: float,
                    wx: float, wy: float) -> Dictionary:
    var fx := (wx - ox) / px_m - 0.5
    var fy := (oy - wy) / px_m - 0.5
    var ix := int(round(fx))
    var iy := int(round(fy))
    if ix < 0 or iy < 0:
        return {"ok": false, "why": "outside the grid"}
    var tx := ix / TILE_PX
    var ty := iy / TILE_PX
    return {"ok": true, "tile": Vector2i(tx, ty),
            "in_tile": Vector2i(ix - tx * TILE_PX, iy - ty * TILE_PX),
            "texel": Vector2i(ix, iy),
            "pixel_size_m": px_m}


## Which of the three absences -- or PRESENT -- applies to one key.
func availability(key: String) -> String:
    if not keys.has(key):
        return EMPTY_GROUND
    return PRESENT if FileAccess.file_exists(DIR + key) else NOT_FETCHED


## Height in metres at a world position, from the level's own texel. NAN where
## there is no ground, no tile, or no fetch -- `availability` is how a caller
## tells those apart, and it must, because two of them are facts about the
## basin and one is a fact about this clone.
##
## NEAREST TEXEL, NOT BICUBIC, and the reason is a real limit rather than a
## shortcut: sixteen taps at a tile's edge reach into the neighbouring tile,
## and deciding when to hold four tiles open is the streaming question that
## consuming this pyramid has to answer. Measuring what it contains does not
## need it, and pretending otherwise would put a smoothing decision inside a
## measurement.
func height_at_world(wx: float, wy: float, z: int = 0) -> float:
    var at := locate(wx, wy, z)
    if not bool(at["ok"]):
        return NAN
    var tile := _tile(str(at["key"]))
    if tile.is_empty():
        return NAN
    var inside: Vector2i = at["in_tile"]
    var i := inside.y * TILE_PX + inside.x
    var valid: PackedByteArray = tile["valid"]
    if i < 0 or i >= valid.size() or valid[i] == 0:
        return NAN
    var codes: PackedFloat32Array = tile["codes"]
    return offset_m + float(codes[i]) * scale_m


## A decoded tile, cached. Empty dictionary for every absence.
func _tile(key: String) -> Dictionary:
    if _cache.has(key):
        return _cache[key]
    if availability(key) != PRESENT:
        return {}
    var f := FileAccess.open(DIR + key, FileAccess.READ)
    if f == null:
        return {}
    var img := Image.new()
    if img.load_png_from_buffer(f.get_buffer(f.get_length())) != OK:
        return {}
    var w := img.get_width()
    var h := img.get_height()
    var codes := PackedFloat32Array()
    var valid := PackedByteArray()
    codes.resize(w * h)
    valid.resize(w * h)
    for y in h:
        for x in w:
            var c := img.get_pixel(x, y)
            var i := y * w + x
            codes[i] = float(int(round(c.r * 255.0)) * 256 + int(round(c.g * 255.0)))
            valid[i] = 1 if c.b > 0.5 else 0
    var out := {"codes": codes, "valid": valid, "width": w, "height": h}
    decodes += 1
    _cache[key] = out
    _order.append(key)
    while _order.size() > _capacity:
        var drop: String = _order.pop_front()
        _cache.erase(drop)
    return out


## THE LEVEL'S OWN TEXEL, BY TEXEL INDEX RATHER THAN BY WORLD POSITION.
##
## WHY THIS EXISTS AND WHY IT IS HERE RATHER THAN IN ITS CALLER. §25 backlog
## 810 item 4 needs `S` at its finest level with the detail term included, and
## heading 2.4 defines `S` as a function evaluated without a camera. The detail
## term is exact at its parent lattice only because it subtracts a coarse
## component put back through Catmull-Rom, so the lattice half has to be
## Catmull-Rom too -- sixteen taps, which `height_at_world` deliberately does
## not do, because deciding when to hold four tiles open is the streaming
## question and it declined to answer it inside a measurement.
##
## `PyramidField` answers it for a MEASUREMENT, which can hold the tiles it
## needs, and it needs taps addressed by texel. So the texel lookup lives here,
## with the decode that owns it, and the interpolation lives there with the one
## `Heightfield.catmull` the detail already uses. ONE DECODER, ONE INTERPOLANT,
## and neither duplicated to make the other reachable.
##
## NAN for every absence, and `availability_at_texel` is how a caller tells them
## apart -- the same split `height_at_world` keeps, for the same reason: two of
## them are facts about the basin and one is a fact about this clone.
func height_at_texel(ix: int, iy: int, z: int = 0) -> float:
    var lv := _level_of(z)
    if lv.is_empty():
        return NAN
    if ix < 0 or iy < 0 or ix >= int(lv.get("width_px", 0)) or iy >= int(lv.get("height_px", 0)):
        return NAN
    var tx := ix / TILE_PX
    var ty := iy / TILE_PX
    var tile := _tile("%d/%d_%d.png" % [z, tx, ty])
    if tile.is_empty():
        return NAN
    var inside_x := ix - tx * TILE_PX
    var inside_y := iy - ty * TILE_PX
    var i := inside_y * TILE_PX + inside_x
    var valid: PackedByteArray = tile["valid"]
    if i < 0 or i >= valid.size() or valid[i] == 0:
        return NAN
    var codes: PackedFloat32Array = tile["codes"]
    return offset_m + float(codes[i]) * scale_m


## Which absence applies to one TEXEL, or PRESENT. `OUTSIDE_GRID` is a fourth
## value and not folded into `EMPTY_GROUND`: off the edge of the basin's own
## raster is not the same claim as a tile the producer skipped for holding no
## ground, and a refusal that conflated them would read as a fact about the
## basin when it is a fact about the request.
func availability_at_texel(ix: int, iy: int, z: int = 0) -> String:
    var lv := _level_of(z)
    if lv.is_empty():
        return OUTSIDE_GRID
    if ix < 0 or iy < 0 or ix >= int(lv.get("width_px", 0)) or iy >= int(lv.get("height_px", 0)):
        return OUTSIDE_GRID
    return availability("%d/%d_%d.png" % [z, ix / TILE_PX, iy / TILE_PX])


## One level's row from the pin, or an empty dictionary. READ, never assumed:
## the pin carries `width_px`/`height_px` per level and this class holds no
## second copy of them.
func _level_of(z: int) -> Dictionary:
    for lv in levels:
        var d: Dictionary = lv
        if int(d.get("z", -1)) == z:
            return d
    return {}


## DECODE ONE TILE NOW, or say why not. The whole of the cost is here: a
## 512x512 tile is 262,144 `get_pixel` calls, which is a frame's worth of work
## in GDScript, and it is why a streaming layer needs a budget rather than a
## loop over whatever it wants.
##
## Returns false for every absence, and does not distinguish them -- a caller
## that needs to tell "no ground was ever here" from "this clone has not
## fetched it" asks `availability`, which is the method whose whole job that
## is.
func warm(key: String) -> bool:
    return not _tile(key).is_empty()


## Whether a tile is decoded and in hand RIGHT NOW. Not one of the three
## absences: those are facts about the basin and about this clone, and this is
## a fact about this moment, which is a different kind of thing and is why
## `TileResidency` names it separately rather than adding a fourth value here.
func is_warm(key: String) -> bool:
    return _cache.has(key)


## How many decoded tiles to hold. Raised by whoever knows the working set.
func set_capacity(n: int) -> void:
    _capacity = maxi(1, n)
    while _order.size() > _capacity:
        var drop: String = _order.pop_front()
        _cache.erase(drop)


func capacity() -> int:
    return _capacity


## What the pyramid holds and what this clone has of it. For a report that has
## to say whether a number came from data or from an absence.
func inventory() -> Dictionary:
    var present := 0
    for k in keys:
        if FileAccess.file_exists(DIR + str(k)):
            present += 1
    return {
        "keyed": keys.size(),
        "present": present,
        "not_fetched": keys.size() - present,
        "levels": levels.size(),
        "finest_pixel_size_m": finest_pixel_size_m(),
        "host_base_set": host_base != "",
    }
