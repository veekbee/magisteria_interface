class_name CityView
extends RefCounted

## §25 backlog 813 — WHAT TO PUT ON SCREEN FOR THE CITY, in 3D.
##
## `dressing_draw.gd`'s split, applied to the ground: the scene owns input, the
## camera, the threads and the nodes; this owns NOTHING but arithmetic. Given a
## `CityGround.Built`, a `CityMassing.Built` and where the city sits in the
## terrain mesh's space, it says what the renderer is handed. A `_ready()` that
## also decided geometry could only be checked by looking at it, and the owner's
## look is meant to be a ruling on the ground, not a debugging session on the
## viewer (owner ruling 2059).
##
## ⚠⚠ THE SURFACE ARRAYS ARE THE BUILT ARRAYS, NOT A COPY OF THEM. Decision
## 2240 (2) wants ONE MESH MEASURED AND DRAWN, confirmed as this item's debt by
## decision 2245 (c), and the manager ruled (B) as IDENTITY OF ARRAYS rather than
## agreement of a recomputed quantity. So `ground_arrays` assigns
## `built.vertices` and `built.indices` straight into the surface arrays and
## computes neither. A tolerance-based check here would pass a second
## construction that merely agreed, which is the failure 2240 (2) exists to
## forbid.
##
## ⚠ NO DEPENDENCY ON `src/terrain`, FOR THE REASON `city_ground.gd` HAS NONE.
## Where the city sits in the mesh's space arrives as a `Vector2` the caller
## computed from `TerrainMesh.world_to_mesh`, exactly as `S` arrives there as a
## `Callable`. The city's ground must stay drawable without the basin's terrain
## being loaded, or the suite cannot reach it without one.


## ⚠ NORMALS ARE SHADING AND ARE NEVER GEOMETRY. `terrain_mesh.gd` keeps
## `exaggeration` and `shading_exaggeration` apart for this reason -- its comment
## records that the space is 1:1 and the shading is not -- and nothing may read a
## normal here for a height, a position or a measurement. They exist so the owner
## can see relief at the look; the geometry is `vertices` and `indices` alone.
##
## They are computed rather than carried because `CityGround.Built` has no normal
## array: the gate measures a surface, not a lit one. Computing them is therefore
## not a second construction of the geometry -- it reads the geometry and adds a
## shading term beside it.
static func ground_normals(built: CityGround.Built) -> PackedVector3Array:
    var n := PackedVector3Array()
    n.resize(built.vertices.size())
    var acc := PackedVector3Array()
    acc.resize(built.vertices.size())
    var tri := built.indices.size() / 3
    for t in tri:
        var ia := built.indices[t * 3]
        var ib := built.indices[t * 3 + 1]
        var ic := built.indices[t * 3 + 2]
        var a := built.vertices[ia]
        var b := built.vertices[ib]
        var c := built.vertices[ic]
        # The emission's own winding, so a face normal here points the same way
        # the renderer's front face does.
        var fn := (b - a).cross(c - a)
        acc[ia] = acc[ia] + fn
        acc[ib] = acc[ib] + fn
        acc[ic] = acc[ic] + fn
    for i in acc.size():
        var v := acc[i]
        # ⚠ A ZERO ACCUMULATION IS UP AND NOT A NaN. A vertex no triangle
        # reached -- a rim tile outside every complete quad -- would otherwise
        # normalise to NaN and take a whole surface's shading with it.
        n[i] = Vector3.UP if v.length_squared() == 0.0 else v.normalized()
    return n


## The surface arrays for `ArrayMesh.add_surface_from_arrays`.
##
## ⚠ `ARRAY_VERTEX` AND `ARRAY_INDEX` ARE ASSIGNED, NEVER BUILT. That is the
## whole claim of this function and the gate asserts it element for element.
static func ground_arrays(built: CityGround.Built) -> Array:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = built.vertices
    arrays[Mesh.ARRAY_INDEX] = built.indices
    arrays[Mesh.ARRAY_NORMAL] = ground_normals(built)
    return arrays


## Where the city's node sits, given the city's scene origin expressed in the
## terrain mesh's own space.
##
## ⚠⚠ THE BASIS IS IDENTITY APART FROM THE EXAGGERATION, AND THAT IS THE POINT
## OF HAVING NEGATED Z AT EMISSION. A reflecting basis would invert triangle
## winding and hide the mesh behind backface culling; a translation cannot.
##
## ⚠ THE EXAGGERATION SCALES THE NODE AND IS NEVER BAKED INTO A VERTEX. If it
## is ever not 1.0, the drawn vertices must still be the measured vertices --
## decision 2240 (2) -- so the factor belongs on the transform. It is 1.0
## everywhere in this project (`terrain_mesh.gd`) and both declarations record
## `vertical_exaggeration: 1.0`; this function reads it rather than assuming it.
static func placement(mesh_xz: Vector2, exaggeration: float = 1.0) -> Transform3D:
    return Transform3D(
            Vector3(1.0, 0.0, 0.0),
            Vector3(0.0, exaggeration, 0.0),
            Vector3(0.0, 0.0, 1.0),
            Vector3(mesh_xz.x, 0.0, mesh_xz.y))


## One box's instance transform for the massing `MultiMesh`, against a unit cube
## centred on its own origin.
##
## ⚠⚠ THIS IS WHERE THE MASSING'S AXIS CONVENTION IS APPLIED, AND NOT IN
## `city_massing.gd`. `box_xz` is a MEASURED array, not a render array: the suite
## compares it against the reference's own `out.lots` tuples and tests every box
## corner for membership of a surface tile on the global lattice, and both are
## northing-sense derivations. Negating it at the source would break agreement
## with the reference and put every corner in the wrong tile. So its `z` is
## northing here, and the negation happens on the way to the screen.
##
## ⚠ READ, NOT RECOMPUTED: the base is `base_h`, the top is `top_h`, the footprint
## is `box_xz`. Nothing re-derives a height from the surface -- `CityMassing.build`
## already decided that the base is the HIGHEST corner's ground, and a second
## reading here would be a second rule.
##
## ⚠⚠ `box_xz` IS ABSOLUTE AND ITS OWN COMMENT SAYS "LOCAL" -- MEASURED, NOT
## ASSUMED. `CityMassing.build` writes `ox + box[0] - origin_x`, and every caller
## in the tree passes `origin_x = origin_y = 0.0`, so the array holds EPSG:5070
## metres: the city's first box reads x0 = -1689382.7. That zero origin is
## LOAD-BEARING for the gate -- the suite recovers tile-local coordinates by
## subtracting each tile's own absolute origin (`centres.origin_m + gi * tile_m`),
## which only works while `box_xz` is absolute -- so the view subtracts the city
## origin here rather than changing what is measured. I had this wrong first and a
## probe caught it: the massing would have been drawn 1.7 million metres from its
## own ground, which is far enough that it would have read as "the boxes did not
## draw" rather than as a frame error.
static func massing_transform(boxes: CityMassing.Built, i: int,
        origin_x: float, origin_y: float) -> Transform3D:
    var x0 := float(boxes.box_xz[i * 4]) - origin_x
    var n0 := float(boxes.box_xz[i * 4 + 1]) - origin_y
    var x1 := float(boxes.box_xz[i * 4 + 2]) - origin_x
    var n1 := float(boxes.box_xz[i * 4 + 3]) - origin_y
    var base := float(boxes.base_h[i])
    var top := float(boxes.top_h[i])
    # The cube is a unit box about its centre, so the scale is the extent and the
    # origin is the middle. `-(n0 + n1) * 0.5` is the Z negation.
    return Transform3D(
            Vector3(x1 - x0, 0.0, 0.0),
            Vector3(0.0, maxf(top - base, 0.0), 0.0),
            Vector3(0.0, 0.0, n1 - n0),
            Vector3((x0 + x1) * 0.5, (base + top) * 0.5, -(n0 + n1) * 0.5))


## The band is built behind the view and swapped in whole (the manager's ruling
## (C), option 2). THE VIEW SAYS SO ON SCREEN rather than leaving the gap
## unexplained, because an absent seam at the edge of town is exactly where owner
## ruling 2235 has the owner walking.
##
## ⚠ A PARTIAL BAND IS NEVER DRAWN. The swap is whole or it has not happened, so
## this returns one of three states and never a fraction.
const BAND_PENDING := "pending"
const BAND_DRAWN := "drawn"
const BAND_NONE := "none"


## The status line, returned rather than printed so the suite can read it with no
## window. `seconds` is how long the background build has been running.
static func band_status_text(state: String, seconds: float) -> String:
    match state:
        BAND_DRAWN:
            return "ground: domain and seam band drawn"
        BAND_PENDING:
            # ⚠ THE EXPECTED WAIT IS NAMED, because the measured build of this
            # band at 2039 took 506.551864 s and a progress line with no
            # magnitude reads as a hang. The figure is the declaration's, not an
            # estimate made here.
            return ("ground: domain drawn; seam band building (%.0f s elapsed; "
                    % seconds + "the declared 2039 band took about 507 s)")
        _:
            return "ground: domain drawn; no seam band requested"
