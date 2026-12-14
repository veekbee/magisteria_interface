class_name DressingCentres
extends RefCounted

## WHERE A TILE IS — §25 backlog 732's `centres.json` (owner ruling 2130's
## *"Renderer emits centres"*; decision 2129).
##
## WHY THIS FILE EXISTS AT ALL, because it is the answer to a defect and not an
## obvious artefact. A dressing's tile is `[patch_id, i, j]` — an index, not a
## position — while its routes' geometry and its pins' polygons are EPSG:5070
## METRES. Nothing in the dressing or the reference said where a patch was. The
## mapping lived in the simulation's 2 km patch lattice: 20,465,308 bytes, over
## owner ruling 948's line, carrying the whole basin's elevation, slope, aspect,
## distance-to-channel and HUC ids for 179,470 patches — of which this city
## touches 61, and of whose thirteen columns the centre rule reads two. Crossing
## 20 MB of basin hydrology to obtain 3 KB of patch centres was put to the owner
## under owner ruling 973, who ruled that the RENDERER EMITS THE CENTRES
## instead. So the lattice does not cross, this client implements no geometry
## rule, and the lattice's digest is carried here where it can still be checked.
##
## THREE BINDINGS, AND EACH STOPS A DIFFERENT WRONG DRAWING.
##
##   `lattice_sha256`   must equal the MANIFEST's `lattice`. Centres computed
##                      from a different lattice would place this city's tiles
##                      at another basin's coordinates, and every tile would
##                      look plausible.
##   `dressing_sha256`  must equal the dressing's RECOMPUTED identity. Centres
##                      for another dressing would draw this one's tiles at
##                      that one's positions.
##   `n_centres`        must equal the number of entries actually parsed. A
##                      truncated file otherwise yields a smaller city with no
##                      error anywhere.
##
## AND `crs` IS CHECKED RATHER THAN ASSUMED. A file in another projection would
## misplace everything by kilometres while every digest still agreed, because a
## digest says what the bytes ARE and not what they MEAN.
##
## ⚠ A TILE WITH NO CENTRE REFUSES THE DRAW. It is not skipped. Skipping shows a
## city with pieces missing, at the plausible scale, with nothing on screen or
## in the log to say a piece is absent — and the one thing the owner is being
## asked to do is look at it. This is the tile pyramid's lesson in another
## costume: measured absence and missing data are different answers, and a
## viewer that renders them identically has destroyed the difference.
##
## ⚠ THE CENTRES ARE float64 AND MUST NOT PASS THROUGH A `Vector2` AS WORLD
## COORDINATES. `Vector2`'s components are 32-bit; at EPSG:5070 magnitudes that
## is about 0.125 m of resolution, so a world coordinate put into one is damaged
## on the way in. The same mistake, two orders of magnitude larger than G-8's
## one-ulp parse, cost this client a defect in `DressingPins.edit_list` earlier
## in this window. So `centre_of` returns a float64 pair, and `local_of` is the
## ONE place the narrowing happens — AFTER subtracting the scene's origin in
## float64, where what remains is a small offset a float32 can hold exactly
## enough to draw. Reading these to put a shape on screen is sound; carrying
## them in a `Vector2` first is not.
##
## No `generated_by` or `what` string from the file is surfaced or republished
## (owner ruling 973; the client's C3).

const DIR := "res://assets/dressing_renders/da6-compact/"


## A dressing's renders directory, where its palette and centres live.
##
## The sibling of `DressingFold.rows_dir`; `DIR` stays the default and is not
## repointed. See that function for why a selection exists at all.
static func renders_dir(id: String) -> String:
    return "res://assets/dressing_renders/%s/" % id
const FILE := "centres.json"
const CRS := "EPSG:5070"

const NOT_FETCHED := "NOT_FETCHED"
const PRESENT := "PRESENT"

var state: String = NOT_FETCHED
var why_absent: String = ""
var problems: Array = []

var centres: Dictionary = {}          ## "p,i,j" -> [x, y] as the file carries them
var tile_m: float = 0.0
var tile_m_row: String = ""           ## the register row the size came from
var declared_n: int = -1

## ---- §25 BACKLOG 794's ADDITION: THE LATTICE INDICES ----
##
## ⚠ WHY THESE ARE WORTH A ROW OF THEIR OWN. The centres gave this client tile
## POSITIONS IN METRES and the massing slice's input needs `gx` and `gy`, which
## are LATTICE INDICES -- `cols[patch] * k + j` and `rows[patch] * k + i`. No
## published source gave them, so item 2 carried them as the one pair the fold
## could not derive, taken from the oracle's own states for the 544 check tiles
## -- the pre-flip count, dated in `MassingFold`'s header, now 535 --
## and unavailable for everything else: 95 of the ground city's 151 patches had
## no position at all.
##
## ⚠⚠ AND THE SHORTCUT WAS THE DEFECT. `cols[patch]` inverts out of any check
## tile as `(gx - j) / k`, which would have recovered 56 of the 151 patches AND
## WOULD HAVE MEANT THE FOLD READING ITS POSITIONS OUT OF THE ORACLE IT IS
## CHECKED AGAINST. It would have looked green. §25 backlog 794 exists because
## that was refused rather than done.
var indices: Dictionary = {}           ## "p,i,j" -> [gx, gy] as the file carries them
var origin_m: PackedFloat64Array = PackedFloat64Array()
var k_tiles: int = 0                   ## tiles along a patch's side, the file's `k`


static func load_from(manifest_lattice: String, dressing_identity: String,
        dir: String = DIR) -> DressingCentres:
    var c := DressingCentres.new()
    var path := dir + FILE
    if not FileAccess.file_exists(path):
        c.why_absent = ("the centres are pinned but not fetched: %s absent. Run the fetch "
                + "tool against the reference's pin; nothing else brings them in.") % path
        return c
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
    if typeof(parsed) != TYPE_DICTIONARY:
        c.problems.append("%s is not a JSON object" % path)
        return c
    var doc: Dictionary = parsed
    c.state = PRESENT

    var rows = doc.get("centres", {})
    if typeof(rows) != TYPE_DICTIONARY:
        c.problems.append("`centres` is not an object")
        return c
    c.centres = rows
    c.tile_m = float(doc.get("tile_m", 0.0))
    c.tile_m_row = str(doc.get("tile_m_row", ""))
    c.declared_n = int(doc.get("n_centres", -1))

    var crs := str(doc.get("crs", ""))
    if crs != CRS:
        c.problems.append(("the centres declare crs %s, not %s. A digest says what bytes "
                + "ARE and not what they MEAN: another projection would misplace every tile "
                + "by kilometres with every digest still agreeing.") % [crs, CRS])

    var lat := str(doc.get("lattice_sha256", ""))
    if lat == "":
        c.problems.append("the centres name no lattice_sha256, so nothing binds them to the "
                + "lattice the dressing was built on")
    elif manifest_lattice == "":
        c.problems.append("the manifest names no lattice, so the centres cannot be bound; "
                + "refusing rather than drawing them unbound")
    elif lat != manifest_lattice:
        c.problems.append(("the centres were computed on lattice %s and the dressing names "
                + "%s; every tile would be placed at another basin's coordinates and look "
                + "plausible") % [lat, manifest_lattice])

    var dr := str(doc.get("dressing_sha256", ""))
    if dr == "" or dressing_identity == "":
        c.problems.append("the centres or the dressing carry no identity to bind them")
    elif dr != dressing_identity:
        c.problems.append(("the centres are for dressing %s and the bytes on disk "
                + "compute to %s") % [dr, dressing_identity])

    if c.declared_n != c.centres.size():
        c.problems.append(("the centres declare n_centres %d and carry %d entries; a "
                + "truncated file would otherwise draw a smaller city with no error")
                % [c.declared_n, c.centres.size()])

    if not (c.tile_m > 0.0):
        c.problems.append("the centres declare tile_m %s; a tile has no size"
                % str(c.tile_m))

    # ---- §25 BACKLOG 794's INDICES, AND THE RELATION CHECKED RATHER THAN TRUSTED ----
    #
    # The file states the link between a centre and its indices in words:
    # `x = origin_m[0] + (gx + 0.5) * tile_m`, and the same for y, exactly as
    # IEEE doubles. THIS LANE ASKED FOR THAT SENTENCE TO BE WRITTEN, and the
    # whole value of having asked is that the two can now be CROSS-CHECKED
    # instead of either being trusted: a centres file whose indices did not
    # match its own metres would otherwise place every tile plausibly and
    # wrongly.
    #
    # CHECKED OVER EVERY ENTRY AND NOT A SAMPLE, because the failure this
    # catches is a re-emission that changes one patch's row, and a sample is
    # exactly what would miss it. Verified at zero violations over all 47,963
    # tiles of the ground city before this was written.
    #
    # ABSENT INDICES ARE NOT A FAILURE: `da6-compact`'s file carried none before
    # 794 and a clone may hold either. The REFUSAL is for a file that carries
    # them and contradicts itself, which is a different thing from a file that
    # does not carry them at all.
    var idx = doc.get("indices", {})
    if typeof(idx) == TYPE_DICTIONARY and not (idx as Dictionary).is_empty():
        c.indices = idx
        c.k_tiles = int(doc.get("k", 0))
        var org = doc.get("origin_m", [])
        if typeof(org) == TYPE_ARRAY and (org as Array).size() == 2:
            c.origin_m = PackedFloat64Array([float((org as Array)[0]),
                    float((org as Array)[1])])
        else:
            c.problems.append("the centres carry `indices` and no two-element `origin_m`, so "
                    + "the relation between an index and a metre cannot be checked at all")
        if c.indices.size() != c.centres.size():
            c.problems.append(("the centres carry %d entries and %d indices; every tile with a "
                    + "position must have an index or the fold can place some tiles and not "
                    + "others") % [c.centres.size(), c.indices.size()])
        if c.k_tiles <= 0:
            c.problems.append("the centres carry `indices` and no positive `k`, so a patch has "
                    + "no size in tiles")
        if c.origin_m.size() == 2:
            var broken := 0
            var first := ""
            for key in c.indices:
                if not c.centres.has(key):
                    c.problems.append("tile %s has an index and no centre" % str(key))
                    break
                var gi: Array = c.indices[key]
                var ce: Array = c.centres[key]
                var want_x := c.origin_m[0] + (float(gi[0]) + 0.5) * c.tile_m
                var want_y := c.origin_m[1] + (float(gi[1]) + 0.5) * c.tile_m
                # EXACT AND NOT APPROXIMATE: the file says "exactly as IEEE
                # doubles", so `is_equal_approx` would accept a re-emission that
                # had drifted and report agreement. A tolerance here would be a
                # weaker claim than the artefact's own.
                if float(ce[0]) != want_x or float(ce[1]) != want_y:
                    broken += 1
                    if first == "":
                        first = str(key)
            if broken > 0:
                c.problems.append(("the centres contradict their own stated relation on %d of "
                        + "%d tiles, first at %s: a centre is not origin + (index + 0.5) * "
                        + "tile_m. The file states that relation exactly, so this is the "
                        + "emission disagreeing with itself and nothing here may be drawn from "
                        + "it") % [broken, c.indices.size(), first])
    return c


func is_present() -> bool:
    return state == PRESENT


func is_bound() -> bool:
    return state == PRESENT and problems.is_empty()


func has_centre(tile_key: String) -> bool:
    return centres.has(tile_key)


## One tile's centre in EPSG:5070 metres, as a float64 pair. NOT a `Vector2`:
## see the header. An unknown key returns an empty array, which a caller must
## treat as a refusal rather than as the origin.
func centre_of(tile_key: String) -> PackedFloat64Array:
    var out := PackedFloat64Array()
    if not centres.has(tile_key):
        return out
    var xy: Array = centres[tile_key]
    out.append(float(xy[0]))
    out.append(float(xy[1]))
    return out


## A tile's centre relative to a scene origin given in the SAME metres.
##
## THE ONE PLACE float64 NARROWS TO float32, and it happens AFTER the
## subtraction. `centre - origin` is a small local offset -- hundreds or
## thousands of metres across a city -- which a float32 holds to well under a
## millimetre. Narrowing BEFORE the subtraction would discard about 0.125 m of
## the absolute coordinate first, and no later arithmetic could recover it.
func local_of(tile_key: String, origin_x: float, origin_y: float) -> Vector2:
    var c := centre_of(tile_key)
    if c.is_empty():
        return Vector2.ZERO
    return _narrowed(c[0] - origin_x, c[1] - origin_y)


## A point given in CELL COORDINATES, relative to the same scene origin.
##
## §25 backlog 810 item 2 cuts each cell into sub-quads, and A SUB-QUAD VERTEX
## HAS NO TILE KEY -- so `local_of` cannot place it, and computing the offset at
## the call site would put a SECOND float64 -> float32 narrowing in a caller.
## `city_ground.gd`'s header says it reuses `local_of` precisely to avoid that.
##
## `u` is the cell coordinate `(x - origin_m[0]) / tile_m - 0.5`, in which AN
## INTEGER `u` IS A TILE CENTRE -- which is why the creases of `H` fall on the
## integer lines and a tile boundary on a half-integer line.
##
## ⚠⚠ THIS DERIVES THE POSITION FROM THE LATTICE WHILE `local_of` READS IT FROM
## THE FILE, AND THOSE TWO ARE EQUAL BY A CHECK THAT ALREADY EXISTS -- not by
## assumption, and not by a second copy of the check written here.
## `load_from` compares `origin_m + (index + 0.5) * tile_m` against the file's
## own centre FOR EVERY INDEXED TILE, with `!=` and not `is_equal_approx`, and
## appends a problem naming the first offender. `is_bound()` is false while any
## problem stands, and `CityGround.build` refuses outright unless
## `has_indices()` -- SO ON ANY TREE WHERE A GROUND IS BUILT AT ALL, THE
## RELATION HAS BEEN CHECKED EXACTLY. Writing that check again here would be two
## hand-maintained copies agreeing, which reads like corroboration.
##
## Returns ZERO when the centres carry no origin or no tile size, which is the
## same refusal shape as `local_of`'s empty centre: not a position at (0, 0).
func local_at_cell(u: float, v: float, origin_x: float, origin_y: float) -> Vector2:
    if origin_m.size() != 2 or not (tile_m > 0.0):
        return Vector2.ZERO
    return _narrowed(origin_m[0] + (u + 0.5) * tile_m - origin_x,
            origin_m[1] + (v + 0.5) * tile_m - origin_y)


## THE ONE PLACE float64 NARROWS TO float32, now that two callers need it.
##
## The reasoning above `local_of` is unchanged and is the whole point: the
## narrowing happens AFTER the subtraction, on a small local offset, never on
## the absolute EPSG:5070 coordinate. Both callers hand this function a
## difference, never a world position, and that is what the single site is for.
func _narrowed(dx: float, dy: float) -> Vector2:
    return Vector2(float(dx), float(dy))


## Every tile in `tile_keys` that this file has no centre for.
##
## THE CALLER MUST REFUSE THE DRAW ON A NON-EMPTY RESULT, and the names are
## returned rather than a count so the refusal can say which tiles. A count
## alone turns a specific, findable defect into a number nobody can act on.
func missing(tile_keys: Array) -> PackedStringArray:
    var out := PackedStringArray()
    for k in tile_keys:
        if not centres.has(str(k)):
            out.append(str(k))
    return out


## The tile's lattice indices as `Vector2i(gx, gy)`, or `Vector2i(-1, -1)` when
## this file carries none for it.
##
## `Vector2i` AND NOT AN `Array`, because every use is integer arithmetic -- the
## slice's whole discipline is that no float enters it, and handing back the
## file's raw array would hand back JSON floats for a caller to coerce. The
## coercion happens once, here, where the relation that justifies it was checked.
func index_of(tile_key: String) -> Vector2i:
    if not indices.has(tile_key):
        return Vector2i(-1, -1)
    var gi: Array = indices[tile_key]
    return Vector2i(int(gi[0]), int(gi[1]))


## Does this file carry §25 backlog 794's indices at all?
func has_indices() -> bool:
    return not indices.is_empty()


## The reverse index, built once on first use: `(gx, gy)` -> "p,i,j", or "" when
## no tile of this dressing sits there.
##
## ⚠ LAZY AND CACHED, AND THE REASON IS MEASURED. A neighbour lookup is
## `(gx ± 1, gy)`, and the slice asks for four of them per tile; building the
## reverse map inside each call would make a whole-city pass quadratic -- 47,963
## tiles times 47,963 entries -- which is minutes of gate time for an answer one
## pass gives. Built on the first question rather than at load, because a reader
## that only ever asks `index_of` should not pay for it.
##
## A MISS IS "" AND NOT AN ERROR: the tile east of a city's edge is simply not in
## this dressing, which is the ordinary case at every boundary, and the slice's
## step 1 treats an absent neighbour as a side with no route rather than as a
## fault.
var _by_index: Dictionary = {}

func key_at(gi: Vector2i) -> String:
    if _by_index.is_empty() and not indices.is_empty():
        for k in indices:
            var a: Array = indices[k]
            _by_index["%d,%d" % [int(a[0]), int(a[1])]] = str(k)
    return str(_by_index.get("%d,%d" % [gi.x, gi.y], ""))


## ---- §25 826's THIRD GUARD HALF: THE PALETTE'S BINDING (decision 2252) ----
##
## The palette's binding to the dressing on screen; `""` when it holds.
##
## ⚠ WHY THIS EXISTS, AND IT IS NOT SYMMETRY WITH THE CENTRES. Until this
## function the view's whole check on `palette.json` was
## `typeof(pal) != TYPE_DICTIONARY` — it parsed, therefore it was used. The
## palette carries a `dressing_sha256` exactly as the centres do, and NOTHING
## read it. A palette belonging to another city would have been accepted and
## drawn, and the city would have looked entirely plausible, because the classes
## are the same ten everywhere: only the hues would have been another
## settlement's.
##
## ⚠ AND IT WAS NOT A HYPOTHETICAL GAP. `assets/dressing_renders/da6-compact/PIN`
## asserted in writing that this client "asserts all of them equal the dressing's
## RECOMPUTED identity", naming the palette and the four folds. That was true of
## the centres and false of the palette, so the pin described a control that did
## not exist — found while staging the two `ga-` sets, whose three palettes are
## byte-identical apart from this one field. That identity is why the gap was
## harmless in practice and why nothing had ever caught it: THE ONLY DIFFERENCE
## BETWEEN THE THREE PALETTES IS THE STAMP NOBODY CHECKED.
##
## ⚠ AN ABSENT STAMP REFUSES, AND THAT IS A CHOICE THIS LANE MADE RATHER THAN
## INHERITED. The ruling says the stamp "must equal the bound dressing's"; it
## does not say what an unstamped palette means. All three palettes that exist
## carry one (measured, 2026-12-05), so refusing costs nothing today and keeps
## the failure mode a refusal instead of an unbound draw. If a future palette
## legitimately carries no stamp, THIS is the line to revisit, and the revisit
## should be a ruling rather than a quiet relaxation.
static func palette_binding_problem(doc, dressing_identity: String) -> String:
    if typeof(doc) != TYPE_DICTIONARY:
        return "palette.json did not parse; the colours are not this build's to invent."
    var d: Dictionary = doc
    var stamp := str(d.get("dressing_sha256", ""))
    if dressing_identity == "":
        return ("the dressing has no recomputed identity, so its palette cannot be bound to "
                + "it; refusing rather than drawing in unbound colours")
    if stamp == "":
        return ("palette.json carries no `dressing_sha256`, so nothing binds these colours to "
                + "the dressing on screen; refusing rather than drawing in unbound colours")
    if stamp != dressing_identity:
        return (("palette.json is stamped %s and this dressing's bytes compute to %s, so these "
                + "colours are another city's. The ten classes are the same in every palette, "
                + "so this would have drawn a plausible city in the wrong hues.")
                % [stamp, dressing_identity])
    return ""
