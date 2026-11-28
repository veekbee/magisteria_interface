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
## ⚠⚠ THE RIM GAP WAS DELIBERATE AND IS NOW RULED AWAY. HISTORY FIRST, BECAUSE
## THE REASONING WAS SOUND FOR THE QUESTION IT WAS ASKED.
## §25 backlog 801 (iv) HELD how this surface meets the terrain mesh, so this
## file emitted a quad only where all four corner tiles were in the surface,
## leaving the boundary with no quads -- a visible gap. Copying `NearFieldPatch`'s
## seam ("the blend weight is exactly zero on the outermost ring") would have
## ANSWERED THE HELD QUESTION INVISIBLY, because a smooth join looks like a
## resolved question.
##
## ⚠ OWNER RULING 2229 HAS CLOSED 801 (iv): the blend, reported. And decision
## 2226 withdrew the hull, so the height above is now `CitySurface.h_at` and the
## outer edge is THE BOUNDARY OF THE UNION OF SURFACE TILES, lattice lines,
## `CitySurface.domain_edges`. The gap is closed BY RULING and not by this file
## quietly smoothing it -- which is the distinction the old comment existed to
## protect, and it still holds.
## ⚠ THE SEAM ITSELF (`G* = (1 - w)·H + w·S` over `ground.taper_m`) IS NOT HERE
## YET: it is §25 backlog 803's next step. Until it lands the rim is drawn
## against `H` alone, so do not read the absence of a taper here as a ruling.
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
        # ⚠⚠ `CitySurface.h_at`, AND THE HULL REFUSAL IS GONE WITH IT.
        # Decision 2226, heading 2 (iv): the lattice does not stop where the
        # surface does, so a tile whose quad reached a NON-surface neighbour now
        # has a height instead of being dropped from the mesh. What used to be
        # refused here was the domain's whole outer band -- 526 of the city's 558
        # surface tiles at 1890, and 4,796 of 17,498 at 2039.
        #
        # ⚠ `mode` IS NOW UNREAD FOR THE HEIGHT and stays in the signature only
        # so this step does not also rewrite every caller. `H` is ONE function
        # (heading 2 (iii)); it has no modes.
        var h := CitySurface.h_at(ctr[0], ctr[1], centres.origin_m[0], centres.origin_m[1],
                tile_m, clip, zc, q)
        if is_nan(h):
            # ⚠ STILL A REFUSAL, FOR A DIFFERENT AND NARROWER REASON. Not "outside
            # the hull" -- there is no hull. A NaN here means the CLIP itself has
            # no datum under a lattice centre `H` needs, which heading 2 (iv) says
            # is true of none today. Not drawn, and not drawn at zero either: a
            # zero would be a plane at sea level reading as ground.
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


## ⚠⚠ `boundary_edges()` AND `boundary_note()` WERE WRITTEN FOR STEP 3 AND ARE
## RETIRED UNBUILT, because owner ruling 2229 closed the question they answered.
##
## `boundary_note` said in words that the join between the city's ground and the
## terrain was an open design question and the gap deliberate. The owner chose
## **the blend, reported**, so those words would now misdescribe a RULED
## question -- worse than having none. `boundary_edges` found "an edge used by
## exactly one triangle": the boundary of a mesh whose quads were incomplete
## because the hull refused heights. Decision 2226 withdraws the hull, so there
## are no incomplete quads to find.
##
## The outer edge is now **the boundary of the union of surface tiles**, on
## lattice lines (heading 2 (iv)) -- derivable from the tile set, not from the
## triangles. It returns with that definition at §25 backlog 803's next step,
## keeping the closed-cycle invariant the retired version carried: a tile-union
## outline must close too, and that check had teeth.

## ⚠ THE REFUSAL, AS A PURE FUNCTION OF WHAT IS MISSING.
##
## `tools/explorer.sh` states the principle this follows: a refusal is drawn in
## words on a dark screen rather than as a partial city, "deliberately a worse
## demonstration and a better instrument, because an omission is the one thing a
## person cannot catch by looking at a city they have never seen."
##
## A FUNCTION RATHER THAN SCATTERED BRANCHES, so the suite can exercise every
## one. Each absent input is named on its own line, so withholding exactly one
## names exactly one -- a refusal that fires for the wrong reason is WORSE than
## none, because it sends a person to the wrong missing file.
##
## ⚠⚠ THE TERRAIN EXPORT AND THE TILE PYRAMID ARE DELIBERATELY NOT HERE. They
## are the ground AROUND the city, not under it: without them there is no
## surrounding mesh, and the city still stands on its own clip. Refusing the city
## for want of them would make it undrawable for lack of something it does not
## use, and the pyramid is 496 files `tools/verify.sh` calls genuinely optional.
## Ruled with the manager at item 6 step 3.
static func refusal_for(contract: bool, catalogue: bool, rows: bool,
        centres_bound: bool, clip: bool) -> String:
    var missing: Array = []
    if not contract:
        missing.append("The massing contract is not fetched, so there are no constants to "
                + "derive the city from. It arrives through tools/fetch_artefacts.py.")
    if not catalogue:
        missing.append("The catalogue contract is not fetched, so the lot classes and the "
                + "feature footprints are unknown.")
    if not rows:
        missing.append("This dressing's tile rows are not fetched, so there is no city to "
                + "draw.")
    if not centres_bound:
        missing.append("The tile centres are not bound to this dressing, so nothing can be "
                + "placed on the ground.")
    if not clip:
        missing.append("The DEM height clip is not fetched. It IS the surface decision 2170 "
                + "declares, so there is no ground for the city to stand on.")
    if missing.is_empty():
        return ""
    return "The city is not drawn.\n\n" + "\n\n".join(PackedStringArray(missing))
