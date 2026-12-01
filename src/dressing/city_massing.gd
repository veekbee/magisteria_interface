class_name CityMassing
extends RefCounted

## GA-4 item 6 step 2: THE CITY'S BOXES, seated on the ground it stands on.
##
## ⚠ WHERE A BOX'S BASE SITS IS A READING OF DECISION 2170, NOT A STATEMENT OF
## IT, and the derivation is short enough to check. 2170 speaks of a box's
## plinth where its base corners differ, each at most `ground.kerb_m`. A plinth
## is the fill between the base and the ground beneath that corner, so every
## plinth is at least zero; that puts the base at or above the HIGHEST corner's
## ground; no higher than it must be puts it exactly AT that maximum; and then
## the plinth exposed at the lowest corner is `max - min` -- the SPREAD, which
## is the quantity condition 2 bounds. The construal is recorded at 2170's own
## design pass, paraphrased here and not quoted: this tree may read that corpus
## for a normative section and may not carry its text.
##
## So: base = the maximum of the four corner ground heights; the plinth at each
## corner is `base - that corner's ground`; the largest is the spread.
##
## ⚠⚠ AND THE SPREAD IS **NOT** THE QUANTITY CONDITION 2 BOUNDS. This block
## used to say it was, which was decision 2170's reading and is SUPERSEDED by
## 2226 (e). The spread is `plinth_exposed_m`, which heading 2.8 places among the
## statistics that GATE NOTHING and attributes to the REFERENCE, not to this
## client. Condition 2's box field is `kerb_box_max_m`, heading 2.7's open air
## UNDER the plinth at a base corner -- a different quantity, predicted 0 with no
## box refused, whose failures are a floating building or a plinth that stops
## short. `kerb_box_n` is the number of CORNERS, four per box, not the box count.
##
## ⚠ HOW THE OLD WORDING COST A LANDING'S WORTH OF WORK. The block opens by
## saying it is a READING of 2170 and not a statement of it. A reader -- me --
## took the reading as the rule anyway, measured the spread, and reported
## condition 2 as reading FALSE at 17 to 103 times the kerb on figures that were
## 2.8's rejected statistic. The disclaimer did not help, because a reading cited
## as a rule reads exactly like a rule. So the correction is not just the
## sentence: ANY COMMENT NAMING A DECISION NUMBER IS DATED TO THAT NUMBER, and
## the corpus is what settles what a decision says.
##
## ⚠⚠ THE PLINTHS ARE DRAWN AS THEY ARE, AND MOST WILL STAND TALLER THAN A KERB.
## On the look's city at 2039, 72.9% of 12,702 comparable tile centres differ
## from the terrain mesh's ground by more than `ground.kerb_m` -- so the visible
## plinths put §25 backlog 801's open question in front of the eye. Drawing them
## smaller, or levelling them, would show the owner a city this client does not
## derive. Ruled: draw them as they are, and tell the owner why beforehand.
##
## ⚠⚠⚠ THIS DUPLICATES `MassingCity.plinth_spreads`' STATE-BUILDING, DELIBERATELY,
## AND THE DUPLICATION IS GUARDED BY A CHECK RATHER THAN BY CARE.
## The honest first instinct was to extract the shared preamble so both callers
## used one copy -- "a quantity with two homes has no home". Then I read what
## guards `plinth_spreads`: its test almost entirely PRINTS its figures and
## checks hardly any of them. So a refactor that quietly changed the lot set
## would have moved item 4's committed numbers with NOTHING to catch it, and the
## suite would have stayed green. Extraction was the riskier change.
## Instead the two paths stay separate and the suite asserts BOTH agreements:
## the box count against `derive()`'s own `lots_seen`, and the spread
## distribution against `plinth_spreads` on the boxes both paths measure --
## reconciled by count, then by max, p50, p90 and the count over the kerb, in
## `test_the_floor_is_the_highest_corner_and_the_plinth_reaches_the_ground`.
##
## ⚠⚠⚠ AND THAT SECOND CLAIM WAS FALSE IN THIS COMMENT FOR SIX COMMITS BEFORE IT
## WAS TRUE. It asserted the distribution cross-check while no such check existed
## anywhere in the tree -- `plinth_spreads` was called in exactly one place, the
## item 4 plinth test, and nothing compared it with this class's `spread`. The
## other test's header had said so all along, calling it "the one gap leg A
## leaves". So two committed comments contradicted each other, and the FALSE one
## was the stated reason the refactor above was declined: a reader weighing it was
## told a guard was in place that was not.
## §25 backlog 803 step C1 corrected the words BEFORE the check existed, rather
## than leaving a public comment claiming a check the tree did not run; step C2
## built the check and restored the claim. The history is kept here because the
## lesson is not about this file -- A COMMENT IS AS MUCH A DELIVERABLE AS THE
## CODE, and this one carried a false guarantee for six commits without anything
## failing.
##
## ⚠ THE CROSS-CHECK COMPARES ONLY WHERE BOTH PATHS MEASURE. `plinth_spreads`
## takes fabric tiles alone, which is the population `massing_readout.json`'s
## `lots` counts and is deliberate; this class measures every tile in `order`.
## Hence the `on_fabric_tile` tag below. It guards a divergence of the lots or of
## the corner pass -- NOT the choice of population, where both sides would agree
## and be wrong together.

class Built extends RefCounted:
    var base_h: PackedFloat64Array = PackedFloat64Array()      ## box base, world metres
    var top_h: PackedFloat64Array = PackedFloat64Array()       ## base + the box's own height
    var spread: PackedFloat64Array = PackedFloat64Array()      ## max - min of the four corners
    var min_plinth: PackedFloat64Array = PackedFloat64Array()  ## the smallest of the four
    ## ⚠⚠ THE FOUR BASE CORNERS, KEPT SO `kerb_box_max_m` CAN BE MEASURED.
    ## The build samples `H` at each corner and used to keep only the min and the
    ## max, which is enough for the base and the spread and NOT enough for 2.7:
    ## that field is the open air between the plinth's bottom at a corner and `G`
    ## there, and `G` is the BUILT MESH's height, not `H`. So the per-corner `H`
    ## the model puts the plinth's bottom at is kept, with the corner's lattice
    ## position in FIFTHS of a sub unit -- `SUB / tile_m` is 50.4, so an integer
    ## metre offset is not an integer lat, and one metre is exactly 252 fifths.
    ## Four entries per box, in the build's own corner order.
    var corner_h: PackedFloat64Array = PackedFloat64Array()
    var corner_lu5: PackedInt64Array = PackedInt64Array()
    var corner_lv5: PackedInt64Array = PackedInt64Array()
    var box_xz: PackedFloat64Array = PackedFloat64Array()      ## x0,z0,x1,z1 LOCAL, four per box
    var keys: PackedStringArray = PackedStringArray()          ## the tile each box sits on
    var n_refused_nan := 0        ## a corner with no surface height
    var n_refused_state := 0      ## a lot whose state has no drawing rule here
    var n_refused_off_domain := 0 ## a corner OUTSIDE the surface's domain
    ## ⚠ THE REFUSAL NAMES ITSELF, which §25 backlog 803's first row requires of
    ## a corner off the surface: it is to be refused BY NAMING, not merely tallied.
    ## A count alone says how many and never which, and the first thing anyone
    ## asks of a refusal is which box. Capped at 20 because an unbounded list in a
    ## suite log is a way of not being read; the COUNT above is never capped.
    var refused_off_domain_named: PackedStringArray = PackedStringArray()

    ## ⚠⚠⚠ A SUBSET OF `n_boxes`, NOT A FOURTH REFUSAL, AND THE DISTINCTION IS
    ## LOAD-BEARING. The three `n_refused_*` counters above are DISJOINT refusals
    ## that sum with `n_boxes()` to `derive()`'s `lots_seen` exactly -- a committed
    ## check asserts it. These two describe a PARTITION OF THE DRAWN BOXES: every
    ## box is on a fabric tile or on a feature-only one, and both are already
    ## counted in `n_boxes()`.
    ## ⚠ ADDING `n_boxes_on_feature_only_tiles` TO THAT ACCOUNTING SUM WOULD BREAK
    ## AN INVARIANT THAT HOLDS EXACTLY, and it would read as a dropped lot rather
    ## than as the double count it is. The names say `n_boxes_` and not
    ## `n_refused_` for exactly that reason.
    ##
    ## WHY THE TAG EXISTS: `MassingCity.plinth_spreads` measures only tiles with
    ## fabric -- the population `massing_readout.json`'s `lots` counts -- while
    ## this class measures every tile in `order`. Comparing the two distributions
    ## without the tag would be a superset against a subset, which is how a
    ## population difference gets read as a derivation one.
    var on_fabric_tile: PackedByteArray = PackedByteArray()  ## 1 per box, parallel to base_h
    var n_boxes_on_feature_only_tiles := 0
    var problems: Array = []

    func n_boxes() -> int:
        return base_h.size()


static func build(year: int, seed: int, era_starts: Dictionary, rows: Array,
        feature_rows: Array, route_rows: Array, centres: DressingCentres, clip: DemClip,
        cat: CatalogueContract, contract: Dictionary, mode: int, surface: Dictionary,
        origin_x: float, origin_y: float) -> Built:
    var out := Built.new()
    if centres == null or not centres.is_bound() or not centres.has_indices():
        out.problems.append("the centres are not bound, or carry no global `indices`")
        return out
    if not clip.present:
        out.problems.append("the DEM clip is not fetched, and it IS decision 2170's surface")
        return out
    var consts: Dictionary = contract.get("constants", {})
    var fixed: Dictionary = contract.get("fixed", {})
    var eras: Array = contract.get("eras", [])
    var ground_kind: Dictionary = contract.get("ground_kind", {})
    var lot_classes: Array = contract.get("lot_classes", [])
    var tile_m := int(consts.get("dressing.tile_m", 100))
    # ⚠⚠ `surface` IS READ AGAIN, AND FOR THE DOMAIN RATHER THAN FOR A HULL.
    # Step A left this parameter unread when the hull went, and decision 2226's
    # seam gives it a new and different job: the ground beyond the domain's edge
    # is `G* = (1 - w)·H + w·S`, so a corner's ground is `H` only where that
    # corner is IN the domain. This is the tile set the domain is the union of.
    var surface_idx := CitySurface.indices_of(surface, centres)
    var widths := {}
    for cls in ground_kind:
        widths[str(cls)] = int((cat.footprint_of(str(cls))).get("w_m", 0))
    var routes := MassingFold.routes_to(route_rows, year)
    var facts := MassingCity.route_facts_by_tile(routes, ground_kind, centres)
    var folded := DressingFold.fold(rows, year)
    var by_tile := MassingCity.index_rows(rows)
    var feats := MassingCity.features_to(feature_rows, year)
    var feat_of := {}
    var seats := {}
    for f: Dictionary in feats:
        for t in (f["tiles"] as Array):
            feat_of[MassingFold.tile_key(t)] = f
        var seat := MassingFold.seat_for_feature(f["tiles"], str(f["type"]), year, centres,
                cat, routes, ground_kind, widths, seed, tile_m)
        if seat.size() == 4:
            seats[str(f["feature_id"])] = seat

    # TWO PASSES, as `plinth_spreads` and `derive()` both do: a tile's lots
    # depend on its neighbours, so lots built with no neighbours are a DIFFERENT
    # SET OF BOXES rather than a rougher one.
    # ⚠ `SUB * MUL / tile_m` MUST BE EXACT, or a corner's lattice position would
    # be rounded and `kerb_box_max_m` would measure a point the box is not at.
    # 25200 / 100 = 252 at this contract. CHECKED, because the alternative is a
    # silent shift of every corner by up to half a fifth.
    if (CityGround.SUB * CityGround.MUL) % tile_m != 0:
        push_error(("the sub lattice %d at x%d does not divide the tile %d m, so a box "
                % [CityGround.SUB, CityGround.MUL, tile_m])
                + "corner has no exact lattice position and kerb_box_max_m is refused")
        return out
    var states := {}
    var order: Array = []
    for k in folded:
        var key := str(k)
        var trows: Array = by_tile.get(key, [])
        if trows.is_empty():
            continue
        var tile: Array = (trows[0] as Dictionary)["tile"]
        var st := MassingCity.state_for(tile, key, year, folded[key], trows, facts, feat_of,
                seats, centres, cat.row_to_state)
        # ⚠⚠ EVERY FOLDED TILE'S STATE GOES IN, NOT ONLY THE ONES THAT PRODUCE
        # OUTPUT. See `_neighbours`' header: filtering here was the defect, and
        # a route-only tile is the case that exposed it.
        states[key] = st
        if st["feature"] != null or MassingFold.has_fabric(st, lot_classes):
            order.append(key)

    var zc := {}
    for k in order:
        var key := str(k)
        var st: Dictionary = states[key]
        # ⚠ ONE CALL, ON A STATE ALREADY IN HAND, AND HOISTED OUT OF THE LOT LOOP
        # because it is a property of the TILE and not of the box. `has_fabric`
        # returns false whenever the state carries a feature (its own first line),
        # so within `order` -- whose membership is `feature != null or has_fabric`
        # -- this is exactly the complement of "feature-only", and the two
        # readings cannot drift apart.
        var on_fabric := MassingFold.has_fabric(st, lot_classes)
        var lq: Array = []
        var lots: Array = MassingSlice.lots_for(st,
                MassingCity._neighbours(key, states, centres), seed,
                consts, fixed, eras, era_starts, ground_kind, widths, lot_classes,
                cat.row_to_state, lq)
        if lots.is_empty():
            continue
        var gi := centres.index_of(key)
        var ox := centres.origin_m[0] + float(gi.x * tile_m)
        var oy := centres.origin_m[1] + float(gi.y * tile_m)
        for l in lots:
            var lot: Dictionary = l
            # ⚠ A STATE WITH NO DRAWING RULE IS REFUSED, NOT DRAWN AS STANDING.
            # Every lot in all three check files reads `standing` -- 6,606 of
            # them -- because `damage_states` has no source until GA-6. So any
            # other state is UNEXERCISED here, and drawing it as a standing box
            # would invent a rule rather than lack one.
            if str(lot.get("state", "")) != "standing":
                out.n_refused_state += 1
                continue
            var box: Array = lot["box"]
            var lo := INF
            var hi := -INF
            var nan_corner := false
            var off_domain := false
            # per-box, so a refused box contributes nothing: the arrays are
            # appended only once the box is accepted, below.
            var c_h := PackedFloat64Array()
            var c_lu5 := PackedInt64Array()
            var c_lv5 := PackedInt64Array()
            for corner in [[0, 1], [2, 1], [0, 3], [2, 3]]:
                var ca: Array = corner
                var cx := ox + float(int(box[int(ca[0])]))
                var cy := oy + float(int(box[int(ca[1])]))
                # ⚠⚠ THE DOMAIN IS TESTED BEFORE THE HEIGHT, AND THE ORDER IS WHAT
                # KEEPS THE TWO COUNTERS DISJOINT. A corner can be both off the
                # domain and over a clip hole. Giving the off-domain refusal
                # precedence means `n_boxes` plus the three refusals sum to
                # `lots_seen` exactly, with no box counted twice -- and an
                # accounting whose terms overlap reads as a dropped lot rather
                # than as a defect.
                #
                # ⚠ `reach` IS 1: ENOUGH FOR THE DECISION, NOT FOR A DISTANCE.
                # `distance_to_domain` returns 0.0 the moment the point lies in or
                # ON a surface tile's closed square, so one ring of tiles settles
                # whether `s = 0`. It does NOT settle how far out an off-domain
                # corner lies, which would need a wider search. That is why this
                # refusal NAMES the box and reports no distance: a capped distance
                # printed as a distance is a wrong figure.
                if SeamBlend.distance_to_domain(cx, cy, centres.origin_m[0],
                        centres.origin_m[1], tile_m, surface_idx, 1) > 0.0:
                    off_domain = true
                    break
                var q: Array = []
                # ⚠ `CitySurface.h_at`, NOT `surface_height_strict`. Decision 2226
                # withdraws the hull: `H` is bilinear between the centres of ANY
                # lattice tiles, so a corner over a non-surface tile has a height
                # and the 39,224 boxes the hull refused are measured. `mode` is
                # unread for the height; `surface` IS read, above, for the domain.
                var zz := CitySurface.h_at(cx, cy, centres.origin_m[0], centres.origin_m[1],
                        tile_m, clip, zc, q)
                if is_nan(zz):
                    nan_corner = true
                    break
                lo = minf(lo, zz)
                hi = maxf(hi, zz)
                c_h.append(zz)
                c_lu5.append(gi.x * CityGround.SUB * CityGround.MUL
                        + int(box[int(ca[0])]) * (CityGround.SUB * CityGround.MUL / tile_m)
                        - CityGround.SUB * CityGround.MUL / 2)
                c_lv5.append(gi.y * CityGround.SUB * CityGround.MUL
                        + int(box[int(ca[1])]) * (CityGround.SUB * CityGround.MUL / tile_m)
                        - CityGround.SUB * CityGround.MUL / 2)
            if off_domain:
                # ⚠⚠ NOT DRAWN, AND SPECIFICALLY NOT DRAWN AGAINST `H` EITHER.
                # Where a corner is outside the domain the ground is `G*`, and
                # `G*` needs the `S` that §25 backlog 807 holds -- so a height
                # here would be a construal of design's open question wearing the
                # look of a measurement. `H` at such a corner is a defined number
                # and the WRONG one, which is the dangerous kind.
                out.n_refused_off_domain += 1
                if out.refused_off_domain_named.size() < 20:
                    out.refused_off_domain_named.append("%s[%d,%d,%d,%d]"
                            % [key, int(box[0]), int(box[1]), int(box[2]), int(box[3])])
                continue
            if nan_corner:
                out.n_refused_nan += 1
                continue
            # THE READING: the base is the HIGHEST corner's ground.
            var base := hi
            var h := float(int(lot.get("height_dm", 0))) / 10.0
            out.base_h.append(base)
            out.top_h.append(base + h)
            out.spread.append(hi - lo)
            out.min_plinth.append(base - hi)   # zero at the highest corner, by construction
            out.corner_h.append_array(c_h)
            out.corner_lu5.append_array(c_lu5)
            out.corner_lv5.append_array(c_lv5)
            out.box_xz.append_array([
                ox + float(int(box[0])) - origin_x, oy + float(int(box[1])) - origin_y,
                ox + float(int(box[2])) - origin_x, oy + float(int(box[3])) - origin_y])
            out.keys.append(key)
            out.on_fabric_tile.append(1 if on_fabric else 0)
            if not on_fabric:
                out.n_boxes_on_feature_only_tiles += 1
    return out


## `kerb_box_max_m` AND `kerb_box_n` BY HEADING 2.7's RULE.
##
## Over the four base corners of every standing or roofless box, the largest
## `max(0, plinth's lowest point at the corner - G at the corner)`, with
## `kerb_box_n` THE NUMBER OF CORNERS -- four per box, not the box count.
##
## ⚠⚠ `G` IS THE BUILT MESH, NOT `H`, AND I HAD THIS WRONG TWICE. Heading 2
## defines the ground geometry as the triangles the client builds and says `G` is
## the height of THAT geometry at a point; 2.7's clause about `G* = H` inside the
## domain says which SPECIFIED ground governs, so no `S` is needed, and does not
## replace the built geometry's height with `H`. The plinth's bottom is where this
## client's model puts it, which is `H` at the corner. So the reading is
## `max(0, H(corner) - mesh(corner))`, bounded by the cut error and therefore
## expected UNDER the kerb rather than at zero -- design's table predicts 0 and
## will read wrong by up to that error, which goes to design as information.
##
## ⚠ WHAT THIS MEASURES AND WHAT 813 OWES. The declaration is of the model as
## BUILT today. If 813 draws each plinth's bottom down to the mesh, or below it,
## at every corner, the drawn open air is 0 -- but that is 813's to do or to
## re-measure, exactly as the ground is. What is declared is what is built.
##
## A corner the mesh does not cover is REFUSED AND NAMED, never read as zero: the
## cut mesh covers the domain and every base corner is in the domain, so a miss
## is a finding about the mesh and not a sound box.
static func kerb_box(built: Built, ground: CityGround.Built) -> Dictionary:
    var by_cell := CityGround.domain_tris_by_cell(ground)
    var worst := 0.0
    var n := 0
    var refused := 0
    var named := PackedStringArray()
    var worst_at := ""
    for i: int in built.n_boxes():
        for c: int in 4:
            var k := i * 4 + c
            if k >= built.corner_h.size():
                break
            var g := CityGround.mesh_height_at_lat(ground, by_cell,
                    int(built.corner_lu5[k]), int(built.corner_lv5[k]))
            if is_nan(g):
                refused += 1
                if named.size() < 20:
                    named.append("box %d corner %d at lat5 (%d, %d) on tile %s"
                            % [i, c, int(built.corner_lu5[k]), int(built.corner_lv5[k]),
                               built.keys[i] if i < built.keys.size() else "?"])
                continue
            n += 1
            var air := maxf(0.0, float(built.corner_h[k]) - g)
            if air > worst:
                worst = air
                worst_at = "box %d corner %d on tile %s" % [i, c,
                        built.keys[i] if i < built.keys.size() else "?"]
    return {"max_m": worst, "n": n, "refused": refused, "named": named,
            "worst_at": worst_at}


## The predicted frame cost from the committed fit, REPORTED and never asserted
## to fit. `measurements/render_cost.json`, `multimesh|high` `frame_p50`.
##
## ⚠ ITS OWN CAVEATS TRAVEL WITH IT: that artefact states "every instance is in
## frustum by construction. A real view culls, so these are the costs of a cell
## wholly in view", and "the coefficient is per machine and per renderer.
## Nothing here extrapolates." So this is a worst case on one machine, and the
## real figure is the one measured at the owner's look.
static func predicted_frame_ms(n_instances: int) -> float:
    return 0.453938340589673 + 0.000399576574337409 * float(n_instances)
