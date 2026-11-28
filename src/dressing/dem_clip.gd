class_name DemClip
extends RefCounted

## A SETTLEMENT'S DEM CLIP, AND THE REFERENCE'S SAMPLER — GA-4 item 4's surface.
##
## Decision 2170's surface is the interpolant of the 100 m heights over the tiles
## the massing fold builds on, and the reference's `surface_grade` samples a
## height at each tile's CENTRE from this clip. The grid arrives as `z.f32`, a
## row-major little-endian float32 blob vendored out of the reference's `.npz` by
## `tools/vendor_dem_clip.py`, beside a `clip.json` carrying its shape and the
## four georeferencing scalars.
##
## ⚠⚠ THE CELLS ARE NOT 100 m AND NOT SQUARE. The upstream file is named
## `dem_100m_*` and its cells measure 92.618533 by 82.786516 metres, while the
## tile lattice IS 100 m. A reader who trusted the name would index the wrong
## cell and every height would be slightly wrong WHILE LOOKING ENTIRELY
## PLAUSIBLE. That is why the sampler below is the reference's own and was asked
## for rather than inferred.
##
## ⚠ AND `y0` IS THE NORTH EDGE, so rows run SOUTH: a row coordinate is
## `(y0 - y) / cell_y_m` and never `(y - y0)`. Getting that backwards mirrors the
## grid and produces heights from the wrong end of the settlement, which is again
## a plausible-looking wrong answer.

var present: bool = false
var problem: String = ""
var rows: int = 0
var cols: int = 0
var x0: float = 0.0
var y0: float = 0.0
var cell_x_m: float = 0.0
var cell_y_m: float = 0.0
var z: PackedFloat32Array = PackedFloat32Array()


## Read a clip from a directory holding `clip.json` and `z.f32`.
## NEVER RAISES: a tree without the fetched bytes is a working tree.
static func load_from(dir: String) -> DemClip:
    var c := DemClip.new()
    if not FileAccess.file_exists(dir + "clip.json") or not FileAccess.file_exists(dir + "z.f32"):
        c.problem = "no clip.json or z.f32 in %s" % dir
        return c
    var j := JSON.new()
    if j.parse(FileAccess.get_file_as_string(dir + "clip.json")) != OK \
            or typeof(j.data) != TYPE_DICTIONARY:
        c.problem = "clip.json in %s did not parse as an object" % dir
        return c
    var h: Dictionary = j.data
    for key in ["rows", "cols", "x0", "y0", "cell_x_m", "cell_y_m"]:
        if typeof(h.get(key)) != TYPE_FLOAT and typeof(h.get(key)) != TYPE_INT:
            c.problem = "clip.json carries no numeric `%s`" % key
            return c
    c.rows = int(h["rows"])
    c.cols = int(h["cols"])
    # ⚠ READ AS WRITTEN AND NOT THROUGH `int()`. These four are the first
    # non-integer facts this client samples with, and the whole of item 4's
    # kerb-bound lesson applies: `int(92.618533)` is 92, which would shift every
    # sampled cell and read as a plausible surface.
    c.x0 = float(h["x0"])
    c.y0 = float(h["y0"])
    c.cell_x_m = float(h["cell_x_m"])
    c.cell_y_m = float(h["cell_y_m"])
    if c.cell_x_m <= 0.0 or c.cell_y_m <= 0.0:
        c.problem = "a cell size is not positive: %f by %f" % [c.cell_x_m, c.cell_y_m]
        return c
    c.z = FileAccess.get_file_as_bytes(dir + "z.f32").to_float32_array()
    if c.z.size() != c.rows * c.cols:
        c.problem = "z.f32 holds %d cells and clip.json says %d by %d" \
                % [c.z.size(), c.rows, c.cols]
        return c
    if c.rows < 2 or c.cols < 2:
        c.problem = "a %d by %d grid cannot be interpolated between centres" % [c.rows, c.cols]
        return c
    c.present = true
    return c


## ⚠⚠ THE REFERENCE'S SAMPLER, §25 backlog 796 — the contract does not state it.
##
## Bilinear between CELL CENTRES, in float64 over the float32 grid:
##
##   fc = (x - x0) / cell_x_m - 0.5        fr = (y0 - y) / cell_y_m - 0.5
##
## The `- 0.5` is what puts the grid on cell centres rather than cell corners,
## and `y0` being the NORTH edge is why `fr` subtracts y from y0.
##
## ⚠ OUTSIDE THE HULL OF CELL CENTRES IT REFUSES AND DOES NOT CLAMP. A clamp
## would return the edge cell's height for a point beyond the clip, which is a
## plausible number for ground that was never sampled — so a refusal is recorded
## by name in `problems` and NAN is returned. A refusal and a nodata NaN are
## therefore distinguishable: the first appends a problem, the second does not.
##
## ⚠ A NaN PROPAGATES AND IS NEVER FILLED HERE. Whatever nodata the emitter
## already resolved is the emitter's business; whatever survives as NaN reaches
## the caller as NaN. Filling it would invent ground, and the city's clip is
## 12.9% nodata.
##
## ⚠⚠ AND THE SENTENCE ABOVE ONCE NAMED THE STAMP'S OWN FIELD FOR THAT, which
## §25 backlog 741's guard holds as a forbidden string — so this file named a
## piece of the very provenance blob the vendor tool exists to DROP, in the
## comment explaining that it is dropped. The guard caught it in one scan, which
## is the difference from item 3d: there the two leaked names were not on its
## list and only reading the prose against the convention would have found them.
## Here it was on the list and the mechanism worked. The lesson is the pairing —
## a guard for what it knows, a reading for what it does not.
func sample(x: float, y: float, problems: Array) -> float:
    if not present:
        problems.append("the clip is not loaded: %s" % problem)
        return NAN
    var fc := (x - x0) / cell_x_m - 0.5
    var fr := (y0 - y) / cell_y_m - 0.5
    if fc < 0.0 or fr < 0.0 or fc > float(cols - 1) or fr > float(rows - 1):
        problems.append(("the point (%.3f, %.3f) lies outside the hull of this clip's cell " +
                "centres (fc %.4f of 0..%d, fr %.4f of 0..%d). REFUSED and not clamped: a " +
                "clamp would return an edge cell's height for ground the clip never sampled.")
                % [x, y, fc, cols - 1, fr, rows - 1])
        return NAN
    var c0 := mini(int(floor(fc)), cols - 2)
    var r0 := mini(int(floor(fr)), rows - 2)
    var u := fc - float(c0)
    var v := fr - float(r0)
    var z00 := float(z[r0 * cols + c0])
    var z01 := float(z[r0 * cols + c0 + 1])
    var z10 := float(z[(r0 + 1) * cols + c0])
    var z11 := float(z[(r0 + 1) * cols + c0 + 1])
    return (1.0 - u) * (1.0 - v) * z00 + u * (1.0 - v) * z01 \
            + (1.0 - u) * v * z10 + u * v * z11


## ⚠⚠ THE SURFACE OVER TILE CENTRES, AND DECISION 2170 NAMES TWO DIFFERENT ONES.
##
## Its words: a surface carrying "the tile's 100 m height at the tile's centre
## with no detail term, BILINEAR BETWEEN CENTRES and DRAWN AS TWO TRIANGLES A
## QUAD, continuous at every tile edge by construction".
##
## Bilinear and a triangulated quad are the SAME at the four centres and
## DIFFERENT everywhere between them, and the triangulation's DIAGONAL is a third
## choice. Measured on a saddle quad with corner heights 0, 1, 1, 0 — the case
## that separates them most:
##
##     at the quad's centre:  bilinear 0.50   diagonal A 0.00   diagonal B 1.00
##     worst difference over the quad: 0.50 of the corner spread
##
## ⚠ SO AGAINST A 0.3 m KERB BOUND THE CHOICE DECIDES WHETHER A BOX PASSES, and
## on a 100 m quad with a 1 m corner spread the two diagonals differ by the whole
## metre. This client therefore evaluates ALL THREE and reports all three, rather
## than picking one and producing a plausible number. The choice is design's; the
## measurement of whether it matters is this lane's and is cheap.
enum Mode { BILINEAR, TRIANGLE_A, TRIANGLE_B }


## One quad's height at (u, v) in [0,1]^2, under a named surface.
##
## TRIANGLE_A splits on the diagonal from the (0,0) corner to (1,1);
## TRIANGLE_B on the other, from (1,0) to (0,1). Both are planar per half and
## continuous across their own diagonal; bilinear is the ruled algebraic form.
static func quad_height(z00: float, z10: float, z01: float, z11: float,
        u: float, v: float, mode: int) -> float:
    match mode:
        Mode.TRIANGLE_A:
            if v <= u:
                return z00 + (z10 - z00) * u + (z11 - z10) * v
            return z00 + (z11 - z01) * u + (z01 - z00) * v
        Mode.TRIANGLE_B:
            if u + v <= 1.0:
                return z00 + (z10 - z00) * u + (z01 - z00) * v
            return z11 + (z01 - z11) * (1.0 - u) + (z10 - z11) * (1.0 - v)
    return (1.0 - u) * (1.0 - v) * z00 + u * (1.0 - v) * z10 \
            + (1.0 - u) * v * z01 + u * v * z11
