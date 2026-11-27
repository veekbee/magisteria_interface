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
        problems: Array) -> Array:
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
    for side in ["N", "S", "E", "W"]:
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
    return out


## Is this box voided by a corner line? `construals[4]`, verbatim in effect:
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
        # STEP 9's STATE, AND IT IS UNEXERCISED ON EVERY REACHABLE DRESSING. No
        # dressing this client can fetch carries a damage, decay or occupancy
        # row, so every lot is `standing` and nothing here witnesses the other
        # two. 3d asserts that the loss inputs are still constant, so GA-6's
        # landing announces itself.
        l["state"] = "standing"
