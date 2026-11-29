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

## §25 backlog 810 item 2's SUB-LATTICE. Cell coordinates are carried as exact
## INTEGER multiples of `1/SUB` of a cell, and that is what lets coverage be an
## identity rather than a comparison with a tolerance.
##
## `SUB = 2 * lcm(1..9) = 2 * 2520`. The factor 2 is forced: the domain is the
## union of CLOSED tiles, so its edge runs on tile boundaries, which are
## HALF-integer lines in cell coordinates. The `lcm` is over the per-cell cuts
## `n`, so `SUB / (2 * n)` is a whole number for every `n` in 1..9
## (`2520 = 2^3 * 3^2 * 5 * 7`; `n = 8 -> 315`, `n = 9 -> 280`). At `tile_m` 100
## one unit is 0.0198 m.
##
## ⚠ A CUT THE LATTICE CANNOT CARRY IS REFUSED AND NAMED, never rounded onto the
## lattice it was meant to prove it was on.
const SUB := 5040

## The largest cut the lattice carries. 9 is also the artefact's own maximum
## `n_needed` for the ground city at 2039, read from the readout's
## `surface.domain` -- not a number chosen here.
##
## ⚠ A CELL NEEDING MORE IS COUNTED AND NAMED, and the cut is capped. A silent
## clamp would leave the measured maximum ABOVE the kerb with nothing saying
## why; capped-and-named means the assertion catches it and the reason is in the
## result.
const MAX_N := 9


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

    # ---- §25 backlog 810 item 2 ----
    ## Each vertex's cell coordinate as an EXACT integer multiple of `1/SUB`.
    ##
    ## ⚠⚠ THIS IS FORCED, NOT MERELY USEFUL. A sub-quad vertex is not a tile
    ## centre, so it has NO TILE KEY, and `keys` therefore cannot carry its
    ## position for a reader. Anything measuring this mesh in cell coordinates
    ## reads these two arrays; `keys` holds the tile key where a vertex IS a
    ## centre and "" otherwise, rather than being quietly repurposed.
    var lat_u: PackedInt64Array = PackedInt64Array()
    var lat_v: PackedInt64Array = PackedInt64Array()

    ## The cut each cell got: `Vector2i(i, j)` -> `n`.
    var cell_n: Dictionary = {}
    var n_cells_meeting_domain := 0   ## ANY of the four corner tiles in the surface
    var n_cells_meshed := 0           ## at least one quadrant emitted
    var n_cells_capped := 0           ## needed more than MAX_N
    var capped_named: Array = []      ## the first 20, with the miss and the n needed
    var n_cells_no_height := 0        ## a corner the clip has no datum under
    var n_off_lattice := 0            ## a cut `SUB` cannot carry exactly
    var off_lattice_named: Array = []

    ## Coverage, as an EXACT INTEGER IDENTITY in units of `(1/SUB cell)^2`.
    ## `area2_sum` is the shoelace `|2A|` of every emitted triangle, summed from
    ## the integer lattice; `area2_expected` is `2 * tiles * SUB^2`. Overlap
    ## overshoots and a gap undershoots, so one identity catches both.
    var area2_sum := 0
    var area2_expected := 0
    var coverage_holds := false
    var coverage_why := ""

    ## The largest `|G - H|` on the mesh actually emitted, in metres.
    ##
    ## MEASURED FROM THE DRAWN GEOMETRY AND NOT A BOUND. Every sub-quad corner
    ## lies on the cell's bilinear, and a bilinear restricted to an axis-aligned
    ## sub-rectangle is bilinear, so the largest `|G - H|` on a sub-quad drawn as
    ## two triangles IS `|h00 + h11 - h10 - h01| / 4` -- the same two-triangle
    ## miss, now of the sub-quad. One subtraction a sub-quad, so the whole mesh
    ## costs what the build already costs.
    ##
    ## ⚠ WHY NOT `CitySurface.surface_max` OVER THIS MESH: the cut city has
    ## about 4 x 115,826 sub-quads at 2039, so nearly a million triangles, and
    ## clipping each against the cell lines again would add minutes to a gate
    ## that runs in ten. The suite cross-checks this figure against
    ## `surface_max` on the SMALL years, where the independent instrument is
    ## affordable -- the same shape as item 1, where five hand-computed cases and
    ## three piece counts validated the instrument before it was trusted.
    var max_miss_m := 0.0
    var max_miss_at := ""

    func n_vertices() -> int:
        return vertices.size()

    func n_quads() -> int:
        return indices.size() / 6


## Build the city's ground. `origin_x`, `origin_y` are the scene origin in the
## same metres as the centres, subtracted BEFORE the float32 narrowing.
## ⚠⚠ `cut_to_kerb_m` IS WHY THIS IS A PARAMETER AND NOT A REWRITE. At `<= 0`
## this reproduces decision 2170's mesh EXACTLY -- one quad a cell, vertices at
## tile centres -- and that mesh is what item 1's equality against the
## reference's `surface.worst_m` is true OF: every vertex on `H`, no triangle
## crossing a cell line, so the largest `|G - H|` on a cell IS the two-triangle
## miss the reference computes from the clip alone. CUT THE MESH AND THAT
## EQUALITY MUST FAIL, BY DESIGN. Rewriting `build` in place would have deleted
## the before-reading and then called the after-reading a measurement of a fix.
## Above 0 the cell is cut to meet that kerb, which is item 2.
static func build(surface: Dictionary, centres: DressingCentres, clip: DemClip,
        tile_m: int, mode: int, origin_x: float, origin_y: float,
        cut_to_kerb_m: float = -1.0) -> Built:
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
        var gi_v := centres.index_of(tkey)
        if gi_v.x < 0:
            # Unreachable on a bound file -- `load_from` refuses a centres file
            # whose `indices` and `centres` differ in size -- and named rather
            # than left to append a vertex at a negative lattice position.
            out.problems.append("tile %s has a centre and no lattice index, so it has no "
                    % tkey + "cell coordinate and cannot be placed")
            continue
        var loc := centres.local_of(tkey, origin_x, origin_y)
        row_of[tkey] = out.vertices.size()
        out.vertices.append(Vector3(loc.x, float(h), loc.y))
        out.keys.append(tkey)
        out.heights.append(h)
        # A tile centre is an INTEGER cell coordinate, by the definition of the
        # cell frame: `u = (x - origin) / T - 0.5`.
        out.lat_u.append(int(gi_v.x) * SUB)
        out.lat_v.append(int(gi_v.y) * SUB)

    if cut_to_kerb_m > 0.0:
        # ⚠ `n_rim_tiles` STAYS 0 HERE AND THAT IS NOT A MEASUREMENT. The cut
        # path covers every placed tile by construction, so there is no rim to
        # find; what MEASURES the covering is `coverage_holds` below, not this
        # counter. A 0 that was never looked for must not read as a 0 that was.
        _cut_to_kerb(out, row_of, centres, clip, tile_m, origin_x, origin_y, cut_to_kerb_m)
        return out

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


## §25 backlog 810 item 2: CUT EACH CELL UNTIL THE DRAWN GROUND IS WITHIN THE
## KERB OF `H`, and measure the coverage of what was cut.
##
## THE FRAME. A cell is the square between four tile centres, so in cell
## coordinates cell `[i, i+1] x [j, j+1]` has its corners at tiles `(i, j)`,
## `(i+1, j)`, `(i, j+1)`, `(i+1, j+1)`. An integer `u` IS a tile centre, so the
## creases of `H` are the INTEGER lines and a tile boundary is a HALF-integer
## line. `H` is bilinear on each cell.
##
## THE CUT. A cell cut `n x n` with its vertices on `H` misses by `miss / n^2`,
## where `miss = |z00 + z11 - z10 - z01| / 4` is the TWO-TRIANGLE MISS -- a
## QUARTER of the twist. (That quarter is the factor of four this file's own
## comment used to hide by calling the miss a twist; the name was corrected in
## item 1.) So `n = ceil(sqrt(miss / kerb))`.
##
## ⚠⚠ THE CUT IS PER QUADRANT, AND THAT IS WHAT COVERS THE DOMAIN'S OUTER HALF
## TILE. The domain is the union of CLOSED tiles, so its boundary runs on tile
## boundaries -- half-integer lines here -- and a boundary cell is partly in and
## partly out. The part inside is exactly the union of the quadrants whose own
## tile is a surface tile. Cutting each in-domain quadrant in its own right puts
## the domain edge on sub-quad boundaries BY CONSTRUCTION, with no clipping, and
## gives triangles to the cells that have none today: at the ground city's 2039
## there are 22,810 cells meeting the domain and only 12,702 with all four
## corners in it, so 10,108 of them -- 44.3% -- are empty under the uncut mesh.
## A maximum over triangles that do not exist reads green, which is why coverage
## is a precondition of the measurement and not a property of it.
##
## ⚠ The quadrant cut makes the step `1/(2n)` rather than `1/n`, so the residual
## is bounded by `miss / (4 n^2)`. STATED AS A BOUND AND NOT AS A HAPPY
## ACCIDENT: `n` is chosen for `miss / n^2` and the quadrant halves it again.
##
## NEIGHBOURING CELLS MAY DIFFER IN `n` WITH NO CRACK, because `H` restricted to
## a shared cell line is LINEAR -- one coordinate sits at a cell corner, so the
## bilinear collapses to the two corner heights -- and any subdivision of that
## line lies exactly on it. A vertex on the line is created ONCE and shared by
## both cells through `seen`, keyed on the integer lattice, so a T-junction is a
## reused vertex rather than a second one at the same place. ⚠ THE AGREEMENT IS
## STILL CHECKED IN THE SUITE AND NOT ASSERTED HERE: an argument of exactly this
## shape is what the seam ruling caught, where "the same index as the domain
## triangle's" presumed a counterpart existed.
static func _cut_to_kerb(out: Built, row_of: Dictionary, centres: DressingCentres,
        clip: DemClip, tile_m: int, origin_x: float, origin_y: float, kerb_m: float) -> void:
    # The surface tiles by lattice index -- the ones actually placed, so a tile
    # refused above cannot silently count as covered.
    var idx := {}
    for tk in row_of:
        idx[centres.index_of(str(tk))] = true
    # Every surface tile is a corner of four cells, so those are the cells that
    # MEET the domain.
    var cells := {}
    for gk in idx:
        var gi: Vector2i = gk
        for di: int in [-1, 0]:
            for dj: int in [-1, 0]:
                cells[Vector2i(gi.x + di, gi.y + dj)] = true

    var zc := {}
    var seen := {}        ## Vector2i(lat_u, lat_v) -> vertex index
    # ⚠ ANNOTATED, NOT INFERRED. An unannotated `:=` over a ternary is what put
    # a parse fault into item 1's first gate and cost a 520-second run.
    var ox: float = centres.origin_m[0] if centres.origin_m.size() == 2 else 0.0
    var oy: float = centres.origin_m[1] if centres.origin_m.size() == 2 else 0.0
    for ck in cells:
        var c: Vector2i = ck
        out.n_cells_meeting_domain += 1
        var i := c.x
        var j := c.y
        # ⚠ BY LATTICE INDEX, so a corner that is NOT a surface tile still has
        # `H`. Decision 2226: the lattice does not stop where the surface does.
        var pr: Array = out.problems
        var z00 := CitySurface.z_at_tile(Vector2i(i, j), ox, oy, tile_m, clip, zc, pr)
        var z10 := CitySurface.z_at_tile(Vector2i(i + 1, j), ox, oy, tile_m, clip, zc, pr)
        var z01 := CitySurface.z_at_tile(Vector2i(i, j + 1), ox, oy, tile_m, clip, zc, pr)
        var z11 := CitySurface.z_at_tile(Vector2i(i + 1, j + 1), ox, oy, tile_m,
                clip, zc, pr)
        if is_nan(z00) or is_nan(z10) or is_nan(z01) or is_nan(z11):
            # Not drawn, and not drawn at zero: a zero would be a plane at sea
            # level reading as ground.
            out.n_cells_no_height += 1
            continue
        var miss := absf(z00 + z11 - z10 - z01) / 4.0
        var need := 1
        if miss > kerb_m:
            need = int(ceil(sqrt(miss / kerb_m)))
        if need < 1:
            need = 1
        var n := need
        if n > MAX_N:
            n = MAX_N
            out.n_cells_capped += 1
            if out.capped_named.size() < 20:
                out.capped_named.append(("cell (%d, %d): a miss of %.6f m needs n %d "
                        % [i, j, miss, need]) + ("and the lattice carries %d, so this cell "
                        % MAX_N) + "is cut coarser than the kerb asks and the maximum "
                        + "will say so")
        if SUB % (2 * n) != 0:
            # Unreachable for n in 1..9 and refused rather than rounded: a
            # vertex rounded onto the lattice would be proving the lattice it
            # was placed on.
            out.n_off_lattice += 1
            if out.off_lattice_named.size() < 20:
                out.off_lattice_named.append(("cell (%d, %d): a cut of %d leaves no "
                        % [i, j, n]) + "whole sub-lattice step, so its vertices are not "
                        + "on the lattice")
            continue
        out.cell_n[c] = n
        var step := SUB / (2 * n)
        var meshed := false
        for qu: int in [0, 1]:
            for qv: int in [0, 1]:
                if not idx.has(Vector2i(i + qu, j + qv)):
                    continue
                meshed = true
                var bu := i * SUB + qu * (SUB / 2)
                var bv := j * SUB + qv * (SUB / 2)
                for a: int in range(n):
                    for b: int in range(n):
                        var u0 := bu + a * step
                        var v0 := bv + b * step
                        var p00 := _sub_vertex(out, seen, u0, v0, i, j, z00, z10, z01, z11,
                                centres, origin_x, origin_y)
                        var p10 := _sub_vertex(out, seen, u0 + step, v0, i, j,
                                z00, z10, z01, z11, centres, origin_x, origin_y)
                        var p01 := _sub_vertex(out, seen, u0, v0 + step, i, j,
                                z00, z10, z01, z11, centres, origin_x, origin_y)
                        var p11 := _sub_vertex(out, seen, u0 + step, v0 + step, i, j,
                                z00, z10, z01, z11, centres, origin_x, origin_y)
                        # The same diagonal for every sub-quad, as 2170 says of
                        # the quad: a diagonal that alternated would make the
                        # drawn surface depend on parity rather than on heights.
                        out.indices.append_array([p00, p01, p11, p00, p11, p10])
                        # ---- the coverage identity, measured not assumed ----
                        # Shoelace on the INTEGER lattice, summed over the
                        # triangles actually emitted. Differences stay within
                        # one sub-quad, so products are at most 6.4e6 and the
                        # sum about 8.9e11 against int64's 9.2e18.
                        out.area2_sum += _area2(u0, v0, u0, v0 + step, u0 + step, v0 + step)
                        out.area2_sum += _area2(u0, v0, u0 + step, v0 + step, u0 + step, v0)
                        # ---- the drawn error, measured on the sub-quad ----
                        var sub_miss := absf(out.heights[p00] + out.heights[p11]
                                - out.heights[p10] - out.heights[p01]) / 4.0
                        if sub_miss > out.max_miss_m:
                            out.max_miss_m = sub_miss
                            out.max_miss_at = ("cell (%d, %d) cut %d, sub-quad (%d, %d) "
                                    % [i, j, n, a, b]) + ("of quadrant (%d, %d)" % [qu, qv])
        if meshed:
            out.n_cells_meshed += 1

    # ---- coverage, read BEFORE any maximum is taken from this mesh ----
    out.area2_expected = 2 * idx.size() * SUB * SUB
    var ok_cells := out.n_cells_meshed == out.n_cells_meeting_domain
    var ok_area := out.area2_sum == out.area2_expected
    out.coverage_holds = ok_cells and ok_area
    var why := ""
    if not ok_cells:
        why += ("%d of the %d cells meeting the domain carry a triangle. "
                % [out.n_cells_meshed, out.n_cells_meeting_domain])
    if not ok_area:
        # ⚠ THE WHOLE FORMAT STRING INSIDE ONE SET OF PARENS, and the `%` applied
        # to the JOINED string. `%` binds tighter than `+`, so splitting the
        # literal and leaving the `%` on the second half would format four
        # arguments into a two-placeholder fragment -- a runtime format error
        # sitting in a branch that only runs when coverage has already failed.
        why += (("the emitted triangles cover 2A %d against the domain's exact 2A %d, "
                + "a %s of %d. ")
                % [out.area2_sum, out.area2_expected,
                   "gap" if out.area2_sum < out.area2_expected else "overlap",
                   absi(out.area2_expected - out.area2_sum)])
    if not out.coverage_holds:
        why += ("No maximum may be read from this mesh while that stands: a maximum over "
                + "triangles that do not exist reads green. Counting cells alone would not "
                + "catch it either -- one stray triangle a cell satisfies the count.")
    out.coverage_why = why


## `|2A|` of a triangle given in INTEGER sub-lattice coordinates. Shoelace on
## differences, which is translation-invariant, so the cell's own corner never
## enters and the magnitudes stay inside one sub-quad.
static func _area2(x0: int, y0: int, x1: int, y1: int, x2: int, y2: int) -> int:
    return absi((x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0))


## One sub-quad corner, created once and shared by every cell and quadrant that
## reaches it. `lu`, `lv` are exact integers in units of `1/SUB` of a cell.
##
## The height is THIS CELL'S OWN BILINEAR, which IS `H` inside the cell -- not a
## re-sample of the clip, which would be a second route to the same number and
## free to disagree with the one the measurement uses. On a shared cell line the
## bilinear collapses to the two corner heights, so both cells compute the same
## value there bit for bit, and the shared vertex is correct rather than lucky.
##
## ⚠ `local_at_cell` AND NOT A LOCAL OFFSET COMPUTED HERE: a sub-quad vertex has
## no tile key, and `DressingCentres` holds the one place float64 narrows to
## float32. A second narrowing site in this file is the thing this file's header
## says it reuses that function to avoid.
static func _sub_vertex(out: Built, seen: Dictionary, lu: int, lv: int, i: int, j: int,
        z00: float, z10: float, z01: float, z11: float, centres: DressingCentres,
        origin_x: float, origin_y: float) -> int:
    var key := Vector2i(lu, lv)
    if seen.has(key):
        return int(seen[key])
    var u := float(lu) / float(SUB)
    var v := float(lv) / float(SUB)
    var a := u - float(i)
    var b := v - float(j)
    var h := (1.0 - a) * (1.0 - b) * z00 + a * (1.0 - b) * z10 \
            + (1.0 - a) * b * z01 + a * b * z11
    var loc := centres.local_at_cell(u, v, origin_x, origin_y)
    var vi := out.vertices.size()
    out.vertices.append(Vector3(loc.x, float(h), loc.y))
    # "" AND NOT A NEAREST TILE: a sub-quad vertex is not a tile centre, and a
    # key here would read as one to anything converting by key.
    out.keys.append("")
    out.heights.append(h)
    out.lat_u.append(lu)
    out.lat_v.append(lv)
    seen[key] = vi
    return vi

