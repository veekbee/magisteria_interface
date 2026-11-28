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
## Instead the two paths stay separate and the suite asserts they AGREE -- the
## box count against `derive()`'s own `lots_seen`, and the whole spread
## distribution against `plinth_spreads` -- which guards this path AND gives
## item 4's figures the second opinion they did not have.

class Built extends RefCounted:
    var base_h: PackedFloat64Array = PackedFloat64Array()      ## box base, world metres
    var top_h: PackedFloat64Array = PackedFloat64Array()       ## base + the box's own height
    var spread: PackedFloat64Array = PackedFloat64Array()      ## max - min of the four corners
    var min_plinth: PackedFloat64Array = PackedFloat64Array()  ## the smallest of the four
    var box_xz: PackedFloat64Array = PackedFloat64Array()      ## x0,z0,x1,z1 LOCAL, four per box
    var keys: PackedStringArray = PackedStringArray()          ## the tile each box sits on
    var n_refused_nan := 0        ## a corner with no surface height
    var n_refused_state := 0      ## a lot whose state has no drawing rule here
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
            for corner in [[0, 1], [2, 1], [0, 3], [2, 3]]:
                var ca: Array = corner
                var cx := ox + float(int(box[int(ca[0])]))
                var cy := oy + float(int(box[int(ca[1])]))
                var q: Array = []
                # ⚠ `CitySurface.h_at`, NOT `surface_height_strict`. Decision 2226
                # withdraws the hull: `H` is bilinear between the centres of ANY
                # lattice tiles, so a corner over a non-surface tile has a height
                # and the 39,224 boxes the hull refused are measured. The `mode`
                # and `surface` parameters are now unread for the height and stay
                # only so the caller's signature does not change in this step.
                var zz := CitySurface.h_at(cx, cy, centres.origin_m[0], centres.origin_m[1],
                        tile_m, clip, zc, q)
                if is_nan(zz):
                    nan_corner = true
                    break
                lo = minf(lo, zz)
                hi = maxf(hi, zz)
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
            out.box_xz.append_array([
                ox + float(int(box[0])) - origin_x, oy + float(int(box[1])) - origin_y,
                ox + float(int(box[2])) - origin_x, oy + float(int(box[3])) - origin_y])
            out.keys.append(key)
    return out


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
