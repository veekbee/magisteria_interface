class_name WarFold
extends RefCounted

## THE HELD LOG, FOLDED — §25 backlogs 826 and 831, ruled by decision 2168 (the
## log's order), decision 2169 (the aftermath's two clocks and its stages) and
## decision 973 (rows and the contract's states, and nothing else).
##
## ⚠ THIS CLASS RECOMPUTES NO WAR OR AFTERMATH RULE. No contest, no hit
## probability, no severity share, no decay curve, no vacancy rank. Everything
## below is an ORDERING over rows plus two lookups in the catalogue contract.
## If a state cannot be named from a row and those maps, it is not this client's
## to infer — and the one thing that looks like it needs a rule, the severity
## order, turns out to be derivable from the contract too. See `severity_order`.
##
## ⚠ THE ORDER OF THE THREE SOURCES IS DECISION 2168's AND IS NOT A CHOICE:
## **the dressing's own `tiles.jsonl`, then the war's rows, then the
## aftermath's.** `MassingFold.condition_for` is last-writer-wins over array
## order, so the ruled precedence falls out of concatenating in that order rather
## than needing a rule of its own. `held_log` is the only place the order is
## expressed, so there is one place to be wrong.
##
## ⚠ AND THE MANAGER'S MEASUREMENT IS KEPT AS A LIVE CHECK, NOT A NOTE. On the
## published rows, last-writer-wins and gravest-wins agree on every tile (city:
## 279 war-struck, 238 with an aftermath row; town: 10 and 7; milder-than-the-war
## nowhere). A measurement taken once is a fact about one artefact, so both
## readings are implemented — `state_at` is the ruled one, `gravest_at` the
## other — and the suite asserts they agree over real rows with a non-empty
## guard. A later regrowth that breaks the agreement then STOPS, rather than one
## reading quietly repainting the other.

## What a tile is when no row has touched it. Not a contract value: it is the
## first entry of the contract's own `damage_states` order, asserted in
## `severity_problems`, so even this is read rather than typed.
const UNTOUCHED := "intact"


## The severity order, DERIVED FROM THE CONTRACT AND NOT TYPED.
##
## ⚠ THIS LOOKED LIKE THE ONE PLACE A RULE WAS UNAVOIDABLE AND IT IS NOT. "The
## gravest state wins" is decision 2168's phrase and it presupposes an order, but
## the order is already published: every type's `damage_states` list is written
## gravest-last, and the longest list contains every shorter one AS A
## SUBSEQUENCE. Measured over the v3 contract: four distinct lists, 52 types,
## zero lists that are not a subsequence of `intact, damaged, ruined, cleared`;
## both state maps' targets lie inside it; and the aftermath's decay stages 1, 2,
## 3 are MONOTONE INCREASING in it. So the order is a reading, not a construal,
## and a contract that stopped admitting one would be refused below rather than
## silently ranked by a list typed in this tree.
static func severity_order(types: Array) -> Array[String]:
    var longest: Array[String] = [] as Array[String]
    for entry in types:
        var row: Dictionary = entry
        var states = row.get("damage_states", null)
        if typeof(states) != TYPE_ARRAY:
            continue
        if (states as Array).size() > longest.size():
            longest = [] as Array[String]
            for s in (states as Array):
                longest.append(str(s))
    return longest


## Why the contract admits no single severity order, or "" when it does.
##
## ⚠ THE SUBSEQUENCE CHECK IS THE WHOLE POINT AND A MEMBERSHIP CHECK IS NOT
## ENOUGH. Every list could name only states the longest list names and still
## disagree about their ORDER — `(cleared, damaged)` passes membership and
## inverts the ranking. So each list is checked as a SUBSEQUENCE, which is what
## "written gravest-last" actually asserts.
static func severity_problems(types: Array, order: Array[String],
        row_to_state: Dictionary, decay_to_state: Dictionary) -> PackedStringArray:
    var out := PackedStringArray()
    if order.is_empty():
        out.append("the contract names no `damage_states` list, so no severity order is "
                + "derivable and `gravest` has no meaning.")
        return out
    if order[0] != UNTOUCHED:
        out.append(("the contract's severity order begins with `%s` and not `%s`, so an "
                + "untouched tile would not be the mildest state.") % [order[0], UNTOUCHED])
    for entry in types:
        var row: Dictionary = entry
        var states = row.get("damage_states", null)
        if typeof(states) != TYPE_ARRAY:
            continue
        var i := 0
        for s in (states as Array):
            var at := order.find(str(s), i)
            if at < 0:
                out.append(("type %s lists `%s` where the severity order does not admit it "
                        + "in that position, so the contract's lists disagree about which "
                        + "state is graver.") % [str(row.get("type", "?")), str(s)])
                break
            i = at + 1
    for k in row_to_state:
        if not order.has(str(row_to_state[k])):
            out.append("row_to_state sends `%s` to `%s`, which is not a state in the severity order."
                    % [str(k), str(row_to_state[k])])
    var last := -1
    var stages: Array[int] = [] as Array[int]
    for k in decay_to_state:
        stages.append(int(str(k)))
    stages.sort()
    for st in stages:
        var target := str(decay_to_state.get(str(st), ""))
        var r := order.find(target)
        if r < 0:
            out.append("decay_to_state sends stage %d to `%s`, which is not in the severity order."
                    % [st, target])
            continue
        if r <= last:
            out.append(("decay_to_state is not monotone: stage %d lands on `%s`, which is not "
                    + "graver than the stage before it. The aftermath's clock only runs one "
                    + "way, so a non-monotone map is a contract defect and not a reading.")
                    % [st, target])
        last = r
    return out


## Where a state sits in the derived order; `-1` when the order does not name it.
static func rank(order: Array[String], state: String) -> int:
    return order.find(state)


## The held log, grouped per tile, in DECISION 2168's ORDER.
##
## The three arrays arrive separately because they are three artefacts with three
## lifecycles; they are concatenated here and nowhere else. A caller that built
## its own concatenation would be the second place the order lives.
static func held_log(dressing_rows: Array, war_rows: Array,
        aftermath_rows: Array) -> Dictionary:
    var out := {}
    for source in [dressing_rows, war_rows, aftermath_rows]:
        for entry in (source as Array):
            var r: Dictionary = entry
            if not r.has("tile"):
                continue
            var k := DressingFold.tile_key(r["tile"])
            if not out.has(k):
                out[k] = []
            (out[k] as Array).append(r)
    return out


## One tile's drawn state at `year` — THE RULED READING (last writer wins).
##
## `MassingFold.condition_for` does the prefix and the precedence; this turns its
## four fields into one state through the contract's two maps. The decay stage
## is consulted before the damage row because the aftermath is LAST in the held
## log's order, and decision 2169 has the decay curve entering lower where the
## war struck — so a stage has already accounted for the war that preceded it.
static func state_at(rows: Array, year: int, row_to_state: Dictionary,
        decay_to_state: Dictionary) -> String:
    var cond := MassingFold.condition_for(rows, year, row_to_state)
    var decay := int(cond.get("decay", 0))
    if decay > 0 and decay_to_state.has(str(decay)):
        return str(decay_to_state[str(decay)])
    var damage = cond.get("damage", null)
    if damage != null and row_to_state.has(str(damage)):
        return str(row_to_state[str(damage)])
    return UNTOUCHED


## One tile's state at `year` — THE OTHER READING (gravest wins).
##
## Not the ruled one. It exists so the agreement between the two can be
## ASSERTED over real rows instead of remembered from a message, and so that the
## day they diverge is a failing check rather than a silent repaint.
static func gravest_at(rows: Array, year: int, order: Array[String],
        row_to_state: Dictionary, decay_to_state: Dictionary) -> String:
    var cond := MassingFold.condition_for(rows, year, row_to_state)
    var best := UNTOUCHED
    var best_rank := rank(order, UNTOUCHED)
    var decay := int(cond.get("decay", 0))
    if decay > 0 and decay_to_state.has(str(decay)):
        var s := str(decay_to_state[str(decay)])
        if rank(order, s) > best_rank:
            best = s
            best_rank = rank(order, s)
    var damage = cond.get("damage", null)
    if damage != null and row_to_state.has(str(damage)):
        var s2 := str(row_to_state[str(damage)])
        if rank(order, s2) > best_rank:
            best = s2
            best_rank = rank(order, s2)
    return best


## The state a tile's WAR row alone puts it in, or "" when no war row touched it.
##
## Used by the no-milder-than-the-war check. Reads only rows the war wrote —
## `by` is on every row of all three sources, so the provenance is the
## artefact's and not inferred from which array it came out of.
static func war_state(rows: Array, year: int, row_to_state: Dictionary) -> String:
    var state := ""
    for entry in rows:
        var r: Dictionary = entry
        if str(r.get("by", "")) != "war":
            continue
        if int(r.get("calendar_year", 0)) > year:
            continue
        var e := str(r.get("event", ""))
        if row_to_state.has(e):
            state = str(row_to_state[e])
    return state


## Every tile the war or the aftermath touched, at `year`:
## `{by_tile: {key: {damage, damage_year, decay, occupied}}, orphans: Array}`.
##
## ⚠⚠ THIS COMPOSES; IT DOES NOT EXTEND `DressingFold.fold`, AND THE MEASUREMENT
## IS WHY. Appending these rows to the dressing's and folding them is the obvious
## move and it is wrong in the way this view keeps being wrong: measured against
## what `fold()` branches on, **18,324 of the city's 18,365 war and aftermath
## rows FALL THROUGH** — `damaged`, `feature_placed`, `decayed` and `occupied`
## are not events it knows. It would return a full state dictionary, every check
## would stay green, and almost nothing would have happened.
##
## ⚠⚠ AND THE 41 IT *DOES* HANDLE ARE THE DANGEROUS ONES. `cleared` is a word
## the dressing already owns, where it RESETS A TILE TO DEFAULT. The war emits 41
## rows carrying the same word from a different producer. **Dispatch is on the
## producer, never on the event word alone** (ruling 2252 R1): the war's rows
## reach `condition_for`, which reads `cleared` through the contract's
## `row_to_state` as a DAMAGE state, and they never reach the dressing's reset.
## One name, two meanings — the `edge` hazard again, filed for the humans lane.
##
## ⚠ ORPHANS ARE REFUSED, NOT DROPPED AND NOT DRAWN (R2). Measured: **6 war and
## 6 aftermath rows name tiles the city's dressing does not have**, and the town
## has none. Dropped silently they are twelve invisible rows; admitted blindly
## they are twelve tiles drawn where the dressing has no ground. They are counted
## apart and returned by key so the view can say how many and the evidence can
## enumerate which.
static func conditions_at(dressing_rows: Array, war_rows: Array, aftermath_rows: Array,
        year: int, row_to_state: Dictionary) -> Dictionary:
    var known := {}
    for entry in dressing_rows:
        var d: Dictionary = entry
        if d.has("tile"):
            known[DressingFold.tile_key(d["tile"])] = true
    var log := held_log(dressing_rows, war_rows, aftermath_rows)
    var touched := {}
    var orphans := {}
    for source in [war_rows, aftermath_rows]:
        for entry in (source as Array):
            var r: Dictionary = entry
            if not r.has("tile"):
                continue
            var k := DressingFold.tile_key(r["tile"])
            if known.has(k):
                touched[k] = true
            else:
                orphans[k] = true
    var by_tile := {}
    for k in touched:
        by_tile[k] = MassingFold.condition_for(log.get(k, []), year, row_to_state)
    var missing: Array = orphans.keys()
    missing.sort()
    return {"by_tile": by_tile, "orphans": missing}


## ---- THE WAR'S PLACED INSTALLATIONS, as the span plan's Landing E draws them ----
##
## The owner's fifth answer, 2026-12-09: *"show them, add them to the aftermath
## layer so they can be toggled"*.
##
## ⚠⚠ WHY THESE ROWS NEED A FUNCTION OF THEIR OWN AT ALL. A `feature_placed` row
## is NOT in `row_to_state` and is not `decayed` or `occupied`, so
## `condition_for` falls through all three branches and returns the tile's
## condition unchanged. They are therefore invisible to `conditions_at` -- the
## rows are loaded, carried, and drawn by nothing. That fall-through is why the
## owner's answer needed asking rather than assuming: the data was already here.
##
## ⚠ AND IT GROUPS BY `feature`, NOT BY TILE, BECAUSE THE COUNTS ARE NOT THE
## SAME FACT. Measured on `ga-1503010406`: **60 rows carrying FIVE distinct
## `feature` ids** (12, 12, 24, 6 and 6 tiles). A count of rows is a count of
## tiles, and this lane has already published "54 features" when it meant 54
## tiles. An installation is the thing the owner sees and the thing a notice has
## to be able to name, so the grouping is the return value's shape.
##
## ⚠⚠ AND WHAT IS **NOT** DERIVED HERE, DELIBERATELY. The row's `cause` carries
## an installation identifier whose text encodes a type, and the `feature` id
## encodes one too. **Neither is split.** Both are carried verbatim as opaque
## identifiers. Taking a type out of a string is this client deciding what the
## simulation's names mean, which is the thing this client does not do -- and
## separately, those type names are forbidden in this tree, so a split would
## have produced a forbidden string at runtime and put it on screen.
##
## RETURNS, with every tile key sorted so a redraw cannot reorder a notice:
##   `placed`  feature id -> the tile keys THIS DRESSING PLACES, sorted
##   `absent`  feature ids with rows at this year and NO placed tile, sorted
##   `rows`    feature id -> how many rows it has, placed or not
##
## ⚠ `absent` IS THE WHOLE REASON THE DRESSING'S ROWS ARE AN ARGUMENT. On
## `ga-1503010406` one of the five installations has all six of its tiles
## outside the dressing, and its SIBLING of the same kind is wholly inside -- so
## a view that silently skipped it would show the owner one of a pair and give
## them no way to learn there were two. *A city with pieces silently missing is
## the one defect a person cannot catch by looking.* The caller is expected to
## NAME these on screen, which is why they are returned as ids and not a count.
static func installations_at(dressing_rows: Array, war_rows: Array,
        year: int) -> Dictionary:
    var known := {}
    for entry in dressing_rows:
        var d: Dictionary = entry
        if d.has("tile"):
            known[DressingFold.tile_key(d["tile"])] = true
    var placed := {}
    var rows := {}
    for entry in war_rows:
        var r: Dictionary = entry
        if str(r.get("event", "")) != "feature_placed":
            continue
        if not r.has("tile") or not r.has("feature"):
            continue
        # ⚠ A ROW WITH NO YEAR IS SKIPPED, NOT TREATED AS YEAR ZERO. `int(null)`
        # is 0, which is before every year this view can show, so a null would
        # place an installation in every year at once.
        if r.get("calendar_year") == null:
            continue
        if int(r["calendar_year"]) > year:
            continue
        var fid := str(r["feature"])
        rows[fid] = int(rows.get(fid, 0)) + 1
        if not placed.has(fid):
            placed[fid] = {}
        var k := DressingFold.tile_key(r["tile"])
        if known.has(k):
            (placed[fid] as Dictionary)[k] = true
    var out := {}
    var absent: Array = []
    for fid in placed:
        var keys: Array = (placed[fid] as Dictionary).keys()
        keys.sort()
        if keys.is_empty():
            absent.append(fid)
        else:
            out[fid] = keys
    absent.sort()
    return {"placed": out, "absent": absent, "rows": rows}


## How grave a tile's condition is, 0 (untouched) upward — the drawn weight's
## input and nothing else.
##
## ⚠ THE OWNER RULED THE AXIS AFTER A MEASUREMENT, AND THE MEASUREMENT IS THE
## REASON IT IS AN OUTLINE. In the city view **hue already carries the tile's
## class** (ten of them) and **lightness already carries density** (darkened by
## up to 55%), and at full density every class collapses to a luminance of
## 0.022..0.135 — so a damaged tile drawn darker is indistinguishable from
## `transport` and from its own neighbours. The city is also drawn on a LIGHT
## ground (background luminance 0.905), the opposite of the basin's 0.073, so
## every contrast intuition from that view inverts here.
##
## ⚠ AND THE DISTRIBUTION RULED THE WEIGHTING. Of the city's seven conditions,
## **decay stage 1 alone is 17,569 tiles — a third of the dressing** — while
## damaged is 238, cleared 41, stage 2 is 387 and stage 3 is **two tiles**. So
## the common case must be quiet and the rare ones can be loud, which is what a
## weight does and what a colour cannot.
static func gravity_of(condition: Dictionary, order: Array[String]) -> int:
    if condition.is_empty():
        return 0
    var g := 0
    var damage = condition.get("damage", null)
    if damage != null:
        g = maxi(g, rank(order, str(damage)) + 1)
    g = maxi(g, int(condition.get("decay", 0)))
    return g

