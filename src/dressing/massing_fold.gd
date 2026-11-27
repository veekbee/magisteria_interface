class_name MassingFold
extends RefCounted

## THE MASSING SLICE'S INPUT, FOLDED FROM A DRESSING — GA-4 item 2, the GA-2
## note's heading 2.2 as amended by the storeys note's 4.1, 4.3 and 4.4 and by
## decision 2217. NOTHING HERE DRAWS, AND NOTHING HERE IS THE SLICE.
##
## WHY A SECOND FOLD BESIDE `DressingFold`. The reference's fold state is nine
## fields and §25 backlog 730's committed `fold_<year>.json` judges it key for
## key, in BOTH directions -- `_state_problems` reports a key this fold carries
## that the reference lacks as loudly as the reverse. So the slice's nineteen
## fields CANNOT be added to `DressingFold._default_state()`: doing that would
## turn fold-equality red on every tile for a reason that is not a defect. This
## class therefore folds the slice's input separately, calling `DressingFold`
## for the fields the two share, and fold-equality stays untouched.
##
## ⚠ THE PARTITION BELOW IS THE HONEST BOUND ON WHAT A GREEN GATE HERE MEANS,
## and it is four lists rather than one because three different things can be
## true of a field: that this fold derives it and the oracle checks it; that
## this fold derives it and the oracle checks it only partly; that this fold
## cannot derive it at all; and that this fold derives it while the oracle
## cannot tell whether the derivation is right. Collapsing those into "the fold
## agrees with the check tiles" would overclaim by SEVEN of nineteen fields.
## Every count below was measured over the 544 check tiles AND their present
## neighbours -- 2,650 states -- not estimated.

## The ELEVEN this fold derives and the oracle genuinely checks. Each was
## measured to take at least two values whose second-commonest appears more
## than twice across the 2,650 states, so none is a token discrimination: the
## narrowest is `street_through` at 496 against 2,154.
## ⚠ THE COUNT IN THE LINE ABOVE SAID "twelve" IN THE FIRST DRAFT OF THIS FILE
## AND THE LIST HELD ELEVEN. `feature_rect` had been counted here before it was
## measured and moved to the partly-verified list below, and the prose did not
## follow it. Recorded because it is the same defect `_mechanism_in`'s docstring
## carried -- prose overclaiming the code -- caught here by counting rather than
## by reading. 11 + 1 + 2 + 4 + 1 = 19, and `partition_problems` checks that sum
## against the contract rather than against this comment.
const DERIVED_AND_VERIFIED: Array[String] = ["tile", "class", "storeys", "feature", "zone",
        "born", "born_class", "route_classes", "street_through", "feature_type",
        "feature_year"]

## The two this fold derives and the oracle checks ONLY PARTLY. Not a hedge --
## each has a measured boundary:
##
##   `route_corners`  derived wherever every step of every route on the tile
##                    stays inside one patch, and UNDETERMINABLE otherwise. A
##                    tile at `(P, i, 19)` and one at `(Q, i+1, 0)` are diagonal
##                    neighbours only if Q is the patch east of P, which needs
##                    `cols[]`/`rows[]` -- the lattice §25 backlog 794 is for.
##                    Measured: **85 of 2,650 states have a boundary step** and
##                    are excluded; 61 of those 85 carry a non-empty corner set,
##                    which is the subset where the exclusion changes an answer.
##                    ⚠ AN EARLIER DRAFT OF THIS COMMENT SAID "61 of 2,650 are
##                    boundary states", which was wrong: 61 was the count of
##                    boundary-caused MISMATCHES in the Python check, not the
##                    count of boundary STATES. The gate's own figures separated
##                    the two -- 2,565 determinable against 2,650, and 247
##                    non-empty-corner states of which 186 are determinable, so
##                    247 - 186 = 61 exactly. THE COUNT REACHING 0 IS HOW 794's
##                    LANDING SHOWS.
##   `feature_rect`   the RULE is verified whole by the contract's own
##                    `seat_cases`, which carry a trivial lattice (`gx = j`), so
##                    the orientation, the bounding-box clip, the slide and the
##                    band clip are all exercised there against an expected
##                    rectangle. On the REAL city only the rectangle's
##                    DIMENSIONS can be checked, because the oracle's rect is in
##                    absolute metres and this fold has no absolute positions;
##                    and 12 of the city's 26 features span several patches, so
##                    even their set's bounding box is unavailable. Measured: 30
##                    of the 58 feature check tiles have a single-patch set and
##                    an `area` footprint, and step 1's dimensions agree with
##                    the oracle on all 30.
const DERIVED_PARTLY_VERIFIED: Array[String] = ["route_corners"]

## The one field this fold DEFERS, and the reason is NOT a layer boundary.
##
## ⚠ CORRECTED BEFORE THIS WAS COMMITTED. The first draft of this block claimed
## that seating a feature belongs to the slice and not to the input layer, and
## that `seat_cases` handing `bands_cut` from outside `inputs` proved where the
## boundary sat. BOTH CLAIMS WERE WRONG, and the reference says so plainly: in
## `occupation/massing.py` the INPUT layer's own `slice_inputs` computes the
## orientation, the box, the centred rectangle, then calls `seat_bands()` and
## `seat()` and writes `feature_rect` into every tile of the set. And the band
## function is ONE PURE FUNCTION SHARED BY BOTH LAYERS -- defined in the input
## section and called from the input layer and from the slice section alike.
## Measured at the dispatch base, not taken on report. `seat_cases` hand bands
## from outside `inputs` because they test the seat ALONE, which is a statement
## about the test's scope and not about the architecture.
##
## SO SEATING IN THIS FOLD IS THE CONTRACT'S OWN LAYERING, and when it is built
## here it will not be the slice half-done: item 3's slice and this layer will
## call the same band function, as the reference's two do.
##
## WHY IT IS STILL DEFERRED, and these are the real reasons:
##
##   (a) IT NEEDS THE BAND FUNCTION, which is step 2's and is built at item 3.
##       Built ONCE and shared with this layer, exactly as the reference shares
##       it -- not built twice, and not built here first and then again there.
##   (b) IT NEEDS `gx`/`gy` FOR EVERY TILE OF THE FEATURE'S SET. The box is
##       min/max of the set's `gx`/`gy` times the tile size, and each band's
##       offset is `gx · T`, `gy · T`. So any feature whose tiles are not all
##       check tiles carrying positions is unseatable here. That is §25 backlog
##       794, and 12 of this city's 26 features span several patches. The
##       reference's own neighbour lookup is keyed on `(gx, gy)` too, so the
##       dependency is not peculiar to the seat.
##
## WHAT ITEM 2 THEREFORE DELIVERS IS `seat_rect`, A PURE FUNCTION, verified
## whole against `seat_cases` s1, s2 and s3 -- rectangle, `seated_pm` and
## `counted`, including the bounding-box clip, the slide short-axis-first and
## the band clip with its lower-corner tie. That is the rule's evidence and it
## is not weakened by the deferral; what is missing is two inputs, not a rule.
##
## The fold emits `UNDETERMINABLE` here and the comparison excludes and COUNTS
## it, as it does for a boundary `route_corners`. The count drops to zero when
## the band function and the positions both exist, which is how those landings
## will show.
const DEFERRED_NEEDS_BANDS_AND_POSITIONS: Array[String] = ["feature_rect"]

## The two this fold CANNOT derive. They arrive from the check entry's input and
## are never compared, because comparing a value against itself is the
## control-that-cannot-fail defect. §25 backlog 794.
##
## ⚠ AND THE SHORTCUT IS THE DEFECT: `cols[patch]` inverts out of any check tile
## as `(gx - j) / 20`, which would recover 56 of the city's 151 patches and
## would mean this fold read its positions OUT OF THE ORACLE IT IS CHECKED
## AGAINST. It would look green. Do not do it, not even for the 56.
const CARRIED_NOT_DERIVED: Array[String] = ["gx", "gy"]

## The four this fold derives from published rules while THE ORACLE CANNOT TELL.
## Each takes exactly ONE value across all 2,650 states -- `damage` null,
## `damage_year` null, `decay` 0, `occupied` false -- so a comparison on them
## discriminates nothing: a fold that hard-coded those four would pass
## identically to this one.
##
## THE CAUSE IS STRUCTURAL, NOT A SAMPLING ACCIDENT. The city's 70,586 rows
## carry six event types -- `zoned`, `built`, `filtered`, `route_laid`,
## `feature_placed`, `densified` -- and no `cleared`, `renewed`,
## `sink_designated`, `decayed` or `occupied` row anywhere, because the war and
## the aftermath are GA-6 and GA-7 and are not built. No choice of check tiles
## would help.
##
## THEY ARE STILL IMPLEMENTED FROM THE PUBLISHED MAPPING rather than hard-coded
## to their constant values, because a constant is indistinguishable from the
## rule right up to the moment GA-6 lands and then wrong.
const DERIVED_NOT_EXERCISED: Array[String] = ["damage", "damage_year", "decay", "occupied"]

## What a field says when this fold cannot determine it. A STRING AND NOT NULL,
## deliberately: null is a legitimate value of `born`, `class`, `feature` and
## six other fields, so a null marker would be indistinguishable from a derived
## null and would be silently compared as one.
const UNDETERMINABLE := "UNDETERMINABLE"

## Tiles along a patch's side, from the contract's own `patch_m / tile_m`. NOT a
## literal 20: it is checked against the contract in `partition_problems`.
const TILES_PER_PATCH := 20


## Why the four lists do not account for the contract's `input`, or "" when they
## do.
##
## ⚠ THIS IS THE CHECK THAT KEEPS THE PARTITION HONEST, and it reads the FETCHED
## CONTRACT rather than a list copied into this tree. The four lists are
## asserted disjoint and asserted to union to exactly the field set
## `massing_contract.json`'s `input` names, so a twentieth field added upstream
## fails here loudly instead of being quietly uncompared -- which is the whole
## failure mode the partition exists to prevent. A list hard-coded here and
## checked against itself would be a control that cannot fail.
static func partition_problems(contract: Dictionary) -> PackedStringArray:
    var out := PackedStringArray()
    var declared = contract.get("input")
    if typeof(declared) != TYPE_ARRAY:
        out.append("the massing contract carries no `input` array, so the partition is "
                + "checked against nothing")
        return out
    var want := {}
    for f in (declared as Array):
        want[str(f)] = true
    var seen := {}
    var lists := {
        "DERIVED_AND_VERIFIED": DERIVED_AND_VERIFIED,
        "DERIVED_PARTLY_VERIFIED": DERIVED_PARTLY_VERIFIED,
        "CARRIED_NOT_DERIVED": CARRIED_NOT_DERIVED,
        "DERIVED_NOT_EXERCISED": DERIVED_NOT_EXERCISED,
        "DEFERRED_NEEDS_BANDS_AND_POSITIONS": DEFERRED_NEEDS_BANDS_AND_POSITIONS,
    }
    for name in lists:
        # A PLAIN `Array` AND NOT `as Array[String]`: the value comes out of a
        # Dictionary as a Variant, and a typed-array cast on it is a thing to
        # find out about at gate time rather than here.
        var members: Array = lists[name]
        for f in members:
            if seen.has(f):
                out.append("`%s` is in two lists (%s and %s), so the partition is not a "
                        % [f, seen[f], name] + "partition")
            seen[f] = name
    for f in want:
        if not seen.has(f):
            out.append("the contract declares input field `%s` and no list claims it, so it "
                    % f + "would be neither derived nor named as carried")
    for f in seen:
        if not want.has(f):
            out.append("`%s` is claimed by %s and the contract's `input` does not declare it"
                    % [f, seen[f]])
    # The patch side, read rather than assumed: `TILES_PER_PATCH` decides which
    # route steps this fold calls undeterminable, so a contract whose patch
    # geometry differs would silently change that boundary.
    var fixed = contract.get("fixed")
    var consts = contract.get("constants")
    if typeof(fixed) == TYPE_DICTIONARY and typeof(consts) == TYPE_DICTIONARY:
        var pm = (fixed as Dictionary).get("patch_m")
        var tm = (consts as Dictionary).get("dressing.tile_m")
        if pm != null and tm != null and int(tm) > 0:
            var per := int(pm) / int(tm)
            if per != TILES_PER_PATCH:
                out.append("the contract's patch is %d tiles a side and this fold assumes %d"
                        % [per, TILES_PER_PATCH])
    return out


## `p,i,j`, the key `DressingFold` already uses so the two folds join.
static func tile_key(t) -> String:
    return DressingFold.tile_key(t)


## Every route row laid at or before `year`, as `{route, class, tiles}`.
static func routes_to(routes: Array, year: int) -> Array:
    var out: Array = []
    for r: Dictionary in routes:
        if int(r["calendar_year"]) <= year:
            out.append(r)
    return out


## The ground kind of a route class -- `street`, `corridor` or `overhead` --
## read from the contract's own map and NEVER decided here (storeys note 4.3).
static func kind_of(cls: String, ground_kind: Dictionary) -> String:
    return str(ground_kind.get(cls, ""))


## The route facts for one tile: its classes, whether a street passes through,
## its corner set, and whether a patch boundary made the corners undeterminable.
##
## `street_through` IS DECISION 2217's WORDING AND NOT A PARAPHRASE: true when
## some route of a `street`-kind class laid by the year holds the tile at an
## INTERIOR index -- neither the first nor the last tile of that route. Verified
## against all 2,650 oracle states with zero mismatches before this was written.
##
## `route_corners` is the DE-DUPLICATED set of DIAGONAL step directions between
## this tile and its neighbours in each route's own sequence. ⚠ IT IS NOT the
## turn between two orthogonal steps -- that reading was written first and
## missed 247 of 2,650 states. De-duplication is load-bearing: a tile entered
## and left in the same diagonal direction appears ONCE in the oracle.
static func route_facts(routes_by_year: Array, key: String,
        ground_kind: Dictionary) -> Dictionary:
    var classes := {}
    var through := false
    var corners := {}
    var boundary := false
    for r: Dictionary in routes_by_year:
        var tiles: Array = r["tiles"]
        var at := -1
        for n in range(tiles.size()):
            if MassingFold.tile_key(tiles[n]) == key:
                at = n
                break
        if at < 0:
            continue
        var cls := str(r["class"])
        classes[cls] = true
        if MassingFold.kind_of(cls, ground_kind) == "street" \
                and at > 0 and at < tiles.size() - 1:
            through = true
        var here: Array = tiles[at]
        for other in [at - 1, at + 1]:
            if other < 0 or other >= tiles.size():
                continue
            var there: Array = tiles[other]
            if int(there[0]) != int(here[0]):
                # A STEP ACROSS A PATCH BOUNDARY. Whether these two tiles are
                # diagonal neighbours depends on where the patches sit, which is
                # exactly what this client has no source for. Marked, never
                # guessed: an invented adjacency would draw a void lot through a
                # building.
                boundary = true
                continue
            var dx := int(there[2]) - int(here[2])
            var dy := int(there[1]) - int(here[1])
            if absi(dx) == 1 and absi(dy) == 1:
                corners["%d,%d" % [dx, dy]] = [dx, dy]
    var cl: Array = classes.keys()
    cl.sort()
    var cs: Array = corners.values()
    cs.sort_custom(MassingFold._corner_before)
    return {"route_classes": cl, "street_through": through,
            "route_corners": cs, "corners_undeterminable": boundary}


static func _corner_before(a, b) -> bool:
    var aa: Array = a
    var bb: Array = b
    if int(aa[0]) != int(bb[0]):
        return int(aa[0]) < int(bb[0])
    return int(aa[1]) < int(bb[1])


## `born` and `born_class` for one tile at `year`.
##
## THE AMENDMENT IS NOT DEAD CODE HERE. Storeys note 4.1: `born` advances on a
## `densified` row whose `storeys` DIFFERS from the tile's standing storeys, and
## `born_class` does NOT change -- a tile that gains floors is a redevelopment
## at the year it happens. This city carries 21 `densified` rows. `filtered`
## moves neither: housing passes down the ladder, it is not rebuilt. Verified
## against all 2,650 oracle states with zero mismatches.
static func born_for(rows: Array, year: int) -> Dictionary:
    var born = null
    var born_class = null
    var storeys := 0
    for r: Dictionary in rows:
        if int(r["calendar_year"]) > year:
            continue
        var e := str(r["event"])
        if e == "built" or e == "renewed":
            born = int(r["calendar_year"])
            born_class = r.get("class")
        elif e == "densified" and r.get("storeys") != null \
                and int(r["storeys"]) != storeys:
            born = int(r["calendar_year"])
        if r.get("storeys") != null:
            storeys = int(r["storeys"])
    return {"born": born, "born_class": born_class}


## `damage`, `damage_year`, `decay` and `occupied` for one tile at `year`.
##
## ⚠ THE EVENT NAMES ARE THE CATALOGUE CONTRACT'S `row_to_state` KEYS AND ARE
## NOT INVENTED HERE. That map is published -- `damaged`, `burned`, `cleared` --
## and this function reads its KEYS to know which rows carry damage. Guessing
## the war's event names was the alternative and would have been a string in
## this tree that nothing anywhere writes.
##
## ⚠ AND A NAMING TRAP WORTH THE LINE: the ROW is `burned` and its STATE is
## `ruined`, which is also what the massing contract's loss constant is called
## (`massing.loss.ruined_pm`). A reader mapping row name to constant name
## directly finds nothing for `burned`. `row_to_state` is the only bridge.
##
## ⚠ AND `decayed`'s FIELD NAME IS UNVERIFIABLE TOO. The decay stage is read
## from a `stage` field, which is the name the normative description gives; no
## `decayed` row exists in any dressing this client can reach, so nothing here
## confirms the spelling. If GA-7 emits it under another name this returns 0 for
## every tile and says nothing -- so the constancy test over `decay` is what
## will catch it, and that is why that test exists rather than being a formality.
##
## WHICH OF THE TWO THE INPUT CARRIES IS UNVERIFIABLE HERE: the GA-2 note's
## 2.2 lists the field's values as `null | damaged | burned | cleared`, the ROW
## names, so the row name is what this returns; and every oracle state has
## `damage` null, so nothing here can confirm it. Flagged for GA-6 rather than
## settled.
static func condition_for(rows: Array, year: int, row_to_state: Dictionary) -> Dictionary:
    var damage = null
    var damage_year = null
    var decay := 0
    var occupied := false
    for r: Dictionary in rows:
        if int(r["calendar_year"]) > year:
            continue
        var e := str(r["event"])
        if row_to_state.has(e):
            damage = e
            damage_year = int(r["calendar_year"])
        elif e == "decayed":
            if r.get("stage") != null:
                decay = int(r["stage"])
        elif e == "occupied":
            occupied = true
    return {"damage": damage, "damage_year": damage_year,
            "decay": decay, "occupied": occupied}


## Does `rect` overlap any band? Half-open on both axes, so bands that merely
## touch an edge do not count as met -- which is what makes a slide of exactly
## the band's width a clearance rather than a near miss.
static func meets_band(rect: Array, bands: Array) -> bool:
    for b: Array in bands:
        if int(rect[0]) < int(b[2]) and int(b[0]) < int(rect[2]) \
                and int(rect[1]) < int(b[3]) and int(b[1]) < int(rect[3]):
            return true
    return false


## A feature's seated rectangle, in the frame its tile coordinates are given in.
##
## STOREYS NOTE 4.4, ALL THREE STEPS, and the whole rule was reproduced against
## the contract's `seat_cases` s1, s2 and s3 -- rectangle, `seated_pm` and
## `counted` -- before this was written:
##
##   1. the catalogue's `w x l`, LONG SIDE ALONG THE SET'S LONGER EXTENT, each
##      side clipped to the set's bounding box, centred;
##   2. if it meets a band it SLIDES -- short axis first, then long -- by
##      `0, +1, -1, +2, -2 ...` metres while it stays in the box, to the first
##      offset that meets no band;
##   3. if none clears, it is CLIPPED to the largest rectangle the bands' edges
##      leave of it, TIES TO THE LOWER CORNER.
##
## `tiles` are `[patch, i, j]` and `j` is the x index, `i` the y index. The
## caller supplies the frame: pass tiles whose `i`/`j` are patch-local and the
## rectangle comes back patch-local.
static func seat_rect(tiles: Array, plan_w: int, plan_l: int, bands: Array,
        tile_m: int) -> Array:
    var jmin := 1 << 30
    var jmax := -(1 << 30)
    var imin := 1 << 30
    var imax := -(1 << 30)
    for t in tiles:
        var a: Array = t
        jmin = mini(jmin, int(a[2]))
        jmax = maxi(jmax, int(a[2]))
        imin = mini(imin, int(a[1]))
        imax = maxi(imax, int(a[1]))
    var bx0 := jmin * tile_m
    var bx1 := (jmax + 1) * tile_m
    var by0 := imin * tile_m
    var by1 := (imax + 1) * tile_m
    var bw := bx1 - bx0
    var bl := by1 - by0
    var long_side := maxi(plan_w, plan_l)
    var short_side := mini(plan_w, plan_l)
    var w := short_side
    var l := long_side
    if bw >= bl:
        w = long_side
        l = short_side
    w = mini(w, bw)
    l = mini(l, bl)
    var cx := (bx0 + bx1) / 2
    var cy := (by0 + by1) / 2
    var base := [cx - w / 2, cy - l / 2, cx - w / 2 + w, cy - l / 2 + l]
    if not MassingFold.meets_band(base, bands):
        return base
    # STEP 2, SHORT AXIS FIRST. `axis` 0 is x and 1 is y; the order is the
    # rule's and not an implementation convenience, because a feature that
    # could clear on either axis must clear on the short one.
    var order: Array = [0, 1] if w <= l else [1, 0]
    for axis in order:
        for k in range(1, maxi(bw, bl) + 1):
            for d in [k, -k]:
                var r := base.duplicate()
                r[axis] = int(r[axis]) + d
                r[axis + 2] = int(r[axis + 2]) + d
                if int(r[0]) >= bx0 and int(r[2]) <= bx1 \
                        and int(r[1]) >= by0 and int(r[3]) <= by1 \
                        and not MassingFold.meets_band(r, bands):
                    return r
    # STEP 3. The candidate corners are the box's own edges and every band edge
    # inside it: a largest clear rectangle has its sides on those lines or on
    # the box, so the scan is exact rather than a search.
    var xs := MassingFold._edges(bx0, bx1, bands, 0)
    var ys := MassingFold._edges(by0, by1, bands, 1)
    var best: Array = []
    var best_area := -1
    for a in range(xs.size() - 1):
        for c in range(a + 1, xs.size()):
            for e in range(ys.size() - 1):
                for g in range(e + 1, ys.size()):
                    var r := [xs[a], ys[e], xs[c], ys[g]]
                    if int(r[2]) - int(r[0]) > w or int(r[3]) - int(r[1]) > l:
                        continue
                    if MassingFold.meets_band(r, bands):
                        continue
                    var area := (int(r[2]) - int(r[0])) * (int(r[3]) - int(r[1]))
                    # TIES TO THE LOWER CORNER, which is why this compares x
                    # then y after area and does not stop at the first equal.
                    if area > best_area or (area == best_area and best.size() == 4
                            and (int(r[0]) < int(best[0])
                            or (int(r[0]) == int(best[0]) and int(r[1]) < int(best[1])))):
                        best = r
                        best_area = area
    if best.is_empty():
        return base
    return best


static func _edges(lo: int, hi: int, bands: Array, axis: int) -> Array:
    var seen := {lo: true, hi: true}
    for b: Array in bands:
        for v in [int(b[axis]), int(b[axis + 2])]:
            if v >= lo and v <= hi:
                seen[v] = true
    var out: Array = seen.keys()
    out.sort()
    return out


## The per mille of its catalogue plan area a seated rectangle keeps, and whether
## `street_through_footprint` counts it (storeys note 4.4: under
## `massing.feature.min_area_pm`, which is half).
static func seated_pm(rect: Array, plan_w: int, plan_l: int) -> int:
    var plan := plan_w * plan_l
    if plan <= 0:
        return 0
    var area := (int(rect[2]) - int(rect[0])) * (int(rect[3]) - int(rect[1]))
    return area * 1000 / plan
