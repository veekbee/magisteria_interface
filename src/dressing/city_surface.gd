class_name CitySurface
extends RefCounted

## §25 backlog 803: THE SURFACE `H`, AS ONE FUNCTION DEFINED EVERYWHERE.
##
## Decision 2226, the note's heading 2 (iii). `H` is bilinear between the centres
## of ANY lattice tiles -- surface or not -- so it has a value at every point of
## every surface tile, to that tile's own edges, and nothing is extrapolated.
##
## ⚠⚠ WHAT THIS REPLACES, AND WHY IT IS A REBUILD RATHER THAN AN EXTENSION.
## `MassingCity.surface_height_strict` refused a point whose four surrounding
## centres were not all SURFACE tiles. That refusal is withdrawn: heading 2 (iv)
## says the lattice does not stop where the surface does, so the neighbouring
## tile has a centre and a clip height whether or not anything is built on it,
## and "the client's two domains become one". The hull is gone and with it the
## 39,224 boxes it refused.
##
## ⚠ AND THE CENTRE IS COMPUTED, NOT LOOKED UP. `DressingCentres.centre_of` can
## only answer for tiles the centres file carries, and a non-surface neighbour is
## not in it. The relation that file declares gives the centre from the indices:
##
##     x = origin_m[0] + (gx + 0.5) * tile_m
##     y = origin_m[1] + (gy + 0.5) * tile_m
##
## so `H` needs only the origin, the tile size and the clip. Not a tile set, not
## a centres lookup, not a hull. That is the whole of what D1 simplifies.
##
## ⚠ `two triangles a quad` IS WITHDRAWN AS A DEFINITION (heading 2 (iii)): it is
## one way to DRAW `H`, and the gap between what is drawn and `H` is what
## `kerb_surface_max_m` measures. Owner ruling 2230 then requires a smooth
## ground -- finer, or a height field. Nothing here draws; this is the function.


## The clip height at a lattice tile's centre, cached.
##
## `zc` is the caller's cache, keyed by the tile's lattice indices. A city at
## 2039 has about 17,500 surface tiles and a ring of several thousand more, and
## each is read by up to four cells, so the cache saves most of the sampling.
static func z_at_tile(gi: Vector2i, origin_x: float, origin_y: float, tile_m: int,
        clip: DemClip, zc: Dictionary, problems: Array) -> float:
    if zc.has(gi):
        return float(zc[gi])
    var cx := origin_x + (float(gi.x) + 0.5) * float(tile_m)
    var cy := origin_y + (float(gi.y) + 0.5) * float(tile_m)
    # ⚠ A REFUSAL NAMING THE TILE, not a clamp and not a zero. Heading 2 (iv):
    # "A centre the sampler refuses (outside the clip's own cell centres) is a
    # refusal naming the tile, as now -- and none is today."
    var q: Array = []
    var z := clip.sample(cx, cy, q)
    if not q.is_empty():
        problems.append("tile (%d, %d) centre (%.3f, %.3f): %s"
                % [gi.x, gi.y, cx, cy, str(q[0])])
    zc[gi] = z
    return z


## `H(x, y)` -- heading 2 (iii)'s formula, exactly.
static func h_at(x: float, y: float, origin_x: float, origin_y: float, tile_m: int,
        clip: DemClip, zc: Dictionary, problems: Array) -> float:
    var t := float(tile_m)
    var u := (x - origin_x) / t - 0.5
    var v := (y - origin_y) / t - 0.5
    var i := int(floor(u))
    var j := int(floor(v))
    var a := u - float(i)
    var b := v - float(j)
    var z00 := z_at_tile(Vector2i(i, j), origin_x, origin_y, tile_m, clip, zc, problems)
    var z10 := z_at_tile(Vector2i(i + 1, j), origin_x, origin_y, tile_m, clip, zc, problems)
    var z01 := z_at_tile(Vector2i(i, j + 1), origin_x, origin_y, tile_m, clip, zc, problems)
    var z11 := z_at_tile(Vector2i(i + 1, j + 1), origin_x, origin_y, tile_m, clip, zc, problems)
    return (1.0 - a) * (1.0 - b) * z00 + a * (1.0 - b) * z10 \
            + (1.0 - a) * b * z01 + a * b * z11


## The lattice indices of the surface's tiles, from the centres file.
static func indices_of(surface: Dictionary, centres: DressingCentres) -> Dictionary:
    var out := {}
    for k in surface:
        var gi := centres.index_of(str(k))
        if gi.x >= 0:
            out[gi] = true
    return out


## ⚠ THE ONE-TILE RING ROUND THE SURFACE, on the EIGHT-neighbourhood.
##
## Eight and not four, and the reason is `H`'s own formula rather than a
## preference: the bilinear cell at a tile's corner reads `(i, j)`, `(i+1, j)`,
## `(i, j+1)` AND `(i+1, j+1)`, so a surface tile at the domain's corner needs
## its DIAGONAL neighbour's centre. A four-neighbour ring would leave that
## diagonal unsampled and `H` undefined at exactly the corner heading 2 (iv) says
## it is defined.
##
## ⚠ The four-neighbour count is returned beside it, for information and not as
## an alternative: if neither matches the note's design-side read, the plan says
## report the difference and do not adjust.
static func ring_of(surface_idx: Dictionary) -> Dictionary:
    var ring8 := {}
    var ring4 := {}
    for k in surface_idx:
        var gi: Vector2i = k
        for dx in [-1, 0, 1]:
            for dy in [-1, 0, 1]:
                if dx == 0 and dy == 0:
                    continue
                var n := Vector2i(gi.x + int(dx), gi.y + int(dy))
                if surface_idx.has(n):
                    continue
                ring8[n] = true
                if int(dx) == 0 or int(dy) == 0:
                    ring4[n] = true
    return {"ring8": ring8, "ring4": ring4}


## THE TWO-TRIANGLE MISS: how far two triangles a cell miss `H` at the cell's
## centre. It is `|z00 + z11 - z10 - z01| / 4`.
##
## ⚠⚠⚠ THIS FUNCTION WAS CALLED `twists` AND THE NAME WAS WRONG BY A FACTOR
## OF FOUR, AND THE ERROR LEFT THIS FILE AND REACHED A DESIGN RULING.
## THE TWO QUANTITIES, NAMED APART ONCE AND FOR ALL:
##   * the corners' TWIST is `|z00 + z11 - z10 - z01|`;
##   * the two-triangle MISS at the cell's centre is that OVER FOUR.
## This returns the MISS. The arithmetic here was always the miss and always
## right; only the name was wrong. The reference's own readout calls it
## `two_triangle_miss_m`, so this now agrees with the artefact as well.
##
## ⚠⚠ WHAT THE MISNAMING COST, RECORDED BECAUSE THE FIGURES LOOKED FINE.
## Reading this name, a plan of mine wrote "two triangles miss `H` at a
## sub-quad's centre by a quarter of its twist" and applied it to a quantity
## that was ALREADY the miss, so an `n x n` cut came out as miss over `4n²`
## instead of miss over `n²`. A cell cut `n x n` with its vertices on `H` and
## its edges on the cell lines misses by `miss / n²`.
## ⚠ AND THAT IS WHY IT SURVIVED: both wrong figures were RIGHT ANSWERS TO
## ANOTHER QUESTION. A factor of four in the miss is exactly a DOUBLING of `n`,
## so "0.259 m at 4 x 4" is the true figure for 8 x 8 and "0.166 m at 5 x 5" is
## the true figure for 10 x 10. Plausible, mutually consistent, and on the safe
## side of the kerb. Decision 2232 found it from the other end.
##
## A CELL is four surface tiles `(gx, gy) … (gx+1, gy+1)` -- and ALL FOUR must
## be surface tiles for a cell to be counted here.
## ⚠ SO THIS IS THE NARROWER SET, DELIBERATELY, AND IT IS NOT THE DOMAIN'S.
## Decision 2232 (3): the domain's outer half-tile lies in cells with a RING
## tile at a corner, so the cells MEETING the domain are more numerous and
## their worst miss is larger. The reference's readout publishes both
## (`surface.cells` beside `surface.domain.cells`). Widening the enumeration
## belongs with item 2, which needs a per-cell `n`; this stays the pinned set so
## the comparison against §25 backlog 802's pin remains like for like.
##
## This is computable from the clip alone and needs no mesh, which is why it is
## measured before anything is drawn: it says how fine "smooth" has to be
## (owner ruling 2230) instead of a subdivision being chosen and then justified.
static func two_triangle_misses(surface_idx: Dictionary, origin_x: float, origin_y: float, tile_m: int,
        clip: DemClip, zc: Dictionary, problems: Array) -> Array:
    var out: Array[float] = []
    for k in surface_idx:
        var gi: Vector2i = k
        var g10 := Vector2i(gi.x + 1, gi.y)
        var g01 := Vector2i(gi.x, gi.y + 1)
        var g11 := Vector2i(gi.x + 1, gi.y + 1)
        if not (surface_idx.has(g10) and surface_idx.has(g01) and surface_idx.has(g11)):
            continue
        var z00 := z_at_tile(gi, origin_x, origin_y, tile_m, clip, zc, problems)
        var z10 := z_at_tile(g10, origin_x, origin_y, tile_m, clip, zc, problems)
        var z01 := z_at_tile(g01, origin_x, origin_y, tile_m, clip, zc, problems)
        var z11 := z_at_tile(g11, origin_x, origin_y, tile_m, clip, zc, problems)
        if is_nan(z00) or is_nan(z10) or is_nan(z01) or is_nan(z11):
            continue
        out.append(absf(z00 + z11 - z10 - z01) / 4.0)
    return out


## The lower-nearest-rank quantile of heading 6.4: `sorted(v)[int(p * (n - 1))]`.
##
## ⚠ THE NOTE'S RULE AND NOT THIS LANE'S. Item 4 used `ceil(p * n) - 1`, which is
## a different rank and differs on most sizes. Written out here so the two cannot
## drift: a distribution compared against the reference's quantile must use the
## reference's quantile.
static func quantile(sorted_v: Array, p: float) -> float:
    if sorted_v.is_empty():
        return NAN
    return float(sorted_v[int(p * float(sorted_v.size() - 1))])


## ⚠⚠ THE DOMAIN'S OUTER EDGE, AS LATTICE LINES AND NOT AS A HULL.
##
## Decision 2226, heading 2 (iv), PARAPHRASED AND NOT QUOTED: the domain is the
## union of the surface's tiles, each taken whole to its own edges; the outer edge
## is that union's boundary, which is lattice lines and is NOT the hull of the
## outermost centres.
##
## A tile `(gx, gy)` spans `[gx * T, (gx+1) * T]` by `[gy * T, (gy+1) * T]` from
## the origin, so its own four edges ARE lattice lines and the boundary needs no
## geometry: an edge is on it exactly when the tile across that edge is not a
## surface tile. Nothing is fitted and nothing is approximated.
##
## ⚠ THE FOUR-NEIGHBOURHOOD HERE, AND THE EIGHT IN `ring_of`, ARE BOTH RIGHT.
## They answer different questions and the difference is not a preference:
## `ring_of` asks which centres `H` needs, and `H`'s cell reaches the DIAGONAL
## neighbour; this asks which of a tile's own four SIDES face outward, and a
## diagonal neighbour shares no side. Taking the ring's eight here would drop the
## boundary at every notch; taking this four there would leave `H` undefined at a
## corner.
##
## Each segment is `[axis, line, pos, outward]`:
##   `axis` 0 -- a segment of the vertical lattice line `x = line * T`, spanning
##          the tile row `pos`, i.e. `y` from `pos * T` to `(pos+1) * T`;
##   `axis` 1 -- a segment of the horizontal line `y = line * T`, spanning the
##          tile column `pos`;
##   `outward` -- `-1` or `+1`, the direction OFF the domain along `axis`'s own
##          coordinate. The seam needs it to step `taper_m` outward, and a sign
##          taken from the geometry later would be a second definition of the
##          same fact.
static func domain_edges(surface_idx: Dictionary) -> Array:
    var out: Array = []
    for k in surface_idx:
        var gi: Vector2i = k
        if not surface_idx.has(Vector2i(gi.x - 1, gi.y)):
            out.append([0, gi.x, gi.y, -1])
        if not surface_idx.has(Vector2i(gi.x + 1, gi.y)):
            out.append([0, gi.x + 1, gi.y, 1])
        if not surface_idx.has(Vector2i(gi.x, gi.y - 1)):
            out.append([1, gi.y, gi.x, -1])
        if not surface_idx.has(Vector2i(gi.x, gi.y + 1)):
            out.append([1, gi.y + 1, gi.x, 1])
    return out


## The perimeter in segments, derived from the tile set WITHOUT building the edge.
##
## ⚠ THIS EXISTS TO BE COMPARED WITH `domain_edges().size()`, and it is a second
## derivation rather than a second reading: `4 - (surface neighbours)` summed over
## the tiles counts the same sides by a different route. A cross-check must cross
## something that could have disagreed.
static func perimeter_segments(surface_idx: Dictionary) -> int:
    var n := 0
    for k in surface_idx:
        var gi: Vector2i = k
        var sides := 4
        for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
            if surface_idx.has(gi + (d as Vector2i)):
                sides -= 1
        n += sides
    return n


## ⚠ IS THE BOUNDARY CLOSED? Counted at the lattice NODES, not asserted of the
## shape.
##
## A rectilinear boundary that closes has an EVEN number of segments at every
## node it touches -- 2 where it runs through, 4 where two corners meet. An odd
## node is a boundary that stops in mid-air, which is what a hull-shaped or a
## half-built edge looks like. Returns the number of odd nodes, so zero is the
## claim and the figure names how badly it fails.
static func open_nodes(edges: Array) -> int:
    var deg := {}
    for e in edges:
        var ea: Array = e
        var axis := int(ea[0])
        var line := int(ea[1])
        var pos := int(ea[2])
        # The segment's two endpoints, as lattice nodes `(ix, iy)`.
        var a := Vector2i(line, pos) if axis == 0 else Vector2i(pos, line)
        var b := Vector2i(line, pos + 1) if axis == 0 else Vector2i(pos + 1, line)
        deg[a] = int(deg.get(a, 0)) + 1
        deg[b] = int(deg.get(b, 0)) + 1
    var odd := 0
    for k in deg:
        if int(deg[k]) % 2 == 1:
            odd += 1
    return odd


## THE DECLARED QUARTER-GRID POINTS THAT LIE ON THE OUTER EDGE.
##
## Heading 2's sample set, PARAPHRASED: per surface tile, the 25 points of its
## quarter-tile grid at `((gx + p/4) * T, (gy + q/4) * T)` from the origin for
## `p, q = 0 … 4`; and for the seam, those of them that lie on the outer edge. A
## segment therefore carries FIVE, at `q = 0 … 4` along it.
## (The formula is the declared ARITHMETIC, which this file must implement exactly;
## the surrounding sentences are the corpus's and are not reproduced.)
##
## ⚠ DEDUPLICATED ON THE LATTICE INDEX AND NOT ON THE FLOAT. Adjacent segments
## share an endpoint, and two paths to the same corner can differ in the last bit
## of a float while naming one point. The key is `(4 * line, 4 * pos + q)` in
## quarter-tile units -- integers, so the identity is exact.
##
## Returns `{quarter_key: [x, y, outward_x, outward_y]}` in metres from the
## origin, with the outward normal carried per point. A corner shared by two
## segments with different normals keeps the first; the seam samples it twice
## only if both are kept, and heading 2 asks for the point, not for the pair.
static func edge_points(edges: Array, tile_m: int) -> Dictionary:
    var t := float(tile_m)
    var out := {}
    for e in edges:
        var ea: Array = e
        var axis := int(ea[0])
        var line := int(ea[1])
        var pos := int(ea[2])
        var outward := int(ea[3])
        for q in range(0, 5):
            var qa := 4 * line
            var qb := 4 * pos + q
            var key := Vector2i(qa, qb) if axis == 0 else Vector2i(qb, qa)
            if out.has(key):
                continue
            var along := (float(pos) + float(q) / 4.0) * t
            var on := float(line) * t
            if axis == 0:
                out[key] = [on, along, float(outward), 0.0]
            else:
                out[key] = [along, on, 0.0, float(outward)]
    return out


# ===========================================================================
# §25 backlog 810 item 1 — `kerb_surface_max_m` BY HEADING 2.5's EXACT RULE
# ===========================================================================
#
# ⚠⚠⚠ WHAT THIS REPLACES, AND WHY A SAMPLE SET WAS THE DEFECT. Decision 2226
# declared 25 sample points a tile. A mesh with a vertex on each reads 0
# whatever it does between them, so ANY fixed set can be met by a mesh that
# misses the surface. Decision 2232 retires the set and takes the maximum over
# THE GEOMETRY ITSELF.
#
# ⚠ AND THE PART THAT WAS MINE: I diagnosed the vacuous control correctly and
# then answered it by moving the MESH off the sample set (a 5 x 5 cut) instead
# of by rejecting the set. A 5 x 5 cut of a tile puts no edge on the cell
# lines, where `H` is creased, so it cuts the creases off and reads far worse.
# The diagnosis was right and the remedy was not.
#
# COORDINATES ARE CELL COORDINATES `(u, v)`, WHICH IS WHAT MAKES THIS TRACTABLE.
# With `u = (x - origin_x)/T - 0.5` (as `h_at` has it), an INTEGER `u` is a tile
# centre -- so the cell lines, where `H` is creased, are exactly the integer
# lines, and cell `[i, i+1] x [j, j+1]` has corners at tiles `(i, j)`,
# `(i+1, j)`, `(i, j+1)`, `(i+1, j+1)`. A tile boundary is a HALF-integer line,
# so each cell is quartered by the domain's possible edges and each quadrant
# lies in exactly one of those four tiles: `u` in `[i, i+0.5]` is `gx = i` and
# `[i+0.5, i+1]` is `gx = i+1`.
#
# ⚠⚠ WHAT A "PIECE" IS, AND IT IS COUNTED AND NOT GUESSED. 2.5: "Each piece is
# a convex polygon inside one cell and inside the domain. A triangle that
# crosses no cell line is one piece." So a piece is ONE (triangle, cell)
# intersection. CONFIRMED AGAINST DESIGN'S OWN THREE FIGURES BEFORE THIS WAS
# WRITTEN: over the tiles of the 25 most twisted cells at 2039, heading 5 reads
# 3,008 pieces at 4 x 4, 6,580 at 5 x 5 and 12,032 at 8 x 8. A tile is crossed
# by exactly ONE vertical and ONE horizontal cell line, at its centre, so an
# EVEN cut lands an edge there and nothing straddles (4 x 4: 32 triangles = 32
# pieces; 8 x 8: 128 = 128), while 5 x 5 straddles: 16 sub-quads cross neither
# line (32 pieces), 8 cross one (32), and the centre one crosses both, where
# each of its two triangles becomes 3 (6). 32 + 32 + 6 = 70 a tile. Those are
# 3,008, 6,580 and 12,032 over 94 tiles, to the digit, three times.
# ⚠ WHAT THAT DOES NOT TEST: those 94 tiles are interior, so the DOMAIN-clipped
# half of the count is not among the figures that agree.
#
# WHY THE BOUNDARY IS ENOUGH (2.5 step 2). On a piece `G` is a plane and `H` is
# bilinear, so `G - H` is a saddle: it has no interior maximum or minimum, and
# its largest size is on the piece's boundary. SO CUTTING MORE FINELY CANNOT
# RAISE THE ANSWER -- an extra interior cut only evaluates points that already
# lay inside a piece whose boundary bounds them. That is why the quadrant split
# below is safe for the maximum while the piece COUNT stays per cell.
#
# THE SIDE IS A QUADRATIC, AND HERE IS THE ALGEBRA, BECAUSE NOBODY CAN EYEBALL
# IT. With `a = u - i`, `b = v - j`, `A = z10 - z00`, `B = z01 - z00` and
# `C = z00 - z10 - z01 + z11` (⚠ `C` IS THE TWIST ITSELF, UNQUARTERED -- see
# `two_triangle_misses` below for the naming this lane got wrong), `H` is
# `z00 + A a + B b + C a b`. Along a side `s` in `[0, 1]`, `a` and `b` are
# affine, so `D = G - H` is quadratic with
#   c2 = -C * da * db
#   c1 = (h1 - h0) - (A da + B db + C (a0 db + b0 da))
#   c0 = h0 - (z00 + A a0 + B b0 + C a0 b0)
# ⚠ `c2` VANISHES ON AN AXIS-ALIGNED SIDE, so only a diagonal can turn -- which
# is a property worth knowing before reading a turning-point count.
#
# ⚠⚠ AND THE ALGEBRA CHECKS ITSELF. `algebra_residual` is the largest
# disagreement between the quadratic and a DIRECT `G - H` at each side's two
# ends. It is not decoration: a sign slip in `c1` would otherwise produce a
# plausible maximum, and a test asserting the residual is zero cannot be
# satisfied by a wrong expansion.


## Twice the signed area of a `[[u, v, h], …]` polygon, for rejecting slivers.
static func _poly_area2(poly: Array) -> float:
    var n := poly.size()
    if n < 3:
        return 0.0
    var acc := 0.0
    for k in n:
        var p: Array = poly[k]
        var q: Array = poly[(k + 1) % n]
        acc += float(p[0]) * float(q[1]) - float(q[0]) * float(p[1])
    return acc


## Clip a `[[u, v, h], …]` polygon to a half-plane, interpolating `h` linearly.
##
## ⚠ LINEAR INTERPOLATION OF `h` IS EXACT HERE AND NOT AN APPROXIMATION: every
## vertex of a piece lies on the original triangle's PLANE, so `h` along a cut
## edge is affine. A piece's heights are therefore the triangle's own `G`.
## `axis` 0 is `u`, 1 is `v`; `keep_upper` keeps `coord >= bound`.
static func _clip_half(poly: Array, axis: int, bound: float, keep_upper: bool) -> Array:
    var out: Array = []
    var n := poly.size()
    if n == 0:
        return out
    for k in n:
        var p: Array = poly[k]
        var q: Array = poly[(k + 1) % n]
        var dp := float(p[axis]) - bound
        var dq := float(q[axis]) - bound
        # ⚠ ANNOTATED, NOT INFERRED: a ternary's type is not inferred here and an
        # un-annotated one has failed to parse in this file before.
        var p_in: bool = dp >= 0.0 if keep_upper else dp <= 0.0
        var q_in: bool = dq >= 0.0 if keep_upper else dq <= 0.0
        if p_in:
            out.append(p)
        if p_in != q_in:
            var denom := dp - dq
            if absf(denom) > 0.0:
                var t := dp / denom
                out.append([
                    float(p[0]) + t * (float(q[0]) - float(p[0])),
                    float(p[1]) + t * (float(q[1]) - float(p[1])),
                    float(p[2]) + t * (float(q[2]) - float(p[2]))])
    return out


## `H` at cell-local `(a, b)` from the four corner heights. The one expansion.
static func _h_local(a: float, b: float, z00: float, z10: float, z01: float, z11: float) -> float:
    return z00 + (z10 - z00) * a + (z01 - z00) * b \
            + (z00 - z10 - z01 + z11) * a * b


## `kerb_surface_max_m` over a triangle list, by 2.5's rule exactly.
##
## `tris`: `[[[u, v, h], [u, v, h], [u, v, h]], …]` in CELL coordinates.
## `z_of`: `Callable(Vector2i) -> float`, the clip height at that tile's centre.
## `tile_in_domain`: `Callable(Vector2i) -> bool`.
##
## Returns `max_m`, `n_pieces` (2.5's count), `n_sides`, `n_turning` (sides
## whose quadratic turned strictly inside), `n_tris_off_domain`, `n_degenerate`,
## `algebra_residual`, and `worst` describing where the maximum was found.
static func surface_max(tris: Array, z_of: Callable, tile_in_domain: Callable) -> Dictionary:
    var max_m := 0.0
    var worst: Array = []
    var n_pieces := 0
    var n_sides := 0
    var n_turning := 0
    var n_off := 0
    var n_degenerate := 0
    var residual := 0.0
    var zc := {}

    for tri in tris:
        var t: Array = tri
        if t.size() != 3:
            n_degenerate += 1
            continue
        var umin: float = minf(float(t[0][0]), minf(float(t[1][0]), float(t[2][0])))
        var umax: float = maxf(float(t[0][0]), maxf(float(t[1][0]), float(t[2][0])))
        var vmin: float = minf(float(t[0][1]), minf(float(t[1][1]), float(t[2][1])))
        var vmax: float = maxf(float(t[0][1]), maxf(float(t[1][1]), float(t[2][1])))
        var touched_domain := false
        for i in range(int(floor(umin)), int(floor(umax)) + 1):
            for j in range(int(floor(vmin)), int(floor(vmax)) + 1):
                # ---- the piece: this triangle clipped to this cell ----
                var piece: Array = t.duplicate(true)
                piece = _clip_half(piece, 0, float(i), true)
                piece = _clip_half(piece, 0, float(i + 1), false)
                piece = _clip_half(piece, 1, float(j), true)
                piece = _clip_half(piece, 1, float(j + 1), false)
                if piece.size() < 3 or absf(_poly_area2(piece)) <= 0.0:
                    continue
                # ---- which of the cell's four tiles are in the domain ----
                var t00 := Vector2i(i, j)
                var t10 := Vector2i(i + 1, j)
                var t01 := Vector2i(i, j + 1)
                var t11 := Vector2i(i + 1, j + 1)
                var d00: bool = bool(tile_in_domain.call(t00))
                var d10: bool = bool(tile_in_domain.call(t10))
                var d01: bool = bool(tile_in_domain.call(t01))
                var d11: bool = bool(tile_in_domain.call(t11))
                if not (d00 or d10 or d01 or d11):
                    continue
                n_pieces += 1
                touched_domain = true
                var z00 := _z(z_of, t00, zc)
                var z10 := _z(z_of, t10, zc)
                var z01 := _z(z_of, t01, zc)
                var z11 := _z(z_of, t11, zc)
                # ---- the sub-polygons whose sides get evaluated ----
                # ⚠ WHOLE PIECE WHERE THE CELL IS ENTIRELY IN THE DOMAIN. That
                # is the common case and the quadrant split would only add
                # interior sides, which cannot raise the answer.
                var parts: Array = []
                if d00 and d10 and d01 and d11:
                    parts.append(piece)
                else:
                    for qu: int in [0, 1]:
                        for qv: int in [0, 1]:
                            var gx := i + qu
                            var gy := j + qv
                            if not bool(tile_in_domain.call(Vector2i(gx, gy))):
                                continue
                            var sub: Array = piece.duplicate(true)
                            var hu: float = 0.5 if qu == 1 else 0.0
                            var hv: float = 0.5 if qv == 1 else 0.0
                            var ulo := float(i) + hu
                            var vlo := float(j) + hv
                            sub = _clip_half(sub, 0, ulo, true)
                            sub = _clip_half(sub, 0, ulo + 0.5, false)
                            sub = _clip_half(sub, 1, vlo, true)
                            sub = _clip_half(sub, 1, vlo + 0.5, false)
                            if sub.size() >= 3 and absf(_poly_area2(sub)) > 0.0:
                                parts.append(sub)
                for part in parts:
                    var poly: Array = part
                    var m := poly.size()
                    for k in m:
                        var p0: Array = poly[k]
                        var p1: Array = poly[(k + 1) % m]
                        n_sides += 1
                        var a0 := float(p0[0]) - float(i)
                        var b0 := float(p0[1]) - float(j)
                        var da := float(p1[0]) - float(p0[0])
                        var db := float(p1[1]) - float(p0[1])
                        var h0 := float(p0[2])
                        var h1 := float(p1[2])
                        var ca := z10 - z00
                        var cb := z01 - z00
                        var cc := z00 - z10 - z01 + z11
                        var c2 := -cc * da * db
                        var c1 := (h1 - h0) - (ca * da + cb * db + cc * (a0 * db + b0 * da))
                        var c0 := h0 - _h_local(a0, b0, z00, z10, z01, z11)
                        # the self-check on the expansion, at both ends
                        residual = maxf(residual, absf(c0 - (h0
                                - _h_local(a0, b0, z00, z10, z01, z11))))
                        residual = maxf(residual, absf((c0 + c1 + c2) - (h1
                                - _h_local(a0 + da, b0 + db, z00, z10, z01, z11))))
                        var cands: Array = [0.0, 1.0]
                        if absf(c2) > 0.0:
                            var star := -c1 / (2.0 * c2)
                            if star > 0.0 and star < 1.0:
                                cands.append(star)
                                n_turning += 1
                        for s in cands:
                            var sv := float(s)
                            var d := absf(c0 + c1 * sv + c2 * sv * sv)
                            if d > max_m:
                                max_m = d
                                worst = [i, j, a0 + sv * da, b0 + sv * db]
        if not touched_domain:
            n_off += 1
    return {
        "max_m": max_m,
        "n_pieces": n_pieces,
        "n_sides": n_sides,
        "n_turning": n_turning,
        "n_tris_off_domain": n_off,
        "n_degenerate": n_degenerate,
        "algebra_residual": residual,
        "worst": worst,
    }


## Memoised `z_of`, so a shared cell corner is read once.
static func _z(z_of: Callable, gi: Vector2i, zc: Dictionary) -> float:
    if zc.has(gi):
        return float(zc[gi])
    var z := float(z_of.call(gi))
    zc[gi] = z
    return z
