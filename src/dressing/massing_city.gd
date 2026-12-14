class_name MassingCity
extends RefCounted

## THE WHOLE-CITY LAYER — GA-4 item 3e, decision 2170's condition 3.
##
## Everything beneath this is per-tile and compared against the reference's
## check tiles. This file derives over EVERY tile of a dressing instead of the
## sampled 1,088, and produces the three figures condition 3 declares:
## `n_tiles_derived`, `box_on_street` and `street_through_footprint`.
##
## ⚠⚠ WHAT THIS LAYER PROVES, AND WHAT IT DOES NOT. `n_tiles_derived` agreeing
## with the reference proves the derivation REACHED every tile. It says nothing
## about whether what it derived there is RIGHT — that is the digest's claim, on
## 1,088 sampled tiles, and the two are different evidence. This lane has
## already spent a true narrower claim on a wider one three times in this item,
## so the two are reported separately and never summed into one verdict.
##
## ⚠ A DERIVED TILE IS A FABRIC TILE **OR** A FEATURE TILE, and the second half
## is the one that is easy to lose. The contract's feature paragraph says a
## feature tile NEVER holds a `built` row (`place_at` refuses a tile that is not
## open), so the two sets are disjoint — measured at exactly 0 overlap on every
## declared year. A count bounded by the tiles carrying a `built` row is
## therefore not an upper bound (the derived count exceeds it at 1890, 1940 and
## 1990) and not a lower one either (it falls below at 2039). This lane wrote
## that bound into a plan and the manager struck it; the note is here because
## the mistake is re-makeable by anyone who counts the set that is easy to count.


## Every route fact for every tile, in ONE pass over the routes.
##
## ⚠ THIS IS AN INDEX OF A VERIFIED FUNCTION AND NOT A SECOND IMPLEMENTATION OF
## ITS RULE. `MassingFold.route_facts` is verified against the oracle on all
## 2,650 states -- the pre-flip population, dated in `MassingFold`'s header,
## which also names what re-asserts it every gate run -- and it scans every
## route for ONE tile. Calling it per tile over a whole city is 11 routes x ~139
## tiles x ~17,000 tiles — about 26 million inner visits at 2039 — so the loop
## is inverted here: each route is walked once and its facts are pushed into the
## tiles it holds.
##
## THE PER-(ROUTE, POSITION) LOGIC BELOW IS A TRANSCRIPTION OF THAT FUNCTION'S,
## AND A TRANSCRIPTION IS EXACTLY WHAT WENT WRONG AT ITEM 3c: the Python script
## this lane was CHECKING WITH had reimplemented `streets_for`'s axis decision
## differently, and a check that disagrees with the code it checks is worse than
## no check. So this index is ASSERTED AGAINST `route_facts` TILE BY TILE over
## every oracle state, rather than trusted because it was written carefully.
static func route_facts_by_tile(routes_by_year: Array, ground_kind: Dictionary,
        centres: DressingCentres) -> Dictionary:
    var out := {}
    var use_idx := centres != null and centres.has_indices()
    for r: Dictionary in routes_by_year:
        var tiles: Array = r["tiles"]
        var cls := str(r["class"])
        var is_street := MassingFold.kind_of(cls, ground_kind) == "street"
        for at in range(tiles.size()):
            var key := MassingFold.tile_key(tiles[at])
            if not out.has(key):
                out[key] = {"classes": {}, "through": false, "corners": {},
                        "boundary": false}
            var f: Dictionary = out[key]
            (f["classes"] as Dictionary)[cls] = true
            if is_street and at > 0 and at < tiles.size() - 1:
                f["through"] = true
            var here: Array = tiles[at]
            for other in [at - 1, at + 1]:
                if other < 0 or other >= tiles.size():
                    continue
                var there: Array = tiles[other]
                var dx := 0
                var dy := 0
                if use_idx:
                    var a := centres.index_of(key)
                    var b := centres.index_of(MassingFold.tile_key(there))
                    if a.x < 0 or b.x < 0:
                        f["boundary"] = true
                        continue
                    dx = b.x - a.x
                    dy = b.y - a.y
                elif int(there[0]) != int(here[0]):
                    f["boundary"] = true
                    continue
                else:
                    dx = int(there[2]) - int(here[2])
                    dy = int(there[1]) - int(here[1])
                if absi(dx) == 1 and absi(dy) == 1:
                    (f["corners"] as Dictionary)["%d,%d" % [dx, dy]] = [dx, dy]
    # SORTED INTO THE SAME CANONICAL SHAPE `route_facts` RETURNS, because the
    # comparison against it is by value and `route_classes` order reaches the
    # band's class choice and the lot keys through `born_class`.
    var done := {}
    for key in out:
        var f: Dictionary = out[key]
        var cl: Array = (f["classes"] as Dictionary).keys()
        cl.sort()
        var cs: Array = (f["corners"] as Dictionary).values()
        cs.sort_custom(MassingFold._corner_before)
        done[key] = {"route_classes": cl, "street_through": bool(f["through"]),
                "route_corners": cs, "corners_undeterminable": bool(f["boundary"])}
    return done


## The features placed by `year`, from `features.jsonl`'s rows.
##
## Each row carries the feature's WHOLE TILE SET, which is what the seat needs:
## a feature's rectangle is centred on its set's centroid with its long side
## along the set's longer extent, so it cannot be seated from one tile. 12 of
## the ground city's 26 features span several patches.
static func features_to(feature_rows: Array, year: int) -> Array:
    var out: Array = []
    for f: Dictionary in feature_rows:
        if int(f["calendar_year"]) <= year:
            out.append(f)
    return out


## `tile_key` -> the rows that touch that tile, so the fold is not a scan.
##
## Indexed once: scanning a city's rows once per tile would be billions of row
## visits over a whole city, which is not a run anybody repeats. Re-measured
## 2026-12-13: 75,018 rows x 48,051 distinct tiles = 3.60 billion for
## `ga-1503010406`, and 72,471 x 48,155 = 3.49 billion for `da6-compact`.
##
## ⚠ DATED BECAUSE IT MOVED, AND A PRODUCT DATES FASTER THAN ITS PARTS. This
## read "70,586 rows ... 3.4 BILLION", which was `ga-1503010406` before §25
## backlog 877 regrew it on catalogue v4. BOTH multiplicands move -- the rows
## with a regrow and the tile count with them -- so the headline figure is stale
## whenever either is, while still reading like a settled order of magnitude.
## The argument it supports is unchanged. §25 backlog 884.
static func index_rows(rows: Array) -> Dictionary:
    var by_tile := {}
    for r: Dictionary in rows:
        var k := MassingFold.tile_key(r["tile"])
        if not by_tile.has(k):
            by_tile[k] = []
        (by_tile[k] as Array).append(r)
    return by_tile


## One tile's massing input state, for an ARBITRARY tile rather than read from
## an oracle entry — which is the whole of what 3e adds under the slice.
##
## ⚠⚠ IT BUILDS ON `DressingFold.fold` AND DOES NOT RE-DERIVE WHAT THAT HOLDS.
## That fold is a whole-city, one-pass fold already verified at 0 of 147,011
## tiles differing across four years, and it already produces `class`, `zone`,
## `storeys`, `feature`, `born` and `born_class` — calling `MassingFold.born_for`
## for the last two rather than copying the rule. An earlier draft of this file
## re-derived all six from the rows, and ⚠ A PYTHON SCRIPT WRITTEN TO CHECK THAT
## DRAFT DROPPED decision 2176 heading 4.1's CLAUSE — `born` also advances on a
## `densified` row whose storeys differ — and reported `born` differing on 15 of
## 1,088 states. THE RULE WAS RIGHT AND MY CHECK OF IT WAS WRONG, for the third
## time in this item (3c's axis, 3d's two prose figures, this). The conclusion is
## not "write the check more carefully": it is that a second derivation of a rule
## already verified inside this client earns nothing and costs a clause.
##
## So what is NEW here is the four massing-specific fields and the ASSEMBLY —
## positions, route facts, the condition rows and the feature's seat — and the
## assembly is what a whole-city run can get wrong while every rule stays right.
## Each of those four is itself a verified rule, each count taken over the
## pre-flip population `MassingFold`'s header dates: the centres' indices
## (0 of 2,650 disagreeing, two independent sources), `route_facts` (0 of 2,650),
## `condition_for`, and `seat_for_feature` (58 of 58 feature rects).
static func state_for(tile: Array, tile_k: String, year: int, folded: Dictionary,
        rows: Array, facts: Dictionary, feat_of: Dictionary, seats: Dictionary,
        centres: DressingCentres, row_to_state: Dictionary) -> Dictionary:
    var gi := centres.index_of(tile_k)
    var cond := MassingFold.condition_for(rows, year, row_to_state)
    var rf: Dictionary = facts.get(tile_k, {"route_classes": [], "street_through": false,
            "route_corners": [], "corners_undeterminable": false})
    var st := {
        "tile": tile,
        "gx": gi.x,
        "gy": gi.y,
        "class": folded.get("class"),
        "zone": folded.get("zone"),
        "storeys": int(folded.get("storeys", 0)),
        "born": folded.get("born"),
        "born_class": folded.get("born_class"),
        "feature": folded.get("feature"),
        "route_classes": rf["route_classes"],
        "street_through": rf["street_through"],
        "route_corners": rf["route_corners"],
        "damage": cond["damage"],
        "damage_year": cond["damage_year"],
        "decay": cond["decay"],
        "occupied": cond["occupied"],
        "feature_type": null,
        "feature_year": null,
        "feature_rect": null,
    }
    # `feature_type`, `feature_year` AND THE SEAT COME FROM `features.jsonl` AND
    # NOT FROM THE TILE'S OWN ROW. A feature's rectangle is a property of its
    # whole TILE SET — centred on the set's centroid, long side along the set's
    # longer extent — so it cannot be seated from one tile's row, and 12 of the
    # ground city's 26 features span several patches. The fold's `feature` field
    # is the id, which is what joins the two.
    if feat_of.has(tile_k):
        var f: Dictionary = feat_of[tile_k]
        st["feature_type"] = str(f["type"])
        st["feature_year"] = int(f["calendar_year"])
        var seat = seats.get(str(f["feature_id"]))
        if seat != null and (seat as Array).size() == 4:
            st["feature_rect"] = seat
    return st


## Is this box on a street? MANAGER CONSTRUAL, §25 backlog 796 — the seventh
## item on that list, and the rule is in the REFERENCE and not in the contract.
##
## The contract's single mention of `box_on_street` is the sentence saying it is
## **unchanged**, and `2176` 4.5 carries heading 2.8's table *as the prototype's
## and not restated*. So the rule is not in the artefact this client holds, and
## ⚠ NO PROXY WAS BUILT FOR IT. "A box overlapping a street band" is the obvious
## guess, and the obvious guess is precisely what `available_from` and
## `damage_states` were refused for in this tree. It was asked for and ruled.
##
## As ruled: a lot counts when its `box` has POSITIVE-AREA overlap with any
## `rect` in its OWN tile's output `streets` — strict on all four sides, so
## boxes that merely touch a band's edge do not count. The strictness matters
## here for the same reason it matters at `min_area_pm`: a setback computed to
## land exactly on a band's edge is the common case, not the rare one.
static func box_on_street(box: Array, streets: Array) -> bool:
    for s in streets:
        var rect: Array = (s as Dictionary)["rect"]
        if int(box[0]) < int(rect[2]) and int(rect[0]) < int(box[2]) \
                and int(box[1]) < int(rect[3]) and int(rect[1]) < int(box[3]):
            return true
    return false


## Is this feature's seated rectangle under `min_area_pm` of its BOXED area?
##
## ⚠⚠ THE DENOMINATOR IS `boxed_m` AND NOT THE CATALOGUE PLAN -- decision 2227.
## It was the plan until version 5 of the contract, which measured a feature's
## share against area it could never have occupied: a plan overhanging its tile
## set was counted short for being in a small box rather than for being badly
## seated. The threshold is UNCHANGED at 500 per mille; only what it is 500 per
## mille OF has moved. Measured consequence on `da6-compact`:
## `street_through_footprint` 3 -> 2 at 1940, 1990 and 2039, and 0 at 1890 as
## before, which is the reference's own readout and not a prediction of mine.
##
## ⚠⚠ STRICT, AND CROSS-MULTIPLIED RATHER THAN DIVIDED. The contract counts the
## features left with LESS THAN `massing.feature.min_area_pm` of their BOXED
## area (`boxed_m`, decision 2227; it was the catalogue plan until contract
## version 5), and the reference's own comparison is
## `area * 1000 < pm * long * short`. `MassingFold.seated_pm` floors a division,
## and `floor(area * 1000 / plan) < pm` happens to agree with the strict form
## for every input — but only because `pm` is an integer, which is a property of
## today's contract and not of the rule. The form below needs no such argument.
##
## ⚠⚠ AND THE BOUNDARY DECIDES A WHOLE CLASS OF FEATURES, NOT AN EDGE CASE —
## WHICH IS WHY THE SET IS RE-MEASURED WHENEVER THE DENOMINATOR MOVES.
## Against the CATALOGUE PLAN, which this test used until decision 2227:
## TWO FEATURES seated at exactly 500 per mille -- one 400 x 400 in the
## catalogue, seated 200 x 400; the other 300 x 200, seated 100 x 300.
## (Their catalogue TYPES were named here until the leak guard could see them:
## simulation names in a public comment, decision 973. The measurement is the
## content and loses nothing without them.)
## Both are ONE AXIS HALVED, so ANY feature cut on its centre line landed
## exactly on the threshold. Read as `<=` the count would have been 2 at 1940
## and 4 at 1990 and 2039, and condition 3 would shut the owner's walk gate on a
## correct derivation. The reference is strict; §25 backlog 792 filed the
## generalisation — a gate should not turn on an equality at an authored
## threshold — as applying generically rather than once.
##
## ⚠ AGAINST `boxed_m` THAT ARITHMETIC NO LONGER DESCRIBES THESE TWO, AND THE
## OLD SENTENCE WOULD HAVE READ AS THOUGH IT DID. The reference's own readouts
## give both features `plan_fit_pm` 500 — half of each plan fits its box — so
## their seated area is 1000 per mille OF BOXED, not 500, and they leave the
## knife edge entirely. ⚠⚠ THAT IS DERIVED FROM THE REFERENCE AND NOT YET FROM
## THIS CLIENT: `test_the_exactly_on_threshold_features_are_measured_not_assumed`
## measures the set from this derivation and names it, so whether 2227 EMPTIES
## the boundary set or merely moves it is read rather than argued. The strict
## comparison stays either way — a set that is empty today is not a rule.
static func under_min_area(rect, boxed_w: int, boxed_l: int, min_area_pm: int) -> bool:
    var boxed := boxed_w * boxed_l
    if boxed <= 0:
        return false
    # NO SEAT AT ALL IS NOT A SMALL SEAT. A type with no catalogue row has no
    # rectangle to seat (contract `algorithm["6.3"]`: `rect` is null where the type
    # has no catalogue area row), so there is no area to compare and the
    # feature is not counted here. Counting it would report a generator defect
    # for a catalogue gap, which is a different finding with a different owner.
    if rect == null or (rect as Array).size() != 4:
        return false
    var r: Array = rect
    var area := (int(r[2]) - int(r[0])) * (int(r[3]) - int(r[1]))
    return area * 1000 < min_area_pm * boxed


## Condition 3's client half for one dressing at one year.
##
## Returns `n_tiles_derived`, the two counts, and the problems the slice raised.
## ⚠ IT RETURNS NO VERDICT. Whether the counts satisfy condition 3 is decision
## 2170's conjunction over a settlement's years, and item 5 publishes it; and a
## NON-ZERO count here is this client working correctly — the condition catches
## a GENERATOR defect, and the dispatch sends such a finding to the manager and
## a magisteria lane rather than making it this client's to fix.
## ⚠ `seed` AND `era_starts` ARE PARAMETERS AND NOT READ OFF THE CONTRACT. They
## are the DRESSING's, carried in its manifest and in each check file, and an
## earlier draft of this function reached for two underscore-prefixed keys on
## the contract that no artefact has. That would have silently taken a seed of 0
## and an empty era map: every hash in the slice wrong, and `era_at` returning
## "" so every tile refused. Both are required arguments so a caller cannot omit
## them, and `seed` is typed `int` for `h48`'s reason -- a JSON float in the hash
## preimage changes every draw and still looks like a plausible 48-bit integer.
static func derive(year: int, seed: int, era_starts: Dictionary, rows: Array,
        feature_rows: Array, route_rows: Array,
        centres: DressingCentres, cat: CatalogueContract, contract: Dictionary,
        problems: Array) -> Dictionary:
    var consts: Dictionary = contract.get("constants", {})
    var fixed: Dictionary = contract.get("fixed", {})
    var eras: Array = contract.get("eras", [])
    var ground_kind: Dictionary = contract.get("ground_kind", {})
    var lot_classes: Array = contract.get("lot_classes", [])
    var tile_m := int(consts.get("dressing.tile_m", 100))
    var min_area_pm := int(consts.get("massing.feature.min_area_pm", 500))
    var widths := {}
    for cls in ground_kind:
        widths[str(cls)] = int((cat.footprint_of(str(cls))).get("w_m", 0))

    var routes := MassingFold.routes_to(route_rows, year)
    var facts := route_facts_by_tile(routes, ground_kind, centres)
    var feats := features_to(feature_rows, year)

    # THE SEAT ONCE PER FEATURE, not once per tile: a feature's rectangle is a
    # property of its whole tile set, and 12 of the ground city's 26 features
    # span several patches.
    var seats := {}
    var feat_of := {}
    var through_footprint := 0
    for f: Dictionary in feats:
        var fid := str(f["feature_id"])
        var ftype := str(f["type"])
        # ⚠⚠ THE REAL SEED, AND A LITERAL `0` HERE WAS A DEFECT 3e FOUND IN ITS
        # OWN CODE. `seat_for_feature` calls `band()`, and the band's axis on a
        # tile with ground on both axes is `h48("massing.axis", tile) & 1` -- so
        # a seed of 0 puts the band on the wrong axis, which moves the slide and
        # the clip, which moves the seated rectangle. It cost three features on
        # da6-compact and the count came out 2 where the oracle's own rects give
        # 3. `derive_city.gd` REFUSES a manifest seed of 0 by name; that guard
        # sits at the entry and did nothing for a literal written in here.
        var seat := MassingFold.seat_for_feature(f["tiles"], ftype, year, centres,
                cat, routes, ground_kind, widths, seed, tile_m)
        if seat.size() == 4:
            seats[fid] = seat
        for t in (f["tiles"] as Array):
            feat_of[MassingFold.tile_key(t)] = f
        var foot := cat.footprint_of(ftype)
        var pw := int(foot.get("w_m", 0))
        var pl := int(foot.get("l_m", 0)) if foot.get("l_m") != null else 0
        # ⚠ THE BOX FROM THE ONE DEFINITION, and the denominator from the one
        # clamp -- decision 2227. `box_of_tiles` returns [] for a tile set with
        # a tile the lattice cannot place, and an empty box gives a zero
        # denominator, which `under_min_area` refuses rather than divides by.
        var fbox := MassingFold.box_of_tiles(f["tiles"], centres, tile_m)
        var fboxed := [0, 0] if fbox.is_empty() else MassingFold.boxed_m(fbox, pw, pl)
        if under_min_area(seats.get(fid), int(fboxed[0]), int(fboxed[1]), min_area_pm):
            through_footprint += 1

    # THE WHOLE-CITY FOLD, ONCE, BY THE VERIFIED FOLD — not re-derived here.
    var folded := DressingFold.fold(rows, year)
    var by_tile := index_rows(rows)
    var n_derived := 0
    var on_street := 0
    var n_lots := 0
    var n_lots_fabric := 0
    var n_streets := 0
    var states := {}
    var order: Array = []
    # PASS ONE: every tile's state, so a neighbour can be looked up rather than
    # re-folded. A tile is DERIVED when it carries a feature or has fabric.
    #
    # ⚠ BOTH HALVES, AND THE SECOND IS THE ONE THAT IS EASY TO LOSE. A feature
    # tile holds no `built` row at all, so a loop over fabric alone would miss
    # 38 of this city's 82 derived tiles at 1890 and 504 of 16,737 at 2039.
    for k in folded:
        var key := str(k)
        var trows: Array = by_tile.get(key, [])
        if trows.is_empty():
            continue
        var tile: Array = (trows[0] as Dictionary)["tile"]
        var st := state_for(tile, key, year, folded[key], trows, facts, feat_of,
                seats, centres, cat.row_to_state)
        # ⚠⚠ EVERY FOLDED TILE'S STATE GOES IN, NOT ONLY THE ONES THAT PRODUCE
        # OUTPUT. See `_neighbours`' header: filtering here was the defect, and
        # a route-only tile is the case that exposed it.
        states[key] = st
        if st["feature"] != null or MassingFold.has_fabric(st, lot_classes):
            order.append(key)
    # PASS TWO: the outputs, with each tile's four neighbours from pass one.
    for k in order:
        var key := str(k)
        var st: Dictionary = states[key]
        n_derived += 1
        var nbrs := _neighbours(key, states, centres)
        var out := MassingSlice.tile_output(st, nbrs, seed, consts, fixed, eras,
                era_starts, ground_kind, widths, lot_classes,
                cat.row_to_state, problems)
        n_lots += (out["lots"] as Array).size()
        # ⚠ FABRIC-ONLY, BESIDE THE TOTAL, BECAUSE THE READOUT COUNTS ONLY THIS.
        # `massing_readout.json`'s `lots` is taken over tiles whose input has NO
        # feature, while `lots_seen` above counts every derived tile. Comparing
        # `lots_seen` against the readout would be a superset against a subset,
        # which is how a population difference gets mistaken for a derivation
        # one -- and it nearly was.
        if st["feature"] == null:
            n_lots_fabric += (out["lots"] as Array).size()
        n_streets += (out["streets"] as Array).size()
        for l in (out["lots"] as Array):
            if box_on_street((l as Dictionary)["box"], out["streets"]):
                on_street += 1
    # ⚠ `lots_seen` AND `streets_seen` EXIST SO THAT `box_on_street == 0` MEANS
    # SOMETHING. Condition 3 wants that count at zero, and a count of zero is
    # also what a broken loop, an empty `lots` or an empty `streets` returns --
    # indistinguishable from the outside. The two totals are what separate "no
    # box overlaps a band" from "no box was examined", and the caller asserts
    # they are non-zero rather than trusting the zero above them. This is the
    # same instrument as the amplitude floor and the boundary-exclusion count,
    # and it was missing from the first run of this function.
    return {"n_tiles_derived": n_derived, "box_on_street": on_street,
            "street_through_footprint": through_footprint,
            "features_read": feats.size(), "lots_seen": n_lots,
            "lots_on_fabric": n_lots_fabric,
            "streets_seen": n_streets}


## The four neighbours of a tile, by the centres' lattice indices.
##
## ⚠ BY POSITION AND NOT BY TILE ID, which is what makes a patch boundary
## invisible rather than a special case — the same reason `route_facts` reads
## positions when it has them.
##
## ⚠⚠⚠ THE `states` THIS IS GIVEN MUST HOLD EVERY FOLDED TILE, NOT ONLY THE ONES
## THAT PRODUCE OUTPUT, AND GETTING THAT WRONG WAS A REAL DEFECT.
##
## This function is right as written: a neighbour absent from `states` reads as
## null, which is what the reference records for a tile it has no state for. The
## defect was that every CALLER built `states` from the derived tiles alone —
## feature or fabric — so a tile with a row and no fabric was invisible here.
##
## A ROUTE-ONLY TILE IS THE CASE THAT EXPOSED IT. Measured on
## `ga-1503010406` at 1890, tile `54449,11,9`'s southern neighbour reads
## `class = null, route_classes = ["road"], storeys = 0` — a road with no
## fabric, so `MassingFold.has_fabric` is false and it never entered `states`.
## But `MassingSlice.ground_geometry` reads a neighbour's `route_classes` to
## decide whether there is a street on that side, so this reported NO STREET
## where the reference reports a road. The lane draw then moved one box 6 m in
## y on that tile, and another 3 m narrower at 2039, and the whole-city lot
## totals parted from the reference's readout by −1 at 1890 and +7 at 2039.
## Found by comparing against the `neighbours` block the check files have
## always carried: 562 sides where the reference had a state and this client
## had none, over 1,088 entries.
##
## ⚠ AND THE REASONING THAT PUT IT THERE IS KEPT, BECAUSE IT WAS CAREFUL AND
## WRONG. The comment this replaces read: *"A neighbour that is not itself
## derived is absent rather than empty: the slice's `ground_geometry` reads a
## missing neighbour as 'no street side there', and an empty dictionary would
## read as a neighbour with no route classes, which is the same thing for the
## band and NOT the same thing for the lane draw's fabric-to-fabric halving."*
## Every clause of that is about absent versus EMPTY, and the question was
## whether the tile belonged in the set at all. I argued the fine distinction
## and never asked the coarse one. The reference's own derive takes its
## neighbours over every folded tile and produces outputs only for fabric or
## feature tiles; that is the shape, and this is now it.
static func _neighbours(key: String, states: Dictionary,
        centres: DressingCentres) -> Dictionary:
    var gi := centres.index_of(key)
    if gi.x < 0:
        return {}
    var out := {}
    for pair in [["N", 0, 1], ["S", 0, -1], ["E", 1, 0], ["W", -1, 0]]:
        var side := str((pair as Array)[0])
        var nk := centres.key_at(Vector2i(gi.x + int((pair as Array)[1]),
                gi.y + int((pair as Array)[2])))
        if nk != "" and states.has(nk):
            out[side] = states[nk]
    return out


## Every feature's seated rectangle and its share of plan area, printed.
##
## A DIAGNOSTIC AND NOT A MEASUREMENT, and it earns its place for one reason:
## `street_through_footprint` is a COUNT, and a count that disagrees with the
## reference by one names no feature. 3e's first whole-city run read 2 on
## da6-compact where the oracle's own `feature_rect`s give 3, and nothing in the
## output could say which of the three was missing.
static func dump_seats(year: int, seed: int, feature_rows: Array, route_rows: Array,
        centres: DressingCentres, cat: CatalogueContract, contract: Dictionary,
        label: String, dump_inputs: bool = false) -> void:
    var consts: Dictionary = contract.get("constants", {})
    var ground_kind: Dictionary = contract.get("ground_kind", {})
    var tile_m := int(consts.get("dressing.tile_m", 100))
    var min_area_pm := int(consts.get("massing.feature.min_area_pm", 500))
    var widths := {}
    for cls in ground_kind:
        widths[str(cls)] = int((cat.footprint_of(str(cls))).get("w_m", 0))
    var routes := MassingFold.routes_to(route_rows, year)
    for f: Dictionary in features_to(feature_rows, year):
        var ftype := str(f["type"])
        var foot := cat.footprint_of(ftype)
        var pw := int(foot.get("w_m", 0))
        var pl := 0 if foot.get("l_m") == null else int(foot.get("l_m"))
        var seat := MassingFold.seat_for_feature(f["tiles"], ftype, year, centres,
                cat, routes, ground_kind, widths, seed, tile_m)
        var plan := pw * pl
        var area := 0
        if seat.size() == 4:
            area = (int(seat[2]) - int(seat[0])) * (int(seat[3]) - int(seat[1]))
        var pm := 0 if plan <= 0 else (area * 1000) / plan
        # ⚠ BOTH SHARES ARE PRINTED, because 2227 changed which one decides.
        # `pm` is the share of the CATALOGUE plan -- the contract's `seated_pm`,
        # and what this count used to turn on. `boxed_pm` is the share of
        # `boxed_m`, which is what it turns on now. A diagnostic that printed
        # only the old one would describe a decision it no longer explains.
        var dbox := MassingFold.box_of_tiles(f["tiles"], centres, tile_m)
        var dboxed := [0, 0] if dbox.is_empty() else MassingFold.boxed_m(dbox, pw, pl)
        var boxed_area := int(dboxed[0]) * int(dboxed[1])
        var boxed_pm := 0 if boxed_area <= 0 else (area * 1000) / boxed_area
        var fit_pm := 0 if plan <= 0 else (boxed_area * 1000) / plan
        var counted := under_min_area(seat if seat.size() == 4 else null,
                int(dboxed[0]), int(dboxed[1]), min_area_pm)
        # ⚠⚠ THE SEAT'S OWN CONTRACT, TESTED WITHOUT AN ORACLE: the rectangle is
        # seated "clear of every band". So a seated rectangle that MEETS a band
        # is wrong on its own terms, whatever any reference says — and that is a
        # property this lane can check on any dressing, including ones with no
        # check tiles at all. 3e's whole-city run is the first thing to seat
        # features on a city where the slide fails and the CLIP runs.
        var bands: Array = []
        for t in (f["tiles"] as Array):
            var k := MassingFold.tile_key(t)
            var own: Array = []
            for r: Dictionary in routes:
                for rt in (r["tiles"] as Array):
                    if MassingFold.tile_key(rt) == k:
                        own.append(str(r["class"]))
            var b := MassingFold.band(own, {}, k, seed, ground_kind, widths, tile_m)
            if b.size() == 4:
                var gi := centres.index_of(k)
                if gi.x >= 0:
                    bands.append([int(b[0]) + gi.x * tile_m, int(b[1]) + gi.y * tile_m,
                            int(b[2]) + gi.x * tile_m, int(b[3]) + gi.y * tile_m])
        var meets := seat.size() == 4 and MassingFold.meets_band(seat, bands)
        # THE CLIP'S INPUTS, DUMPED SO THE NEW RULE CAN BE CHECKED IN PYTHON
        # WITHOUT REIMPLEMENTING THE VERIFIED STEPS ABOVE IT. Reimplementing a
        # verified rule to check it is what dropped decision 2176's `densified`
        # clause an hour ago and what diverged from `streets_for` at 3c; this
        # dumps `box` and the band list -- the clip's actual inputs -- and the
        # Python then tests ONLY the candidate set and the tie order.
        if dump_inputs:
            print("    INPUT %s|%s|%s|%d box=%s bands=%s"
                    % [label, ftype, str(f["feature_id"]), year,
                       str(seat_box(f["tiles"], centres, tile_m)),
                       str(seat_bands(f["tiles"], ftype, year, centres, cat, routes,
                               ground_kind, widths, seed, tile_m))])
        print("    seat %-14s %-22s tiles=%-3d plan=%-8d boxed=%-9s area=%-8d "
                % [label, ftype, (f["tiles"] as Array).size(), plan, str(dboxed), area]
                + "pm=%-5d boxed_pm=%-5d fit_pm=%-5d rect=%s %s%s"
                % [pm, boxed_pm, fit_pm, str(seat),
                   "COUNTED " if counted else "",
                   "⚠ MEETS A BAND" if meets else ""])


## The feature's bounding box in global metres -- the clip's first input.
##
## ⚠⚠ ONE DEFINITION, AND IT USED NOT TO BE. This function and the block inside
## `MassingFold.seat_for_feature` were two copies of min/max-over-the-tile-set,
## agreeing by inspection and by nothing else. That was cosmetic until decision
## 2227: the box now sets `boxed_m`, which is the DENOMINATOR of a count the
## settlement gate publishes, so a divergence between two copies would move a
## published figure rather than a printed one. Both now call `box_of_tiles`.
static func seat_box(tiles: Array, centres: DressingCentres, tile_m: int) -> Array:
    return MassingFold.box_of_tiles(tiles, centres, tile_m)


## The bands on the feature's tile set, in global metres -- the clip's second
## input, INCLUDING decision 2217's transport clause, which is why this is
## taken from the same path the seat uses rather than rebuilt.
static func seat_bands(tiles: Array, feature_type: String, year: int,
        centres: DressingCentres, cat: CatalogueContract, routes: Array,
        ground_kind: Dictionary, widths: Dictionary, seed: int, tile_m: int) -> Array:
    var is_transport := cat.class_of(feature_type) == "transport"
    var classes_at := MassingFold.classes_by_tile(routes)
    var out: Array = []
    for t in tiles:
        var k := MassingFold.tile_key(t)
        var own: Array = classes_at.get(k, [])
        var g := MassingFold.ground_of(own, ground_kind, widths)
        if g.is_empty() or g.has("unknown_width"):
            continue
        var kind := str(g["kind"])
        if is_transport:
            if kind == "corridor":
                continue
            if kind == "street" and not MassingFold.route_facts(routes, k,
                    ground_kind, centres)["street_through"]:
                continue
        var nbr := MassingFold._neighbour_kinds(k, centres, classes_at, ground_kind, widths)
        var b := MassingFold.band(own, nbr, k, seed, ground_kind, widths, tile_m)
        if b.is_empty() or b.has("unknown_width"):
            continue
        var gi := centres.index_of(k)
        var r: Array = b["rect"]
        out.append([int(r[0]) + gi.x * tile_m, int(r[1]) + gi.y * tile_m,
                int(r[2]) + gi.x * tile_m, int(r[3]) + gi.y * tile_m])
    return out


## THE SURFACE'S TILE SET AND ITS 4-NEIGHBOUR EDGES — GA-4 item 4's second half.
##
## Decision 2170's surface is the interpolant of the 100 m heights over **the
## tiles the massing fold builds on**, and the reference's `surface_edges` names
## that set exactly: a tile with **a class, a route or a feature** in the massing
## input. Their 4-neighbour pairs are taken **once each**.
##
## ⚠⚠ THIS NEEDS NO HEIGHTS, AND THAT IS WHY IT IS BUILT FIRST. The readout's
## `surface_grade.count` is the number of those edges, so the TILE SET is
## checkable against the reference **before any DEM is staged, vendored or
## sampled**. If the set is wrong no amount of correct sampling saves it, and the
## grade distribution would then disagree for a reason that had nothing to do
## with the sampler. Separating the structural claim from the numeric one is the
## whole of item 4's ordering.
##
## ⚠ THE SET IS WIDER THAN THE SLICE'S. `has_fabric` wants a LOT class and
## `storeys >= 1` and no feature; this wants `class` non-null **or** any route
## **or** any feature. So a route tile with no building is a surface tile and not
## a fabric tile, and the two counts must not be read as versions of each other:
## at 2039 the ground city has 16,737 DERIVED tiles and 17,498 SURFACE tiles.
static func surface_tiles(year: int, rows: Array, feature_rows: Array,
        route_rows: Array) -> Dictionary:
    var out := {}
    # (i) A CLASS. The fold's `class` and not `born_class`: a tile filtered down
    # the housing ladder still has ground to walk on, and `born_class` is the
    # class at birth rather than the one it carries now.
    var folded := DressingFold.fold(rows, year)
    for k in folded:
        if (folded[k] as Dictionary).get("class") != null:
            out[str(k)] = true
    # (ii) ANY ROUTE, of any class -- including an `overhead` one, which cuts
    # nothing in the slice but is still a tile the fold built on. The CLASS is
    # what this branches on and what the public vocabulary names; the catalogue
    # TYPE that happens to be overhead is the simulation's to name, not this
    # tree's (decision 973, §25 backlog 741), and naming it here bought nothing.
    for r: Dictionary in MassingFold.routes_to(route_rows, year):
        for t in (r["tiles"] as Array):
            out[MassingFold.tile_key(t)] = true
    # (iii) ANY FEATURE, whose whole tile set counts and not just the tiles its
    # seated rectangle reaches -- the yard is ground too.
    for f: Dictionary in features_to(feature_rows, year):
        for t in (f["tiles"] as Array):
            out[MassingFold.tile_key(t)] = true
    return out


## The surface's 4-neighbour edges, each pair ONCE.
##
## ⚠ EAST AND NORTH ONLY, WHICH IS WHAT "ONCE EACH" MEANS. Walking all four
## neighbours counts every pair twice and would double the count the readout
## declares; taking the two increasing directions visits each unordered pair
## exactly once and needs no set of seen pairs.
##
## ⚠ AND BY LATTICE INDEX, NOT BY TILE ID. Two tiles adjacent across a patch
## boundary have unrelated ids, and §25 backlog 794's positions are what make
## them neighbours -- the same reason `route_facts` reads positions when it has
## them. A tile with no index contributes no edge and is COUNTED as such, so the
## caller can refuse rather than quietly measure a smaller surface.
static func surface_edges(tiles: Dictionary, centres: DressingCentres) -> Dictionary:
    var pos := {}
    var missing := 0
    for k in tiles:
        var gi := centres.index_of(str(k))
        if gi.x < 0:
            missing += 1
            continue
        pos["%d,%d" % [gi.x, gi.y]] = true
    var edges := 0
    for key in pos:
        var parts := str(key).split(",")
        var gx := int(parts[0])
        var gy := int(parts[1])
        if pos.has("%d,%d" % [gx + 1, gy]):
            edges += 1
        if pos.has("%d,%d" % [gx, gy + 1]):
            edges += 1
    return {"edges": edges, "tiles": tiles.size(), "positioned": pos.size(),
            "without_index": missing}


## ⚠⚠ THE SURFACE GRADE DISTRIBUTION — the reference's statistic, §25 796.
##
## Per 4-neighbour surface edge, once each:
##   `grade = round(|z_a - z_b| / T, 6)` with T the tile size and z sampled at
##   each tile's CENTRE from the settlement's clip.
## Then: `count`, `distinct` over the ROUNDED values, and p10/p50/p90 by the
## LOWER NEAREST RANK, `sorted(v)[int(p * (n - 1))]`.
##
## ⚠ THE ROUNDING HAPPENS BEFORE BOTH THE QUANTILE AND `distinct`, and that is
## not an ordering detail: `distinct` over unrounded doubles would count almost
## every edge as its own value, and a quantile over unrounded values can land
## between two rounded ones. Rounding last would reproduce neither figure.
##
## ⚠⚠ AND EVERY EDGE IS IN, WITH NO EXCLUSION. A NaN endpoint produces a NaN
## grade and it ENTERS the list, because that is what the reference does and the
## edge count this client already matched is the count of EVERY edge.
##
## BUT A NaN IN THAT LIST MAKES THE REFERENCE'S OWN STATISTIC ILL-DEFINED: a sort
## has no defined order with NaN present, so the quantiles would depend on where
## the NaNs fell and `distinct` would count each as its own value. So the
## reference's distribution is only well defined when NO surface edge touches
## nodata. `nan_grades` is returned for exactly that reason and the caller
## asserts it is ZERO — a non-zero count is a finding against the statistic and
## NOT something to resolve here. ⚠ Excluding NaN to make the quantiles agree is
## the forbidden move: it would make the numbers match while hiding the defect.
static func surface_grades(tiles: Dictionary, centres: DressingCentres, clip: DemClip,
        tile_m: int, problems: Array) -> Dictionary:
    # The positioned surface tiles, by lattice index, so a neighbour is a lookup.
    var at := {}
    for k in tiles:
        var gi := centres.index_of(str(k))
        if gi.x >= 0:
            at["%d,%d" % [gi.x, gi.y]] = str(k)
    var grades: Array[float] = []
    var nan_grades := 0
    var refused := 0
    var heights := {}
    for key in at:
        var parts := str(key).split(",")
        var gx := int(parts[0])
        var gy := int(parts[1])
        # EAST AND NORTH ONLY, so each unordered pair is visited once.
        for step in [[1, 0], [0, 1]]:
            var nk := "%d,%d" % [gx + int((step as Array)[0]), gy + int((step as Array)[1])]
            if not at.has(nk):
                continue
            for side in [str(key), nk]:
                if not heights.has(side):
                    var tkey := str(at[side])
                    var c := centres.centre_of(tkey)
                    if c.size() < 2:
                        problems.append("tile %s has no centre, so its edges cannot be graded"
                                % tkey)
                        heights[side] = NAN
                    else:
                        var before := problems.size()
                        heights[side] = clip.sample(c[0], c[1], problems)
                        if problems.size() > before:
                            refused += 1
            var za := float(heights[str(key)])
            var zb := float(heights[nk])
            var g := snappedf(absf(za - zb) / float(tile_m), 0.000001)
            if is_nan(g):
                nan_grades += 1
            grades.append(g)
    grades.sort()
    var n := grades.size()
    var out := {"count": n, "nan_grades": nan_grades, "refused": refused,
            "distinct": 0, "p10": 0.0, "p50": 0.0, "p90": 0.0}
    if n == 0:
        return out
    var seen := {}
    for g in grades:
        seen[g] = true
    out["distinct"] = seen.size()
    # THE LOWER NEAREST RANK, which is `sorted(v)[int(p * (n - 1))]` and not an
    # interpolated percentile. At n = 1 every quantile is the single value.
    out["p10"] = grades[int(0.1 * float(n - 1))]
    out["p50"] = grades[int(0.5 * float(n - 1))]
    out["p90"] = grades[int(0.9 * float(n - 1))]
    return out


## THE SURFACE'S HEIGHT AT A POINT, over the quad of four surrounding tile
## CENTRES — decision 2170's surface, under one of its three readings.
##
## ⚠ `zc` IS A CACHE AND IT IS LOAD-BEARING FOR COST, not tidiness: a box has
## four corners, a tile has many boxes, and every corner needs four centre
## heights. Without the cache the clip would be sampled millions of times for a
## few thousand distinct centres.
static func surface_height(x: float, y: float, centres: DressingCentres, clip: DemClip,
        tile_m: int, mode: int, zc: Dictionary, problems: Array) -> float:
    var o := centres.origin_m
    if o.size() < 2:
        problems.append("the centres file carries no origin, so no surface can be placed")
        return NAN
    var fi := (x - o[0]) / float(tile_m) - 0.5
    var fj := (y - o[1]) / float(tile_m) - 0.5
    var i0 := int(floor(fi))
    var j0 := int(floor(fj))
    var u := fi - float(i0)
    var v := fj - float(j0)
    var h: Array[float] = []
    for d in [[0, 0], [1, 0], [0, 1], [1, 1]]:
        var gi := Vector2i(i0 + int((d as Array)[0]), j0 + int((d as Array)[1]))
        var key := "%d,%d" % [gi.x, gi.y]
        if not zc.has(key):
            # The centre's own position from the published relation, then the
            # clip. A tile with no key at that index is off the dressing, and its
            # height is NaN rather than a guess.
            var tkey := centres.key_at(gi)
            if tkey == "":
                zc[key] = NAN
            else:
                var c := centres.centre_of(tkey)
                zc[key] = NAN if c.size() < 2 else clip.sample(c[0], c[1], problems)
        h.append(float(zc[key]))
    return DemClip.quad_height(h[0], h[1], h[2], h[3], u, v, mode)


## ⚠⚠ THE PRE-REMEDY CORNER SPREAD PER BOX — A MEASUREMENT, NOT A GATE.
##
## `max corner − min corner` of the surface height over each box's base, under
## each of decision 2170's three readings of its own surface. Returned as a
## distribution and ASSERTED AGAINST NO THRESHOLD, because what the threshold
## means is the question this measurement exists to inform:
##
##   * 2170's kerb bound reads "... ≤ ground.kerb_m, ELSE THE BOX TAKES A
##     PLINTH", and never says whether the reported maximum is taken BEFORE or
##     AFTER that remedy. Before, the gate shuts on sloped ground — the grade
##     threshold 2170 itself rejected, reintroduced. After, every box over the
##     bound is plinthed and leaves no step, so the half is vacuous.
##   * And with `|d · taper|` identically zero along the outer edge by the
##     taper's own declaration, condition 2's OTHER half is vacuous already.
##
## So this lane measures and publishes nothing: the declaration is HELD until
## design rules, and `kerb_plinth_max_m` is written under neither reading.
## ⚠ `strict` CHOOSES THE DOMAIN, AND THE TWO ARE NOT THE SAME SURFACE.
## `false` evaluates wherever the lattice has a tile; `true` requires all four
## surrounding centres to be SURFACE tiles, which is decision 2170's own domain
## ("the interpolant over the tiles the massing fold builds on").
##
## ⚠⚠ STEP 1's COMMITTED 85.8% WAS TAKEN ON THE LAX DOMAIN. Its `off_surface`
## count caught only the points whose quad left the DRESSING, not those whose quad
## left the SURFACE, so it measured over a wider domain than 2170's. The parameter
## exists so the correction is a MEASUREMENT of both rather than my estimate of
## the difference — and the caller runs it both ways and prints both.
static func plinth_spreads(year: int, seed: int, era_starts: Dictionary, rows: Array,
        feature_rows: Array, route_rows: Array, centres: DressingCentres, clip: DemClip,
        cat: CatalogueContract, contract: Dictionary, mode: int, strict: bool,
        surface: Dictionary, problems: Array) -> Dictionary:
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
    var facts := route_facts_by_tile(routes, ground_kind, centres)
    var folded := DressingFold.fold(rows, year)
    var by_tile := index_rows(rows)
    var feats := features_to(feature_rows, year)
    var feat_of := {}
    var seats := {}
    for f: Dictionary in feats:
        for t in (f["tiles"] as Array):
            feat_of[MassingFold.tile_key(t)] = f
        var seat := MassingFold.seat_for_feature(f["tiles"], str(f["type"]), year, centres,
                cat, routes, ground_kind, widths, seed, tile_m)
        if seat.size() == 4:
            seats[str(f["feature_id"])] = seat
    # ⚠⚠ THE SEATS AND THE STATES ARE BUILT FIRST, SO THE LOTS GET REAL
    # NEIGHBOURS. A tile's lots depend on its neighbours through the lane draw
    # and the band's axis, so lots derived with no neighbours are a DIFFERENT
    # SET OF BOXES -- and a distribution over the wrong boxes is not a weaker
    # measurement, it is a measurement of something else.
    #
    # ⚠ I FIRST PASSED `{}` AND WROTE A COMMENT CALLING IT "adequate for a
    # distribution". It is not, and the label did not make it so. This is
    # design's evidence for whether a gate condition means anything; measuring
    # it over boxes this client would never derive would have been worse than
    # not measuring it. The two-pass shape is `derive()`'s own and costs a
    # second loop.
    var states := {}
    var order: Array = []
    for k in folded:
        var key := str(k)
        var trows: Array = by_tile.get(key, [])
        if trows.is_empty():
            continue
        var tile: Array = (trows[0] as Dictionary)["tile"]
        var st := state_for(tile, key, year, folded[key], trows, facts, feat_of, seats,
                centres, cat.row_to_state)
        # ⚠⚠ EVERY FOLDED TILE'S STATE GOES IN, NOT ONLY THE ONES THAT PRODUCE
        # OUTPUT. See `_neighbours`' header: filtering here was the defect, and
        # a route-only tile is the case that exposed it.
        states[key] = st
        if st["feature"] != null or MassingFold.has_fabric(st, lot_classes):
            order.append(key)
    var zc := {}
    var spreads: Array[float] = []
    var nan_boxes := 0
    for k in order:
        var key := str(k)
        var st: Dictionary = states[key]
        # ⚠⚠ FABRIC-ONLY, AND DELIBERATELY SO: THIS MEASURES THE READOUT'S OWN
        # POPULATION. `order` above admits a tile with a feature OR with fabric,
        # and this drops the feature ones again -- which looks like a mistake and
        # is not. `derive()`'s `n_lots_fabric` carries the identical distinction
        # with the reason: `massing_readout.json`'s `lots` is taken over tiles
        # whose input has NO feature, so a count over every derived tile is a
        # SUPERSET of what the readout reports, and comparing them "is how a
        # population difference gets mistaken for a derivation one -- and it
        # nearly was".
        #
        # ⚠ THE COMMENT WAS MISSING HERE UNTIL §25 BACKLOG 803 STEP C2, AND ITS
        # ABSENCE COST SOMETHING. Reading this filter with no stated reason, I
        # took `CityMassing.build`'s box count to be comparable with this one --
        # the superset-against-subset error the sibling comment warns about,
        # made because the warning was next door instead of here. The filter is
        # ruled deliberate; `git log -S` on this line returns only `cc6c772`,
        # the commit that introduced the function, so it has always been the
        # readout's population and no published figure is in question.
        #
        # ⚠ `has_fabric` RETURNS FALSE WHENEVER A FEATURE IS PRESENT (its own
        # first line), so within `order` this condition and `feature != null` are
        # the same test. They cannot diverge, which is why the two functions'
        # different-looking predicates describe one population and not two.
        if not MassingFold.has_fabric(st, lot_classes):
            continue
        # ⚠ `MassingSlice.lots_for`, QUALIFIED. An unqualified call resolves only
        # within this class, and the compile check named it in two seconds --
        # the same instrument that caught `PackedByteArray.sha256_text` and a
        # `\u0093` literal earlier today.
        #
        var lots: Array = MassingSlice.lots_for(st, _neighbours(key, states, centres),
                seed, consts, fixed, eras, era_starts, ground_kind, widths, lot_classes,
                cat.row_to_state, [])
        if lots.is_empty():
            continue
        var gi := centres.index_of(key)
        if gi.x < 0:
            continue
        var ox := centres.origin_m[0] + float(gi.x * tile_m)
        var oy := centres.origin_m[1] + float(gi.y * tile_m)
        for l in lots:
            var box: Array = (l as Dictionary)["box"]
            var lo := INF
            var hi := -INF
            var bad := false
            for corner in [[0, 1], [2, 1], [0, 3], [2, 3]]:
                var cx := ox + float(int(box[int((corner as Array)[0])]))
                var cy := oy + float(int(box[int((corner as Array)[1])]))
                var zz := 0.0
                if strict:
                    var q: Array = []
                    # ⚠ `CitySurface.h_at` -- decision 2226 withdraws the hull, so
                    # a box corner over a non-surface tile is measured rather than
                    # refused. `strict` now distinguishes only WHOSE ORIGIN the
                    # point is read against, not whether a hull applies.
                    zz = CitySurface.h_at(cx, cy, centres.origin_m[0], centres.origin_m[1],
                            tile_m, clip, zc, q)
                else:
                    zz = surface_height(cx, cy, centres, clip, tile_m, mode, zc, problems)
                if is_nan(zz):
                    bad = true
                    break
                lo = minf(lo, zz)
                hi = maxf(hi, zz)
            if bad:
                nan_boxes += 1
                continue
            spreads.append(hi - lo)
    spreads.sort()
    var n := spreads.size()
    var out := {"boxes": n, "nan_boxes": nan_boxes, "max": 0.0, "p50": 0.0, "p90": 0.0,
            "over_kerb": 0, "centres_sampled": zc.size()}
    if n == 0:
        return out
    out["max"] = spreads[n - 1]
    out["p50"] = spreads[int(0.5 * float(n - 1))]
    out["p90"] = spreads[int(0.9 * float(n - 1))]
    var kerb := float(consts.get("ground.kerb_m", 0.3))
    var over := 0
    for s in spreads:
        if s > kerb:
            over += 1
    out["over_kerb"] = over
    return out


## ⚠⚠ THE SURFACE, STRICTLY: ALL FOUR SURROUNDING CENTRES MUST BE SURFACE TILES.
##
## `surface_height` above asks `centres.key_at` whether a tile EXISTS at an index,
## and the centres file covers the whole dressing — 47,963 tiles for the ground
## city — not just the ~17,500 the surface spans. So it will happily take a
## height from the centre of a tile the massing fold never built on.
##
## ⚠ THAT IS A LAXER DOMAIN THAN DECISION 2170's SURFACE, WHICH IS THE INTERPOLANT
## "over the tiles the massing fold builds on". A point whose quad reaches a
## NON-SURFACE tile's centre is outside that surface, and the lax reading gives it
## a plausible height anyway.
##
## ⚠⚠ AND THE PLINTH MEASUREMENT ALREADY COMMITTED USED THE LAX READING. Its
## `off_surface` counts — 3.2% of the ground city's boxes, 4.2% of the town's —
## counted only the points whose quad left the DRESSING entirely, not those whose
## quad left the SURFACE. So the strict count is higher and step 1's domain was
## wider than 2170's. `surface_domain_gap` below measures by how much, so the
## figure is corrected by measurement rather than by my estimate of it.
##
## The set is irregular, so "inside the hull" cannot be a bounding box: it is the
## condition that all four surrounding centres are themselves surface tiles.
static func surface_height_strict(x: float, y: float, tiles: Dictionary,
        centres: DressingCentres, clip: DemClip, tile_m: int, mode: int,
        zc: Dictionary, problems: Array) -> float:
    var o := centres.origin_m
    if o.size() < 2:
        problems.append("the centres file carries no origin")
        return NAN
    var fi := (x - o[0]) / float(tile_m) - 0.5
    var fj := (y - o[1]) / float(tile_m) - 0.5
    var i0 := int(floor(fi))
    var j0 := int(floor(fj))
    var h: Array[float] = []
    for d in [[0, 0], [1, 0], [0, 1], [1, 1]]:
        var gi := Vector2i(i0 + int((d as Array)[0]), j0 + int((d as Array)[1]))
        var tkey := centres.key_at(gi)
        # ⚠ THE STRICT CONDITION: the tile must exist AND be a surface tile.
        if tkey == "" or not tiles.has(tkey):
            problems.append(("the point (%.1f, %.1f) has a quad corner at lattice (%d, %d), " +
                    "which is %s. Outside decision 2170's surface, which spans the tiles the " +
                    "massing fold builds on — so the surface is UNDEFINED here and is not " +
                    "extrapolated into.")
                    % [x, y, gi.x, gi.y,
                       "not a tile at all" if tkey == "" else "a tile the fold did not build on"])
            return NAN
        var key := "%d,%d" % [gi.x, gi.y]
        if not zc.has(key):
            var c := centres.centre_of(tkey)
            zc[key] = NAN if c.size() < 2 else clip.sample(c[0], c[1], problems)
        h.append(float(zc[key]))
    return DemClip.quad_height(h[0], h[1], h[2], h[3], u_of(fi, i0), u_of(fj, j0), mode)


## The fractional part of a quad coordinate. Named rather than inlined twice so
## the two axes cannot drift apart.
static func u_of(f: float, base: int) -> float:
    return f - float(base)
