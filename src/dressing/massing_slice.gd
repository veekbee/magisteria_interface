class_name MassingSlice
extends RefCounted

## THE MASSING SLICE — GA-4 item 3, the contract's heading 2.4. NOTHING HERE
## DRAWS, and nothing here reads a dressing: it takes one tile's input and its
## four neighbours' and returns that tile's output, which is the whole of what
## the contract declares the slice to be.
##
## BUILT FROM THE CONTRACT'S PUBLISHED TEXT AND NOT FROM THE REFERENCE'S CODE.
## W2's premise is that two INDEPENDENT implementations of one rule agree; a port
## would make every comparison a file against itself, which is the
## control-that-cannot-fail defect in its purest form and is what
## `DressingFold`'s own docstring refuses. The reference was read in this window
## only to settle where a layer boundary sits and, on the manager's instruction,
## for `era_at`'s tie rule — never for a geometry rule.
##
## ⚠ THE STANDING TEST FOR EVERY CHANGE MADE HERE, and it outranks a passing
## number: **a change that can be pointed to in the contract's text is a fix; a
## change that only makes the numbers agree and points to no clause is a
## FINDING, and stops.** That is the line between implementing a rule and
## FITTING a second implementation to the first, and the second is worthless
## however green it looks. Each of the three corrections that took `streets_for`
## from 81.2% to 100% traces to a clause: heading 2.4's own title, and two
## sentences of the storeys note's 4.3.
##
## WHAT IS BUILT: steps 1 and 2, checked against `out.streets` on all 1,088
## check entries of all three cities. Steps 3–8 and 10 are item 3c, step 9 and
## the canonical digest are 3d.

## Step 1 and step 2's output: the tile's streets, in the tile's frame.
##
## THE FOUR KINDS AND WHAT EACH MEANS, because the names do not say it:
##
##   `lane`      a hashed lane on one side, `class` null. `W / 2` from this tile
##               when BOTH tiles have fabric, the whole `W` when the other has
##               none — so the street at a town's edge is the town's. ALSO the
##               pair flanking a corridor.
##   `street`    this tile is itself a street-class route tile; the band runs
##               through its middle at the catalogue's width.
##   `corridor`  the same for a corridor class, and it is FLANKED BY A LANE EACH
##               SIDE because no box may stand on a right-of-way and the lots
##               front the lanes instead.
##   `internal`  a tile with NO street side at all gets a lane through its middle
##               on the hashed axis (decision 2159).
##
## ⚠ A CORRIDOR NEIGHBOUR DOES NOT MAKE A STREET SIDE AND A STREET NEIGHBOUR
## DOES. 4.3's table says it in terms, and reading the route-neighbour clause as
## covering every route kind suppressed the lane hash on every edge beside a
## railway — real lanes, silently lost. The asymmetry is the whole content of the
## distinction between the two ground kinds.
## `problems` IS REQUIRED AND NOT DEFAULTED. A default `Array` in GDScript is
## created once and SHARED by every call that omits it, so a defaulted
## out-parameter would accumulate one tile's refusals into the next tile's --
## the same trap Python's mutable default argument sets, and it would look like
## a cascade of failures from one bad tile.
static func streets_for(state: Dictionary, nbrs: Dictionary, seed: int,
        tile_m: int, lane_w: int, lane_p_pm: int, segment: int,
        ground_kind: Dictionary, widths: Dictionary, lot_classes: Array,
        problems: Array) -> Array:
    # THE FABRIC GATE, AND IT IS ABSOLUTE: heading 2.4 is the algorithm for one
    # tile WITH FABRIC, so a fabric-less tile produces nothing at all.
    if not MassingFold.has_fabric(state, lot_classes):
        return []
    # ⚠ THE SIDES, THE INSETS AND THE BAND ARE NOT DECIDED HERE ANY MORE. They
    # are `ground_geometry`'s, so that the lots read the same decisions rather
    # than a second copy of them. See its note for the defect that forced it.
    var geo := MassingSlice.ground_geometry(state, nbrs, seed, tile_m, lane_w,
            lane_p_pm, segment, ground_kind, widths, lot_classes)
    if geo.has("refused"):
        problems.append("route class `%s` has no catalogue width, so this tile's ground "
                % str(geo["refused"]) + "cannot be decided (§25 backlog 797)")
        return []
    var out: Array = []
    var insets: Dictionary = geo["insets"]
    for side in ["N", "S", "E", "W"]:
        var w := int(insets[side])
        if w > 0:
            out.append({"class": null, "kind": "lane",
                    "rect": MassingSlice._side_rect(str(side), w, tile_m)})
    var band: Dictionary = geo["band"]
    if not band.is_empty():
        out.append({"class": band["class"], "kind": band["kind"], "rect": band["rect"]})
        if str(band["kind"]) == "corridor":
            for lane in MassingSlice._flanks(band["rect"], bool(band["vertical"]),
                    lane_w, tile_m):
                out.append({"class": null, "kind": "lane", "rect": lane})
    elif bool(geo["internal"]):
        # DECISION 2159's LANE on the hashed axis; `ground_geometry` decided it.
        var off := (tile_m - lane_w) / 2
        out.append({"class": null, "kind": "internal",
                "rect": ([off, 0, off + lane_w, tile_m] if bool(geo["vertical"])
                        else [0, off, tile_m, off + lane_w])})
    return out


## One side's lane rectangle, in the tile's frame: x east, y north, 0..T.
##
## SO `N` IS AT THE TOP OF THE RANGE AND `S` AT THE BOTTOM, which is the one
## thing in this file that a reader coming from screen coordinates will get
## backwards. The frame is the contract's: y increases north.
static func _side_rect(side: String, w: int, tile_m: int) -> Array:
    if side == "N":
        return [0, tile_m - w, tile_m, tile_m]
    if side == "S":
        return [0, 0, tile_m, w]
    if side == "E":
        return [tile_m - w, 0, tile_m, tile_m]
    return [0, 0, w, tile_m]


## The pair of lanes flanking a corridor band, one each side of it.
##
## THEY ARE FULL LANE WIDTH AND NOT HALF, measured against the oracle: a 10 m
## rail band at `[45, 0, 55, 100]` is flanked by `[39, 0, 45, 100]` and
## `[55, 0, 61, 100]`, six metres each. The half-width rule belongs to a SHARED
## EDGE between two tiles; these two lanes are wholly inside one tile, so there
## is nobody to share them with.
static func _flanks(rect: Array, vertical: bool, lane_w: int, tile_m: int) -> Array:
    if vertical:
        return [[int(rect[0]) - lane_w, 0, int(rect[0]), tile_m],
                [int(rect[2]), 0, int(rect[2]) + lane_w, tile_m]]
    return [[0, int(rect[1]) - lane_w, tile_m, int(rect[1])],
            [0, int(rect[3]), tile_m, int(rect[3]) + lane_w]]


## ---- THE GROUND GEOMETRY: STEPS 1 AND 2's DECISIONS, FACTORED ONCE ----------
##
## ⚠ THIS EXISTS BECAUSE A VERIFICATION SCRIPT OF MINE DIVERGED FROM THIS FILE
## AND I TRUSTED THE SCRIPT. While checking the lots I reimplemented the axis
## decision in Python and got it wrong on a tile whose only route neighbour is a
## corridor -- `streets_for` had it right, which is why `out.streets` agrees on
## all 1,088 check entries, and the script I was CHECKING WITH disagreed with the
## code it was checking. For one window there were two implementations of one
## rule inside this lane, which is exactly what two independent implementations
## are worth across a repository boundary and worth nothing within one.
##
## SO THE LOTS DO NOT RE-DERIVE ANY OF THIS. The sides, the insets, the band and
## its axis are decided here, once, and both `streets_for` and `lots_for` read
## the result. Porting my script would have been quicker and would have carried
## the same defect class forward.
##
## WHAT IT RETURNS:
##   `insets`        per side, the metres a lane takes from THIS tile
##   `street_sides`  the sides that are street sides, by either clause
##   `band`          step 2's band through the middle, or {}
##   `internal`      whether a band runs through the tile at all
##   `vertical`      the band's axis, meaningful only when `internal`
##   `span`          the band's extent across its axis, flanks included
static func ground_geometry(state: Dictionary, nbrs: Dictionary, seed: int,
        tile_m: int, lane_w: int, lane_p_pm: int, segment: int,
        ground_kind: Dictionary, widths: Dictionary, lot_classes: Array) -> Dictionary:
    var gx := int(state["gx"])
    var gy := int(state["gy"])
    var own: Array = state.get("route_classes", [])
    var insets := {"N": 0, "S": 0, "E": 0, "W": 0}
    var street_sides: Array = []
    var nbr_classes := {}
    for side in ["N", "S", "E", "W"]:
        var n = nbrs.get(side)
        nbr_classes[side] = (n as Dictionary).get("route_classes", []) \
                if typeof(n) == TYPE_DICTIONARY else null
        var their: Array = []
        if typeof(n) == TYPE_DICTIONARY:
            their = (n as Dictionary).get("route_classes", [])
        var theirs := MassingFold.ground_of(their, ground_kind, widths)
        if theirs.has("unknown_width"):
            return {"refused": str(theirs["unknown_width"])}
        if not theirs.is_empty() and str(theirs.get("kind", "")) == "street":
            street_sides.append(side)
            continue
        var key := MassingFold.edge_key(side, gx, gy, segment)
        if MassingFold.h48(seed, "massing.lane", key) % 1000 < lane_p_pm:
            var w := lane_w
            if typeof(n) == TYPE_DICTIONARY \
                    and MassingFold.has_fabric(n as Dictionary, lot_classes):
                w = lane_w / 2
            insets[side] = w
            street_sides.append(side)
    var tile_k := MassingFold.tile_key(state["tile"])
    var g := MassingFold.ground_of(own, ground_kind, widths)
    if g.has("unknown_width"):
        return {"refused": str(g["unknown_width"])}
    var band := {}
    var internal := false
    var vertical := false
    var span := 0
    if not g.is_empty():
        band = MassingFold.band(own, nbr_classes, tile_k, seed, ground_kind, widths, tile_m)
        if band.has("unknown_width"):
            return {"refused": str(band["unknown_width"])}
        internal = true
        vertical = bool(band["vertical"])
        span = int(band["width_m"])
        if str(band["kind"]) == "corridor":
            # THE FLANKING LANES ARE PART OF THE SPAN the strips sit outside of:
            # no box may stand on the right-of-way and the lots front the lanes.
            span += 2 * lane_w
    elif street_sides.is_empty():
        # ⚠ DECISION 2159's LANE, AND ITS AXIS IS THE HASHED BIT ALONE. Step 2's
        # "along the axis of its route neighbours" belongs to a tile that IS a
        # route tile; this is a tile with NO STREET SIDE, and the neighbour rule
        # does not reach it. The case that proves the difference: a tile whose
        # only route neighbour is a CORRIDOR has no street side under 4.3, and
        # reading the neighbour rule here puts the lane across the wrong axis and
        # transposes every lot on the tile.
        internal = true
        vertical = bool(MassingFold.h48(seed, "massing.axis", tile_k) & 1)
        span = lane_w
    return {"insets": insets, "street_sides": street_sides, "band": band,
            "internal": internal, "vertical": vertical, "span": span,
            "nbr_classes": nbr_classes}


## The tile's lots: steps 3 to 8 and 10, composed.
##
## ⚠⚠ THE EXECUTION ORDER IS 3, 4, 5, 6, 7, **10**, 8 — NOT THE STEP NUMBERING.
## The voids must be taken BEFORE the heights, because the contract's own
## construal says so in terms: *"voids are taken BEFORE step 8, so the mean is
## conserved over the lots output"*. And the voids need step 7's BOXES to test,
## since the rule is about a box widened by half the band's width. A reader
## following the numbers gets a mean conserved over the wrong set, and the gate
## then disagrees on exactly the lots where the amplitude bites.
##
## VERIFIED ON 1,088 OF 1,088 CHECK ENTRIES ACROSS ALL THREE CITIES before this
## was written — 544, 125 and 419 — composed end to end rather than per step.
##
## ⚠ AND THE CITY ALONE IS A WEAK ORACLE FOR EVERY HEIGHT-DEPENDENT STEP. The
## floor rule puts most of `ga-1503010406` at one storey, so step 5's merge never
## fires there and step 8's amplitude is zero on 3,336 of its 3,842 lots.
## `da6-compact` reaches 119 storeys with A > 0 on 1,455 of 1,720. TWO ERRORS OF
## MINE PASSED 544 OF 544 ON THE CITY AND FAILED ON da6: step 5 reading the strip
## depth where the text says BOX depth, and the no-street-side lane taking the
## neighbour rule instead of the hashed axis. **da6 belongs in every gate that
## touches steps 5 or 8.**
static func lots_for(state: Dictionary, nbrs: Dictionary, seed: int,
        consts: Dictionary, fixed: Dictionary, eras: Array, era_starts: Dictionary,
        ground_kind: Dictionary, widths: Dictionary, lot_classes: Array,
        row_to_state: Dictionary, problems: Array) -> Array:
    if not MassingFold.has_fabric(state, lot_classes):
        return []
    var geo := MassingSlice.ground_geometry(state, nbrs, seed,
            int(consts.get("dressing.tile_m", 100)),
            int(consts.get("massing.lane.width_m", 6)),
            int(consts.get("massing.lane.p_pm", 500)),
            int(consts.get("massing.lane.segment_tiles", 4)),
            ground_kind, widths, lot_classes)
    if geo.has("refused"):
        problems.append("route class `%s` has no catalogue width, so this tile's lots cannot "
                % str(geo["refused"]) + "be cut (§25 backlog 797)")
        return []
    var T := int(consts.get("dressing.tile_m", 100))
    var lane_w := int(consts.get("massing.lane.width_m", 6))
    var min_m := int(fixed.get("MIN_M", 4))
    var min_strip := int(fixed.get("MIN_STRIP_DEPTH_M", 6))
    var slen := int(consts.get("massing.box.slenderness", 8))
    var jitter := int(consts.get("massing.cut.jitter_pm", 200))
    var depth_pm := int(consts.get("massing.box.depth_pm", 500))
    var amp := int(consts.get("massing.height.amplitude_pm", 333))
    var insets: Dictionary = geo["insets"]
    var internal := bool(geo["internal"])
    var vertical := bool(geo["vertical"])
    var span := int(geo["span"])
    var tile_k := MassingFold.tile_key(state["tile"])
    var bc := str(state["born_class"])
    var storeys := int(state["storeys"])
    var era := MassingFold.era_at(int(state["born"]), era_starts, eras)
    if era == "":
        problems.append("no era of the contract's order has started by the birth year, so no "
                + "class or era row can be read")
        return []
    var d_c := int(consts.get("massing.class.%s.depth_m" % bc, 0))
    var w_c := int(consts.get("massing.class.%s.frontage_m" % bc, 0))
    var f_c := int(consts.get("massing.class.%s.setback_front_m" % bc, 0))
    var s_c := int(consts.get("massing.class.%s.setback_side_m" % bc, 0))
    var g_e := int(consts.get("massing.era.%s.frontage_pm" % era, 0))
    var q_e := int(consts.get("massing.era.%s.setback_pm" % era, 0))
    var h_e := int(consts.get("massing.era.%s.storey_dm" % era, 0))
    if d_c <= 0 or w_c <= 0 or g_e <= 0 or h_e <= 0:
        problems.append("the contract carries no complete row for class `%s` in era `%s`"
                % [bc, era])
        return []
    var band_lo := (T - span) / 2
    var band_hi := band_lo + span

    # ---- STEP 3: WHICH STRIPS, AND HOW DEEP ----
    var strips := {}
    if internal:
        # TWO STRIPS FRONT AN INTERNAL STREET, one each side of the band, and
        # EACH STRIP'S ROOM COMES FROM ITS OWN SIDE: the band is centred and the
        # insets are NOT, so halving the total averages two different depths.
        if vertical:
            strips["W"] = mini(d_c, band_lo - int(insets["W"]))
            strips["E"] = mini(d_c, (T - int(insets["E"])) - band_hi)
        else:
            strips["S"] = mini(d_c, band_lo - int(insets["S"]))
            strips["N"] = mini(d_c, (T - int(insets["N"])) - band_hi)
    else:
        var sides: Array = geo["street_sides"]
        var ns := sides.has("N") or sides.has("S")
        var ew := sides.has("E") or sides.has("W")
        # ⚠ THE HASHED BIT'S SENSE HERE IS LEARNED FROM THE ORACLE AND NOT
        # STATED BY THE CONTRACT (§25 backlog 796). The bit names an AXIS: step
        # 2's band RUNS ALONG it and these strips FRONT the sides ON it.
        var pair_ns: bool = ns
        if ns and ew:
            pair_ns = bool(MassingFold.h48(seed, "massing.axis", tile_k) & 1)
        elif ew:
            pair_ns = false
        var chosen: Array = []
        for side in (["N", "S"] if pair_ns else ["E", "W"]):
            if sides.has(side):
                chosen.append(side)
        var room := (T - int(insets["N"]) - int(insets["S"])) if pair_ns \
                else (T - int(insets["E"]) - int(insets["W"]))
        for side in chosen:
            strips[side] = mini(d_c, room / (2 if chosen.size() == 2 else 1))
    var kept := {}
    for side in strips:
        if int(strips[side]) >= min_strip:
            kept[side] = int(strips[side])

    var corners: Array = state.get("route_corners", [])
    if corners == null:
        corners = []
    var half := 0
    var band: Dictionary = geo["band"]
    if not band.is_empty():
        half = int(band["width_m"]) / 2
    var out: Array = []
    # ---- THE EMISSION ORDER IS PART OF THE CANONICAL FORM ----
    # LEARNED FROM THE ORACLE, §25 backlog 796 (a silence): the text fixes no
    # order for `output.lots`, and the order decides `out_sha256` because the
    # canonical form is a JSON array. The oracle emits the LOW-COORDINATE STRIP
    # FIRST -- W before E, S before N. Measured over every multi-strip tile of
    # all three cities: ("W", "E") 319 times and ("S", "N") 235, never once the
    # reverse, and never a tile with three strips -- step 3 cuts one PAIR.
    #
    # ⚠ THE COUNTS 165 AND 117 WERE THE GROUND CITY ALONE and this comment
    # carried them as all three cities' for one draft. Re-measured per city:
    # 165/117, 59/7 and 95/111. A figure that is right about one artefact and
    # labelled as three is the comment-prose error decision 973 asks for at
    # each landing, and it was mine, in prose, with the code correct.
    #
    # ⚠ A SET COMPARISON OF THE LOTS CANNOT SEE THIS, AND THE SPLIT IS EXACT.
    # Item 3c agreed on 1,088 of 1,088 tiles by lot SET. Re-digested under the
    # old ["N", "S", "E", "W"] order, the same tiles reproduce 534 of 1,088 --
    # and 534 is PRECISELY the number of single-strip tiles, where the order
    # cannot matter. So the wrong order was right on every tile that could not
    # tell, and wrong on ALL 554 that could, while every set-shaped test stayed
    # green. That is why this list is not ["N", "S", "E", "W"].
    #
    # (262 of 544 was the ground city alone, and that is the figure this comment
    # carried first -- a one-city numerator against an all-three denominator
    # three lines above it.)
    for side in ["W", "E", "S", "N"]:
        if not kept.has(side):
            continue
        var depth := int(kept[side])
        var across := 0 if (side == "E" or side == "W") else 1
        var along := 1 - across
        var u0 := int(insets["S"]) if along == 1 else int(insets["W"])
        var u1 := (T - int(insets["N"])) if along == 1 else (T - int(insets["E"]))
        var L := u1 - u0
        var a0 := 0
        var a1 := 0
        if internal:
            if side == "N" or side == "E":
                a0 = band_hi
                a1 = band_hi + depth
            else:
                a0 = band_lo - depth
                a1 = band_lo
        else:
            if side == "N" or side == "E":
                a1 = T - int(insets[side])
                a0 = a1 - depth
            else:
                a0 = int(insets[side])
                a1 = a0 + depth
        # ---- STEP 4 ----
        var w := maxi(min_m, (w_c * g_e + 500) / 1000)
        var n := maxi(1, L / w)
        # ---- STEP 7's SETBACKS, COMPUTED EARLY because step 5 reads the BOX
        # depth and not the strip's. "min(lot width, box depth)" is the text's
        # phrase; the strip's depth makes the merge far too weak, and the ground
        # city cannot show it because its tiles are one storey.
        var front := mini((f_c * q_e + 500) / 1000, depth / 3)
        var box_depth := ((depth - front) * depth_pm) / 1000
        # ---- STEP 5 ----
        while n > 1 and storeys * h_e > slen * 10 * mini(L / n, box_depth):
            n = n / 2
        # ---- STEP 6: the edges are FIXED and the jitter is on k = 1..n-1.
        # Manager construal of step 6, §25 backlog 796, pending the text: the
        # text applies `j_k` to every k and pins nothing, and the reference fixes
        # u0 and u1. Measured: lot 0's near line sits at u0 on 685 of 685 strips,
        # while 73.9% of interior lines are off the even division.
        var J := mini((w * jitter) / 1000, (L / n - 4) / 2)
        var cuts: Array = [u0]
        for i in range(1, n):
            var jk := 0
            if J > 0:
                var lk := MassingFold.lot_key(tile_k, bc, str(side), i)
                jk = MassingFold.h48(seed, "massing.cut", lk) % (2 * J + 1) - J
            cuts.append(u0 + (i * L) / n + jk)
        cuts.append(u1)
        var side_set := (s_c * q_e + 500) / 1000
        for k in range(n):
            var lo_r := int(cuts[k])
            var hi_r := int(cuts[k + 1])
            var sd := side_set
            if (hi_r - lo_r) - 2 * sd < min_m:
                sd = maxi(0, ((hi_r - lo_r) - min_m) / 2)
            var lot := [0, 0, 0, 0]
            lot[across] = a0
            lot[across + 2] = a1
            lot[along] = lo_r
            lot[along + 2] = hi_r
            # THE FRONT FACES THE STREET, AND ON AN INTERNAL-STREET TILE THE
            # STREET IS INWARD. Setting the box back from the tile's outer edge
            # is right for an edge-lane strip and exactly wrong for a strip
            # flanking a band: 45% against 100%.
            # TYPED EXPLICITLY, NOT INFERRED. `side` comes out of an Array as a
            # Variant, so a comparison on it has no set type and `:=` cannot
            # infer one -- which is a PARSE error and not a warning, and it
            # took `MassingSlice` out of the build entirely.
            var outer_high: bool = (side == "N" or side == "E")
            var front_high: bool = (not outer_high) if internal else outer_high
            var box := [0, 0, 0, 0]
            if front_high:
                box[across + 2] = a1 - front
                box[across] = box[across + 2] - box_depth
            else:
                box[across] = a0 + front
                box[across + 2] = box[across] + box_depth
            box[along] = lo_r + sd
            box[along + 2] = hi_r - sd
            # ---- STEP 10, BEFORE STEP 8 ----
            if MassingSlice._voided(box, corners, half, T):
                continue
            out.append({"strip": side, "k": k, "lot": lot, "box": box})
    # ---- STEP 8, OVER THE TILE'S SURVIVING LOTS ----
    MassingSlice._heights(out, storeys, h_e, amp, tile_k, bc, seed)
    # ---- STEP 9, LAST, over what step 8 has already given storeys ----
    var ell := MassingSlice.loss_pm(state.get("damage"), state.get("decay"),
            consts, fixed, row_to_state, problems)
    MassingSlice._step9(out, ell, str(state.get("damage")) == "burned",
            tile_k, bc, seed, h_e, problems)
    return out


## Is this box voided by a corner line? Contract `algorithm["6.2"]` step 10,
## "diagonal voids -- taken before the heights", verbatim in effect:
## a lot whose box, widened by half the band's width, holds a point
## `(T//2 + s·cx, T//2 + s·cy)` for `s = 0 .. T//2` of any corner line is void.
##
## SAMPLED EACH METRE AND NOT SOLVED, because that is what the construal says:
## the points are enumerated, so a box that the continuous line crosses between
## two samples is NOT void. Solving the intersection would be a different rule
## and would void more lots than the reference does.
static func _voided(box: Array, corners: Array, half: int, tile_m: int) -> bool:
    var mid := tile_m / 2
    for c in corners:
        var cc: Array = c
        var cx := int(cc[0])
        var cy := int(cc[1])
        for s in range(0, mid + 1):
            var px := mid + s * cx
            var py := mid + s * cy
            if int(box[0]) - half <= px and px <= int(box[2]) + half \
                    and int(box[1]) - half <= py and py <= int(box[3]) + half:
                return true
    return false


## Step 8's heights, in place, over the lots that SURVIVED step 10.
##
## THE TILE'S MEAN, NOT THE STRIP'S: step 8's own heading says "the tile's mean
## conserved exactly", so `m` is every surviving lot across every strip and the
## rank order runs over that whole set. Per-strip scoping gets 97.2% and is
## wrong on the minority where a tile's two strips interleave in rank order.
static func _heights(lots: Array, storeys: int, h_e: int, amp: int,
        tile_k: String, bc: String, seed: int) -> void:
    var A := mini((storeys * amp) / 1000, storeys - 1)
    var d := {}
    var ranked: Array = []
    for i in range(lots.size()):
        var l: Dictionary = lots[i]
        var lk := MassingFold.lot_key(tile_k, bc, str(l["strip"]), int(l["k"]))
        d[i] = 0
        if A > 0:
            d[i] = MassingFold.h48(seed, "massing.height", lk) % (2 * A + 1) - A
        ranked.append([MassingFold.h48(seed, "massing.rank", lk), str(l["strip"]),
                int(l["k"]), i])
    ranked.sort_custom(MassingFold._rank_before)
    var residue := 0
    for i in d:
        residue -= int(d[i])
    var step := 1 if residue > 0 else -1
    var guard := 0
    while residue != 0 and guard < 10000:
        var moved := false
        for r in ranked:
            if residue == 0:
                break
            var i := int((r as Array)[3])
            if absi(int(d[i]) + step) <= A:
                d[i] = int(d[i]) + step
                residue -= step
                moved = true
        if not moved:
            break
        guard += 1
    for i in range(lots.size()):
        var l: Dictionary = lots[i]
        l["storeys"] = storeys + int(d[i])
        l["height_dm"] = (storeys + int(d[i])) * h_e
        # NO `state` HERE. Step 9 sets it, and it may also cut `storeys` and
        # `height_dm` back, so step 8 leaves them at the conserved figures and
        # step 9 is the only writer of the three.


## Step 9's loss `ℓ`, in per mille: the LARGER of the damage loss and the decay
## loss, 0 when neither applies.
##
## ⚠ THE TABLE IS KEYED BY STATE AND NEVER BY ROW NAME, and
## `MassingFold.condition_for`'s own note already carries why: the ROW is
## `burned` and its STATE is `ruined`, and the constant is named for the state
## (`massing.loss.ruined_pm`). A reader keying the constants by row name finds
## nothing for `burned` and takes 0 for the HEAVIEST war loss while reading
## green. `row_to_state` is the only bridge, so it is a required argument.
##
## `cleared`'s loss is the one that lives in `fixed` as `CLEARED_LOSS_PM` and
## not in `constants`, which is why both dictionaries are read.
##
## ⚠ UNEXERCISED. `damage` is null and `decay` is 0 on 1,088 of 1,088 check
## tiles across all three cities, so this returns 0 on every one of them and
## only step 9's `ℓ == 0` branch is witnessed by any oracle this client can
## reach. The constancy test is what will say when that stops being true.
static func loss_pm(damage, decay, consts: Dictionary, fixed: Dictionary,
        row_to_state: Dictionary, problems: Array) -> int:
    var from_damage := 0
    if damage != null:
        var st := str(row_to_state.get(str(damage), ""))
        if st == "":
            problems.append("damage row `%s` is not a key of the catalogue's " % str(damage)
                    + "`row_to_state`, so no loss can be read for it and 0 is assumed")
        elif st == "cleared":
            from_damage = int(fixed.get("CLEARED_LOSS_PM", 0))
        else:
            var key := "massing.loss.%s_pm" % st
            if not consts.has(key):
                problems.append("damage row `%s` maps to state `%s`, for " % [str(damage), st]
                        + "which the contract carries no `%s`, so 0 is assumed" % key)
            from_damage = int(consts.get(key, 0))
    var from_decay := 0
    # TYPED EXPLICITLY, NOT INFERRED, for the 3c parse error's reason: `decay`
    # is untyped, so `:=` on a conditional expression over it has no set type.
    var stage: int = int(decay) if decay != null else 0
    if stage > 0:
        var dkey := "massing.loss.decayed.stage_%d_pm" % stage
        if not consts.has(dkey):
            problems.append("decay stage %d has no `%s` in the contract, " % [stage, dkey]
                    + "so 0 is assumed for it")
        from_decay = int(consts.get(dkey, 0))
    return maxi(from_damage, from_decay)


## Step 9, over the lots step 8 has already given storeys.
##
## THE TEXT DETERMINES THREE THINGS:
##   - a lot is FALLEN when `h48("massing.stand", lot) % 1000 < ℓ² // 1000`;
##   - a lot that has not fallen keeps `max(1, storeys · (2000 − ℓ) // 2000)`;
##   - it is ROOFLESS instead of standing when the tile is `burned`.
##
## Two consequences of the arithmetic, worth stating because they are what the
## test asserts instead of a table: at `ℓ = 0` the threshold is 0 and
## `h48 % 1000 < 0` is false for every lot, so step 8's storeys survive
## untouched; at `ℓ = 1000` (`cleared`) the threshold is 1000 and
## `h48 % 1000 < 1000` is true for every lot, so the tile is cleared entirely.
##
## ⚠ AND IT DOES NOT DETERMINE A FOURTH. The text says "a fallen lot is rubble
## at its plan", which is a picture and not a rule: it fixes no `storeys`, no
## `height_dm` and no `box`, and `output.lots` requires all three. So a fallen
## lot carries the same `kept` figures here AND RECORDS A PROBLEM, because that
## is a guess and must not read as a derivation. `ℓ` is 0 on 1,088 of 1,088
## check tiles, so nothing this client can reach witnesses a fallen lot; the
## first dressing that does will surface the gap rather than ship it silently.
static func _step9(lots: Array, ell: int, roofless: bool, tile_k: String,
        bc: String, seed: int, h_e: int, problems: Array) -> void:
    var threshold := (ell * ell) / 1000
    var fell := 0
    for i in range(lots.size()):
        var l: Dictionary = lots[i]
        var lk := MassingFold.lot_key(tile_k, bc, str(l["strip"]), int(l["k"]))
        var kept: int = maxi(1, (int(l["storeys"]) * (2000 - ell)) / 2000)
        l["storeys"] = kept
        l["height_dm"] = kept * h_e
        if MassingFold.h48(seed, "massing.stand", lk) % 1000 < threshold:
            l["state"] = "fallen"
            fell += 1
        elif roofless:
            l["state"] = "roofless"
        else:
            l["state"] = "standing"
    if fell > 0:
        problems.append(("%d of this tile's lots are fallen, and the text fixes no " % fell)
                + "`storeys`, `height_dm` or `box` for a fallen lot: they carry the "
                + "standing figures, which is a guess and not a derivation")


## A feature tile's output object, `{type, rect, era, damage_state}`, or null on
## a tile that carries no feature.
##
## `rect` is the SEATED rectangle clipped to this tile and put in the tile's
## frame. The seat itself is `MassingFold.seat_for_feature`'s, verified against
## the oracle's `feature_rect` on 58 of 58 at item 3b; this only clips it.
## `algorithm["6.3"]`: a type with no catalogue row has `feature_rect` null, so it
## has no `rect` here either -- and it still has an era.
##
## ⚠ `era` IS `era_at(feature_year)` AND NOT THE CATALOGUE'S ERA VARIANT. This
## is the reference's rule, §25 backlog 796, and THE TEXT READS OTHERWISE: the
## feature paragraph says "at the era variant of the feature's year". The
## reference computes it from the feature's own year and the eras, with no
## catalogue row involved at all.
##
## ⚠⚠ AND THE SCORE THAT HID IT IS THE LESSON. Reading the era out of the
## catalogue's variants matches the ground city on 58 of 58 -- because the
## variant boundaries and the era starts COINCIDE on that city, where the two
## rules disagree on 0 of 58. A per-city score cannot show which source a rule
## reads from when the candidate sources agree on that city; only a count of
## where they diverge can. `era_at` matches on 151 of 151 across all three.
static func feature_for(state: Dictionary, era_starts: Dictionary, eras: Array,
        tile_m: int, problems: Array):
    if state.get("feature") == null:
        return null
    var out := {"type": str(state.get("feature_type", "")), "rect": null,
            "era": null, "damage_state": null}
    var g = state.get("feature_rect")
    if g != null:
        var gx := int(state["gx"]) * tile_m
        var gy := int(state["gy"]) * tile_m
        var seat: Array = g
        var x0 := maxi(int(seat[0]), gx)
        var y0 := maxi(int(seat[1]), gy)
        var x1 := mini(int(seat[2]), gx + tile_m)
        var y1 := mini(int(seat[3]), gy + tile_m)
        # A TILE OF THE FEATURE'S SET THAT THE SEAT DOES NOT REACH HAS NO RECT,
        # and that is a SECOND cause of a null rect, distinct from having no
        # catalogue row. Measured: 14 of the industrial types have a row and a
        # footprint and still take null on some of their set's tiles, because an
        # 800 x 600 rectangle centred on the set's centroid misses the outlying
        # tiles. Conflating the two causes would have read as one bug.
        if x1 > x0 and y1 > y0:
            out["rect"] = [x0 - gx, y0 - gy, x1 - gx, y1 - gy]
    var era := MassingFold.era_at(int(state.get("feature_year", 0)), era_starts, eras)
    if era == "":
        problems.append("no era of the contract's order has started by this feature's "
                + "year, so its `era` is null where the oracle has never shown one")
    else:
        out["era"] = era
    # `damage_state` IS REFUSED BY NAME AND NOT PROXIED. The text defers it to a
    # heading this tree does not carry. The catalogue's per-type `damage_states`
    # list is NOT that rule -- it is the domain such a rule would choose FROM --
    # and building a proxy out of it is ruled out for this lane. Null on 151 of
    # 151 oracle features, so null is also what every reachable oracle shows.
    if state.get("damage") != null:
        problems.append("this feature's tile carries a damage row, and `damage_state` "
                + "has no rule in this tree: it is left null, which is now WRONG "
                + "rather than merely unexercised")
    return out


## The canonical form: "JSON, keys sorted, no whitespace, UTF-8", and a tile's
## digest is the sha256 of those bytes.
##
## HAND-ROLLED RATHER THAN `JSON.stringify`, for one reason that is not style:
## ⚠ GODOT'S JSON PARSES EVERY NUMBER AS A FLOAT, and `stringify` renders a
## float back with a decimal point. One `1.0` where the reference writes `1`
## changes the digest of the tile and of nothing else, so it would read as a
## derivation bug anywhere in steps 3 to 10. Here the float case is caught and
## NAMED instead, because the contract says every number in the output is an
## integer -- so a float arriving is a typing leak, not a value.
static func canonical(v, problems: Array) -> String:
    match typeof(v):
        TYPE_NIL:
            return "null"
        TYPE_BOOL:
            return "true" if bool(v) else "false"
        TYPE_INT:
            return str(int(v))
        TYPE_FLOAT:
            var f := float(v)
            problems.append(("a number reached the canonical form as a FLOAT (%s). " % str(f))
                    + "The contract's output is integers throughout, and Godot's JSON "
                    + "parses every number as a float, so this is a typing leak -- it "
                    + "is rendered as an integer here and the digest will say if the "
                    + "value was not one")
            return str(int(f))
        TYPE_STRING, TYPE_STRING_NAME:
            return MassingSlice._json_string(str(v))
        TYPE_ARRAY:
            var parts: Array = []
            for e in (v as Array):
                parts.append(MassingSlice.canonical(e, problems))
            return "[" + ",".join(PackedStringArray(parts)) + "]"
        TYPE_DICTIONARY:
            var d: Dictionary = v
            var keys: Array = []
            for k in d:
                keys.append(str(k))
            # ⚠ SORTED BY GODOT'S STRING ORDER, WHICH IS BY CODE POINT, and the
            # reference's is Python's, also by code point. Every key the output
            # carries is ASCII (`box`, `class`, `era`, `height_dm`, `k`, `kind`,
            # `lots`, `rect`, `state`, `storeys`, `streets`, `strip`, `tile`,
            # `type`, `damage_state`, `feature`), so the two orders cannot be
            # told apart here and nothing in this tree exercises the difference.
            keys.sort()
            var out: Array = []
            for k in keys:
                out.append(MassingSlice._json_string(str(k)) + ":"
                        + MassingSlice.canonical(d[k], problems))
            return "{" + ",".join(PackedStringArray(out)) + "}"
    problems.append("a value of type %d has no canonical form and was written as null"
            % typeof(v))
    return "null"


## A JSON string literal, escaped as the reference's serializer escapes:
## `"` and `\` escaped, the five short escapes for their control characters,
## `\u00xx` for every other character below 0x20, and EVERYTHING ELSE LITERAL --
## no `\/`, and no `\uxxxx` for non-ASCII, because the canonical form is UTF-8.
##
## ⚠ THE ESCAPING PATH IS UNEXERCISED BY EVERY REACHABLE DRESSING. The only
## strings in the output are keys, a route class, a strip name, a lot state, an
## era and a feature type; the widest repertoire any of them reaches is a SPACE,
## which two of one dressing's feature type names carry and no catalogue type
## does. (The two names are not written here: a dressing's content does not go
## into a public tree, and the repertoire is the only fact this needs.) No
## quote, backslash, control character or non-ASCII character occurs in any of
## the 1,088 check tiles, so
## the digest test does not verify these branches and the unit test below is the
## only thing that does.
static func _json_string(s: String) -> String:
    # THE FAST PATH, AND IT CHANGES NO OUTPUT. Every string the output actually
    # carries needs no escaping at all, and the escaping loop appends one
    # character at a time, each append reallocating. MEASURED, not estimated:
    # this is called on 73,543 strings over the three cities' 1,088 check tiles
    # (every key and every string value). Scanned first and returned whole when
    # there is nothing to escape; the loop below is unchanged and still the only
    # thing that produces an escape.
    #
    # ⚠ I FIRST WROTE "about 380,000", a guess, five times the real figure, in
    # the same landing where I had already carried two other unmeasured numbers
    # in prose. A count in a comment is a claim, and this one was a command away.
    var needs := false
    for i in range(s.length()):
        var c := s.unicode_at(i)
        if c == 34 or c == 92 or c < 32:
            needs = true
            break
    if not needs:
        return "\"" + s + "\""
    var out := "\""
    for i in range(s.length()):
        var o := s.unicode_at(i)
        if o == 34:
            out += "\\\""
        elif o == 92:
            out += "\\\\"
        elif o == 8:
            out += "\\b"
        elif o == 9:
            out += "\\t"
        elif o == 10:
            out += "\\n"
        elif o == 12:
            out += "\\f"
        elif o == 13:
            out += "\\r"
        elif o < 32:
            out += "\\u%04x" % o
        else:
            out += s[i]
    return out + "\""


## One tile's whole output object, in the order the canonical form does not care
## about and the digest of which it does.
static func tile_output(state: Dictionary, nbrs: Dictionary, seed: int,
        consts: Dictionary, fixed: Dictionary, eras: Array, era_starts: Dictionary,
        ground_kind: Dictionary, widths: Dictionary, lot_classes: Array,
        row_to_state: Dictionary, problems: Array) -> Dictionary:
    var tile: Array = []
    for v in (state["tile"] as Array):
        tile.append(int(v))
    var tile_m := int(consts.get("dressing.tile_m", 100))
    return {
        "tile": tile,
        "lots": MassingSlice.lots_for(state, nbrs, seed, consts, fixed, eras,
                era_starts, ground_kind, widths, lot_classes, row_to_state, problems),
        "streets": MassingSlice.streets_for(state, nbrs, seed, tile_m,
                int(consts.get("massing.lane.width_m", 6)),
                int(consts.get("massing.lane.p_pm", 500)),
                int(consts.get("massing.lane.segment_tiles", 4)),
                ground_kind, widths, lot_classes, problems),
        "feature": MassingSlice.feature_for(state, era_starts, eras, tile_m, problems),
    }


## A tile's digest: the sha256 of the canonical form's UTF-8 bytes.
static func digest_of(obj, problems: Array) -> String:
    return MassingSlice.canonical(obj, problems).sha256_text()
