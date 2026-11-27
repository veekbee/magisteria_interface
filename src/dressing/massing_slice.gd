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
    var out: Array = []
    var gx := int(state["gx"])
    var gy := int(state["gy"])
    var own: Array = state.get("route_classes", [])
    var nbr_classes := {}
    for side in ["N", "S", "E", "W"]:
        var n = nbrs.get(side)
        nbr_classes[side] = (n as Dictionary).get("route_classes", []) \
                if typeof(n) == TYPE_DICTIONARY else null

    # ---- STEP 1: the four sides ----
    var any_street_side := false
    var lanes: Array = []
    for side in ["N", "S", "E", "W"]:
        var n = nbrs.get(side)
        var their: Array = []
        if typeof(n) == TYPE_DICTIONARY:
            their = (n as Dictionary).get("route_classes", [])
        var theirs := MassingFold.ground_of(their, ground_kind, widths)
        if theirs.has("unknown_width"):
            # ⚠ `.get` AND NOT `theirs["kind"]`: a refusal dictionary carries no
            # `kind` at all, so indexing it would crash the slice instead of
            # refusing it. Whether this side is a street side is UNKNOWABLE
            # while the neighbour's class has no width, so the tile refuses.
            problems.append("a neighbour carries route class `%s`, which has no catalogue "
                    % str(theirs["unknown_width"])
                    + "width, so whether that side is a street side cannot be decided")
            return []
        if not theirs.is_empty() and str(theirs.get("kind", "")) == "street":
            # The route IS the street and it is drawn on THEIR tile, not this
            # one: the side is a street side at inset 0 and emits no band here.
            any_street_side = true
            continue
        var key := MassingFold.edge_key(side, gx, gy, segment)
        if MassingFold.h48(seed, "massing.lane", key) % 1000 < lane_p_pm:
            var w := lane_w
            if typeof(n) == TYPE_DICTIONARY \
                    and MassingFold.has_fabric(n as Dictionary, lot_classes):
                w = lane_w / 2
            lanes.append([side, w])
            any_street_side = true
    for pair in lanes:
        out.append({"class": null, "kind": "lane",
                "rect": MassingSlice._side_rect(str(pair[0]), int(pair[1]), tile_m)})

    # ---- STEP 2: the band through the middle ----
    var b := MassingFold.band(own, nbr_classes, MassingFold.tile_key(state["tile"]),
            seed, ground_kind, widths, tile_m)
    if b.has("unknown_width"):
        problems.append("this tile carries route class `%s`, which has no catalogue width, "
                % str(b["unknown_width"]) + "so its band cannot be drawn")
        return []
    if not b.is_empty():
        out.append({"class": b["class"], "kind": b["kind"], "rect": b["rect"]})
        if str(b["kind"]) == "corridor":
            for lane in MassingSlice._flanks(b["rect"], bool(b["vertical"]),
                    lane_w, tile_m):
                out.append({"class": null, "kind": "lane", "rect": lane})
    elif not any_street_side:
        # DECISION 2159: a tile with no route neighbour gets a lane through it.
        # Read here as no STREET SIDE at all rather than no route neighbour,
        # because a hashed lane on a side is a street side and this branch must
        # not fire beside one — which is what the oracle shows.
        var vertical := bool(MassingFold.h48(seed, "massing.axis",
                MassingFold.tile_key(state["tile"])) & 1)
        var off := (tile_m - lane_w) / 2
        out.append({"class": null, "kind": "internal",
                "rect": ([off, 0, off + lane_w, tile_m] if vertical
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
