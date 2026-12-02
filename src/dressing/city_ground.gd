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

## THE BAND'S CUT LADDER, AND IT IS A DIVISIBILITY CHAIN ON PURPOSE.
##
## Each member divides the next, and every member divides the collar width
## `wu = 504 = 2^3 * 3^2 * 7`. That is the whole point: **the union of two
## members' step sets is the finer member's step set**, so a coarse square beside
## a fine one simply adopts the fine step on the shared axis and NO SLIVER CAN
## APPEAR.
##
## ⚠ WHY NOT "ANY DIVISOR OF `wu`", WHICH IS WHAT THIS CODE USED TO DO. 504 has
## 24 divisors, and a plain union of two that do not divide one another makes a
## sliver: cuts 7 and 8 give steps 72 and 63, whose union has a **9-unit gap**. A
## sliver is obtuse, and an obtuse triangle is always evaluated rather than
## covered by decision 2241's bound -- so slivers would quietly enlarge the
## evaluated population and undo the bound. Under the old single whole-band cut
## every square took the same `n` and the distinction could not bite; the moment
## the cut is per square, it can.
##
## ⚠ A SQUARE NEEDING MORE THAN THE TOP IS REFUSED, NOT CLAMPED. See
## `_chain_cut`: clamping to 504 would leave the kerb silently unmet at exactly
## the place the geometry was hardest, and would read as success.
const CUT_CHAIN: Array[int] = [1, 2, 4, 8, 24, 72, 504]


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

    # ---- §25 backlog 810 item 3: the seam band ----
    ## The 10 m collar outside the domain edge, where `G* = (1 - w)·H + w·S`.
    ## EMITTED INTO THIS SAME `Built` FROM THE SAME LATTICE DICTIONARY, which is
    ## the whole reason 2.6's second clause can read 0 BY CONSTRUCTION: a shared
    ## edge vertex is one vertex with one index, not two that agree.
    var n_edge_sides := 0             ## sides of the domain boundary
    var n_band_quads := 0             ## sub-quads emitted in the band
    ## ⚠ KEYED BY THE COLLAR SQUARE, `Vector2i(sq.x, sq.y)`, one entry per square
    ## in the set -- NOT by a side. It carried `## Vector2i(side key)` while the
    ## band had one cut for the whole thing and a single `Vector2i(0, 0)` entry,
    ## and a reader taking that comment at its word would mis-key every lookup.
    var band_n_across := {}           ## Vector2i(collar square) -> that square's cut
    var n_band_no_s := 0              ## band vertices where `S` refused
    ## A square whose cut exceeds the chain's top. ⚠ REFUSED AND NAMED, NEVER
    ## CLAMPED -- a clamp to 504 would under-cut the hardest square silently.
    var n_band_across_capped := 0
    var band_across_refused_named: Array = []

    ## ---- what the cut actually came to, reported rather than derived ----
    ## Σn² over the cuts the build CHOSE: the sub-quads a cut-only count predicts,
    ## with no breakpoint union at all. `n_band_quads` minus this is the union's
    ## whole contribution.
    ##
    ## ⚠ MEASURED HERE AND NOT TAKEN FROM AN EARLIER RUN. Run (i)'s Σn² was
    ## sampled at the square CENTRE only; this build reads `Δ` at four corners and
    ## the centre, which can only raise a cut. Comparing against the old figure
    ## would be a comparison across two different conditions, and `n_band_quads`
    ## would exceed it whether the union worked or not -- a check that cannot fail.
    var band_subquads_from_cuts := 0
    var band_cut_hist := {}           ## cut -> how many squares took it

    ## The union's contribution, SPLIT BY SOURCE, because it has two and naming
    ## only one would mis-attribute it. At a uniform cut 8 the excess was 59,200
    ## sub-quads with no neighbour union in play at all -- that was the domain's
    ## own emitted vertex lines, not a neighbour's steps.
    ## The domain's own positions are NOT breakpoints any more. They are applied
    ## only on the face they came from, to that face's strip of cells, which are
    ## fanned -- option B, ruled after gate 23 measured the alternative's cost.
    var n_domain_positions := 0       ## domain positions applied on a face
    var n_band_fan_cells := 0         ## cells triangulated as a fan
    var n_band_fan_triangles := 0     ## triangles those fans emitted
    var n_band_fan_corner_cells := 0  ## fanned cells split on TWO adjacent edges
    var n_band_fan_opposite_cells := 0  ## fanned cells split on OPPOSITE edges

    ## ⚠⚠ SIGNED 2A, NOT |2A|. Summing an absolute value makes an INVERTED
    ## triangle ADD area, so the identity would pass straight through one.
    ## `_area2_signed` is positive in the emission's own winding, so this sum is
    ## positive and a triangle wound the other way SUBTRACTS.
    ##
    ## ⚠⚠ BOTH MUST NOW READ 0, AND THE SKIP PATH IS GONE. A fanned cell is
    ## triangulated from an INTERIOR LATTICE POINT, so every triangle is
    ## provably positive: consecutive ring vertices always share an edge line,
    ## and a strictly interior apex lies on no edge line.
    ##
    ## ⚠ THE SKIP WAS A DEFECT OF MINE AND GATE 25 MEASURED IT. The old scheme
    ## fanned from a corner, which an opposite-split cell forces onto a split
    ## edge, producing a zero-area triangle. I skipped those, reasoning that a
    ## zero-area triangle "covers nothing, so dropping it leaves the cell exactly
    ## covered". TRUE ABOUT AREA, FALSE ABOUT VERTICES: the skipped triangle was
    ## often the ONLY one carrying its edge vertex, so skipping it DROPPED that
    ## vertex from the mesh and the face lost a position its neighbour still had.
    ## Gate 25: 6 skipped, 6 faces disagreeing, the same 6. THE AREA IDENTITY
    ## CANNOT SEE VERTEX INCIDENCE -- a third thing it is blind to, after the
    ## T-junction itself and triangle inversion.
    var n_band_tri_inverted := 0      ## signed 2A < 0: a defect, must be 0
    var n_band_tri_degenerate := 0    ## signed 2A == 0: now impossible, must be 0
    var n_band_fan_centres := 0       ## interior apex vertices the fans added

    ## ---- §5's THREE POPULATIONS, counted and declared ----
    ## Ruled to be counted beside the other figures, and never built until now.
    ## Every triangle a crease crosses or that has an obtuse angle is evaluated at
    ## (b) directly rather than covered by decision 2241's bound.
    ##
    ## ⚠⚠ "THE NEAREST TILE CHANGES" IS NOT "`G*₀` IS CREASED", AND I HAD IT WRONG.
    ## ALONG A STRAIGHT RUN two adjacent edge tiles TIE on the perpendicular line
    ## between them, and the nearest tile changes across it -- while `s` has ONE
    ## gradient, the edge normal, on both sides. Checked: at tiles (0,0) and (1,0)
    ## with the band below, points at x = 95, 100 and 105 all give a gradient
    ## direction of (0, -1) while the nearest tile goes A, tie, B. SMOOTH, NO
    ## CREASE. A tile-change test flags every triangle straddling a tile seam on a
    ## straight run, which is most of the band's length, and would discriminate
    ## nothing. That count is kept as `n_tri_tile_seam` and labelled what it is.
    ##
    ## THE CREASE IS WHERE THE NEAREST BOUNDARY FEATURE SWITCHES BETWEEN TWO
    ## NON-PARALLEL EDGES -- a concave corner's bisector. So the test is on the
    ## DIRECTION of `∇s`, the unit vector from each vertex's NEAREST POINT: equal
    ## along a straight run, turned by the corner's 90 degrees across a concave
    ## bisector.
    ##
    ## ⚠ AND THE DIRECTION TEST ALONE IS NOT ENOUGH EITHER. Outside a CONVEX
    ## corner every nearby point's nearest point is THE SAME CORNER, so the field
    ## is the distance to a POINT -- smooth, C¹, not creased -- yet the directions
    ## are radial and differ. Checked: at (-5,-5) and (-5,-8) outside one tile,
    ## both nearest points are (0,0) while the directions differ by 20 degrees. So
    ## a crease also requires THE NEAREST POINTS THEMSELVES TO DIFFER. Two
    ## conditions: the directions disagree beyond a threshold AND the nearest
    ## points are not the same point.
    ##
    ## ⚠ STILL A LOWER BOUND, for the one case that remains: a crease dipping into
    ## a triangle without separating its vertices is not counted. "At least" is
    ## the honest form; calling it the count would be a figure that cannot be
    ## wrong.
    var n_tri_crease_crossed := 0     ## by the node-classified test: EXACT here
    ## ⚠⚠ THE NARROWING MECHANISM'S THREE FIELDS. `lat_disagree` is staked at
    ## 0 and `narrow_would_differ` ABOVE 0 -- see `_check_no_narrowing` for why a
    ## control is not optional here.
    ## ⚠⚠ THE CREASE SPLIT BY WHETHER THE BLEND CAN SEE IT. `inside` is the
    ## STAKED quantity; `beyond` is reported and NOT a defect, because `w == 1`
    ## there. See `_crease_crossing`.
    ## ⚠⚠ THE COLLAR'S `least_s`, COUNTED AND NOT ARGUED. `between` is staked
    ## at 0: on this lattice a square corner is at `m * wu` and a tile box edge at
    ## `wu * (10g - 5)`, so `least_s` can only be 0, `wu`, `sqrt(2) * wu`, ... and
    ## since `sq_w == taper_m` identically there is NOTHING strictly between 0 and
    ## the taper. That matters because a square at `least_s == taper` has every
    ## point at `s >= taper`, so `w == 1` and `G* = S0` throughout it: the ring
    ## the narrowed path used to drop carried no blend interior at all. I reported
    ## that as an incomplete band and it was not one -- this is the count that
    ## settles it either way, over the whole population rather than a sample.
    var n_collar_at_zero := 0
    var n_collar_at_taper := 0
    var n_collar_between := 0
    var n_tri_crease_inside := 0
    var n_tri_crease_beyond := 0
    var n_pair_no_crossing := 0
    var n_band_lat_checked := 0
    var n_band_lat_disagree := 0
    var n_band_narrow_would_differ := 0
    var band_narrow_named: Array = []
    var band_narrow_s := 0.0
    var n_pair_unclassified := 0      ## a non-parallel pair whose shared node is neither
                                      ## concave/pinch nor convex. STAKED AT 0: the
                                      ## reasoning says it cannot occur, and a count is
                                      ## how we would find out that it can.
    var n_tri_tile_seam := 0          ## a SUPERSET: the nearest TILE changes. Not creases.
    var n_tri_obtuse := 0             ## an angle above 90 degrees, from the integer lattice
    var n_tri_cell_line_crossed := 0  ## straddles an integer cell line: §5 argues ZERO

    ## The largest (b) readings with their context, for locating a kerb failure.
    ## Reporting only -- nothing is asserted on it.
    var band_worst_b: Array = []

    ## ⚠ A PRINT, NOT A CHECK. The first 20 flagged crease pairs with everything
    ## needed to say WHICH population is left, after four forms of the test each
    ## removed one and left another. Nothing is asserted on it.
    var band_crease_pairs: Array = []

    ## §2's CREASE EDGES. A concave or pinch bisector crosses exactly one collar
    ## square, along one of its diagonals, and the emission is made to put an edge
    ## there -- a diagonal choice in an unfanned cell, an apex choice in a fanned
    ## one. Both cost nothing: see `crease_squares` and the apex comment.
    var n_crease_squares := 0         ## squares a bisector crosses
    var n_crease_cells := 0           ## cells within them on the diagonal

    ## ⚠ THE NODE CENSUS, COUNTED BY THE FUNCTION THAT COUNTS IT. I derived the
    ## concave count as "convex − 4", which is the turning-number identity for a
    ## SIMPLE rectilinear polygon -- with `h` holes it is `4(1−h)`, and over
    ## several components it is a sum. So the figure assumed one component and no
    ## holes in a city with neither, and PINCH is a class the identity does not
    ## cover at all. `SeamBlend.node_census` already returns all five kinds.
    var n_node_convex := 0
    var n_node_concave := 0
    var n_node_pinch := 0
    var n_node_straight := 0

    ## The convex-corner cut rule's population, reported rather than assumed.
    var n_squares_convex_governed := 0
    var band_cut_hist_straight := {}  ## cut -> squares, straight rule
    var band_cut_hist_convex := {}    ## cut -> squares, corner rule

    ## Wall time, split so a non-linearity has somewhere to show rather than
    ## hiding inside one total.
    ## NO HANGING VERTEX, CHECKED RATHER THAN ARGUED. For every pair of
    ## edge-adjacent collar squares, the breakpoints along their SHARED FACE must
    ## be equal as sets, or one side carries a vertex the other's edge runs past.
    ##
    ## ⚠⚠ THE AREA IDENTITY CANNOT SEE THIS. A T-junction is a crack in the
    ## topology, not a gap in coverage: both squares still tile their own area
    ## exactly, so `band_area2 == collar_area2` holds right through it. That is
    ## precisely why this check exists separately.
    ## ⚠⚠ THE WITNESS READS THE EMITTED TRIANGLES, NOT THE FACE-SET FUNCTION.
    ## Comparing the face-set function from each side compares a function with
    ## ITSELF on symmetric arguments -- steps(A) u req_A and steps(B) u req_B both
    ## reduce to steps(max(A,B)) u dom by construction -- so it can never fail,
    ## and it would have been the cannot-fail shape sitting in the witness for
    ## this landing's central claim. These counters come from `lat_u`/`lat_v` of
    ## the vertices each square's OWN EMITTED index range puts on the face line.
    ## A fan that drops a position, a strip fanned on the wrong side, or a corner
    ## cell that loses an edge vertex all show up, whatever the function says.
    var n_face_pairs := 0             ## adjacent pairs examined, from the emission
    var n_face_mismatch := 0          ## pairs whose EMITTED face vertices disagree
    var face_mismatch_named: Array = []

    ## The function-level comparison, kept and LABELLED A GUARD: it is the
    ## construction's self-consistency and cannot fail while the construction
    ## stands. It fires only if someone changes one side's formula.
    var n_face_guard_pairs := 0
    var n_face_guard_mismatch := 0

    var n_face_req_positions := 0     ## positions a face required beyond the interior
    var n_faces_with_finer_neighbour := 0  ## squares with at least one finer neighbour

    var band_collar_s := 0.0          ## building the collar set and its closure
    var band_delta_s := 0.0           ## the per-square `Δ` pass
    var band_emit_s := 0.0            ## emission
    var band_measure_s := 0.0         ## (a) and (b) over the emitted band
    ## ⚠ THE WITNESS AND THE GUARD ARE TIMED SEPARATELY BECAUSE THEY RUN IN THE
    ## GATE TOO. The witness is O(total emitted indices): each shared face walks
    ## BOTH squares' index ranges, so every range is walked about 2.7 times. At
    ## gate 26 that was ~93,000 index reads; at the largest city-year it is ~3.9
    ## million. Folding it into the emission's time would have priced the build
    ## and not the gate.
    var band_faces_s := 0.0           ## the emission-reading face witness
    var band_guard_s := 0.0           ## the construction's self-consistency guard
    var band_ring_depth := 0          ## the candidate ring the collar derived
    var n_band_measure_refused := 0   ## (b) points where H or S refused
    var band_index_start := -1        ## where the band's triangles begin in `indices`
    var n_collar_squares := 0         ## the set's size
    var n_collar_open := 0            ## squares within the taper left OUT of the set
    var collar_open_named: Array = []
    var n_band_beyond_taper := 0      ## band vertices measuring s > taper_m
    var band_swing_m := 0.0           ## the largest |S - H| the across cut was set from
    var band_area2 := 0               ## 2A of the band's emitted sub-quads
    var collar_area2 := 0             ## 2A of the collar set itself
    var band_refused_named: Array = []
    ## 2.6's second clause, measured BOTH WAYS. A band edge vertex with no
    ## domain counterpart is the T-junction the ruling's wording would have let
    ## through, so it is counted and named with its side and position.
    ## ⚠ RENAMED FROM `n_edge_shared`, which named the wrong thing: this counts
    ## how many times a position ALREADY IN `seen` was returned -- vertex REUSES,
    ## not edge positions. A position reused twelve times contributes twelve.
    var n_vertex_reuses := 0          ## times a position already in `seen` was returned
    ## ⚠ `n_band_only`/`n_domain_only` ARE GONE WITH THE STRIPS. The union of
    ## breakpoints makes a T-junction impossible rather than detectable, which is
    ## the stronger arrangement -- and the suite asserts the construction instead:
    ## every breakpoint line crosses a whole collar square, so no vertex can sit
    ## part-way along a neighbour's edge.
    ## The largest `|drawn - G*|` in the band, by point kind.
    ##
    ## ⚠⚠ THE VERTEX KIND IS A MEASUREMENT AND NOT A DECLARATION. This comment
    ## used to say it was "zero by construction and is declared as such, never as
    ## a measurement", and that was refused: a zero produced by nothing, wearing a
    ## measurement's name. The vertex comparison is the height **as stored in the
    ## arrays 813 draws** -- `vertices` is a `PackedVector3Array` (float32) while
    ## `heights` is `PackedFloat64Array` -- against `G*` in double at that vertex.
    ## The two are not the same number, so only a comparison can say by how much,
    ## and it catches the narrowing and any transform between evaluation and
    ## emission. 0.0 EXACTLY at every vertex would mean the stored number is being
    ## compared with itself and the check is vacuous.
    var band_max_vertex := 0.0
    var band_max_midpoint := 0.0
    var band_max_centroid := 0.0
    var band_max_at := ""
    var n_band_points := {"vertex": 0, "midpoint": 0, "centroid": 0}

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


## ⚠⚠ THE VIEW'S AXIS CONVENTION, AND IT LIVES IN THIS ONE FUNCTION.
##
## `vertices` is the RENDER form of this mesh, and §25 backlog 813 draws it: the
## node is handed `vertices` and `indices` themselves, element for element, with
## nothing recomputed (decision 2240 (2), *one mesh measured and drawn*,
## confirmed as 813's debt by decision 2245 (c)). So the array has to be in the
## convention the scene uses, because the alternative is a reflecting transform
## on the node, and a reflection inverts triangle winding -- which would hide the
## mesh behind backface culling and read as "the mesh did not draw".
##
## ⚠ `terrain_mesh.gd` IS WHERE THE CONVENTION COMES FROM, NOT FROM A PREFERENCE
## HERE: its vertex loop says `+X east, +Z SOUTH, +Y up`, and `mesh_to_world`
## agrees -- `world.y = world_origin.y - (p.z + h.y) - 0.5 * px`, so Z increasing
## is northing DECREASING. `loc.y` out of `DressingCentres` is `northing -
## origin_y`, which increases NORTHWARD. Hence the negation, once, here.
##
## ⚠⚠ AND THIS IS WHY `city_massing.gd`'s `box_xz` IS **NOT** NEGATED, WHICH IS
## AN ASYMMETRY A READER WILL OTHERWISE READ AS AN OVERSIGHT. That array is not a
## render array: `run_headless.gd` compares it against the reference's own
## `out.lots` tuples, and tests every box corner for membership of a surface tile
## on the global lattice. Both are northing-sense derivations, so negating it
## would break agreement with the reference and put every corner in the wrong
## tile. The massing's view convention is applied where its instance transforms
## are built, in the drawing layer, and `box_xz` stays the measured array it is.
##
## ⚠ NOTHING MEASURED READS THIS. Every declared figure comes from `heights`
## (float64) and `lat_u`/`lat_v` (exact integers); `vertices` has three readers in
## the tree, one of which reads `.y` alone. That is what makes the change
## testable as *no declared figure moves* rather than as a hope.
static func render_vertex(loc: Vector2, h: float) -> Vector3:
    return Vector3(loc.x, h, -loc.y)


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
## ⚠ `taper_m` AND `s_at` ARE THE SEAM BAND'S, AND BOTH DEFAULT TO ABSENT.
## `taper_m` is `ground.taper_m` and the CALLER reads it from the contract --
## never a literal here, and a default of 0.0 means "no band" rather than
## standing in for the figure. `s_at` is a Callable so that THIS FILE GAINS NO
## DEPENDENCY ON `src/terrain`: `S` is the terrain's to supply, and a direct
## reference would make the city's ground unbuildable without it.
static func build(surface: Dictionary, centres: DressingCentres, clip: DemClip,
        tile_m: int, mode: int, origin_x: float, origin_y: float,
        cut_to_kerb_m: float = -1.0, taper_m: float = 0.0,
        s_at: Callable = Callable()) -> Built:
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
        out.vertices.append(render_vertex(loc, float(h)))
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
        var seen := {}
        _cut_to_kerb(out, row_of, centres, clip, tile_m, origin_x, origin_y,
                cut_to_kerb_m, seen)
        if taper_m > 0.0 and s_at.is_valid():
            # THE SAME `seen`, WHICH IS THE WHOLE POINT. Pass a fresh dictionary
            # here and the band's edge vertices become second vertices at the
            # domain's own positions -- two meshes meeting, which is exactly what
            # 2.6's second clause exists to exclude.
            _band(out, centres, clip, tile_m, origin_x, origin_y, cut_to_kerb_m,
                    taper_m, s_at, surface, seen)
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
        clip: DemClip, tile_m: int, origin_x: float, origin_y: float, kerb_m: float,
        seen: Dictionary) -> void:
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


## SIGNED `2A`, positive in the BAND's emission winding. Same shoelace, without
## the absolute value.
##
## ⚠⚠ THE BAND NEEDS THE SIGN AND THE DOMAIN'S `_area2` DISCARDS IT. Summing
## `|2A|` lets an INVERTED triangle add positive area, so an identity built on it
## passes straight through an inversion. The band's fans can in principle wind
## either way, so the band sums this and counts non-positive triangles
## separately.
##
## ⚠ NOTE FOR SOMEONE READING THE DOMAIN'S IDENTITY: `area2_sum == area2_expected`
## above is built on `_area2`, which is absolute, so it has that same blind spot.
## That is PRE-EXISTING and is NOT changed here -- the domain's figure is pinned
## and this landing is the band's. It is recorded so the next reader does not
## take the domain's identity for more than it certifies.
static func _area2_signed(x0: int, y0: int, x1: int, y1: int, x2: int, y2: int) -> int:
    return (x2 - x0) * (y1 - y0) - (x1 - x0) * (y2 - y0)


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
    out.vertices.append(render_vertex(loc, float(h)))
    # "" AND NOT A NEAREST TILE: a sub-quad vertex is not a tile centre, and a
    # key here would read as one to anything converting by key.
    out.keys.append("")
    out.heights.append(h)
    out.lat_u.append(lu)
    out.lat_v.append(lv)
    seen[key] = vi
    return vi

## §25 backlog 810 item 3: THE SEAM BAND, AS A SET OF COLLAR SQUARES.
##
## 2.6's surface is `G* = (1 - w)·H + w·S` over `ground.taper_m` outside the
## domain. `SeamBlend` holds the blend, the distance and the weight, and this
## adds no second copy of any of them.
##
## ⚠⚠ THE FIRST CUT OF THIS WAS ONE PERPENDICULAR STRIP PER EDGE SIDE AND IT WAS
## WRONG AT EVERY CORNER. A strip spans only its own side, so the square
## diagonally outside a CONVEX node was covered by NEITHER of the two strips --
## the taper's quarter-disc there was simply undrawn -- while at a CONCAVE node
## the same square sat inside BOTH and was drawn twice. **13,204 of 22,848
## boundary nodes are corners, 57.8%**, so that was not an edge case. I had told
## the manager a rectilinear collar "contains the exact region": true of the
## REGION, false of the loop I wrote. The fix is to stop building the collar out
## of sides.
##
## SO THE COLLAR IS A SET, KEYED BY POSITION. A collar square belongs to it when
## it lies outside the domain and its least `s` is at most `taper_m`, where `s`
## is `SeamBlend.distance_to_domain` -- design's own distance, so inclusion
## depends on position alone and on nothing about which side is nearest.
## Overlap is then impossible (a set has one entry a position) and a convex
## corner is included for the same reason as anything else, so neither case needs
## a construal -- which matters, because `seam_blend.gd`'s own header records
## that at a concave corner "there is no reading that works".
##
## ⚠ THE LEAST `s` OVER A SQUARE IS THE MINIMUM OVER ITS FOUR CORNERS, AND THAT
## IS EXACT HERE RATHER THAN GENERALLY. For two axis-aligned boxes the minimum
## distance is attained at a corner of one of them, and a corner of the SQUARE
## suffices only because a domain tile is ten times its side -- `SUB / W` = 10 --
## so a tile's extent can never lie strictly inside the square's. State the ratio
## and the claim stands; drop it and the corner minimum would overestimate.
##
## ⚠⚠ AND THE COLLAR CONTAINS THE POINTWISE TAPER, PROVED RATHER THAN ASSUMED:
## any point with `s <= taper_m` lies in some square whose least `s` is at most
## its own, so that square is in the set.
##
## THE CUT, **PER COLLAR SQUARE** from that square's own `|S0 - H|`, and the
## blend's curvature: linear interpolation of `w` errs by about
## `|w''|/8 · dt² · |S0 - H|` with `|w''| = |6 - 12t| <= 6`, so
## `n = ceil(sqrt(0.75 · |S0 - H| / kerb))`, rounded UP to a member of
## `CUT_CHAIN` -- and REFUSED, never clamped, above the chain's top.
##
## ⚠ `|S0 - H|` AND NOT `|S - H|`: the detail does not belong in a cut that only
## has to carry the smooth blend. `Δ` is read at the square's four corners AND
## its centre; the centre alone under-reads wherever the surface turns inside the
## square, which is why run (i)'s counts are floors.
##
## ⚠⚠ THIS WAS ONE `n_across` FOR THE WHOLE BAND, sized by the single worst
## square in the city -- which is the mistake the per-square ruling exists to
## correct, and the reason a uniform cut 8 wanted 19.8 M triangles where the
## per-square cut wants about an eighth of that. What survives from the uniform
## era is the UNION, and it survives for an arithmetic reason that has not
## changed: a uniform sub-grid cannot share the domain's edge vertices, since the
## domain's along-steps are `SUB / 2n` for `n` in 1..9 -- 2520, 1260, 840, 630,
## 504, 420, 360, 315, 280 -- whose **gcd is 1**, and of those only 2520 and 504
## are commensurate with the 504-unit collar at all. So the band's sub-quads take
## their along breakpoints from the UNION of its own equal steps and the domain's
## own vertex positions on each shared face, read from what the domain actually
## emitted rather than re-derived. Every breakpoint line crosses the whole
## square, so there is no T-junction inside the band either.
static func _band(out: Built, centres: DressingCentres, clip: DemClip, tile_m: int,
        origin_x: float, origin_y: float, kerb_m: float, taper_m: float,
        s_at: Callable, surface: Dictionary, seen: Dictionary) -> void:
    var idx := CitySurface.indices_of(surface, centres)
    var edges := CitySurface.domain_edges(idx)
    out.n_edge_sides = edges.size()
    var ox: float = centres.origin_m[0] if centres.origin_m.size() == 2 else 0.0
    var oy: float = centres.origin_m[1] if centres.origin_m.size() == 2 else 0.0
    var t := float(tile_m)
    var want := float(SUB) * taper_m / t
    var wu := int(round(want))
    if wu <= 0 or absf(float(wu) - want) > 0.0 or SUB % wu != 0:
        out.problems.append(("a taper of %.6f m over a %d m tile is %.6f sub-lattice units, "
                % [taper_m, tile_m, want])
                + "which is not a whole divisor of the cell. The collar's squares would not "
                + "be on the lattice the shared-vertex identity is checked on")
        return
    # ---- where the DOMAIN actually put vertices on the boundary ----
    # SCANNED from what it emitted, not re-derived from the same `n`: a second
    # derivation would agree with the first by construction and check nothing.
    var on_u := {}
    var on_v := {}
    for vi: int in range(out.lat_u.size()):
        var lu := int(out.lat_u[vi])
        var lv := int(out.lat_v[vi])
        if posmod(lu + SUB / 2, SUB) == 0:
            if not on_u.has(lu):
                on_u[lu] = {}
            (on_u[lu] as Dictionary)[lv] = true
        if posmod(lv + SUB / 2, SUB) == 0:
            if not on_v.has(lv):
                on_v[lv] = {}
            (on_v[lv] as Dictionary)[lu] = true
    # ---- THE SET, and its closure, built by a function the suite can call ----
    out.band_index_start = out.indices.size()
    var t_collar := Time.get_ticks_usec()
    var cl := collar_of(idx, wu, tile_m, taper_m)
    var collar: Dictionary = cl["squares"]
    var zc := {}
    out.n_collar_squares = collar.size()
    out.n_collar_open = int(cl["open"])
    out.collar_open_named = cl["open_named"]
    out.band_ring_depth = int(cl["ring"])
    var lh: Dictionary = cl["least_hist"]
    var tl2 := float(cl["taper_lat2"])
    for lk in lh:
        var l2v := float(lk)
        var cnt := int(lh[lk])
        if l2v == 0.0:
            out.n_collar_at_zero += cnt
        elif l2v == tl2:
            out.n_collar_at_taper += cnt
        else:
            out.n_collar_between += cnt
    out.band_collar_s = float(Time.get_ticks_usec() - t_collar) / 1000000.0
    # ---- THE CHAIN MUST DIVIDE THIS COLLAR, or the union identity is void ----
    # The chain's "union of two members is the finer one" property holds because
    # every member divides `wu`. Checked, not assumed: a contract that changed
    # `wu` would silently break it, and `wu / n` would stop being exact.
    for c0: int in CUT_CHAIN:
        if c0 <= 0 or wu % c0 != 0:
            out.problems.append(("the cut chain member %d does not divide the collar width "
                    % c0) + ("%d, so a square's step `wu / n` is not exact and the union of "
                    % wu) + "two neighbours' steps is no longer the finer one's -- slivers")
            return
    # ---- THE CUT, PER SQUARE, FROM THAT SQUARE'S OWN |S0 - H| ----
    var t_delta := Time.get_ticks_usec()
    # ⚠ FIVE POINTS: the four corners AND the centre, hoisted so the arrays are
    # allocated once and not per square. The centre ALONE is one point of a
    # square 10 m across; it under-reads the swing wherever the surface turns
    # inside the square, and every count run (i) reported is a FLOOR for that
    # reason. A max over five can only RAISE a cut, never lower it.
    # ⚠ TWICE the fraction, as integers: every probe the band asks for is a
    # half-step, so `_square_lat` places all five on the EXACT integer lattice and
    # no absolute coordinate is narrowed to find them. Gate 30's defect.
    var fus := [0, 2, 0, 2, 1]
    var fvs := [0, 0, 2, 2, 1]
    # ---- THE CONVEX NODES, for the corner rule's sqrt(5) ----
    # ⚠ `idx`, keyed by Vector2i, NOT `surface`, which is keyed by the tile KEY
    # STRING. `node_class` takes the index. The instrument that first measured
    # this population died at run time on exactly that confusion.
    var convex := {}
    for tk in idx:
        var tki: Vector2i = tk
        for dx: int in 2:
            for dy: int in 2:
                var nd := Vector2i(tki.x + dx, tki.y + dy)
                if convex.has(nd):
                    continue
                if SeamBlend.node_class(nd.x, nd.y, idx) == SeamBlend.NodeKind.CONVEX:
                    convex[nd] = true
    # Half a collar square's own diagonal. A square whose CENTRE is within
    # `taper_m + half_diag` of a node may contain a point within `taper_m` of it,
    # which is what makes this the bound rather than a chosen radius.
    var half_diag := 0.5 * sqrt(2.0) * float(tile_m) * float(wu) / float(SUB)
    # F1: the census, by the function that COUNTS the kinds
    var census := SeamBlend.node_census(idx)
    out.n_node_convex = int(census.get(SeamBlend.NodeKind.CONVEX, 0))
    out.n_node_concave = int(census.get(SeamBlend.NodeKind.CONCAVE, 0))
    out.n_node_pinch = int(census.get(SeamBlend.NodeKind.PINCH, 0))
    out.n_node_straight = int(census.get(SeamBlend.NodeKind.STRAIGHT, 0))
    var swing := 0.0
    var cuts := {}
    for ck in collar:
        var sq: Vector2i = ck
        var d_max := -1.0
        for i: int in 5:
            var pl := _square_lat(sq, wu, int(fus[i]), int(fvs[i]))
            var px := _lattice_world_x(pl.x, ox, tile_m)
            var py := _lattice_world_y(pl.y, oy, tile_m)
            var h := CitySurface.h_at(px, py, ox, oy, tile_m, clip, zc, out.problems)
            var sh: float = s_at.call(px, py)
            if not is_nan(h) and not is_nan(sh):
                d_max = maxf(d_max, absf(sh - h))
        if d_max < 0.0:
            # all five refused. The coarsest cut, and the refusal is counted per
            # vertex at emission as `n_band_no_s` rather than invented here.
            cuts[sq] = 1
            out.band_n_across[sq] = 1
            out.band_cut_hist[1] = int(out.band_cut_hist.get(1, 0)) + 1
            out.band_subquads_from_cuts += 1
            continue
        swing = maxf(swing, d_max)
        # ---- IS THIS SQUARE GOVERNED BY A CONVEX CORNER? ----
        # ⚠⚠ NOT "a node inside the square". Nodes sit at INTEGER cell
        # coordinates, one per tile width, while a collar square is a TENTH of
        # that across -- so a node falls inside one square in a hundred, and that
        # reading would apply the corner guide to about 37 of 3,656 squares where
        # the measured population is 710. I planned it that way and it was twenty
        # times too narrow; the radius below is the instrument's own, and it is a
        # derived bound rather than a chosen number.
        #
        # ⚠ A TILE CENTRE IS AT `(k + 0.5) * tile_m` AND A NODE AT `k * tile_m`.
        # The asymmetry is real: an integer cell coordinate IS a tile centre,
        # while a node is the corner four tiles share, half a tile off it. Using
        # one formula for both would misplace every node by half a tile.
        var cu := (float(sq.x) + 0.5) * float(wu) / float(SUB)
        var cv := (float(sq.y) + 0.5) * float(wu) / float(SUB)
        var cx := ox + (cu + 0.5) * float(tile_m)
        var cy := oy + (cv + 0.5) * float(tile_m)
        var ti := Vector2i(int(round(cu)), int(round(cv)))
        var near_convex := false
        for dx: int in range(-1, 3):
            for dy: int in range(-1, 3):
                if near_convex:
                    break
                var nd := Vector2i(ti.x + dx, ti.y + dy)
                if not convex.has(nd):
                    continue
                var nxw := ox + float(nd.x) * float(tile_m)
                var nyw := oy + float(nd.y) * float(tile_m)
                if Vector2(cx - nxw, cy - nyw).length() <= taper_m + half_diag:
                    near_convex = true
        if near_convex:
            out.n_squares_convex_governed += 1
        # THE TWO GUIDES, both expressed in the kerb the contract carries rather
        # than hard-coded: at kerb 0.300000 these are exactly ceil(sqrt(2.5*d))
        # on a straight run and ceil(sqrt(5*d)) round a convex corner.
        var want_n := 1
        if kerb_m > 0.0 and d_max > 0.0:
            var factor := 1.5 if near_convex else 0.75
            want_n = int(ceil(sqrt(factor * d_max / kerb_m)))
        if want_n < 1:
            want_n = 1
        var cut := _chain_cut(want_n)
        if cut < 0:
            # ⚠⚠ REFUSED, NOT CLAMPED, AND THE WHOLE BAND GOES WITH IT. Taking
            # 504 here would under-cut the hardest square in the band while every
            # count still read as success. Refusing loudly is the only reading
            # that cannot be mistaken for a pass. (Unreachable at any real
            # terrain: a cut above 504 needs |S0 - H| past 100 km. That is what a
            # guard is for.)
            out.n_band_across_capped += 1
            out.band_across_refused_named.append(("collar square %s needs a cut of %d, "
                    % [str(sq), want_n]) + ("above the chain's top %d, from a |S0 - H| of "
                    % CUT_CHAIN[CUT_CHAIN.size() - 1]) + "%.6f m" % d_max)
            out.problems.append(("a collar square needs an across cut of %d, above the cut "
                    % want_n) + "chain's top. REFUSED rather than clamped: a clamp would "
                    + "leave the kerb unmet exactly where the geometry is hardest")
            return
        cuts[sq] = cut
        out.band_cut_hist[cut] = int(out.band_cut_hist.get(cut, 0)) + 1
        if near_convex:
            out.band_cut_hist_convex[cut] = int(out.band_cut_hist_convex.get(cut, 0)) + 1
        else:
            out.band_cut_hist_straight[cut] = int(out.band_cut_hist_straight.get(cut, 0)) + 1
        out.band_subquads_from_cuts += cut * cut
        out.band_n_across[sq] = cut
    out.band_swing_m = swing
    out.band_delta_s = float(Time.get_ticks_usec() - t_delta) / 1000000.0
    var t_guard := Time.get_ticks_usec()
    _check_faces_construction(out, collar, cuts, wu, on_u, on_v)
    out.band_guard_s = float(Time.get_ticks_usec() - t_guard) / 1000000.0
    # ---- §2's CREASE SQUARES, so the emission can put an edge on each bisector
    var creases := crease_squares(idx, wu)
    for ck2 in creases:
        if collar.has(ck2):
            out.n_crease_squares += 1
    # ---- EMIT: the interior is each square's own cut, and every additional
    # ---- position belongs to the one face it arrives at ----
    var t_emit := Time.get_ticks_usec()
    var emit_range := {}
    for ck in collar:
        var sq: Vector2i = ck
        var n_own := int(cuts[sq])
        var u0 := sq.x * wu
        var v0 := sq.y * wu
        # ---- THE INTERIOR IS THE SQUARE'S OWN CUT AND NOTHING ELSE ----
        # Not a union with its neighbours. A neighbour's requirement belongs to
        # the one face it arrives at, below.
        var us := _steps(u0, wu, n_own)
        var vs := _steps(v0, wu, n_own)
        # ---- EACH FACE'S OWN REQUIREMENT: the finer of the two cuts meeting
        # ---- there, plus the domain's positions on that same face ----
        # ⚠ THE CROSSED PAIRING, as before: a v-face's extra positions are
        # U-POSITIONS, because that face runs along u. The v-NEIGHBOURS are the
        # squares across the v-faces.
        var dom_bot := _domain_on(on_v, v0, u0, wu)
        var dom_top := _domain_on(on_v, v0 + wu, u0, wu)
        var dom_lft := _domain_on(on_u, u0, v0, wu)
        var dom_rgt := _domain_on(on_u, u0 + wu, v0, wu)
        out.n_domain_positions += (dom_bot.size() + dom_top.size()
                + dom_lft.size() + dom_rgt.size())
        var req_bot := _face_req(n_own, _cut_at(cuts, sq + Vector2i(0, -1)),
                u0, wu, dom_bot)
        var req_top := _face_req(n_own, _cut_at(cuts, sq + Vector2i(0, 1)),
                u0, wu, dom_top)
        var req_lft := _face_req(n_own, _cut_at(cuts, sq + Vector2i(-1, 0)),
                v0, wu, dom_lft)
        var req_rgt := _face_req(n_own, _cut_at(cuts, sq + Vector2i(1, 0)),
                v0, wu, dom_rgt)
        out.n_face_req_positions += (req_bot.size() + req_top.size()
                + req_lft.size() + req_rgt.size())
        if req_bot.size() > dom_bot.size() or req_top.size() > dom_top.size() \
                or req_lft.size() > dom_lft.size() or req_rgt.size() > dom_rgt.size():
            out.n_faces_with_finer_neighbour += 1
        var emit_from := out.indices.size()
        var a_last := us.size() - 2
        var b_last := vs.size() - 2
        # §2: does a bisector cross this square, and along which diagonal?
        var has_crease := creases.has(sq)
        var crease_main := bool(creases.get(sq, true))
        for a: int in range(us.size() - 1):
            for b: int in range(vs.size() - 1):
                var ua := int(us[a])
                var ua1 := int(us[a + 1])
                var vb := int(vs[b])
                var vb1 := int(vs[b + 1])
                # only the strip adjacent to a bearing face takes its positions
                var e_bot: Array = _within(req_bot, ua, ua1) if b == 0 else []
                var e_top: Array = _within(req_top, ua, ua1) if b == b_last else []
                var e_lft: Array = _within(req_lft, vb, vb1) if a == 0 else []
                var e_rgt: Array = _within(req_rgt, vb, vb1) if a == a_last else []
                # ⚠ THE CELLS ON THE SQUARE'S DIAGONAL. A square at cut `n` has
                # its diagonal as the union of `n` diagonal cells' diagonals, so
                # those `n` cells need the alignment -- `a == b` for the main
                # diagonal, `a + b == n - 1` for the anti.
                var on_crease := false
                if has_crease:
                    on_crease = (a == b) if crease_main else (a + b == a_last)
                if on_crease:
                    out.n_crease_cells += 1
                var ring := _cell_ring(ua, ua1, vb, vb1, e_lft, e_top, e_rgt, e_bot)
                var vix: Array = []
                var refused := false
                for rp in ring:
                    var pv: Vector2i = rp
                    var k := _band_vertex(out, seen, pv.x, pv.y, centres, tile_m,
                            origin_x, origin_y, ox, oy, clip, zc, s_at, idx, taper_m)
                    if k < 0:
                        refused = true
                        break
                    vix.append(k)
                if refused:
                    continue
                var nring := ring.size()
                if nring > 4:
                    out.n_band_fan_cells += 1
                    var n_split := 0
                    for lst in [e_bot, e_top, e_lft, e_rgt]:
                        if not (lst as Array).is_empty():
                            n_split += 1
                    if n_split >= 2:
                        if (not e_bot.is_empty() and not e_top.is_empty()) \
                                or (not e_lft.is_empty() and not e_rgt.is_empty()):
                            out.n_band_fan_opposite_cells += 1
                        else:
                            out.n_band_fan_corner_cells += 1
                    # ⚠ AN INTERIOR LATTICE POINT, AND NOT THE EXACT CENTRE. The
                    # exact centre can fall on a half unit, and `lat_u`/`lat_v`
                    # are integers because the area identity is exact integer
                    # arithmetic. The floored midpoint is strictly interior
                    # whenever the span is at least 2 -- and a span of 1 cannot
                    # be split at all, since a split position must be an integer
                    # STRICTLY between the ends. So a fanned cell always has one.
                    #
                    # AND THE MARGIN IS WIDER THAN THAT. A FANNED CELL'S CUT IS
                    # AT MOST 72: cut 504's span is one unit, which admits no
                    # integer strictly inside it, and 504 is the chain's TOP so
                    # it has no finer neighbour either -- never fanned on either
                    # count. The finest fanned cut is therefore 72, span
                    # 504/72 = 7, in BOTH axes since the cut is isotropic. So the
                    # floored midpoint has three units of margin either side, not
                    # the bare one that "span >= 2" would leave. Chain spans:
                    # 504, 252, 126, 63, 21, 7, 1 -- only cut 504 is unsplittable.
                    # ⚠⚠ THE APEX GOES ON THE BISECTOR'S OWN DIAGONAL, and that
                    # is §2's whole cost argument on its new ground. The apex is
                    # ALREADY on the main diagonal at every parity, because its
                    # two offsets are EQUAL -- the inventory's claim that it is
                    # off the diagonal at cuts 8, 24 and 72 compared the offset
                    # against the exact CENTRE, which is a different thing. For
                    # an ANTI-diagonal crease the apex moves to
                    # `(ua + k, vb1 - k)`, which lies on `(u-ua) + (v-vb) = span`
                    # and is strictly interior for span >= 2. At span 63, k = 31
                    # gives (ua+31, vb+32).
                    #
                    # With the apex ON the diagonal, every fan triangle holding a
                    # corner also holds the apex, so corner-apex IS an edge: the
                    # diagonal is a PATH OF TWO EDGES. No extra vertex, no extra
                    # triangle.
                    var k_half := (ua1 - ua) / 2
                    var cu := ua + k_half
                    var cv := vb + k_half
                    if on_crease and not crease_main:
                        cv = vb1 - k_half
                    var kc := _band_vertex(out, seen, cu, cv, centres, tile_m,
                            origin_x, origin_y, ox, oy, clip, zc, s_at, idx, taper_m)
                    if kc < 0:
                        continue
                    out.n_band_fan_centres += 1
                    for i: int in nring:
                        var j2 := (i + 1) % nring
                        var q1: Vector2i = ring[i]
                        var q2: Vector2i = ring[j2]
                        var a2 := _area2_signed(cu, cv, q1.x, q1.y, q2.x, q2.y)
                        if a2 == 0:
                            out.n_band_tri_degenerate += 1
                        elif a2 < 0:
                            out.n_band_tri_inverted += 1
                        out.indices.append_array([kc, int(vix[i]), int(vix[j2])])
                        out.band_area2 += a2
                        out.n_band_fan_triangles += 1
                else:
                    # UNSPLIT, which is almost every cell: the same two triangles
                    # as before any of this, bit for bit.
                    # ⚠ THE DIAGONAL IS A CHOICE AND COSTS NOTHING. Fanning the
                    # 4-ring from index 0 puts the edge on `p00-p11`, the MAIN
                    # diagonal; from index 1 it puts it on `p01-p10`, the ANTI.
                    # Two triangles either way.
                    var splits: Array = [[0, 1, 2], [0, 2, 3]]
                    if on_crease and not crease_main:
                        splits = [[1, 2, 3], [1, 3, 0]]
                    for tri: Array in splits:
                        var w0: Vector2i = ring[int(tri[0])]
                        var w1: Vector2i = ring[int(tri[1])]
                        var w2: Vector2i = ring[int(tri[2])]
                        var a2u := _area2_signed(w0.x, w0.y, w1.x, w1.y, w2.x, w2.y)
                        if a2u == 0:
                            out.n_band_tri_degenerate += 1
                        elif a2u < 0:
                            out.n_band_tri_inverted += 1
                        out.indices.append_array([int(vix[int(tri[0])]),
                                int(vix[int(tri[1])]), int(vix[int(tri[2])])])
                        out.band_area2 += a2u
                out.n_band_quads += 1
        emit_range[sq] = Vector2i(emit_from, out.indices.size())
    out.collar_area2 = 2 * collar.size() * wu * wu
    out.band_emit_s = float(Time.get_ticks_usec() - t_emit) / 1000000.0
    # THE WITNESS, after emission because it reads what was emitted
    var t_faces := Time.get_ticks_usec()
    _check_faces_emitted(out, collar, wu, emit_range)
    out.band_faces_s = float(Time.get_ticks_usec() - t_faces) / 1000000.0
    var t_meas := Time.get_ticks_usec()
    _band_measure(out, ox, oy, tile_m, clip, zc, s_at, idx, taper_m)
    out.band_measure_s = float(Time.get_ticks_usec() - t_meas) / 1000000.0


## §2's CREASE SQUARES: every square a concave or pinch bisector crosses, and
## WHICH DIAGONAL of it the bisector runs along. `true` = the MAIN diagonal (low
## corner to high corner), `false` = the ANTI diagonal.
##
## ⚠ EACH BISECTOR CROSSES EXACTLY ONE SQUARE, re-derived rather than carried.
## On a concave bisector the two nearest edges are equidistant, so at ray-distance
## `r` from the node `s = r/sqrt(2)`; `s = taper_m` at `r = taper_m*sqrt(2)` =
## 14.142 m. A 45-degree ray crosses one 10 m square corner to corner over
## `10*sqrt(2)` = 14.142 m. So the ray enters at the node -- which IS a square
## corner, since a node sits at `sq = n*per - per/2` -- and leaves at that
## square's far corner EXACTLY where `s = taper_m`. §2 said "about 10 squares per
## concave corner"; it is ONE.
##
## ⚠ WHICH SQUARE AND WHICH DIAGONAL. A node is the corner of four squares. The
## bisector goes into the EMPTY quadrant, so the square is the one in that
## quadrant and the diagonal is the one through the node's own corner: the MAIN
## diagonal for the `(+,+)` and `(-,-)` quadrants, the ANTI for `(+,-)` and
## `(-,+)`. A CONCAVE node has exactly one empty quadrant; a PINCH has two.
static func crease_squares(idx: Dictionary, wu: int) -> Dictionary:
    var per := SUB / wu
    var nodes := {}
    for k in idx:
        var gi: Vector2i = k
        for dx: int in 2:
            for dy: int in 2:
                nodes[Vector2i(gi.x + dx, gi.y + dy)] = true
    var out := {}
    for nk in nodes:
        var n: Vector2i = nk
        var cls := SeamBlend.node_class(n.x, n.y, idx)
        if cls != SeamBlend.NodeKind.CONCAVE and cls != SeamBlend.NodeKind.PINCH:
            continue
        for qx: int in 2:
            for qy: int in 2:
                if idx.has(Vector2i(n.x - 1 + qx, n.y - 1 + qy)):
                    continue
                var sx := n.x * per - per / 2 - (1 - qx)
                var sy := n.y * per - per / 2 - (1 - qy)
                out[Vector2i(sx, sy)] = qx == qy
    return out


## The members of a sorted array strictly between `lo` and `hi`.
static func _within(arr: Array, lo: int, hi: int) -> Array:
    var got: Array = []
    for q in arr:
        var qi := int(q)
        if qi > lo and qi < hi:
            got.append(qi)
    return got


## A CELL'S BOUNDARY RING, in the emission's own winding, plus the apex to fan
## from.
##
## The ring starts at the low corner, runs UP the left edge, ALONG the top, DOWN
## the right, and BACK along the bottom. With no split edge it is exactly
## `[p00, p01, p11, p10]`, and fanning from index 0 gives `[p00,p01,p11]` and
## `[p00,p11,p10]` -- bit for bit what the emission produced before option B.
## THAT IS DELIBERATE: the unsplit case, which is almost every cell, must not
## change, and the area identity is what would catch it if it did.
##
## ⚠⚠ NO APEX IS RETURNED ANY MORE. A fanned cell is triangulated from an
## INTERIOR LATTICE POINT of the cell, not from any ring vertex. Choosing a ring
## vertex needs an ordering argument and I got that argument wrong twice: a
## corner apex is forced onto a split edge by an opposite-split cell, and greedy
## ear clipping can strand a vertex -- in a ring A, P, B, C with P on AB, clipping
## C's ear is legal and leaves A, P, B with zero area. An interior apex needs no
## ordering argument at all.
##
## ⚠⚠ A CORNER CELL IS FANNED ONCE, NOT TWICE. Where a square has both a u-face
## and a v-face bearing domain positions, the cell at their intersection has
## extra vertices on TWO ADJACENT edges. It is one convex polygon and gets ONE
## fan, from the opposite corner. Fanning it per-strip would fan it twice and
## DOUBLE ITS AREA -- which is exactly why the signed area identity is the right
## witness for this case.
##
## ⚠ AND OPPOSITE EDGES CAN BOTH BE SPLIT, where two domain pieces sit a square
## apart. Then NO corner has both adjacent edges unsplit and the preference falls
## through to `c0`. A fan from any vertex of a convex polygon is still a valid
## triangulation, only thinner.
static func _cell_ring(ua: int, ua1: int, vb: int, vb1: int, e_left: Array,
        e_top: Array, e_right: Array, e_bottom: Array) -> Array:
    var ring: Array = []
    var c0 := ring.size()
    ring.append(Vector2i(ua, vb))
    for r in e_left:                       # ascending in v
        ring.append(Vector2i(ua, int(r)))
    var c1 := ring.size()
    ring.append(Vector2i(ua, vb1))
    for q in e_top:                        # ascending in u
        ring.append(Vector2i(int(q), vb1))
    var c2 := ring.size()
    ring.append(Vector2i(ua1, vb1))
    for i: int in range(e_right.size() - 1, -1, -1):     # DESCENDING in v
        ring.append(Vector2i(ua1, int(e_right[i])))
    var c3 := ring.size()
    ring.append(Vector2i(ua1, vb))
    for i: int in range(e_bottom.size() - 1, -1, -1):    # DESCENDING in u
        ring.append(Vector2i(int(e_bottom[i]), vb))
    # c0..c3 are the rectangle's own corners, kept named for the reader: the
    # ring is those four plus whatever each edge carries, in boundary order.
    var _corners := [c0, c1, c2, c3]
    return ring


## The cut at a square, or 0 where there is no band square. 0 means a face
## carries no neighbour requirement, which is different from a cut of 1.
static func _cut_at(cuts: Dictionary, sq: Vector2i) -> int:
    if not cuts.has(sq):
        return 0
    return int(cuts[sq])
static func _check_faces_emitted(out: Built, collar: Dictionary, wu: int,
        emit_range: Dictionary) -> void:
    for ck in collar:
        var sq: Vector2i = ck
        if not emit_range.has(sq):
            continue
        var ra: Vector2i = emit_range[sq]
        var u0 := sq.x * wu
        var v0 := sq.y * wu
        var up: Vector2i = sq + Vector2i(0, 1)
        if emit_range.has(up):
            var pa := _face_positions(out, ra, true, v0 + wu, u0, u0 + wu)
            var pb := _face_positions(out, emit_range[up] as Vector2i, true,
                    v0 + wu, u0, u0 + wu)
            out.n_face_pairs += 1
            _compare_face(out, pa, pb, sq, up, "v")
        var rt: Vector2i = sq + Vector2i(1, 0)
        if emit_range.has(rt):
            var qa := _face_positions(out, ra, false, u0 + wu, v0, v0 + wu)
            var qb := _face_positions(out, emit_range[rt] as Vector2i, false,
                    u0 + wu, v0, v0 + wu)
            out.n_face_pairs += 1
            _compare_face(out, qa, qb, sq, rt, "u")


## The lattice positions ONE SQUARE'S EMITTED TRIANGLES put on one face line,
## within that face's segment. Read from the index range the square emitted.
static func _face_positions(out: Built, rng: Vector2i, is_v_face: bool, line: int,
        lo: int, hi: int) -> Array:
    var got := {}
    for i: int in range(rng.x, rng.y):
        var vi := int(out.indices[i])
        if is_v_face:
            if int(out.lat_v[vi]) == line:
                var lu := int(out.lat_u[vi])
                if lu >= lo and lu <= hi:
                    got[lu] = true
        else:
            if int(out.lat_u[vi]) == line:
                var lv := int(out.lat_v[vi])
                if lv >= lo and lv <= hi:
                    got[lv] = true
    var outa: Array = got.keys()
    outa.sort()
    return outa


## THE CONSTRUCTION'S SELF-CONSISTENCY -- A GUARD, NOT A WITNESS.
##
## Compares each side's face-set FUNCTION. Both reduce to `steps(max(A,B)) u dom`
## by construction, so this CANNOT FAIL while the construction stands; it fires
## only if someone changes one side's formula. Kept for that, and labelled, so it
## is never reported as evidence that the faces agree.
static func _check_faces_construction(out: Built, collar: Dictionary,
        cuts: Dictionary, wu: int, on_u: Dictionary, on_v: Dictionary) -> void:
    for ck in collar:
        var sq: Vector2i = ck
        if not cuts.has(sq):
            continue
        var own := int(cuts[sq])
        var u0 := sq.x * wu
        var v0 := sq.y * wu
        var up: Vector2i = sq + Vector2i(0, 1)
        if cuts.has(up):
            var nb := int(cuts[up])
            var dom := _domain_on(on_v, v0 + wu, u0, wu)
            var sa := _face_full(own, _face_req(own, nb, u0, wu, dom), u0, wu)
            var sb := _face_full(nb, _face_req(nb, own, u0, wu, dom), u0, wu)
            out.n_face_guard_pairs += 1
            if not _same_set(sa, sb):
                out.n_face_guard_mismatch += 1
        var rt: Vector2i = sq + Vector2i(1, 0)
        if cuts.has(rt):
            var nb2 := int(cuts[rt])
            var dom2 := _domain_on(on_u, u0 + wu, v0, wu)
            var ta := _face_full(own, _face_req(own, nb2, v0, wu, dom2), v0, wu)
            var tb := _face_full(nb2, _face_req(nb2, own, v0, wu, dom2), v0, wu)
            out.n_face_guard_pairs += 1
            if not _same_set(ta, tb):
                out.n_face_guard_mismatch += 1


## A face's full position set under the construction: the interior steps along it
## plus that face's own requirement.
static func _face_full(own_cut: int, req: Array, a0: int, wu: int) -> Array:
    var got := {}
    var step := wu / own_cut
    for i: int in range(own_cut + 1):
        got[a0 + i * step] = true
    for q in req:
        got[int(q)] = true
    var outa: Array = got.keys()
    outa.sort()
    return outa


static func _same_set(a: Array, b: Array) -> bool:
    if a.size() != b.size():
        return false
    for i: int in a.size():
        if int(a[i]) != int(b[i]):
            return false
    return true


## One pair, compared. Both arrays are sorted, so a size difference or any
## element difference is a disagreement.
static func _compare_face(out: Built, a: Array, b: Array, sa: Vector2i, sb: Vector2i,
        axis: String) -> void:
    if _same_set(a, b):
        return
    out.n_face_mismatch += 1
    if out.face_mismatch_named.size() < 20:
        out.face_mismatch_named.append(("squares %s and %s share a %s-face and their "
                % [str(sa), str(sb), axis])
                + ("breakpoints along it differ: %d against %d. One side carries a vertex "
                        % [a.size(), b.size()])
                + "the other's edge runs straight past, which is a T-junction -- and the "
                + "area identity cannot see it, because both squares still tile their own "
                + "area exactly")


## Does an integer multiple of `SUB` lie STRICTLY between `lo` and `hi`? That is
## a cell line CROSSED, as distinct from touched.
##
## The smallest multiple strictly above `lo` is `(floor(lo/SUB) + 1) · SUB`;
## the span crosses one iff that is strictly below `hi`. Worked: `[24696, 25200]`
## gives `25200`, which is NOT below `25200`, so a square whose face IS the line
## does not cross it. A planted straddle `[25100, 25300]` does.
static func _crosses_cell_line(lo: int, hi: int) -> bool:
    return (_cell_of(lo) + 1) * SUB < hi


## The cell a lattice coordinate falls in. An integer cell coordinate is a
## multiple of `SUB`, so this is the floor of the division -- and it must FLOOR,
## not truncate, because lattice coordinates go negative.
static func _cell_of(lat: int) -> int:
    return int(floor(float(lat) / float(SUB)))


## THE FIRST 20 FLAGGED CREASE PAIRS, with everything needed to name which
## population is left. A PRINT, NOT A CHECK.
##
## ⚠ `d2 - d` IS THE POINT OF IT. At world coordinates of 1.6e6, float64 carries
## about 3.5e-10 of absolute error, against a `tie_eps` of 1e-9 -- a 1.4x margin,
## which is no margin. If a vertex is ON a crease and its tie failed to register,
## `d2 - d` will be a tiny non-zero rather than exactly zero, and the sub-lattice
## figure makes that readable: everything here sits on the integer sub-lattice, so
## a true tie is exact in integers and only the float path can blur it.
static func _note_crease_pair(out: Built, va: int, vb: int, nd: Vector2i, nc: int,
        axa: int, axb: int, pa: Vector2i, pb: Vector2i, ties: Dictionary,
        d1: Dictionary, d2: Dictionary, idx: Dictionary, tile_m: int,
        lu: PackedInt64Array, lv: PackedInt64Array) -> void:
    if out.band_crease_pairs.size() >= 20:
        return
    # the node's EMPTY quadrant gives the bisector direction, and the cross
    # product says which side of it each vertex lies on. Same side means the
    # bisector does NOT separate them, whatever the node classifies as.
    # ⚠⚠ EXACT INTEGERS, AND GATE 30 SAID WHY. This read
    # `wa - Vector2(nwx, nwy)`, where BOTH operands were absolute coordinates
    # narrowed to 32 bits before the subtraction -- the one order
    # `dressing_centres.gd`'s header forbids. The cross product of two
    # doubly-narrowed vectors is how `side` came back EXACTLY 0 on 56 of 60
    # rows: not vertices lying on the bisector, but a difference destroyed.
    # The node is at lat `n * SUB - SUB / 2` and the vertices are at integer
    # lat, so the offsets and the cross product are integers and the sign is
    # the sign.
    var biu := 0
    var biv := 0
    for qx: int in 2:
        for qy: int in 2:
            if not idx.has(Vector2i(nd.x - 1 + qx, nd.y - 1 + qy)):
                biu = qx * 2 - 1
                biv = qy * 2 - 1
    var nlu := nd.x * SUB - SUB / 2
    var nlv := nd.y * SUB - SUB / 2
    var rau := int(lu[va]) - nlu
    var rav := int(lv[va]) - nlv
    var rbu := int(lu[vb]) - nlu
    var rbv := int(lv[vb]) - nlv
    var per_m := float(SUB) / float(tile_m)
    # ⚠⚠ THE TWO FRAMES, READ AS QUANTITIES THAT CAN DISAGREE. Three
    # derivations off the gate-29 dump all failed to reproduce its residue of
    # 4.453410989977419 sub (0.08836132916621864 m):
    #   -- an axis-to-axis distance on the integer sub-lattice. Every vertex is
    #      at an integer `lat_u`/`lat_v` by the type of those arrays, and
    #      `nearest_of` puts a box edge at `ox + gx * tile_m`, which is
    #      `gx * SUB - SUB / 2` in sub units -- also an integer. So this form is
    #      a WHOLE NUMBER of sub units and cannot be the reading;
    #   -- any corner form: `hypot(a, b)` against an axis distance or against
    #      another corner, both coordinates integers out to 1,150 sub, which
    #      covers the whole band. NO representation of the residue exists;
    #   -- float32 snapping of the query point, at this basin's own pinned
    #      origin (-1809292.9365744274, 2356726.304046243), where near node
    #      (5300, 3078) the x axis lands in binade 2^20 and the y axis in 2^21,
    #      giving ulps of 0.125 m and 0.25 m against a lattice step of
    #      0.019841270 m. No exact hit over every lattice offset in the taper.
    # So a premise above is false, and these fields say which. They print the
    # same position TWICE: once as `_lattice_world` carries it -- a `Vector2`,
    # whose components are 32-bit in a standard build -- and once recomputed in
    # GDScript `float`, which is 64-bit. `dw_*` is that difference per axis.
    # `d_*_sub` asks whether the nearest distance is a whole number of sub units
    # at all, and `dlat_*` is the per-axis vertex-to-box-edge distance, which is
    # an integer if and only if the two frames agree.
    #
    # ⚠ AND NOT "the node's world coordinate computed both ways": the node is
    # `ox + nd.x * tile_m` and a box edge is `ox + gx * tile_m` -- the SAME
    # expression, so their difference is zero by construction and would certify
    # nothing whatever it printed. A stake that cannot fail is the defect B1
    # already cost a landing once.
    out.band_crease_pairs.append({
        "node": nd, "cls": nc,
        "ax": "%d/%d" % [axa, axb],
        "ties": "%d/%d" % [int(ties.get(va, -1)), int(ties.get(vb, -1))],
        "d_a": float(d1.get(va, -1.0)), "gap_a": float(d2.get(va, INF)) - float(d1.get(va, 0.0)),
        "d_b": float(d1.get(vb, -1.0)), "gap_b": float(d2.get(vb, INF)) - float(d1.get(vb, 0.0)),
        "gap_a_sub": (float(d2.get(va, INF)) - float(d1.get(va, 0.0))) * per_m,
        "gap_b_sub": (float(d2.get(vb, INF)) - float(d1.get(vb, 0.0))) * per_m,
        "side_a": float(signi(rau * biv - rav * biu)),
        "side_b": float(signi(rbu * biv - rbv * biu)),
        "lat_a": Vector2i(int(lu[va]), int(lv[va])),
        "lat_b": Vector2i(int(lu[vb]), int(lv[vb])),
        "d_a_sub": float(d1.get(va, -1.0)) * per_m,
        "d_b_sub": float(d1.get(vb, -1.0)) * per_m,
        # ⚠ `dlat` IS NOW EXACT BY TYPE, and that is the point of the fix, not a
        # check: `pa`/`pb` are lat integers, so these are integers. The check that
        # CAN fail is `_check_no_narrowing`, which compares the exact path against
        # a float64 recomputation and proves, with a control, that the narrowed
        # path would still disagree. A field that cannot be wrong is evidence of
        # the construction, not of the run.
        "dlat_a_u": float(int(lu[va]) - pa.x), "dlat_a_v": float(int(lv[va]) - pa.y),
        "dlat_b_u": float(int(lu[vb]) - pb.x), "dlat_b_v": float(int(lv[vb]) - pb.y),
    })


## Keep the 20 largest (b) readings with their context. Reporting only; nothing
## is asserted on this, and it exists to LOCATE a kerb failure rather than to
## detect one.
static func _note_b(out: Built, d: float, kind: String, at: int, lu: int, lv: int,
        creased: bool, obtuse: bool, ang: float) -> void:
    if out.band_worst_b.size() >= 20:
        var smallest := 0
        for i: int in out.band_worst_b.size():
            if float((out.band_worst_b[i] as Dictionary)["d"]) \
                    < float((out.band_worst_b[smallest] as Dictionary)["d"]):
                smallest = i
        if d <= float((out.band_worst_b[smallest] as Dictionary)["d"]):
            return
        out.band_worst_b.remove_at(smallest)
    out.band_worst_b.append({"d": d, "kind": kind, "at": at, "lu": lu, "lv": lv,
            "creased": creased, "obtuse": obtuse, "ang": ang})


## One world position from an exact integer lattice coordinate. The band's own
## conversion, in one place, so a measurement and an emission cannot disagree
## about where a vertex is.
## A lattice position in world metres, AS TWO float64 SCALARS.
##
## ⚠⚠ NOT A `Vector2`, AND THAT IS THE WHOLE POINT. This returned one
## until gate 30 measured what it cost: a `Vector2` carries 32-bit components in
## a standard build, and the loss was
## dw = (-0.04280216828919947, -0.04555916087701917) m -- which IS the crease
## dump's entire residue, `|dw_x| + |dw_y|` in sub units to every digit printed.
## `dressing_centres.gd`'s header had already forbidden narrowing "on the
## absolute EPSG:5070 coordinate" and put the cost at "about 0.125 m". This path
## did it anyway, because nothing enforced the rule. `_check_no_narrowing` is now
## the mechanism, and it fails if any narrowing returns to the measured path.
static func _lattice_world_x(lu: int, ox: float, tile_m: int) -> float:
    return ox + (float(lu) / float(SUB) + 0.5) * float(tile_m)


static func _lattice_world_y(lv: int, oy: float, tile_m: int) -> float:
    return oy + (float(lv) / float(SUB) + 0.5) * float(tile_m)


## A square's LATTICE coordinate at half-step fractions, in exact integers.
## `fu2`/`fv2` are TWICE the fraction: 0, 1 or 2 for the low corner, the midpoint
## and the far corner, which is every fraction the band asks for.
##
## `(2 * sq + f) * wu / 2` is EXACT, so no probe point needs a world coordinate
## formed before its lattice one. Why, precisely, because the two cases differ:
## for `f = 0` and `f = 2` it reduces to `sq * wu` and `(sq + 1) * wu` and holds
## at ANY `wu`; only the midpoint `f = 1` needs `wu` even, and `_band`'s chain
## guard already refuses an odd one, since `CUT_CHAIN` contains 2 and every member
## must divide `wu`. The ordering works out: `_least_s` runs BEFORE that guard but
## asks only for corners, and the five-point probe, which asks for the centre,
## runs after it.
static func _square_lat(sq: Vector2i, wu: int, fu2: int, fv2: int) -> Vector2i:
    return Vector2i((2 * sq.x + fu2) * wu / 2, (2 * sq.y + fv2) * wu / 2)


## `G*` at an arbitrary world point, or NAN where `H` or `S` refuses. The same
## composition `_band_vertex` uses, so (b) is measured against the field the
## vertices were built from and not a second derivation of it.
## ⚠ TWO float64 SCALARS, NOT A `Vector2`. A midpoint and a centroid are not
## on the integer lattice, so they cannot use the exact integer path -- but they
## can at least avoid being narrowed on the way in. See `_lattice_world_x`.
static func _g_star_at(wx: float, wy: float, ox: float, oy: float, tile_m: int,
        clip: DemClip, zc: Dictionary, s_at: Callable, idx: Dictionary,
        taper_m: float, out: Built) -> float:
    var h := CitySurface.h_at(wx, wy, ox, oy, tile_m, clip, zc, out.problems)
    var sh: float = s_at.call(wx, wy)
    if is_nan(h) or is_nan(sh):
        return NAN
    var sd := SeamBlend.distance_to_domain(wx, wy, ox, oy, tile_m, idx, 2)
    return SeamBlend.g_star(h, sh, sd, taper_m)


## WHERE THE CREASE CROSSES THE EDGE, AND `s` THERE, IN EXACT RATIONALS.
##
## ⚠⚠ "BOTH VERTICES INSIDE THE TAPER" IS THE WRONG CRITERION, and this
## function exists because that was my first proposal. A triangle with one vertex
## inside the taper and one beyond can still have its CROSSING inside, where G*
## does kink. The question is about the crossing, never the endpoints.
##
## The kink exists only where `w` is not identically 1. With `w = 3t^2 - 2t^3`
## and `t = min(1, s / taper_m)`, `dG*/ds = (S0 - H) * w'(t) / taper_m` and
## `w'(1) = 6 * 1 * (1 - 1) = 0` EXACTLY. So at `s >= taper_m` the blend has
## handed over -- `G* = S0` independent of `s` -- and a kink in the distance
## field is not a kink in the surface. Gate 31's whole residue sat there.
##
## The crease is the node's 45-degree bisector. In the empty quadrant
## `s = min(|ru|, |rv|)`, and on the bisector `|ru| == |rv|`, so `s = |ru|` --
## which is `r / sqrt(2)` for `r` the distance from the node. With `ca`, `cb` the
## endpoints' cross products against the bisector, the crossing is at
## `lambda = ca / (ca - cb)` and
##
##     s_crossing = |ca * rbu - cb * rau| / |ca - cb|
##
## an exact rational in integers. The comparison CROSS-MULTIPLIES by `taper_lat`,
## so nothing is divided and nothing is narrowed.
##
## ⚠ A PINCH NODE HAS TWO EMPTY QUADRANTS, so two bisectors, and the pair
## straddles at most one. Each is tested. And the crossing must lie on the
## quadrant's RAY, not the opposite one: the bisector LINE extends both ways, and
## `s = |ru|` only holds where the quadrant is actually empty.
##
## Returns 1 for a crossing INSIDE the taper, -1 for one at or beyond it, 0 when
## no bisector of this node separates the pair.
static func _crease_crossing(nd: Vector2i, idx: Dictionary, taper_lat: int,
        lua: int, lva: int, lub: int, lvb: int) -> int:
    var nlu := nd.x * SUB - SUB / 2
    var nlv := nd.y * SUB - SUB / 2
    var rau := lua - nlu
    var rav := lva - nlv
    var rbu := lub - nlu
    var rbv := lvb - nlv
    var verdict := 0
    for qx: int in 2:
        for qy: int in 2:
            if idx.has(Vector2i(nd.x - 1 + qx, nd.y - 1 + qy)):
                continue
            var biu := qx * 2 - 1
            var biv := qy * 2 - 1
            var ca := rau * biv - rav * biu
            var cb := rbu * biv - rbv * biu
            # strictly opposite sides, so the crossing is interior to the edge
            if ca == 0 or cb == 0 or (ca > 0) == (cb > 0):
                continue
            var num := ca * rbu - cb * rau
            var den := ca - cb
            # the crossing must be on THIS quadrant's ray: `ru * biu > 0`
            if num * den * biu <= 0:
                continue
            if absi(num) < taper_lat * absi(den):
                return 1
            verdict = -1
    return verdict


## THE MECHANISM, because the rule on its own was not one.
##
## `dressing_centres.gd`'s header has forbidden narrowing an absolute coordinate
## since before the band existed, and named the cost: "about 0.125 m". Gate 30
## found the band doing it anyway, at nine sites, and the reason it could is that
## the rule was PROSE. Nothing refused a `Vector2` built from a world position.
## This is that rule as a check.
##
## For every vertex the measurement uses, the exact integer result is compared
## against an INDEPENDENT float64 recomputation of the same geometry: different
## arithmetic, same answer required. `n_band_lat_disagree` is staked at 0.
## Prediction on the record before the run: 0. If it is not, the likeliest cause
## is a near-tie where the float path's own rounding picks the other tile, which
## is a finding about the float path and not about this one.
##
## ⚠⚠ AND A CONTROL, WITHOUT WHICH THE CHECK CERTIFIES NOTHING. On the fixed
## path `dlat` is an integer BY TYPE, so "dlat is an integer" cannot fail and is
## not evidence of anything. So every vertex also goes through the path AS IT WAS
## -- the world point narrowed through a `Vector2`, exactly as `_lattice_world`
## used to return one -- and `n_band_narrow_would_differ` counts where that
## disagrees. It is staked ABOVE ZERO. If it ever reads 0 then this check has
## stopped being able to see the defect it exists for, whether because the engine
## gained double precision or because someone changed the control. A check that
## cannot fail and a control that cannot fire are the same defect.
static func _check_no_narrowing(out: Built, lu: int, lv: int, ox: float, oy: float,
        tile_m: int, idx: Dictionary, exact: Dictionary) -> void:
    var t0 := Time.get_ticks_usec()
    out.n_band_lat_checked += 1
    var wx := _lattice_world_x(lu, ox, tile_m)
    var wy := _lattice_world_y(lv, oy, tile_m)
    # float64 in, float64 out. `nearest_of`'s parameters were ALWAYS 64-bit; it
    # was only ever the callers that narrowed, which is why the defect survived a
    # reading of that function.
    var f := SeamBlend.nearest_of(wx, wy, ox, oy, tile_m, idx, 2)
    if (f["tile"] as Vector2i) != (exact["tile"] as Vector2i) \
            or absf(float(f["d"]) - float(exact["d_m"])) > 0.000001:
        out.n_band_lat_disagree += 1
        if out.band_narrow_named.size() < 10:
            out.band_narrow_named.append(("lattice (%d, %d): exact tile %s d %.9f, "
                    % [lu, lv, str(exact["tile"]), float(exact["d_m"])])
                    + "float64 tile %s d %.9f" % [str(f["tile"]), float(f["d"])])
    # THE CONTROL: the pre-fix path. A `Vector2` holds the world point, exactly as
    # before, and its components come back 32-bit.
    var nv := Vector2(wx, wy)
    var n := SeamBlend.nearest_of(nv.x, nv.y, ox, oy, tile_m, idx, 2)
    if int(n["ties"]) != int(exact["ties"]) \
            or absf(float(n["d"]) - float(exact["d_m"])) > 0.000000001:
        out.n_band_narrow_would_differ += 1
    out.band_narrow_s += float(Time.get_ticks_usec() - t0) / 1000000.0


## 2.6's CLAUSES (a) AND (b), ON THE BAND AS EMITTED. Fills `band_max_vertex`,
## `band_max_midpoint`, `band_max_centroid`, `band_max_at` and `n_band_points` --
## the five fields that were DECLARED AND NEVER WRITTEN, and that no test read.
##
## ⚠⚠ (a) IS A MEASUREMENT AND NOT A DECLARATION, and that was a ruling against
## my own draft. It compares the height **as stored in `vertices`** -- float32,
## the array 813 actually draws from -- against the double in `heights` at the
## same vertex, which is the `G*` the build evaluated. The two are not the same
## number, so only a comparison can say by how much, and it catches the narrowing
## and any transform introduced between evaluation and emission. A reading of
## **exactly 0.0 at every vertex** would mean the comparison is reading one array
## twice and is vacuous -- which is why the suite asserts it is NOT exactly zero
## rather than asserting it is small.
##
## (b) is `|L0 - G*|` at each band triangle's three edge midpoints and its
## centroid, where `L0` is the plane through the triangle's three vertex heights.
## On a plane, the value at an edge midpoint is the mean of that edge's two
## endpoints and at the centroid the mean of all three -- exact, and it costs no
## re-evaluation of the vertices themselves.
##
## ⚠ DECISION 1040 IS ABOUT THE COUNTS. `n_band_points` counts points ACTUALLY
## EXAMINED; a point where `H` or `S` refused is counted in
## `n_band_measure_refused` instead and never silently folded into the examined
## total, or 0-over-nothing would read as 0-over-the-whole-band.
static func _band_measure(out: Built, ox: float, oy: float, tile_m: int,
        clip: DemClip, zc: Dictionary, s_at: Callable, idx: Dictionary,
        taper_m: float) -> void:
    if out.band_index_start < 0 or out.band_index_start >= out.indices.size():
        return
    var n_v := 0
    var n_m := 0
    var n_c := 0
    var worst := -1.0
    var worst_at := ""
    # ---- (a): every DISTINCT vertex the band's triangles draw ----
    # ⚠ THE NEAREST TILE IS TAKEN HERE, ONCE PER DISTINCT VERTEX, and cached. The
    # crease test then costs three dictionary lookups a triangle instead of three
    # scans. Vertices are shared, so this is the cheapest place to pay for it.
    var near_t := {}
    # the taper in LAT units. `wu` is derived from `taper_m` and refused unless
    # exact, so this is a whole number at every accepted contract -- CHECKED,
    # because `_crease_crossing` cross-multiplies by it and a fractional taper
    # would silently bias every comparison the same way.
    var taper_lat_f := taper_m * float(SUB) / float(tile_m)
    var taper_lat := int(round(taper_lat_f))
    if absf(taper_lat_f - float(taper_lat)) > 0.000000001:
        out.problems.append(("the taper %.9f m is not a whole number of sub units "
                % taper_m) + ("(%.9f), so the crease crossing test cannot compare "
                % taper_lat_f) + "exactly and the band is refused rather than measured")
        return
    var near_dir := {}
    var near_pt := {}
    var near_ax := {}
    var near_ties := {}
    var near_d := {}
    var near_d2 := {}
    var seen_v := {}
    for i: int in range(out.band_index_start, out.indices.size()):
        var vi := int(out.indices[i])
        if seen_v.has(vi):
            continue
        seen_v[vi] = true
        var vlu := int(out.lat_u[vi])
        var vlv := int(out.lat_v[vi])
        # ⚠⚠ THE EXACT INTEGER PATH, and gate 30 is why. See
        # `SeamBlend.nearest_of_lat`: the argmin and the TIE COUNT are decided in
        # integers, so a tie is a tie and `ties >= 2` can fire.
        var nr := SeamBlend.nearest_of_lat(vlu, vlv, SUB, tile_m, idx, 2)
        near_t[vi] = nr["tile"]
        var npl: Vector2i = nr["np"]
        near_pt[vi] = npl
        var offu := vlu - npl.x
        var offv := vlv - npl.y
        # at `s = 0` the vertex IS its nearest point and the direction is
        # undefined; ZERO marks that and the test skips such a vertex. The
        # DIRECTION may be narrowed: it is a small offset, not an absolute
        # coordinate, and `dressing_centres.gd`'s rule is about the latter.
        near_dir[vi] = (Vector2(float(offu), float(offv)).normalized()
                if (offu != 0 or offv != 0) else Vector2.ZERO)
        # WHICH COORDINATE WAS CLAMPED: 1 = x only, 2 = y only, 0 = both (a
        # CORNER) or neither (inside). Only 1-against-2 is a crease. EXACT now:
        # these were `absf(...) > 1e-9` against narrowed floats.
        near_ax[vi] = 1 if (offu != 0 and offv == 0) else (2 if (offv != 0 and offu == 0) else 0)
        near_ties[vi] = int(nr["ties"])
        near_d[vi] = float(nr["d_m"])
        near_d2[vi] = float(nr["d2_m"])
        _check_no_narrowing(out, vlu, vlv, ox, oy, tile_m, idx, nr)
        var da := absf(float(out.vertices[vi].y) - float(out.heights[vi]))
        n_v += 1
        if da > out.band_max_vertex:
            out.band_max_vertex = da
        if da > worst:
            worst = da
            worst_at = "vertex %d at lattice (%d, %d)" % [vi, int(out.lat_u[vi]),
                    int(out.lat_v[vi])]
    # ---- (b): three edge midpoints and the centroid of every band triangle ----
    var tri := out.band_index_start
    while tri + 2 < out.indices.size():
        var ia := int(out.indices[tri])
        var ib := int(out.indices[tri + 1])
        var ic := int(out.indices[tri + 2])
        var at := tri
        tri += 3
        var pxs := PackedFloat64Array([
                _lattice_world_x(int(out.lat_u[ia]), ox, tile_m),
                _lattice_world_x(int(out.lat_u[ib]), ox, tile_m),
                _lattice_world_x(int(out.lat_u[ic]), ox, tile_m)])
        var pys := PackedFloat64Array([
                _lattice_world_y(int(out.lat_v[ia]), oy, tile_m),
                _lattice_world_y(int(out.lat_v[ib]), oy, tile_m),
                _lattice_world_y(int(out.lat_v[ic]), oy, tile_m)])
        var hs := [float(out.heights[ia]), float(out.heights[ib]), float(out.heights[ic])]
        # ---- §5's THREE POPULATIONS, for this triangle ----
        var lus := [int(out.lat_u[ia]), int(out.lat_u[ib]), int(out.lat_u[ic])]
        var lvs := [int(out.lat_v[ia]), int(out.lat_v[ib]), int(out.lat_v[ic])]
        # 1. crease-crossed: the nearest tile is not the same at all three vertices
        # the SUPERSET first, kept apart and labelled: the nearest tile changing
        if near_t.has(ia) and near_t.has(ib) and near_t.has(ic):
            var ta: Vector2i = near_t[ia]
            if (near_t[ib] as Vector2i) != ta or (near_t[ic] as Vector2i) != ta:
                out.n_tri_tile_seam += 1
        # ---- THE EXACT CREASE TEST: EDGE-INTERIOR ON NON-PARALLEL EDGES ----
        # ⚠⚠ THE ANGLE TEST IT REPLACES WAS A HEURISTIC AND OVER-COUNTED TWICE.
        # The nearest point is the query point CLAMPED to the nearest tile's box:
        # BOTH coordinates clamped means it is a CORNER, exactly ONE clamped means
        # EDGE-INTERIOR and the clamped AXIS names the edge. A crease is where the
        # nearest FEATURE switches between two NON-PARALLEL edges, so:
        #
        #   straight run, one edge      edge-y vs edge-y   same axis -> no crease
        #   straight run, a TILE SEAM   edge-y vs edge-y   same axis -> no crease
        #   convex transition           edge-x vs CORNER   not interior -> no crease
        #   concave bisector            edge-x vs edge-y   -> CREASE
        #
        # ⚠ AND IT CATCHES A BAND-CLIPPED CONCAVE CORNER, whose turn can be under
        # 90 degrees: still edge-x against edge-y. The angle test could miss that,
        # so this is strictly better and not merely tidier.
        var creased := false
        var crease_inside := false
        var crease_beyond := false
        var worst_ang := 0.0
        var tri_i := [ia, ib, ic]
        for k: int in 3:
            for k2: int in range(k + 1, 3):
                var va := int(tri_i[k])
                var vb2 := int(tri_i[k2])
                if not near_ax.has(va) or not near_ax.has(vb2):
                    continue
                var axa := int(near_ax[va])
                var axb := int(near_ax[vb2])
                # 1 = clamped in x only, 2 = clamped in y only, 0 = a corner or
                # interior. Non-parallel edge-interior pairs are 1 against 2.
                # ⚠⚠ A VERTEX WITH TWO OR MORE TIED NEAREST TILES IS **ON** THE
                # CREASE, not across it. Once §2's edges are placed the crease
                # RUNS ALONG a triangle edge, so its two endpoints tie -- and
                # `nearest_of` breaks the tie by lowest key, giving them ONE axis
                # arbitrarily. Without this exclusion such a pair reads
                # 1-against-2 and the triangle is flagged CROSSED on a CORRECT
                # fix, so the count could never reach zero. The crease touching
                # the boundary is not the crease crossing the interior.
                var on_a := int(near_ties.get(va, 1)) >= 2
                var on_b := int(near_ties.get(vb2, 1)) >= 2
                if axa > 0 and axb > 0 and axa != axb and not on_a and not on_b:
                    # ⚠⚠ NON-PARALLEL IS NOT ENOUGH -- CLASSIFY THE NODE WHERE THE
                    # TWO EDGE LINES MEET. Gate 27 measured 312 / 291 / 2,199
                    # "crease-crossed" with EVERY bisector marked, so none were
                    # missed: the non-parallel test OVER-COUNTS AT CONVEX CORNERS.
                    # A pair can straddle a convex corner's radial region with
                    # NEITHER nearest point at the corner -- one vertex projecting
                    # onto the vertical edge, the other onto the horizontal -- and
                    # the field between them is smooth. A cut-1 cell is 10 m across
                    # and spans that region whole.
                    #
                    # The two edge lines, `x = a` and `y = b`, MEET AT A LATTICE
                    # NODE. Classify it:
                    #   CONCAVE or PINCH -> a crease separates them
                    #   CONVEX           -> the radial region is between them, smooth
                    #   anything else    -> counted as UNCLASSIFIED, staked at 0
                    #
                    # Worked, with tiles at 100 m: two vertices at (-5, 30) and
                    # (30, -5) outside ONE tile give edge lines x = 0 and y = 0,
                    # meeting at node (0,0) -- CONVEX, so not a crease. On a plus of
                    # five tiles, (150, 105) and (105, 150) give x = 100 and y = 100,
                    # meeting at node (1,1) -- CONCAVE, so a crease.
                    #
                    # ⚠ WHY THE NODE IS THE WHOLE ANSWER AT THIS CONTRACT. Tiles are
                    # 100 m and the taper 10 m, so two band vertices are at most
                    # about 14 m apart and can only be nearest to two non-parallel
                    # edges meeting at ONE shared node within reach. And the medial
                    # creases a distance field also carries between FACING edges need
                    # two features within `2 * taper` = 20 m of each other, which on
                    # a 100 m lattice happens only at a concave or pinch node -- where
                    # the bisector already is.
                    var pa: Vector2i = near_pt[va]
                    var pb3: Vector2i = near_pt[vb2]
                    var ex := pa.x if axa == 1 else pb3.x
                    var ey := pb3.y if axb == 2 else pa.y
                    # ⚠⚠ EXACT, AND THE OLD FORM ROUNDED A NARROWED
                    # COORDINATE. Gate 30: the node index itself was derived from
                    # `np` after `np` had been through a `Vector2`. A box edge is
                    # at lat `g * SUB - SUB / 2`, so `(e + SUB / 2) / SUB` is the
                    # node index with no rounding at all -- and because `axa`/`axb`
                    # say which axis was CLAMPED, both `ex` and `ey` are box edges
                    # by construction. REFUSED rather than rounded if one is not,
                    # because that would mean the axis bookkeeping is wrong.
                    if (ex + SUB / 2) % SUB != 0 or (ey + SUB / 2) % SUB != 0:
                        out.n_pair_unclassified += 1
                        continue
                    var nd := Vector2i((ex + SUB / 2) / SUB, (ey + SUB / 2) / SUB)
                    var nc := SeamBlend.node_class(nd.x, nd.y, idx)
                    if nc == SeamBlend.NodeKind.CONCAVE or nc == SeamBlend.NodeKind.PINCH:
                        creased = true
                        var xv := _crease_crossing(nd, idx, taper_lat,
                                int(out.lat_u[va]), int(out.lat_v[va]),
                                int(out.lat_u[vb2]), int(out.lat_v[vb2]))
                        if xv > 0:
                            crease_inside = true
                        elif xv < 0:
                            crease_beyond = true
                        else:
                            out.n_pair_no_crossing += 1
                        _note_crease_pair(out, va, vb2, nd, nc, axa, axb, pa, pb3,
                                near_ties, near_d, near_d2, idx, tile_m,
                                out.lat_u, out.lat_v)
                    elif nc != SeamBlend.NodeKind.CONVEX:
                        out.n_pair_unclassified += 1
                if near_dir.has(va) and near_dir.has(vb2):
                    var da: Vector2 = near_dir[va]
                    var db2: Vector2 = near_dir[vb2]
                    if da != Vector2.ZERO and db2 != Vector2.ZERO:
                        var ang := rad_to_deg(absf(da.angle_to(db2)))
                        if ang > worst_ang:
                            worst_ang = ang
        if creased:
            out.n_tri_crease_crossed += 1
        # ⚠ `inside` IS THE DEFECT; `beyond` IS NOT. Split per triangle, and
        # `inside` wins where a triangle has both, because one visible kink is
        # the finding whatever else the triangle carries.
        if crease_inside:
            out.n_tri_crease_inside += 1
        elif crease_beyond:
            out.n_tri_crease_beyond += 1
        # 2. obtuse: at each vertex, the dot of the two edge vectors. Negative is
        #    an angle above 90 degrees. Integer arithmetic, so exact.
        var obt := false
        for k: int in 3:
            var k1 := (k + 1) % 3
            var k2 := (k + 2) % 3
            var e1u := int(lus[k1]) - int(lus[k])
            var e1v := int(lvs[k1]) - int(lvs[k])
            var e2u := int(lus[k2]) - int(lus[k])
            var e2v := int(lvs[k2]) - int(lvs[k])
            if e1u * e2u + e1v * e2v < 0:
                obt = true
        if obt:
            out.n_tri_obtuse += 1
        # 3. cell-line-crossed: an integer cell coordinate is `lat == 0 mod SUB`, so
        #    a triangle straddles one when its vertices fall in different cells.
        #    §5 argues this is ZERO -- both crease families lie on collar-square
        #    boundaries and no square straddles either -- and it is COUNTED, not
        #    asserted, because a measured zero over a real population is the legal
        #    shape and an asserted one is not.
        var lu_lo := mini(mini(int(lus[0]), int(lus[1])), int(lus[2]))
        var lu_hi := maxi(maxi(int(lus[0]), int(lus[1])), int(lus[2]))
        var lv_lo := mini(mini(int(lvs[0]), int(lvs[1])), int(lvs[2]))
        var lv_hi := maxi(maxi(int(lvs[0]), int(lvs[1])), int(lvs[2]))
        # ⚠⚠ STRICTLY BETWEEN, NOT A FLOOR COMPARISON. `floor(lo/SUB) !=
        # floor(hi/SUB)` reads a TOUCH as a crossing: square sq.x = 49 spans
        # [24696, 25200] and 25200 IS the cell line, so floor puts the boundary
        # point in the next cell. That is why the diagnostic measured 798 / 792 /
        # 7,712 / 68,153 where §5 argues ZERO -- about 19% of squares have a face
        # on a cell line, at roughly 1.1 triangles each. §5 is right and the test
        # was wrong.
        if _crosses_cell_line(lu_lo, lu_hi) or _crosses_cell_line(lv_lo, lv_hi):
            out.n_tri_cell_line_crossed += 1
        for e: int in 3:
            var j := (e + 1) % 3
            var mx := (pxs[e] + pxs[j]) * 0.5
            var my := (pys[e] + pys[j]) * 0.5
            var g := _g_star_at(mx, my, ox, oy, tile_m, clip, zc, s_at, idx, taper_m, out)
            if is_nan(g):
                out.n_band_measure_refused += 1
                continue
            var d := absf((float(hs[e]) + float(hs[j])) * 0.5 - g)
            n_m += 1
            _note_b(out, d, "midpoint %d" % e, at, lus[0], lvs[0], creased, obt, worst_ang)
            if d > out.band_max_midpoint:
                out.band_max_midpoint = d
            if d > worst:
                worst = d
                worst_at = "midpoint of edge %d of the band triangle at index %d" % [e, at]
        var cpx := (pxs[0] + pxs[1] + pxs[2]) / 3.0
        var cpy := (pys[0] + pys[1] + pys[2]) / 3.0
        var gc := _g_star_at(cpx, cpy, ox, oy, tile_m, clip, zc, s_at, idx, taper_m, out)
        if is_nan(gc):
            out.n_band_measure_refused += 1
        else:
            var dc := absf((float(hs[0]) + float(hs[1]) + float(hs[2])) / 3.0 - gc)
            n_c += 1
            _note_b(out, dc, "centroid", at, lus[0], lvs[0], creased, obt, worst_ang)
            if dc > out.band_max_centroid:
                out.band_max_centroid = dc
            if dc > worst:
                worst = dc
                worst_at = "centroid of the band triangle at index %d" % at
    out.n_band_points = {"vertex": n_v, "midpoint": n_m, "centroid": n_c}
    out.band_max_at = worst_at


## THE COLLAR SET AND ITS CLOSURE, PUBLIC SO THE SUITE CAN BUILD ONE BY HAND.
##
## Takes a tile index and returns `{squares, open, open_named}`. Nothing here
## needs a clip, a centres file or `S`, so a synthetic convex corner, a synthetic
## concave corner and two pieces closer than `2 · taper_m` are all three a few
## lines of test rather than a whole city.
##
## ⚠ CLOSURE IS CHECKED HERE AND IT IS INDEPENDENT OF THE EMISSION. "The emitted
## area equals the set's area" compares the set with itself and would pass a set
## that omits a convex corner; closure asks of every square EDGE-ADJACENT to the
## set and outside the domain whether its least `s` is greater than the taper. If
## one is not, part of the taper is outside the collar, and that is named.
static func collar_of(idx: Dictionary, wu: int, tile_m: int,
        taper_m: float) -> Dictionary:
    var per := SUB / wu
    # ---- THE CANDIDATE RING, DERIVED FROM THE CONTRACT AND NOT A LITERAL ----
    # A square is `sq_w` metres across. A square at ring depth `d` has its
    # NEAREST corner `(d - 1) * sq_w` from the domain, so membership
    # (`least_s <= taper_m`) requires `d <= taper_m / sq_w + 1`.
    #
    # ⚠⚠ THIS WAS THE LITERAL `2`, WITH A COMMENT ARGUING IT FROM "a square is
    # itself `taper_m` across". The argument was sound and the literal was a
    # defect anyway: it was right only because `sq_w == taper_m` happens to hold
    # at THIS contract (504/5040 * 100 m = 10 m, taper 10 m). At a taper of 25 m
    # the requirement is `d <= 3.5` and a hardcoded 2 would have dropped every
    # depth-3 square -- taper left UNDRAWN, in the quiet direction, with the
    # closure counter the only thing between that and a green suite. A limit that
    # rests on a coincidence of two constants needs the arithmetic, not a note.
    var sq_w := float(wu) / float(SUB) * float(tile_m)
    var ring := 1
    if sq_w > 0.0:
        ring = int(floor(taper_m / sq_w)) + 1
    var cand := {}
    for k in idx:
        var gi: Vector2i = k
        # this tile's own extent, plus `ring` rings around it
        for sx: int in range(gi.x * per - per / 2 - ring, gi.x * per + per / 2 + ring):
            for sy: int in range(gi.y * per - per / 2 - ring, gi.y * per + per / 2 + ring):
                cand[Vector2i(sx, sy)] = true
    # the taper in LAT units, squared. `taper_m * SUB / tile_m` is 504 at this
    # contract and 254016 squared -- both exactly representable, and `least_s_sq`
    # is an integer, so this comparison is exact without assuming anything.
    var taper_lat := taper_m * float(SUB) / float(tile_m)
    var taper_lat2 := taper_lat * taper_lat
    var squares := {}
    # ⚠ THE EXACT `least_s` HISTOGRAM, squared sub -> count. The suite stakes
    # that its keys are ONLY 0 and the taper, which is the claim that no square
    # carries part of the taper's interior across the membership boundary.
    var least_hist := {}
    for ck in cand:
        var sq: Vector2i = ck
        if _square_tile(sq, wu) in idx:
            continue
        var l2 := _least_s_sq(sq, wu, idx, tile_m)
        if l2 >= 0 and float(l2) <= taper_lat2:
            squares[sq] = true
            least_hist[l2] = int(least_hist.get(l2, 0)) + 1
    var open_n := 0
    var open_named: Array = []
    for ck in squares:
        var sq: Vector2i = ck
        for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
            var nb: Vector2i = sq + (d as Vector2i)
            if squares.has(nb) or _square_tile(nb, wu) in idx:
                continue
            var ls := _least_s(nb, wu, idx, tile_m)
            if float(_least_s_sq(nb, wu, idx, tile_m)) <= taper_lat2:
                open_n += 1
                if open_named.size() < 20:
                    open_named.append(("square %s is outside the domain, is NOT in the "
                            % str(nb) + "collar, and its least s is %.6f m against a taper "
                            % ls + "of %.6f m -- so part of the taper is undrawn" % taper_m))
    return {"squares": squares, "open": open_n, "open_named": open_named,
            "ring": ring, "least_hist": least_hist, "taper_lat2": taper_lat2}


## A collar square's membership: outside the domain, and within the taper.
## `G` AT A POINT: THE HEIGHT OF THE GEOMETRY THE CLIENT BUILDS.
##
## ⚠⚠ NOT `H`, AND THE DIFFERENCE IS THE WHOLE OF `kerb_box_max_m`. Heading 2's
## own definition is that the ground geometry is the triangles the client builds,
## and "`G` is the height of that geometry at a point" -- so `G` at a box's base
## corner is THIS MESH's height there, interpolated in the triangle containing it,
## and not the analytic `H` the mesh approximates. The two differ by up to the cut
## error. 2.7's clause about `G* = H` inside the domain says which SPECIFIED
## ground governs, so no `S` is needed; it does not replace the built geometry's
## height with `H`. I construed it the other way twice and was wrong both times.
##
## EXACT POINT LOCATION, float64 INTERPOLATION. The triangle is found with integer
## predicates on `lat_u`/`lat_v`, so containment is decided and never estimated,
## and the height comes from `heights`, which is float64 before any narrowing.
## `vertices` is a `PackedVector3Array` -- 32-bit components -- and is NOT read
## here; gate 30 is why.
##
## ⚠⚠ THE QUERY POINT IS IN FIFTHS OF A SUB UNIT, and that is not fussiness.
## `SUB / tile_m` is 50.4, so a box corner at an integer metre offset lands at a
## FRACTIONAL lat -- `gi * SUB + metres * 50.4 - SUB / 2` -- and an integer
## predicate on `lat` could not take it. One metre is exactly 252 fifths, so this
## scale makes every box corner integral while the mesh's own vertices, already
## integers, stay integral at `5 * lat`. The alternative was float predicates,
## which would have been the one place in this file that estimates containment
## instead of deciding it.
##
## Differences stay inside one cell, so `area2` products are at most about
## 6.4e8 and nothing overflows.
##
## Returns NAN when no triangle contains the point, which a caller must treat as
## a refusal naming the corner rather than as a zero.
const MUL := 5                    ## fifths of a sub unit; see above
static func mesh_height_at_lat(out: Built, by_cell: Dictionary, lu5: int, lv5: int) -> float:
    var key := Vector2i(SeamBlend._floor_div(lu5, SUB * MUL),
            SeamBlend._floor_div(lv5, SUB * MUL))
    if not by_cell.has(key):
        return NAN
    var tris: PackedInt32Array = by_cell[key]
    for t: int in tris:
        var ia := int(out.indices[t])
        var ib := int(out.indices[t + 1])
        var ic := int(out.indices[t + 2])
        var au := int(out.lat_u[ia]) * MUL
        var av := int(out.lat_v[ia]) * MUL
        var bu := int(out.lat_u[ib]) * MUL
        var bv := int(out.lat_v[ib]) * MUL
        var cu := int(out.lat_u[ic]) * MUL
        var cv := int(out.lat_v[ic]) * MUL
        var tot := _area2_signed(au, av, bu, bv, cu, cv)
        if tot == 0:
            continue
        var wa := _area2_signed(lu5, lv5, bu, bv, cu, cv)
        var wb := _area2_signed(au, av, lu5, lv5, cu, cv)
        var wc := _area2_signed(au, av, bu, bv, lu5, lv5)
        # same sign as the whole, or on an edge. A point on a shared edge is found
        # in whichever triangle is scanned first, and both give the same height
        # because the edge's endpoints are shared -- the T-junction work is what
        # makes that true.
        if tot > 0:
            if wa < 0 or wb < 0 or wc < 0:
                continue
        else:
            if wa > 0 or wb > 0 or wc > 0:
                continue
        return (float(wa) * float(out.heights[ia]) + float(wb) * float(out.heights[ib])
                + float(wc) * float(out.heights[ic])) / float(tot)
    return NAN


## The DOMAIN's triangles bucketed by cell, built once so `mesh_height_at_lat` is
## not a scan of the whole mesh per point.
##
## ⚠ THE DOMAIN ONLY, deliberately: `band_index_start` is where the band begins,
## and a box's base corner is inside the domain by `CityMassing`'s own refusal, so
## a band triangle can never be the one containing it. Including them would let a
## corner on the domain's edge find a band triangle and read the blend instead of
## the ground.
##
## A triangle is filed under every cell its three vertices touch, which is one
## cell for an interior triangle and at most a few on a boundary.
static func domain_tris_by_cell(out: Built) -> Dictionary:
    # ⚠⚠ `band_index_start` IS -1 WHEN NO BAND WAS BUILT, AND READING THAT AS A
    # LENGTH REFUSED ALL 510,560 CORNERS IN GATE 33. Item 2 builds the cut ground
    # with no `taper_m` and no `s_at`, so the sentinel stays negative, this loop
    # never ran, and the map came back EMPTY -- and an empty map answers NAN for
    # every point, which the refusal stake then reported as "the cut mesh does not
    # cover 510560 box corners". A true statement about the map and a false one
    # about the mesh. `_band_measure` already guards this same sentinel at its own
    # entry, and I did not look before writing a second reader of the field.
    var domain_end := out.band_index_start if out.band_index_start >= 0 else out.indices.size()
    var by_cell := {}
    var t := 0
    while t + 2 < domain_end:
        var seen := {}
        for k: int in 3:
            var vi := int(out.indices[t + k])
            var key := Vector2i(SeamBlend._floor_div(int(out.lat_u[vi]), SUB),
                    SeamBlend._floor_div(int(out.lat_v[vi]), SUB))
            if seen.has(key):
                continue
            seen[key] = true
            if not by_cell.has(key):
                by_cell[key] = PackedInt32Array()
            var arr: PackedInt32Array = by_cell[key]
            arr.append(t)
            by_cell[key] = arr
        t += 3
    return by_cell


## The tile a collar square lies in. A square never straddles a tile boundary,
## because `wu` divides the cell and the boundaries are at half-integers.
static func _square_tile(sq: Vector2i, wu: int) -> Vector2i:
    var per := SUB / wu
    return Vector2i(int(floor(float(sq.x * 2 + per) / float(2 * per))),
            int(floor(float(sq.y * 2 + per) / float(2 * per))))


## The least `s` over a square, as the minimum over its four corners. See the
## band's header for why a corner suffices at this ratio of sizes.
static func _least_s(sq: Vector2i, wu: int, idx: Dictionary,
        tile_m: int) -> float:
    # ⚠⚠ THE CORNERS ARE ASKED FOR AS CORNERS. This used to take
    # `_square_world(f = 0)` and rebuild the other three by adding a width on
    # each axis by hand -- and it added `- cv` on one axis where the lattice goes
    # `+`, so two of the four samples were a full square outside the square and
    # were not its corners at all. `s` came out too small for a square on one
    # side of the domain and too LARGE on the other, and the over-reporting side
    # was SILENT: the closure counter calls this same function, so squares it
    # should have named as open were hidden by the very reading that lost them.
    # `_square_point` takes the two fractions independently so there is no step
    # to get the wrong way round. Found when
    # `test_the_seam_collar_is_a_set_that_closes_round_every_corner` failed on
    # its author's own construction.
    # ⚠ EXACT, and the four corners are lattice points so nothing is narrowed
    # to reach them -- AND THE ORIGIN IS GONE FROM THE SIGNATURE, which is the
    # structural form of the claim: collar membership is decided without an
    # absolute coordinate existing anywhere in the call. It cannot be narrowed
    # because it is never formed. Dead parameters would have been the other
    # defect this repo has paid for: a path the suite still passes arguments to.
    var b2 := _least_s_sq(sq, wu, idx, tile_m)
    return INF if b2 < 0 else sqrt(float(b2)) * float(tile_m) / float(SUB)


## The same thing SQUARED, in exact integer sub units, which is the form every
## comparison actually wants. -1 when no tile is in reach.
##
## ⚠⚠ AND IT IS WHAT MAKES THE COLLAR'S QUANTISATION READABLE. Gate 31
## grew the collar 32%, and the explanation turned out to matter: a square corner
## is at lat `m * wu` and a tile box edge at `wu * (10g - 5)`, so EVERY axis
## distance between them is a multiple of `wu` and `least_s` can only take the
## values 0, wu, sqrt(2) * wu, ... There is NOTHING strictly between 0 and the
## taper, because `sq_w == taper_m` identically (`wu` is derived from `taper_m`).
## So `<= taper` admits exactly two populations, and `collar_of` now counts them
## rather than arguing about them: a square at `least_s == taper` has EVERY point
## at `s >= taper`, hence `w == 1` and `G* = S0` throughout, so no blend point was
## ever missing. What the narrowed path did was decide a measure-zero boundary by
## rounding -- a determinism defect, not an incomplete band. I had it as the
## latter and was wrong.
static func _least_s_sq(sq: Vector2i, wu: int, idx: Dictionary, tile_m: int) -> int:
    var best := -1
    for cu: int in 2:
        for cv: int in 2:
            var pl := _square_lat(sq, wu, cu * 2, cv * 2)
            var r := SeamBlend.nearest_of_lat(pl.x, pl.y, SUB, tile_m, idx, 2)
            var q := int(r["sq"])
            if q >= 0 and (best < 0 or q < best):
                best = q
    return best


## A square's world position at a fraction `f` across it. `f = 0` is the corner
## with the LOWEST `u` and `v`, and 0.5 is the centre.
##
## ⚠ THIS SAID "north-west" AND THAT WAS WRONG IN A WAY THAT PRODUCED A BUG, not
## merely described one. Both `u` and `v` INCREASE with `f`, and larger world `y`
## is north here (the DEM clip's own note: rows run south from `y0`), so `f = 0`
## is the SOUTH-west corner. `_least_s` trusted the word "north", stepped `-y` to
## walk south from it, and sampled two points outside the square. State the axis
## direction, never a compass name, for any caller that has to step from here.
static func _square_world(sq: Vector2i, wu: int, tile_m: int, ox: float, oy: float,
        f: float) -> Vector2:
    return _square_point(sq, wu, tile_m, ox, oy, f, f)


## A square's world position at INDEPENDENT fractions along `u` and `v`. `0,0` is
## the corner with the lowest `u` and `v`; `1,0` is the corner one width along
## `u`; `0.5,0.5` is the centre.
##
## ⚠⚠ THIS EXISTS BECAUSE THE ONE-FRACTION FORM IS A TRAP FOR ANY CALLER THAT
## WANTS A CORNER. `_square_world(f)` moves along BOTH axes together, so its
## reachable points are the square's DIAGONAL and nothing else -- two of the four
## corners are not on it. `_least_s` wanted four corners, had only the diagonal,
## and reconstructed the other two by stepping from `f = 0`; it stepped the wrong
## way on one axis and sampled two points outside the square entirely. The loud
## direction under-reported `s`; the quiet direction over-reported it and left
## taper undrawn. **A caller that needs a corner now asks for a corner.**
static func _square_point(sq: Vector2i, wu: int, tile_m: int, ox: float, oy: float,
        fu: float, fv: float) -> Vector2:
    var u := (float(sq.x) + fu) * float(wu) / float(SUB)
    var v := (float(sq.y) + fv) * float(wu) / float(SUB)
    return Vector2(ox + (u + 0.5) * float(tile_m), oy + (v + 0.5) * float(tile_m))


## The finest chain member at least `n`, or **-1 when `n` exceeds the chain's
## top**. ⚠ -1 IS A REFUSAL AND THE CALLER MUST TREAT IT AS ONE. Returning 504
## here would be a clamp, and a clamp leaves the kerb unmet at the one square the
## geometry made hardest while every count still reads as success.
static func _chain_cut(n: int) -> int:
    for c: int in CUT_CHAIN:
        if c >= n:
            return c
    return -1


## A square's INTERIOR grid along one axis: its own `n` equal steps, and nothing
## else. Sorted.
##
## ⚠⚠ IT USED TO UNION ITS NEIGHBOURS' STEPS TOO, and `_nb_cuts`, `_us_of` and
## `_vs_of` existed for that. They are GONE, and so is the counter that fed them.
## A requirement from a neighbour now belongs to the ONE FACE it arrives at
## (`_face_req`), because a whole-square union necessarily reached the square's
## FAR face -- which is what gate 24 measured as 167 disagreeing faces. Leaving
## the dead path behind would have left the suite asserting a construction the
## band no longer uses, which reads as coverage and is not.
##
## ⚠⚠ THE DOMAIN'S POSITIONS LEFT THIS FUNCTION, AND THAT IS THE WHOLE OF OPTION
## B. They used to be unioned in from `on_u`/`on_v` -- and because every
## breakpoint line crosses the WHOLE square, they then appeared on the OPPOSITE
## face too, a face shared with a neighbour that has no such line. Gate 23
## measured the consequence on its first execution: 115 of 4,858 shared faces
## disagreed, and the area identity could not see any of it.
##
## They are now applied only on the face they came from, to that face's strip of
## cells, which are FANNED instead (`_cell_ring`). So BOTH SIDES of a shared face
## union the same two cut ladders and nothing else, and the sets are equal BY
## CONSTRUCTION rather than by argument.
##
## ⚠ `wu / n` IS EXACT because `n` comes from `CUT_CHAIN` and every member
## divides `wu`; `_band` refuses the whole build if that ever stops holding.
static func _steps(a0: int, wu: int, n: int) -> Array:
    var own := {}
    var step := wu / n
    for i: int in range(n + 1):
        own[a0 + i * step] = true
    var outa: Array = own.keys()
    outa.sort()
    return outa


## ONE FACE'S OWN REQUIREMENT: the positions that face needs beyond the square's
## own interior steps. The finer of the two cuts that meet there, minus the
## square's own steps, union the domain's positions on that same face.
##
## ⚠⚠ THIS IS THE WHOLE FIX FOR GATE 24. A requirement used to be unioned into a
## set held FOR THE WHOLE SQUARE, so a finer neighbour's steps reached the
## square's FAR face as well -- where the far neighbour does not share them. Gate
## 24: squares 52991 and 52992 both at cut 1, 52993 at cut 2, and the face 52991
## and 52992 SHARE disagreed 2 against 3. The requirement now belongs to the ONE
## FACE IT ARRIVES AT.
##
## `nb_cut <= 0` means no band square across that face, so the face carries no
## neighbour requirement -- only whatever the domain puts there.
static func _face_req(own_cut: int, nb_cut: int, a0: int, wu: int, dom: Array) -> Array:
    var got := {}
    if nb_cut > own_cut:
        # chain members: the finer cut is the larger `n`, and its steps CONTAIN
        # the coarser one's, so "minus own steps" is what is left over
        var step := wu / nb_cut
        var own_step := wu / own_cut
        for i: int in range(nb_cut + 1):
            var q := a0 + i * step
            if q > a0 and q < a0 + wu and (q - a0) % own_step != 0:
                got[q] = true
    for d in dom:
        got[int(d)] = true
    var outa: Array = got.keys()
    outa.sort()
    return outa


## The domain's own emitted positions ON ONE FACE, strictly inside the square's
## extent along that face's axis. Sorted ascending.
##
## STRICTLY inside: a position AT a corner is already a step, so including it
## would duplicate a ring vertex and make a degenerate triangle -- which
## `n_band_tri_degenerate` would then absorb, but it should not arise.
static func _domain_on(on_line: Dictionary, face: int, a0: int, wu: int) -> Array:
    var got: Array = []
    if not on_line.has(face):
        return got
    for q in (on_line[face] as Dictionary):
        var qi := int(q)
        if qi > a0 and qi < a0 + wu:
            got.append(qi)
    got.sort()
    return got

## One band vertex, carrying `G*`. Returns -1 when `S` refuses there.
##
## ⚠ A POSITION ALREADY IN `seen` IS RETURNED UNCHANGED, which is how a shared
## edge vertex stays ONE vertex. Its height is then the domain's `H`, and that is
## correct rather than lucky: on the edge `s = 0`, so `w_of(t_of(0, taper)) = 0`
## exactly and `G* = H` by the blend's own arithmetic.
static func _band_vertex(out: Built, seen: Dictionary, lu: int, lv: int,
        centres: DressingCentres, tile_m: int, origin_x: float, origin_y: float,
        ox: float, oy: float, clip: DemClip, zc: Dictionary, s_at: Callable,
        idx: Dictionary, taper_m: float) -> int:
    var key := Vector2i(lu, lv)
    if seen.has(key):
        # ⚠ ONE VERTEX, WHICH IS HOW 2.6's SECOND CLAUSE READS 0 BY
        # CONSTRUCTION. A position the domain already emitted comes back with the
        # domain's own index and the domain's own height -- and that height is
        # right rather than lucky: on the edge `s = 0`, so `w_of(t_of(0, taper))`
        # is exactly 0 and `G* = H` by the blend's arithmetic.
        out.n_vertex_reuses += 1
        return int(seen[key])
    var wx := _lattice_world_x(lu, ox, tile_m)
    var wy := _lattice_world_y(lv, oy, tile_m)
    var h := CitySurface.h_at(wx, wy, ox, oy, tile_m, clip, zc, out.problems)
    var s_height: float = s_at.call(wx, wy)
    if is_nan(h) or is_nan(s_height):
        out.n_band_no_s += 1
        if out.band_refused_named.size() < 20:
            out.band_refused_named.append(("lattice (%d, %d) at (%.3f, %.3f): H %s, S %s"
                    % [lu, lv, wx, wy, "NaN" if is_nan(h) else "ok",
                       "NaN" if is_nan(s_height) else "ok"]))
        return -1
    # ⚠ THE EXACT INTEGER PATH. A band vertex IS a lattice point, so `s` is
    # decided without an absolute coordinate ever being formed, let alone narrowed.
    var s_dist := SeamBlend.distance_to_domain_lat(lu, lv, SUB, tile_m, idx, 2)
    # ⚠⚠ THE NO-OVERLAP CLAIM'S NEW HOME, and it is the retired outward half's
    # test moved to a denser and corner-complete point set. ONE-SIDED, by the
    # contract's own `s`: a vertex in the collar is at most `taper_m` from the
    # domain by the set's own membership, so a reading ABOVE the taper means the
    # square was admitted on a corner nearer than this vertex -- fine -- while a
    # reading of 0 at a vertex not ON the edge means another component's band has
    # reached it, or this vertex has stepped INTO another island. The old test
    # compared against an intended offset it had stepped; this compares against
    # the membership the set was built on, which is the same claim without a
    # normal.
    if s_dist > taper_m:
        out.n_band_beyond_taper += 1
    var g := SeamBlend.g_star(h, s_height, s_dist, taper_m)
    # ⚠ `local_at_cell` AND NOT AN OFFSET COMPUTED HERE. A band vertex has no
    # tile key either, and the narrowing stays at the one site in
    # `DressingCentres` -- the same reason that function exists at all.
    var loc := centres.local_at_cell(float(lu) / float(SUB), float(lv) / float(SUB),
            origin_x, origin_y)
    var vi := out.vertices.size()
    out.vertices.append(render_vertex(loc, float(g)))
    out.keys.append("")
    out.heights.append(g)
    out.lat_u.append(lu)
    out.lat_v.append(lv)
    seen[key] = vi
    return vi
