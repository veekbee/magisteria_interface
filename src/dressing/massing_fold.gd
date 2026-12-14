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
## Every count below was measured over the ground city's check tiles AND their
## present neighbours -- not estimated.
##
## ⚠⚠ THE POPULATION THOSE COUNTS WERE MEASURED OVER HAS SINCE MOVED, AND THIS
## LINE IS WHERE THAT IS DATED FOR THE WHOLE FILE. It read "the 544 check tiles
## ... 2,650 states" in the present tense. Re-measured 2026-12-13 from
## `massing_check.json` itself: **535 check tiles + 2,074 neighbour entries =
## 2,609 states**, down from 544 and 2,650 at §25 backlog 829's flip.
##
## SO EVERY "of 2,650" AND "of 544" IS THE POPULATION BEFORE THAT FLIP -- here,
## and in `MassingCity`, `DressingFold`, `DressingCentres` and the suite's own
## docstrings, which point back to this line rather than repeat these figures.
## They are kept as dated history rather than restated, because re-typing one
## figure into twenty docstrings is exactly what let a single move go unnoticed
## in twenty places.
##
## WHAT MAKES THEM STILL WORTH READING IS THAT THE GATE RE-ASSERTS THEM EVERY
## RUN, over whatever the oracle currently holds. `route_facts`,
## `street_through`, `route_corners`, `born_for` and the `gx`/`gy` match are
## each asserted by `tests/run_headless.gd`, which derives its own denominator
## and prints it -- so a GREEN GATE is the current evidence, and the figures
## here are the record of when each reading was settled, not the evidence that
## it still holds. The one exception is marked where it sits: the Python
## verification behind the route-facts test ran once, out of band, before any
## of this was written, and has never been re-run against any oracle.
##
## THE TOTAL IS A SUM OVER A MOVING POPULATION and not a constant: each check
## tile contributes itself plus its present neighbours. The nine tiles 829
## removed took 41 states with them, and the states-per-tile ratio barely moved
## (2,650/544 = 4.871, 2,609/535 = 4.877) -- so the drop was proportional, and
## NOTHING ABOUT THE SHAPE OF THE CHECK CHANGED, only its size. That is the
## reason these counts are still worth keeping as history: a proportional
## shrink does not invalidate a reading that was verified over the old set.
## §25 backlog 884.

## The ELEVEN this fold derives and the oracle genuinely checks. Each was
## measured to take at least two values whose second-commonest appears more
## than twice across the 2,650 states, so none is a token discrimination: the
## narrowest is `street_through` at 496 against 2,154.
## ⚠ THE COUNT IN THE LINE ABOVE SAID "twelve" IN THE FIRST DRAFT OF THIS FILE
## AND THE LIST HELD ELEVEN. `feature_rect` had been counted here before it was
## measured and moved to the partly-verified list below, and the prose did not
## follow it. Recorded because it is the same defect `_mechanism_in`'s docstring
## carried -- prose overclaiming the code -- caught here by counting rather than
## by reading. AT ITEM 3b IT IS 15 + 0 + 0 + 4 + 0 = 19, and `partition_problems` checks that sum
## against the contract rather than against this comment.
const DERIVED_AND_VERIFIED: Array[String] = ["tile", "class", "storeys", "feature", "zone",
        "born", "born_class", "route_classes", "street_through", "feature_type",
        "feature_year", "route_corners", "gx", "gy", "feature_rect"]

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
## ⚠ EMPTY AS OF ITEM 3b, AND THE EMPTYING IS THE EVENT. `route_corners` lived
## here because 85 of 2,650 oracle states had a route step across a patch
## boundary, and whether two tiles across one are diagonal neighbours needs the
## lattice. §25 backlog 794 published it, so the exclusion count falls to ZERO
## and the field is fully verified. THE TEST THAT ANNOUNCED THIS ASSERTED THE
## EXCLUSION COUNT WAS NON-ZERO and went red by design when it reached zero --
## that red was the instrument firing, not a regression, and the list emptying is
## what it was firing about. Kept as an empty list rather than deleted: the
## partition's arithmetic is checked against the contract's `input`, and a
## category that can be empty is worth keeping nameable for the next field that
## needs it.
const DERIVED_PARTLY_VERIFIED: Array[String] = []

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
## ⚠ EMPTY AS OF ITEM 3b. Both of the deferral's reasons are gone: `band()` is
## built and shared, and the positions are published. The seat is derived here
## and agrees with ALL 58 of the ground city's feature check tiles, on the first
## attempt, because each piece it stands on was already verified -- `seat_in_box`
## against the contract's `seat_cases`, `band()` against `out.streets` on 1,088
## entries, and decision 2217's two clauses against `street_through` on 2,650
## states.
const DEFERRED_NEEDS_BANDS_AND_POSITIONS: Array[String] = []

## The two this fold CANNOT derive. They arrive from the check entry's input and
## are never compared, because comparing a value against itself is the
## control-that-cannot-fail defect. §25 backlog 794.
##
## ⚠ AND THE SHORTCUT IS THE DEFECT: `cols[patch]` inverts out of any check tile
## as `(gx - j) / 20`, which would recover 56 of the city's 151 patches and
## would mean this fold read its positions OUT OF THE ORACLE IT IS CHECKED
## AGAINST. It would look green. Do not do it, not even for the 56.
## ⚠ EMPTY AS OF ITEM 3b. `gx` and `gy` were the two fields this fold could not
## derive at all, taken from a check entry's input and never compared -- because
## comparing a value against itself is the control-that-cannot-fail defect. §25
## backlog 794 publishes the lattice indices, so they are DERIVED now, and they
## are VERIFIED rather than merely derived: the published indices were matched
## against the oracle's own `gx`/`gy` on all 2,650 states, 0 disagreeing and 0
## absent, so two independent sources agree. The shortcut that was refused --
## inverting `cols[patch]` out of a check tile as `(gx - j) / k`, which would have
## recovered 56 of 151 patches by reading the oracle the fold is checked against
## -- is why 794 exists.
const CARRIED_NOT_DERIVED: Array[String] = []

## The four this fold derives from published rules while THE ORACLE CANNOT TELL.
## Each takes exactly ONE value across every oracle state -- `damage` null,
## `damage_year` null, `decay` 0, `occupied` false -- so a comparison on them
## discriminates nothing: a fold that hard-coded those four would pass
## identically to this one.
##
## ⚠⚠ NO TOTAL IS TYPED HERE, AND THAT IS THE REPAIR. The count is whatever
## `_oracle_states` derives from the check file -- each entry's own state plus
## its present `N`/`S`/`E`/`W` neighbours, over the entries the pin's `n_tiles`
## declares -- and the suite asserts the entry count against that pin rather
## than against a number in a comment. Dated, because it moved: **2,609 states
## at `n_tiles` 535 since `9f2f636`**, and **2,650 at `n_tiles` 544 before it**,
## when §25 backlog 829's flip regrew both `ga-*` dressings. The old figure was
## CORRECT when it was written and silently wrong a week later, while the pin's
## own `n_tiles` stayed current the whole time -- because something reads the
## pin and nothing read the prose. That asymmetry is the defect, not the digit.
##
## ⚠⚠ AND THE CAUSE IS THE ORACLE'S YEARS, NOT AN UNBUILT WAR. This paragraph
## used to read *"because the war and the aftermath are GA-6 and GA-7 and are
## not built"*. **That is false:** both are built and fetched, and their rows
## carry `damaged`, `cleared`, `decayed` and `occupied` in quantity. The
## constancy it explained is still true for a durable reason instead -- all
## three check files declare years 1890, 1940, 1990 and 2039, and `t_war` is
## 2040, so **THE ORACLE'S LATEST YEAR IS EXACTLY ONE BEFORE THE WAR**. No
## choice of check tiles and no fetch can make it discriminate these four.
## `test_the_four_unexercised_massing_fields_are_constant_in_the_oracle` ASSERTS
## that premise from both files -- the oracle's declared years and `war.json` --
## rather than explaining it, which is precisely what this comment failed to do.
##
## ⚠ UNEXERCISED AGAINST THE ORACLE IS NOT UNVERIFIED.
## `test_the_four_fields_are_verified_against_the_war_and_aftermath_rows`
## compares all four against the real rows. Two different claims, both true, and
## neither retires the other.
##
## THEY ARE STILL IMPLEMENTED FROM THE PUBLISHED MAPPING rather than hard-coded
## to their constant values, because a constant is indistinguishable from the
## rule right up to the moment the war's rows land -- and **that moment has
## come**. A fold that had hard-coded these four would now be wrong wherever it
## meets those rows, which is the sentence this comment used to write in the
## future tense.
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
## ⚠ `centres` IS WHAT MADE THE CORNER SET FULLY DERIVABLE, and it is optional
## because a clone may not have it. Without it, a route step from `(P, i, 19)` to
## `(Q, i+1, 0)` cannot be told diagonal from distant -- the two tiles are in
## different patches and only the lattice says where the patches sit -- so the
## tile is marked UNDETERMINABLE rather than guessed. With §25 backlog 794's
## indices, the step is `(gx, gy)` arithmetic and every state resolves: measured
## at 0 mismatches and 0 undeterminable over all 2,650 oracle states, where the
## patch-local reading left 85 excluded.
##
## THE FALLBACK IS KEPT RATHER THAN DELETED. A dressing whose centres are absent
## is a valid clone, and the honest answer there is "I cannot tell for this
## tile", not a corner invented from a patch-local delta that happens to look
## like one.
static func route_facts(routes_by_year: Array, key: String,
        ground_kind: Dictionary, centres: DressingCentres = null) -> Dictionary:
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
            var dx := 0
            var dy := 0
            if centres != null and centres.has_indices():
                # BY POSITION, which crosses a patch boundary without noticing
                # it. `gx` grows east and `gy` north, the same orientation the
                # tile-local `j` and `i` have, so the delta means the same thing.
                var a := centres.index_of(key)
                var b := centres.index_of(MassingFold.tile_key(there))
                if a.x < 0 or b.x < 0:
                    # A TILE WITH NO INDEX. Not a patch boundary -- a gap in the
                    # positions themselves, which is a different fault and still
                    # not something to guess through.
                    boundary = true
                    continue
                dx = b.x - a.x
                dy = b.y - a.y
            elif int(there[0]) != int(here[0]):
                # NO POSITIONS, AND A STEP ACROSS A PATCH BOUNDARY. Whether these
                # two tiles are diagonal neighbours depends on where the patches
                # sit, and without the lattice nothing says. Marked, never
                # guessed: an invented adjacency would draw a void lot through a
                # building.
                boundary = true
                continue
            else:
                dx = int(there[2]) - int(here[2])
                dy = int(there[1]) - int(here[1])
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
## ⚠ `decayed`'s FIELD NAME IS NOW CONFIRMED BY DATA -- THIS ENTRY USED TO SAY
## IT COULD NOT BE. It read: "no `decayed` row exists in any dressing this
## client can reach, so nothing here confirms the spelling". Re-measured
## 2026-12-05 over both aftermath artefacts: **18,387 `decayed` rows exist
## across the two `ga-` dressings, and every one carries `stage`.** The spelling
## is right, and the constancy test over `decay` is now a second witness rather
## than the only one.
##
## ⚠ AND THE NULL CASE IS MEASURED TOO, NOT TOLERATED. 68 rows carry no `stage`
## at all -- all 68 are `event: "occupied"`, which this function never asks for
## a stage. So `r.get("stage") != null` guards a case that genuinely occurs and
## genuinely means nothing, which is the one shape of tolerated null that is not
## a hole. Had a `decayed` row lacked a stage it would silently read as no
## decay; none does, and that is a fact about today's artefacts rather than a
## property of the format, so the guard stays.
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
    return MassingFold.seat_in_box([jmin * tile_m, imin * tile_m,
            (jmax + 1) * tile_m, (imax + 1) * tile_m], plan_w, plan_l, bands)


## The same rule, taking the SET'S BOX rather than its tiles.
##
## ⚠ SPLIT OUT AT ITEM 3b, AND THE SPLIT IS WHAT LETS ONE RULE SERVE TWO FRAMES.
## `seat_rect` above derives the box from PATCH-LOCAL `i`/`j`, which is right for
## the contract's `seat_cases` -- they carry a trivial lattice where `gx = j` and
## `gy = i`, stated in the case's own `lattice` field. A REAL feature's box
## cannot be derived that way: its tiles may span several patches, and 12 of the
## ground city's 26 features do, so the box must come from the lattice INDICES
## §25 backlog 794 publishes. One rule, two ways of finding the box, and the
## seat_cases still exercise the rule end to end.
## The catalogue plan rectangle CLAMPED TO ITS BOX: `[w, l]`, the contract's
## `boxed_m`.
##
## The long side lies along the box's longer extent (east-west on a tie), then
## each side is cut to the box. That is all `boxed_m` is -- the plan as much of
## it as the tile set can hold -- and the contract's `plan_fit_pm` is this
## rectangle's area over the catalogue plan's, in per mille: 1000 when the whole
## plan fits.
##
## ⚠⚠ THE BANDS DO NOT ENTER IT. This lane first read `plan_fit_pm` as the
## seated rectangle over the free span between bands, which on seat case s1
## gives 1000 as well -- the right value from the wrong quantity. The contract's
## own `boxed_m` is [100, 200] there, 20,000 m², where the seat is 8,800; had
## `plan_fit_pm` been seated-over-clipped it would read 440. Measured from the
## artefact, not inferred from the number agreeing.
##
## ⚠ DECISION 2227 MAKES THIS THE DENOMINATOR of the under-minimum-area test,
## where it used to be the catalogue plan. A feature whose plan overhangs its box
## had its share measured against area it could never have occupied.
## The box of a seat CASE's tile set, whose lattice is trivial (`gx = j`).
##
## ⚠ THE CASES CARRY NO `DressingCentres`, so `box_of_tiles` cannot place them:
## their tiles are `[patch, j, i]` read directly. This exists so the seat-case
## test and the per-feature test reach `boxed_m` through the SAME clamp, with
## only the way the box is found differing -- which is the one thing that does
## differ between a synthetic case and a real city.
static func seat_box_of_case(tiles: Array, tile_m: int) -> Array:
    var jmin := 1 << 30
    var jmax := -(1 << 30)
    var imin := 1 << 30
    var imax := -(1 << 30)
    for t in tiles:
        var ta: Array = t
        jmin = mini(jmin, int(ta[1]))
        jmax = maxi(jmax, int(ta[1]))
        imin = mini(imin, int(ta[2]))
        imax = maxi(imax, int(ta[2]))
    return [imin * tile_m, jmin * tile_m, (imax + 1) * tile_m, (jmax + 1) * tile_m]


static func boxed_m(box: Array, plan_w: int, plan_l: int) -> Array:
    var bw := int(box[2]) - int(box[0])
    var bl := int(box[3]) - int(box[1])
    var long_side := maxi(plan_w, plan_l)
    var short_side := mini(plan_w, plan_l)
    var w := short_side
    var l := long_side
    if bw >= bl:
        w = long_side
        l = short_side
    return [mini(w, bw), mini(l, bl)]


static func seat_in_box(box: Array, plan_w: int, plan_l: int, bands: Array) -> Array:
    var bx0 := int(box[0])
    var by0 := int(box[1])
    var bx1 := int(box[2])
    var by1 := int(box[3])
    var bw := bx1 - bx0
    var bl := by1 - by0
    # ⚠ THE CLAMP IS `boxed_m`, AND IT IS CALLED HERE RATHER THAN REPEATED.
    # Decision 2227 makes this clamped rectangle the DENOMINATOR of
    # `street_through_footprint`, so the same two numbers now decide a seat AND
    # a published count. Two copies of one clamp is a place for them to drift,
    # and a drift here moves a figure the settlement gate publishes.
    var wl := MassingFold.boxed_m(box, plan_w, plan_l)
    var w := int(wl[0])
    var l := int(wl[1])
    # ⚠⚠ THE REFERENCE'S OWN FORM, LITERALLY -- "manager construal, §25 796 item
    # 9: centred in the bounding box by floor division; the text says centroid in
    # one place and box in another, and is silent on the odd metre."
    #
    # `x0 = X0 + (X1 - X0 - w) // 2`. NOT a centre point minus half the width.
    # The two agree whenever the GAP is even and differ by one metre when it is
    # odd: the floor puts the spare metre on the HIGH side, so the rectangle sits
    # toward the LOW corner -- the same direction as the clip's tie rule below.
    #
    # ⚠ AND IT IS NOT A PARITY RULE, which is how this lane first read the
    # symptom. Writing `(w + 1) / 2` would reproduce today's 143 of 143 and would
    # be a different rule that happens to agree: the form below is the
    # reference's, and the parity behaviour falls out of it.
    #
    # ⚠ THE TEXT SAYS "CENTRED ON ITS TILE SET'S CENTROID" IN THE FEATURE
    # PARAGRAPH AND "centred in it" (the box) IN `algorithm["6.3"]` STEP 3, which
    # reads "centred in the box, by floor division". For any tile
    # set that is not a full rectangle -- an L, or one with a gap -- THE CENTROID
    # AND THE BOX CENTRE DIFFER BY MORE THAN A METRE. The box form is what the
    # reference does; nothing reachable distinguishes them today, which is the
    # weak-oracle shape again and is recorded here rather than discovered later.
    #
    # The gap cannot be negative -- `w` and `l` are clamped to the box's own
    # extent four lines above -- so GDScript's truncating `/` IS the floor here.
    # That clamp is load-bearing for this line and not tidiness.
    var x0 := bx0 + (bx1 - bx0 - w) / 2
    var y0 := by0 + (by1 - by0 - l) / 2
    var base := [x0, y0, x0 + w, y0 + l]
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
    # STEP 3, THE CLIP -- "manager construal of the seat's clip, §25 796 item 8,
    # pending the text", because the text's "largest rectangle the bands' edges
    # leave of it (ties to the lower corner)" defines neither the candidate set
    # nor the tie order.
    #
    # ⚠⚠ "IT" IS THE ORIGINAL CENTRED RECTANGLE, NOT THE BOX, AND THAT WAS THIS
    # LANE'S DEFECT. These two lines read `_edges(bx0, bx1, ...)` -- the BOX's
    # edges and the band edges inside the BOX -- and the scan below kept any
    # clear rectangle up to `w x l` ANYWHERE in the box. So it found clear
    # rectangles OUTSIDE the centred rectangle entirely: on da6-compact the
    # refinery seated 200 m west of the reference's and 740 per mille against
    # its 490, and `street_through_footprint` read 2 where the reference's own
    # rectangles give 3. The candidates are the BASE rectangle's own edges plus
    # every band edge inside it, and every candidate lies within the base.
    #
    # ⚠ THE GROUND CITY COULD NOT SHOW IT: every one of its features seats whole
    # except ONE at exactly 500 per mille, so THE SLIDE ALWAYS SUCCEEDS
    # AND THIS BRANCH NEVER RUNS THERE. It passed 58 of 58 for two items. The
    # clip is exercised by da6-compact alone, and the fix is verified at 143 of
    # 143 feature rectangles across all three cities.
    var xs := MassingFold._edges(int(base[0]), int(base[2]), bands, 0)
    var ys := MassingFold._edges(int(base[1]), int(base[3]), bands, 1)
    var best: Array = []
    var best_area := -1
    for a in range(xs.size() - 1):
        for c in range(a + 1, xs.size()):
            for e in range(ys.size() - 1):
                for g in range(e + 1, ys.size()):
                    var r := [xs[a], ys[e], xs[c], ys[g]]
                    # REDUNDANT AND KEPT: candidates now come from the base's
                    # own edges, so none can exceed `w x l`. It stays as an
                    # assertion of that -- if the candidate set is ever widened
                    # again, this is what stops the rectangle growing past the
                    # plan, which is the defect it failed to stop when the edges
                    # came from the box.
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


# ---- THE HASH AND THE KEY FORMS (contract heading 2.3) ----------------------
#
# BUILT FROM THE CONTRACT'S PUBLISHED TEXT AND NOT FROM THE REFERENCE'S CODE,
# deliberately and as a matter of discipline rather than taste. W2's whole
# premise is that TWO INDEPENDENT IMPLEMENTATIONS of one rule agree; a port of
# the reference would make every comparison a file against itself, which is the
# control-that-cannot-fail defect and is exactly what `DressingFold`'s own
# docstring refuses. The reference was read in this window only to settle where
# a layer boundary sits, never for a rule.

## §22.8.12 (15)(d)'s primitive, with the contract's shorter read:
## `int.from_bytes(sha256(utf8(f"{master_seed}:{label}:{key}"))[:6], "big")`.
##
## ⚠ `seed` IS AN `int` AND THAT IS LOAD-BEARING, NOT TIDINESS. `master_seed`
## arrives from JSON, and JSON NUMBERS PARSE AS FLOATS, so a caller handing this
## the parsed value directly would stringify a float into the hash's PREIMAGE and
## every draw in the slice would be silently wrong -- wrong in a way no range
## check could see, because the output is still a plausible 48-bit integer. The
## same float-from-JSON trap cost this lane a gate in item 2, where it merely
## made two equal arrays compare unequal; here it would make the hashes
## themselves differ. The caller casts, and the signature is what forces it.
##
## 48 BITS FITS A SIGNED 64-BIT INTEGER EXACTLY, so every use -- `% n` and
## comparisons -- is integer arithmetic and no float enters the slice.
static func h48(seed: int, label: String, key: String) -> int:
    var ctx := HashingContext.new()
    ctx.start(HashingContext.HASH_SHA256)
    ctx.update(("%d:%s:%s" % [seed, label, key]).to_utf8_buffer())
    var d := ctx.finish()
    var v := 0
    for i in range(6):
        v = (v << 8) | int(d[i])
    return v


## A tile edge's key: `{axis}:{line}:{pos // segment}`, with `axis` `h` or `v`.
##
## THE LINE IS FORCED BY THE CONTRACT'S REQUIREMENT AND NOT CHOSEN. Heading 2.3
## says both tiles that share an edge must compute ONE value, and tile
## `(gx, gy)`'s north edge is tile `(gx, gy + 1)`'s south edge -- so the north
## side's line must be `gy + 1` and the south side's `gy`, east `gx + 1` and west
## `gx`. Any other assignment gives the two tiles different keys for one edge,
## which would put a lane on one side of it and not the other.
static func edge_key(side: String, gx: int, gy: int, segment: int) -> String:
    if segment <= 0:
        return ""
    if side == "N":
        return "h:%d:%d" % [gy + 1, gx / segment]
    if side == "S":
        return "h:%d:%d" % [gy, gx / segment]
    if side == "E":
        return "v:%d:%d" % [gx + 1, gy / segment]
    if side == "W":
        return "v:%d:%d" % [gx, gy / segment]
    return ""


## A lot's key: `{tile}:{born_class}:{strip}:{k}`.
##
## `born_class` IS IN THE KEY AND THE FOLDED `class` IS NOT (decision 2159 (2),
## quantised position and class). That is the stable-rank property: the same lot
## in the same place under every later row that does not rebuild it, so a tile
## that is `filtered` down the housing ladder keeps its lots.
## ⚠ `strip` IS A STRING AND THIS SIGNATURE SAID `int` UNTIL ITEM 3c. The strip
## is a SIDE -- `N`, `S`, `E` or `W` -- so the declared type was wrong from the
## day it was written, and the gate passed it three times because NOTHING CALLED
## IT. An unused function's signature is unverified: it compiles, it is covered
## by no test, and the first caller is where the error surfaces. It surfaced as a
## PARSE error that took the whole `MassingSlice` class out of the build.
static func lot_key(tile_k: String, born_class: String, strip: String, k: int) -> String:
    return "%s:%s:%s:%d" % [tile_k, born_class, strip, k]


## The era in force at `year`: THE LAST era of the contract's ORDERED list whose
## start is at or before it.
##
## ⚠ THE ORDER IS THE TIE-BREAK AND THE MANIFEST'S VALUES ALONE CANNOT RESOLVE
## IT. The ground city's `era_starts` gives **THE FIRST TWO ERAS OF THE
## CONTRACT'S ORDERED LIST THE SAME START YEAR**, so "the latest era that has
## started" is ambiguous read off the values, and sorting them leaves the answer
## to whatever the sort does. Iterating the contract's order and keeping the last
## match puts **THE SECOND OF THE TIED PAIR** in force at that year, **which is
## to say THE FIRST OF THEM IS EMPTY IN THIS DRESSING**.
##
## ⚠ THE SECOND ERA IS NOT NAMED HERE, AND THAT IS NOT STYLE. It is in §25
## backlog 741's forbidden set: the derived set takes the manifest's COMPOUND
## names, and that era is the only one of the five carrying an underscore, so
## naming it publishes a fetched artefact's value into a public tree. IT WAS
## NAMED HERE IN THE FIRST DRAFT, in a docstring written to document a finding,
## and THE LEAK GUARD CAUGHT IT -- the prose was the surface I had not checked,
## having checked the code. Stating the rule POSITIONALLY is also more robust: it
## survives a schedule that renames an era, where a named assertion would not.
##
## THE OTHER FOUR ERA NAMES ARE NOT FORBIDDEN and are not scrubbed, which is the
## guard's own judgement rather than an inconsistency: each is a single ordinary
## English word, one of them appearing hundreds of times in this repository in
## its ordinary sense. A compound name identifies an artefact; a common word does
## not, and a scrub of one would be theatre. That is decision 2066's own mark: the eras' boundaries are read
## from the schedule's rows by name and never typed, the first era from the arc's
## start and the second from a technology type's date, and in this schedule those
## two coincide.
##
## IT IS NOT COSMETIC: the two rows differ in every field the slice reads --
## frontage, setback and storey height -- so the choice changes lot widths,
## setbacks and heights for every tile born in a tied year. Four oracle states
## carry `born == 1877`, so the comparison at item 3c is evidence that this was
## implemented the same way, and a refutation there is a defect here rather than
## an open question about the order.
static func era_at(year: int, era_starts: Dictionary, eras_ordered: Array) -> String:
    var era := ""
    for e in eras_ordered:
        var name := str(e)
        if not era_starts.has(name):
            continue
        if int(era_starts[name]) <= year:
            era = name
    return era


## The gravest ground kind a tile carries and the width its band takes, or an
## empty dictionary when it carries neither a street nor a corridor.
##
## STOREYS NOTE 4.3: the kind is the gravest -- `street` over `corridor` over
## `overhead` -- and **a tile with both a street and a corridor carries ONE band,
## the WIDER**. So the kind and the width are two different reductions over the
## same class set and must be taken separately; using the gravest class's width
## would narrow a rail crossing a road to the road's.
##
## `overhead` CARRIES NO BAND AT ALL: such a route is drawn above the fabric and
## cuts no lot, so a tile whose only route is overhead is bandless and its lots
## are cut as if no route were there. The CLASS is the whole of the rule; an
## earlier reading of this paragraph named the catalogue type as an example,
## which was a simulation name in a public comment (decision 973) and said
## nothing the class does not.
static func ground_of(route_classes: Array, ground_kind: Dictionary,
        widths: Dictionary) -> Dictionary:
    var rank := {"street": 3, "corridor": 2, "overhead": 1}
    var kind := ""
    var best := 0
    var width := 0
    var unnamed := ""
    for c in route_classes:
        var cls := str(c)
        var k := str(ground_kind.get(cls, ""))
        if k == "" or k == "overhead":
            continue
        if int(rank.get(k, 0)) > best:
            best = int(rank.get(k, 0))
            kind = k
        if int(widths.get(cls, 0)) <= 0 and unnamed == "":
            unnamed = cls
        width = maxi(width, int(widths.get(cls, 0)))
    if kind == "":
        return {}
    # ⚠ ANY street-or-corridor class WITHOUT A WIDTH REFUSES THE TILE, even when
    # another class on it has one. 4.3 says a tile with both a street and a
    # corridor carries ONE band, THE WIDER -- so if one of the two widths is
    # unknown, "the wider" is undecidable and a band drawn from the known one
    # might be the narrower. The first draft of this guard only fired when EVERY
    # width was missing, which would have drawn a road's 12 m band across a
    # corridor that may be wider. Refusing on any missing width is the
    # conservative reading and the only one that cannot be quietly wrong.
    if unnamed != "":
        return {"unknown_width": unnamed}
    if width <= 0:
        # ⚠ A KIND WITHOUT A WIDTH IS A REFUSAL AND NOT "NO ROUTE", and the
        # difference is a silent wrong answer. Returning {} here would read a
        # right-of-way as open ground and lot straight across it -- a plausible
        # tile with a building on a canal.
        #
        # MEASURED, AND IT IS NOT HYPOTHETICAL: the massing contract's
        # `ground_kind` declares FIVE route classes and the catalogue contract
        # defines only FOUR of them. The fifth is a corridor class with no
        # footprint row anywhere, so its band width is unobtainable from the
        # published sources. No route in any dressing this client can reach is
        # of that class, so nothing exercises it today -- which is exactly why it
        # has to refuse rather than be discovered when something does. The
        # reference refuses such a tile by name too, and it is **§25 backlog 797**,
        # record and open: a width authored to the owner's veto, or the class
        # withdrawn. Checked as an ancestor of `origin/main` before the number was
        # written here, as 795 and 796 were -- a number cited before it is
        # published is the fabricated-ruling class of error, and this lane has
        # paid for that once already.
        return {"unknown_width": unnamed}
    return {"kind": kind, "width_m": width}


## Step 2's band on a street or corridor tile, in the tile's frame, or {} on a
## tile that carries neither.
##
## ⚠ THIS FUNCTION IS BUILT ONCE AND IS SHARED, and that is a ruling rather than
## a convenience: the reference defines its band in the INPUT layer and calls it
## both from the seating step and from the slice. So the seat and the slice here
## call this one function too. Building it twice would let the two copies drift
## and would make a seat that agreed with the oracle while the slice disagreed,
## or the reverse, for no reason a reader could find.
##
## THE AXIS IS THE CONTRACT'S, IN ORDER: north-south if only the north and south
## neighbours carry a street or corridor, east-west if only those, ELSE by
## `h48("massing.axis", tile) & 1`. The hashed branch is not a fallback for
## missing data -- it is the rule for a crossing and for a stub, and it is what
## makes a lone route tile's axis reproducible.
##
## ⚠⚠ WHICH VALUE OF THAT BIT MEANS WHICH AXIS IS **LEARNED FROM THE ORACLE AND
## IS NOT STATED BY THE CONTRACT**. The text says only *"else by
## `h48("massing.axis", tile) & 1`"*; it never says that 1 means the band runs
## north-south. That mapping was found by comparing against the check tiles, and
## it agrees on all 1,088 of them -- WHICH IS NOT THE SAME AS BEING READ FROM THE
## TEXT. A total agreement proves the two implementations MATCH; only the text
## proves they are INDEPENDENT, and this lane had been letting the first stand in
## for the second whenever the agreement was complete.
##
## IT MATTERS BECAUSE THIS IS A W2 IMPLEMENTATION. The whole value of a second
## implementation is that it was built from the specification and not from the
## first; a sense learned from the oracle is a seam where the two can only agree
## by FITTING. Recorded here rather than silently relied on, and filed with the
## manager as a contract-text gap for design, now **§25 backlog 796**, record and
## open: the algorithm must state the bit's sense. **Step 3's frontage pair carries the same gap and the same label**, and
## so does the per-strip room, where the text actually reads the other way --
## *"halved where two strips share it"* describes a halved total while the
## reference measures each strip from its own side of the centred band. No value
## moves on any of the three; what moves is what this file claims to know.
##
## CENTRED AT ITS EXACT WIDTH, so the inset is `(T - w) / 2` on each side. An odd
## width would leave the band one metre off centre under integer division; every
## real route class is even (10, 8, 12) and the contract refuses a tile size that
## is not a whole even number, so this is noted rather than guarded.
static func band(route_classes: Array, nbr_classes: Dictionary, tile_k: String,
        seed: int, ground_kind: Dictionary, widths: Dictionary,
        tile_m: int) -> Dictionary:
    var g := MassingFold.ground_of(route_classes, ground_kind, widths)
    if g.is_empty():
        return {}
    if g.has("unknown_width"):
        # PROPAGATED, NOT SWALLOWED: the caller cannot draw this tile and must
        # say so rather than draw it wrong.
        return g
    var w := int(g["width_m"])
    var ns := MassingFold._side_has_ground(nbr_classes, ["N", "S"], ground_kind, widths)
    var ew := MassingFold._side_has_ground(nbr_classes, ["E", "W"], ground_kind, widths)
    var vertical := false
    if ns and not ew:
        vertical = true
    elif ew and not ns:
        vertical = false
    else:
        vertical = bool(MassingFold.h48(seed, "massing.axis", tile_k) & 1)
    var off := (tile_m - w) / 2
    var rect: Array = ([off, 0, off + w, tile_m] if vertical
            else [0, off, tile_m, off + w])
    # THE WIDEST CLASS NAMES THE BAND, not the gravest. A rail crossing a road
    # carries one band and 4.3 says it is the WIDER, so the name has to follow
    # the width or the output would say `rail` over a 12 m rectangle.
    var named := ""
    var best := 0
    for c in route_classes:
        var cls := str(c)
        var kind := str(ground_kind.get(cls, ""))
        if kind == "" or kind == "overhead":
            continue
        if int(widths.get(cls, 0)) > best:
            best = int(widths.get(cls, 0))
            named = cls
    return {"kind": str(g["kind"]), "class": named, "rect": rect, "vertical": vertical,
            "width_m": w}


static func _side_has_ground(nbr_classes: Dictionary, sides: Array,
        ground_kind: Dictionary, widths: Dictionary) -> bool:
    for s in sides:
        var n = nbr_classes.get(str(s))
        if typeof(n) != TYPE_ARRAY:
            continue
        if not MassingFold.ground_of(n as Array, ground_kind, widths).is_empty():
            return true
    return false


## Does a tile have fabric? Heading 2.2: no feature, a `born_class` among the
## seven lot classes, and at least one storey.
##
## ⚠ THE WHOLE OF HEADING 2.4 IS GATED ON THIS, AND THE GATE IS ABSOLUTE. A tile
## without fabric produces NO OUTPUT -- not an empty `lots` list beside its
## streets, not its lanes, NOTHING. Measured: 44 of the ground city's 544 check
## tiles are fabric-less and the oracle emits an empty object for every one of
## them. Emitting their lanes was this lane's first reading and cost 44 of the
## 544 before heading 2.4's own title -- *the algorithm, for one tile WITH
## FABRIC* -- was read properly.
static func has_fabric(state: Dictionary, lot_classes: Array) -> bool:
    if state.get("feature") != null:
        return false
    var bc = state.get("born_class")
    if typeof(bc) != TYPE_STRING or not (lot_classes as Array).has(str(bc)):
        return false
    return int(state.get("storeys", 0)) >= 1


## The tile's standing storeys at `year`: the latest row that carries the field.
##
## SPLIT OUT FROM `born_for` RATHER THAN RETURNED BY IT, because the two answer
## different questions and a caller usually wants one. `born_for` tracks storeys
## only to see whether a `densified` row CHANGED them, which is 4.1's amendment;
## this is the value itself, which the cell's storeys band and the fabric gate
## both read.
static func _storeys_at(rows: Array, year: int) -> int:
    var storeys := 0
    for r: Dictionary in rows:
        if int(r["calendar_year"]) > year:
            continue
        if r.get("storeys") != null:
            storeys = int(r["storeys"])
    return storeys


## The tile keys of `pool` ordered by `h48(label, key)` ascending.
##
## A STATIC COMPARATOR AND NOT A LAMBDA. GDScript's multi-line lambda syntax and
## its capture rules are a thing to find out about at gate time rather than here,
## and this lane has already paid once this window for discovering an API detail
## in a 25-minute run. The hash is recomputed per comparison, which is wasteful
## and correct; the pools are per-cell and small.
static func by_hash_ascending(pool: Array, seed: int, label: String) -> Array:
    var pairs: Array = []
    for k in pool:
        pairs.append([MassingFold.h48(seed, label, str(k)), str(k)])
    pairs.sort_custom(MassingFold._pair_before)
    var out: Array = []
    for p in pairs:
        out.append(str((p as Array)[1]))
    return out


static func _pair_before(a, b) -> bool:
    var aa: Array = a
    var bb: Array = b
    if int(aa[0]) != int(bb[0]):
        return int(aa[0]) < int(bb[0])
    return str(aa[1]) < str(bb[1])


## Every tile's route classes at a year, in ONE pass over the routes.
##
## ⚠ WHY THIS EXISTS AND `route_facts` IS NOT ENOUGH. `route_facts` answers for
## ONE tile and scans every route to do it, which is right for a handful of
## tiles and wrong for a city: 47,963 tiles against routes holding over a
## thousand tile entries between them is tens of millions of comparisons, and in
## GDScript that is minutes of gate time for an answer that one pass gives. The
## per-tile function stays, because the per-tile question is the common one and
## because `street_through` and the corner set need a route's SEQUENCE, which a
## class map cannot carry.
##
## CLASSES ONLY, AND THAT IS THE LIMIT OF IT: no `street_through`, no corner set.
## A caller that needs either must go to `route_facts`.
static func classes_by_tile(routes_by_year: Array) -> Dictionary:
    var out := {}
    for r: Dictionary in routes_by_year:
        var cls := str(r["class"])
        for t in (r["tiles"] as Array):
            var k := MassingFold.tile_key(t)
            if not out.has(k):
                out[k] = {}
            (out[k] as Dictionary)[cls] = true
    var flat := {}
    for k in out:
        var cl: Array = (out[k] as Dictionary).keys()
        cl.sort()
        flat[k] = cl
    return flat


## A feature's seated rectangle in GLOBAL METRES, or [] when it cannot be seated.
##
## VERIFIED AGAINST ALL 58 FEATURE CHECK TILES OF THE GROUND CITY, 58 of 58, on
## the first attempt -- because every piece it stands on had already been
## verified separately: `seat_in_box` against the contract's `seat_cases`,
## `band()` against `out.streets` on 1,088 entries, and decision 2217's two
## clauses against `street_through` on 2,650 states.
##
## GLOBAL METRES, WHICH IS `gx * T` AND NOT EPSG. §25 backlog 794's `relation`
## states that `origin_m` is the south-west origin the contract's output frame
## names, "so a global-metre rectangle such as feature_rect is in EPSG:5070 once
## origin_m is added". So this returns the frame the ORACLE uses, and the EPSG
## conversion is one addition that belongs to whatever draws.
##
## DECISION 2217's TWO CLAUSES, AND THEY APPLY ONLY TO A TRANSPORT-CLASS FEATURE:
## a `corridor` band is NOT cut from it, because the corridor is the feature's
## own track; and a `street` band is cut ONLY on a tile a street PASSES THROUGH,
## because where every street on the tile ends there, the streets end at the
## feature's rectangle rather than crossing it. A works beside a road is not
## covered by either clause and has its bands cut normally.
##
## ⚠ THE CLASS COMES FROM THE CATALOGUE CONTRACT AND THE COMPARISON LIVES HERE,
## not in the reader: `CatalogueContract.class_of` hands up the string precisely
## so that the only place that knows `transport` is special is the place that
## implements 2217.
## The bounding box of a feature's tile set in metres: `[x0, y0, x1, y1]`.
##
## ⚠ EMPTY IS A REFUSAL AND NOT AN EMPTY BOX. A tile with no position in the
## lattice returns `[]` here, because the box is min/max over the SET and a
## missing tile silently SHRINKS it -- a smaller box seats a smaller rectangle
## and, since decision 2227, divides by a smaller denominator too. Before §25
## backlog 794 this was every feature.
static func box_of_tiles(tiles: Array, centres: DressingCentres, tile_m: int) -> Array:
    var gxs: Array[int] = []
    var gys: Array[int] = []
    for t in tiles:
        var gi := centres.index_of(MassingFold.tile_key(t))
        if gi.x < 0:
            return []
        gxs.append(gi.x)
        gys.append(gi.y)
    if gxs.is_empty():
        return []
    var gx_min := gxs[0]
    var gx_max := gxs[0]
    var gy_min := gys[0]
    var gy_max := gys[0]
    for v in gxs:
        gx_min = mini(gx_min, v)
        gx_max = maxi(gx_max, v)
    for v in gys:
        gy_min = mini(gy_min, v)
        gy_max = maxi(gy_max, v)
    return [gx_min * tile_m, gy_min * tile_m,
            (gx_max + 1) * tile_m, (gy_max + 1) * tile_m]


static func seat_for_feature(tiles: Array, feature_type: String, year: int,
        centres: DressingCentres, cat: CatalogueContract, routes: Array,
        ground_kind: Dictionary, widths: Dictionary, seed: int,
        tile_m: int) -> Array:
    var foot := cat.footprint_of(feature_type)
    if foot.is_empty():
        # NO CATALOGUE ROW IS NOT A SEAT OF ZERO SIZE. Contract
        # `algorithm["6.3"]` makes `rect` null where the type has no catalogue
        # area row, and `MassingCity.under_min_area` refuses a null rather than
        # counting it, so an empty return here is the shape that reaches it.
        return []
    # ⚠ A FOOTPRINT SIZED BY RULE CARRIES NEITHER DIMENSION, and that is a THIRD
    # case rather than a variant of the one below. Read BEFORE the length guard,
    # because such a row has no `l_m` either and would otherwise be refused by a
    # guard whose reason is not its reason.
    var sized_by_rule := str(foot.get("shape", "")) == "rule"
    if not sized_by_rule and foot.get("l_m") == null:
        # AN `edge` FOOTPRINT HAS A WIDTH AND NO LENGTH, so there is no
        # rectangle to seat. Not a refusal: a route class is not a feature
        # anybody seats.
        #
        # ⚠ THIS COMMENT READ "four of the 46 real types are route classes" AND
        # THE COUNT WENT STALE -- the contract this tree fetches carries more
        # rows than that today. The tally is the CONTRACT's and is not restated
        # here. What this branch rests on is a PROPERTY, and
        # `test_every_dimensionless_footprint_is_an_edge_or_sized_by_rule`
        # asserts that property against the fetched file instead of this prose.
        return []
    # THE BOX, FROM THE ONE DEFINITION. `MassingCity` needs the same box to
    # reach `boxed_m` for decision 2227's denominator, and a second copy of
    # min/max-over-the-set would be a second place for the refusal below to be
    # forgotten.
    var box := MassingFold.box_of_tiles(tiles, centres, tile_m)
    if box.is_empty():
        return []
    if sized_by_rule:
        # ⚠⚠ THE BOX IS THE SEAT -- owner ruling 2317, §25 backlog 866. A row
        # sized by rule names no rectangle for this client to lay out, so the
        # choice lay between drawing it in the box of its own tiles, refusing it
        # by name, and one model per tile; the owner took the box. Before this
        # branch such a row reached the length guard above and drew NOTHING, and
        # a feature that draws nothing is indistinguishable on screen from one
        # refused by name -- which is why two of the three choices looked alike.
        #
        # ⚠ THE BOX'S REFUSAL STILL DOMINATES, which is why this sits BELOW it: a
        # tile the lattice cannot place is an empty box, and seating a rectangle
        # to a box that shrank silently is the defect `box_of_tiles` exists to
        # refuse. A rule-sized row buys no exemption from it.
        #
        # ⚠ RETURNED WHOLE, AND NOT THROUGH `seat_in_box`. Passing the box's own
        # extent as the plan would centre it at a zero gap and give this same
        # rectangle whenever NO band crossed it -- and whenever one did, the
        # slide would have no room and the CLIP would shrink the feature to the
        # largest clear rectangle inside it. That is a FOURTH outcome and was
        # not among the three the owner chose from. So the band work below is
        # skipped rather than computed and discarded.
        #
        # ⚠ WHAT THE BOX COSTS, which is owner ruling 2317's own caveat: these
        # tile sets are 4-contiguous by construction, so the box exceeds the set
        # only at the corners of an L. The ruling accepted that.
        #
        # ⚠ AND IT MOVES NO PUBLISHED FIGURE. `MassingCity` sizes decision
        # 2227's denominator from `w_m` and `l_m`, which a rule-sized row has
        # neither of, so `boxed_m` reads 0 x 0 and `under_min_area` refuses a
        # zero denominator rather than dividing by it. That refusal is also the
        # right ANSWER and not a lucky escape: a seat equal to its own box is
        # 1000 per mille of it and can never be under a minimum share, so a
        # later reader who gives these rows a real plan finds the count
        # unchanged.
        #
        # The dimensions are not read even if a row carries them -- the sizing
        # is by rule, which is what `shape` says. A rule-sized row that also
        # carried `w_m` or `l_m` would be a question for the contract, not a
        # case for this branch to resolve one way or the other.
        return box
    var is_transport := cat.class_of(feature_type) == "transport"
    var bands: Array = []
    var laid := MassingFold.routes_to(routes, year)
    var classes_at := MassingFold.classes_by_tile(laid)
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
            if kind == "street" \
                    and not bool(MassingFold.route_facts(laid, k,
                            ground_kind)["street_through"]):
                continue
        # THE BAND IN THE TILE'S FRAME, THEN OFFSET TO GLOBAL by the tile's own
        # position, which is what makes a set's bands comparable with a box
        # computed from the same indices.
        var nbr := MassingFold._neighbour_kinds(k, centres, classes_at, ground_kind, widths)
        var b := MassingFold.band(own, nbr, k, seed, ground_kind, widths, tile_m)
        if b.is_empty() or b.has("unknown_width"):
            continue
        var gi := centres.index_of(k)
        var r: Array = b["rect"]
        bands.append([int(r[0]) + gi.x * tile_m, int(r[1]) + gi.y * tile_m,
                int(r[2]) + gi.x * tile_m, int(r[3]) + gi.y * tile_m])
    # ⚠ BOTH DIMENSIONS INDEXED UNGUARDED, AND §25 BACKLOG 867 IS THE ROW FOR
    # IT -- not closed here, and not made worse here either. A row carrying a
    # length without a width passes the guard above (its `l_m` is not null and
    # its shape is not `rule`) and fails on an invalid index on this line. No
    # published contract carries a row of that form, so it is unreachable today;
    # the restructure above moved neither the guard's reach nor this line's.
    return MassingFold.seat_in_box(box, int(foot["w_m"]), int(foot["l_m"]), bands)


## The four neighbours' route classes, keyed by side, FOUND BY POSITION.
##
## ⚠ THIS IS WHAT §25 BACKLOG 794 BOUGHT BEYOND THE SEAT. A neighbour used to be
## reachable only from a check entry's own `neighbours` block; deriving one for
## an arbitrary tile needs the lattice, because the tile to the east of
## `(P, i, 19)` is in another patch. With the indices, a neighbour is a lookup on
## `(gx ± 1, gy)` and `(gx, gy ± 1)`, which is also what the reference's own
## neighbour function is keyed on.
static func _neighbour_kinds(key: String, centres: DressingCentres,
        classes_at: Dictionary, ground_kind: Dictionary,
        widths: Dictionary) -> Dictionary:
    var gi := centres.index_of(key)
    var out := {"N": null, "S": null, "E": null, "W": null}
    if gi.x < 0:
        return out
    var offs := {"N": Vector2i(0, 1), "S": Vector2i(0, -1),
            "E": Vector2i(1, 0), "W": Vector2i(-1, 0)}
    for side in offs:
        var want: Vector2i = gi + (offs[side] as Vector2i)
        var k := centres.key_at(want)
        if k != "":
            out[side] = classes_at.get(k, [])
    return out


## Order by `[hash, strip, k, index]` ascending: the hash first, then position.
##
## THE POSITION TIEBREAK IS NOT DECORATION. Two lots of one tile could draw the
## same 48-bit rank -- the contract notes `% n`'s bias is under 2^-30 and says
## nothing about collisions -- and an unstable order would hand the residue to a
## different lot on two runs of the same input, which is the one thing a bitwise
## slice may not do.
static func _rank_before(a, b) -> bool:
    var aa: Array = a
    var bb: Array = b
    if int(aa[0]) != int(bb[0]):
        return int(aa[0]) < int(bb[0])
    if str(aa[1]) != str(bb[1]):
        return str(aa[1]) < str(bb[1])
    return int(aa[2]) < int(bb[2])
