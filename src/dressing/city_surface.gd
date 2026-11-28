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


## ⚠ THE TWIST: how far two triangles a cell miss `H` at the cell's centre.
##
## Heading 5: "At a cell's centre two triangles miss `H` by a quarter of the
## corners' twist, |z00 + z11 - z10 - z01| / 4". A CELL is four surface tiles
## `(gx, gy) … (gx+1, gy+1)` -- the note's own definition, and all four must be
## surface tiles for the cell to exist.
##
## This is computable from the clip alone and needs no mesh, which is why it is
## measured before anything is drawn: it says how fine "smooth" has to be
## (owner ruling 2230) instead of a subdivision being chosen and then justified.
static func twists(surface_idx: Dictionary, origin_x: float, origin_y: float, tile_m: int,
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
