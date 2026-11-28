class_name CityGround
extends RefCounted

## GA-4 item 6: THE CITY'S GROUND, drawn as decision 2170 specifies it.
##
## 2170 does not leave the drawing open. It says the surface is "a surface that
## carries the tile's 100 m height at the tile's CENTRE with no detail term,
## BILINEAR BETWEEN CENTRES AND DRAWN AS TWO TRIANGLES A QUAD, continuous at
## every tile edge by construction". So this builds exactly that and invents
## nothing: a vertex per tile centre, a quad per four adjacent centres, two
## triangles a quad.
##
## Vertices sit AT the centres, which is why the drawn height is the datum
## rather than an interpolation of it -- the same reason `NearFieldPatch` puts
## its vertices on the pyramid's own texel centres.
##
## ⚠⚠ NO BLEND AND NO TAPER AT THE RIM, AND THE ABSENCE IS THE POINT.
## §25 backlog 801 (iv) holds how this surface MEETS the terrain mesh, and the
## ruling is owed a seam between two grounds rather than only a taper.
## `NearFieldPatch` already solves a seam of this shape -- "the blend weight is
## exactly zero on the outermost ring, so the rim lies ON the overview's drawn
## plane" -- and copying it would have ANSWERED THE HELD QUESTION INVISIBLY,
## because a smooth join looks like a resolved question.
##
## So a quad is emitted only where ALL FOUR of its corner tiles are in the
## surface. The boundary therefore has no quads: a visible gap, which the caller
## labels in words naming 801 (iv). A worse demonstration and a better
## instrument -- `tools/explorer.sh`'s own principle for its refusal screen.
## When 801 (iv) is ruled, the seam is one change here and nowhere else.
##
## ⚠ WORLD COORDINATES ARE NARROWED ONCE, AND NOT HERE A SECOND TIME. The basin
## sits at EPSG:5070 magnitudes -- the city's centres are near -1.7e6, 1.3e6 --
## where float32 has about 0.1 m of resolution, so a vertex built in world
## coordinates and then narrowed would lose the very heights this measures.
## `DressingCentres.local_of` is the ONE place that narrowing is meant to happen,
## after the scene origin is subtracted, and this reuses it rather than adding a
## second place for it to go wrong. The caller supplies the scene origin.

## The build's result. Separate arrays rather than a mesh, so the whole thing is
## reachable from the suite with no window, no scene tree and no renderer --
## §25 backlog 795's lesson applied before it can bite again: the wiring goes
## behind a seam a gate can call.
class Built extends RefCounted:
    var vertices: PackedVector3Array = PackedVector3Array()  ## LOCAL metres
    var indices: PackedInt32Array = PackedInt32Array()
    var keys: PackedStringArray = PackedStringArray()         ## vertex i <- tile key
    var heights: PackedFloat64Array = PackedFloat64Array()    ## float64, before narrowing
    var n_refused_no_height := 0      ## tiles whose surface height is NaN
    var n_refused_no_centre := 0      ## tiles the centres file does not carry
    var n_rim_tiles := 0              ## in the surface, but in no complete quad
    var problems: Array = []

    func n_vertices() -> int:
        return vertices.size()

    func n_quads() -> int:
        return indices.size() / 6


## Build the city's ground. `origin_x`, `origin_y` are the scene origin in the
## same metres as the centres, subtracted BEFORE the float32 narrowing.
static func build(surface: Dictionary, centres: DressingCentres, clip: DemClip,
        tile_m: int, mode: int, origin_x: float, origin_y: float) -> Built:
    var out := Built.new()
    if centres == null or not centres.is_bound():
        out.problems.append("the centres are not bound, so no ground can be placed")
        return out
    if not centres.has_indices():
        # ⚠ A REFUSAL AND NOT A FALL BACK TO PARSING THE KEY. The key reads
        # "<patch>,<i>,<j>" -- patch-local indices -- while the quads need the
        # GLOBAL lattice, and for one real tile those are "16,17" against
        # [1137, 4456]. Deriving adjacency from the local pair would build a
        # plausible mesh of the wrong shape, patch by patch.
        out.problems.append("the centres file carries no `indices`, so the global lattice "
                + "is unknown and tile adjacency cannot be derived. §25 backlog 794 is what "
                + "put `gx`/`gy` there; without them the patch-local key would build a "
                + "plausible mesh of the wrong shape")
        return out
    if not clip.present:
        out.problems.append("the DEM clip is not fetched, and it IS decision 2170's surface")
        return out

    # ---- a vertex per tile centre, height from the declared surface ----
    var row_of := {}            ## tile key -> vertex index
    var zc := {}
    for k in surface:
        var tkey := str(k)
        var ctr := centres.centre_of(tkey)
        if ctr.size() < 2:
            out.n_refused_no_centre += 1
            continue
        var q: Array = []
        var h := MassingCity.surface_height_strict(ctr[0], ctr[1], surface, centres,
                clip, tile_m, mode, zc, q)
        if is_nan(h):
            # Outside the hull. NOT drawn, and not drawn at zero either: a zero
            # would be a plane at sea level reading as ground.
            out.n_refused_no_height += 1
            continue
        var loc := centres.local_of(tkey, origin_x, origin_y)
        row_of[tkey] = out.vertices.size()
        out.vertices.append(Vector3(loc.x, float(h), loc.y))
        out.keys.append(tkey)
        out.heights.append(h)

    # ---- a quad per four adjacent centres, two triangles each ----
    var in_quad := {}
    for tkey in row_of:
        var gi := centres.index_of(str(tkey))
        var k10 := centres.key_at(gi + Vector2i(1, 0))
        var k01 := centres.key_at(gi + Vector2i(0, 1))
        var k11 := centres.key_at(gi + Vector2i(1, 1))
        if k10 == "" or k01 == "" or k11 == "":
            continue
        if not (row_of.has(k10) and row_of.has(k01) and row_of.has(k11)):
            continue
        var a := int(row_of[tkey])
        var b := int(row_of[k10])
        var c := int(row_of[k01])
        var d := int(row_of[k11])
        # TWO TRIANGLES A QUAD, as 2170 says. The diagonal is a - d, chosen once
        # and the same for every quad: a diagonal that alternated would make the
        # drawn surface depend on parity rather than on the heights.
        out.indices.append_array([a, c, d, a, d, b])
        for v in [tkey, k10, k01, k11]:
            in_quad[v] = true
    for tkey in row_of:
        if not in_quad.has(tkey):
            out.n_rim_tiles += 1
    return out
