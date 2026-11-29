class_name PyramidField
extends RefCounted

## `S`'s LATTICE HALF AT A PYRAMID LEVEL, AS A PURE FUNCTION OF POSITION.
##
## WHAT THIS IS FOR. Heading 2.4 defines `S` as "the height its terrain is built
## to show at (x, y) at its finest level, detail field included, evaluated
## without a camera and the same from every view. It is not a mesh." Every word
## of that was already satisfiable except "at its finest level": the only
## Catmull-Rom field in this tree is `Heightfield`, and the heightfield this
## clone holds is the 1,000 m OVERVIEW. The finest data is the tile pyramid at
## z = 0, 100 m, and `TilePyramid.height_at_world` samples it NEAREST TEXEL --
## deliberately, because sixteen taps at a tile edge reach into the neighbour
## and "deciding when to hold four tiles open is the streaming question".
##
## SO THIS IS THAT FIELD, AND IT IS NOT A STREAMING LAYER. A measurement can
## hold the four tiles a stencil needs; a renderer walking the basin cannot. The
## question `TilePyramid` declined is declined for a consumer that must budget,
## and this is not one: item 4 reads a few thousand points inside one city, whose
## whole footprint is two tiles.
##
## ⚠⚠ ONE INTERPOLANT, AND THAT IS THE WHOLE REASON THIS CLASS IS SMALL.
## `DetailField`'s exactness at its parent lattice rests on subtracting a coarse
## component put back through an interpolating scheme -- `d = f - P[f]` -- and
## `P` is `Heightfield.catmull`, which is public FOR THIS REASON: its own
## comment says a second implementation "would leave a residue at every node --
## small, plausible, and a violation of the one constraint the whole method rests
## on". So this calls that function and defines no interpolation of its own.
##
## ⚠ AND ONE DECODER. The texel lookup is `TilePyramid.height_at_texel`, beside
## the decode and the tile pin's own `offset_m`/`scale_m_per_step`. The pin warns
## that these tiles do NOT decode with the overview's constants, which are wider
## at neither end: decoding with the wrong pair "clips the real peaks and floors,
## silently, because a clipped code is a valid code".
##
## NO MESH, NO CAMERA, NO RESIDENCY. Position in, metres out. `TileResidency`
## chooses a level for a thing being DRAWN; this takes the level it is given, and
## item 4 gives it the finest the pin declares.

## The pyramid this field reads, and the level within it.
var _tp: TilePyramid = null
var z: int = 0
## The level's pixel size and the grid's corner, READ from the pin through the
## pyramid -- never a literal here, and never a second copy.
var pixel_size_m: float = 0.0
var origin_x: float = 0.0
var origin_y: float = 0.0

var why_absent: String = ""
## Every refusal, counted, with the first twenty named by CAUSE. A NaN that
## cannot say which of the four absences produced it is a measurement nobody can
## act on -- `availability_at_texel` exists to answer exactly that.
var n_refused: int = 0
var refused_named: Array = []


static func over(tp: TilePyramid, level: int = 0) -> PyramidField:
    var f := PyramidField.new()
    f._tp = tp
    f.z = level
    if tp == null or not tp.is_loaded():
        f.why_absent = ("the pyramid is not loaded, so there is no finest level to read. It "
                + "is fetched and never committed (decision 948), so this is a fact about "
                + "this clone and not about the basin")
        return f
    var px := tp.pixel_size_of(level)
    if is_nan(px) or px <= 0.0:
        f.why_absent = "the pin declares no level %d" % level
        return f
    f.pixel_size_m = px
    f.origin_x = tp.origin_x
    f.origin_y = tp.origin_y
    return f


func is_loaded() -> bool:
    return _tp != null and pixel_size_m > 0.0 and why_absent == ""


## THE HEIGHT AT A WORLD POSITION, BICUBIC OVER THE LEVEL'S OWN TEXELS.
##
## NAN if any of the sixteen taps is absent, which is the rule `Heightfield`
## already follows and for its reason: "interpolating across a nodata edge
## invents a slope out of a sentinel, and a fabricated cliff at the basin
## boundary is worse than an absent one". The refusal is counted and its cause
## named, so a caller can tell a hole in the basin from a hole in this clone.
func height_at_world(wx: float, wy: float) -> float:
    if not is_loaded():
        return NAN
    # ⚠ THE SHARED STATIC, NOT A SECOND HALF-TEXEL. `on_grid` holds the one
    # expression for "which texel is this, and where inside it", and its own
    # comment records that a second copy of that half is how `mesh_to_world`
    # once put every recovered world position 500 m off the texel it was built
    # from. The texel coordinate names a CENTRE.
    # ⚠⚠ THE NODE CASE IS TAKEN DIRECTLY, AND THE TEST FOR IT IS AN EXACT
    # COMPARISON OF POSITIONS -- the same device `DetailField._coarse_component64`
    # uses, for the same reason, and it is not an optimisation.
    #
    # Catmull-Rom at t = 0 returns `p1` in exact arithmetic, but `t` is not
    # exact: `(wx - origin_x) / px - 0.5` at a node loses bits to cancellation
    # -- the corner is near -1.8e6 and the offset near 1.2e5 -- so a node's cell
    # coordinate arrives a few ulp off an integer, and `floor` can then land on
    # the cell below with `t` at 0.9999999999. The interpolated answer would be
    # the datum to within a ulp or two and NOT the datum, and the detail term's
    # exactness at the parent lattice rests on it being the datum.
    #
    # An epsilon on the cell coordinate would be the other error: measured at
    # 0.06 m across, it is a flat spot around every node on a surface whose
    # whole point is that it is the data.
    var node := node_at(wx, wy)
    if world_of_node(node.x, node.y) == Vector2(wx, wy):
        var at := _tp.height_at_texel(node.x, node.y, z)
        if is_nan(at):
            _refuse(node.x, node.y, wx, wy)
        return at
    var fx := (wx - origin_x) / pixel_size_m - 0.5
    var fy := (origin_y - wy) / pixel_size_m - 0.5
    var x0 := int(floor(fx))
    var y0 := int(floor(fy))
    var tx := fx - float(x0)
    var ty := fy - float(y0)
    var rows := PackedFloat64Array()
    rows.resize(4)
    for j: int in 4:
        var cols := PackedFloat64Array()
        cols.resize(4)
        for i: int in 4:
            var sx := x0 - 1 + i
            var sy := y0 - 1 + j
            var h := _tp.height_at_texel(sx, sy, z)
            if is_nan(h):
                _refuse(sx, sy, wx, wy)
                return NAN
            cols[i] = h
        # THE SAME `Heightfield.catmull` THE DETAIL'S `P[f]` CALLS. Not a copy of
        # its coefficients: a copy is a second implementation wearing one name.
        rows[j] = Heightfield.catmull(cols[0], cols[1], cols[2], cols[3], tx)
    return Heightfield.catmull(rows[0], rows[1], rows[2], rows[3], ty)


## The texel a world position falls in, as integers, for a caller that needs the
## NODES rather than a height -- item 4's exact-at-parent guard walks them.
## Rounded, because a node IS a texel centre and `floor` would name the cell.
func node_at(wx: float, wy: float) -> Vector2i:
    return Vector2i(int(round((wx - origin_x) / pixel_size_m - 0.5)),
            int(round((origin_y - wy) / pixel_size_m - 0.5)))


## A node's own world position, which is the float the detail function computes
## for that node. THE SAME ARITHMETIC INVERTED, not an independent formula: the
## exact-at-parent guard compares POSITIONS, so a position produced by different
## but equal arithmetic is not good enough.
func world_of_node(ix: int, iy: int) -> Vector2:
    return Vector2(origin_x + (float(ix) + 0.5) * pixel_size_m,
            origin_y - (float(iy) + 0.5) * pixel_size_m)


func _refuse(sx: int, sy: int, wx: float, wy: float) -> void:
    n_refused += 1
    if refused_named.size() < 20:
        refused_named.append(("(%.3f, %.3f): tap texel (%d, %d) is %s"
                % [wx, wy, sx, sy, _tp.availability_at_texel(sx, sy, z)]))
