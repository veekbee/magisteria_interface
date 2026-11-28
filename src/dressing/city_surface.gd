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
