class_name DressingFold
extends RefCounted

## THE CLIENT'S FOLD OF A COMMITTED DRESSING — `docs/roadmap/client.md` G-9, W2
## (decision 2129 (b), §25 backlog 730). NOTHING HERE DRAWS.
##
## A dressing is a DATED EVENT LOG, not a table of states. "At year Y" is
## therefore a fold: every row dated at or before Y, applied in file order,
## because the log is written forward and file order within a year is the
## generator's order. This class is the client's own implementation of that
## fold, and §25 backlog 730's committed `fold_<year>.json` is what judges it.
##
## WHY A REIMPLEMENTATION AND NOT A READ. The point of W2 is that two
## independent implementations of the same rule agree. If the client read the
## reference and drew it, the viewer would be showing the humans lane's answer
## and the comparison would compare a file with itself -- a control that cannot
## fail, which is the defect class this project keeps meeting. So the fold is
## written here from the rules, and the reference is the external check on it.
##
## THE RULES, AND THEY ARE ASYMMETRIC. Each is load-bearing and none is
## guessable from the others:
##
##   * `cleared` REPLACES the whole state -- every field back to its default --
##     and sets `since` to the clearing year. It then applies nothing else from
##     its own row.
##   * `zoned` sets `zone` FROM THE ROW'S `class` AND NEVER THE TILE'S CLASS, so
##     an unbuilt tile under a label stays unbuilt in the fold (decision 2097).
##   * `built`, `densified` and `filtered` set the class.
##   * `built`, `filtered` and `renewed` set `since`. **`densified` DOES NOT**,
##     and that is the rule as written rather than an oversight: `since` is the
##     year the tile's STRATUM began, and densifying keeps the stratum it has.
##     Confirmed against the data by the manager at W2's construal -- all 9,018
##     densified rows here, and all 46,557 in the sprawled dressing, carry a
##     stratum and none changes the tile's current one.
##   * `renewed` resets `since` WITHOUT touching the class.
##   * `sink_designated` sets `sink`.
##   * every event then copies whichever of `stratum`, `density_per_km2`,
##     `storeys`, `feature` and `route` its own row carries -- which is why
##     `feature_placed` and `route_laid` leave the class alone, and why a tile
##     can stand at 1890 with a feature on it and a null class.
##
## A TILE APPEARS IN THE FOLD IF ANY ROW DATES AT OR BEFORE THE YEAR, even when
## nothing was ever built on it: a `zoned`-only tile is present with a null
## class. That is why the fold's tile count is not a count of built tiles.
##
## `era` IS NOT IN THE FOLDED STATE. The log's rows carry one; the reference's
## state does not (decision 2129's correction), so neither does this.

const DIR := "res://assets/dressing/da6-compact/"

## ⚠⚠ THE DRESSINGS THIS CLIENT CAN OPEN, AND `DIR` IS STILL THE DEFAULT.
## Ruled 2026-12-05: a SELECTION, never a repointed constant. The owner's words
## were "keep the default on da6-compact and let me select the city".
##
## The reason there is a selection at all is that §25 826's second half asks for
## the dressed settlements' tiles in their damage and decay states — and the war
## and aftermath rows exist for `ga-1503010406` and `ga-1504000507` ONLY, while
## the only view that draws tiles opened `da6-compact`, which has none. **The
## damaged tiles had no view to be drawn in.**
##
## `DIR` is not repointed, so every caller that knew one dressing still gets the
## same one; a test asserts `DIR` and `rows_dir(DEFAULT)` have not drifted apart.
const DRESSINGS: Array[String] = ["da6-compact", "ga-1503010406", "ga-1504000507"]
const DEFAULT_DRESSING := "da6-compact"

## Which of the three carry the war's and the aftermath's own tile rows.
##
## ⚠ MEASURED, NOT ASSUMED FROM THE NAME: `da6-compact` has no war rows at all,
## so a war row reaching it would mean the selection had crossed its wires, and
## the gate checks exactly that.
const DRESSINGS_WITH_A_WAR: Array[String] = ["ga-1503010406", "ga-1504000507"]

## ⚠⚠ AND WHICH HAVE A PALETTE — WHICH IS NOW THE SAME LIST, AND THE BLOCKER IS
## GONE.
##
## **RE-MEASURED 2026-12-05 AT THE `ga-` RENDER SETS' MERGE (owner ruling 2286):
## all three dressings have a `palette.json`.** Both `ga-` sets were staged from
## `1b21731a` as `-v3`, carrying seven files each — the four folds,
## `palette.json`, `render.json` and the centres — where `-v1` and `-v2` had
## carried `centres.json` alone.
##
## ⚠ THE PREVIOUS ENTRY IS KEPT BELOW BECAUSE ITS PREDICTION IS THE POINT. It
## said: *"WHEN A `ga-` PALETTE LANDS, THIS LIST GROWS AND THE CHECK THAT READS
## IT PASSES WITHOUT EDITING: the gate compares this list against the files on
## disk, so the day the artefact arrives the list is what must change, and the
## test says so rather than needing to be rewritten."* That is exactly what
## happened — the gate's file-vs-list comparison made this edit mandatory rather
## than optional, and the test itself needed no change. A guess that dates
## itself and then fires is worth more than a guess that was right.
##
## ⚠ AND THE THREE PALETTES ARE BYTE-IDENTICAL APART FROM `dressing_sha256`.
## Measured: same ten `PALETTE` classes, same five `ROUTE` classes, same
## `UNKNOWN` and `density_ref`. Two consequences, both stated rather than left to
## be found. First, TWO ROUTE CLASSES ARE NAMED BY NO PALETTE AT ALL, so they
## draw `UNKNOWN` in every dressing — the owner's row, not a bug to patch here.
## ⚠ Their names are deliberately not written here: the palette's class and
## route-class names reach this client as DATA from the fetched reference and
## are never re-declared in a source file (decision 973, decision 2129 (b) and
## (f)). This lane learned that from the leak guard, which refused this very
## comment when it first named them — they had arrived in a peer's message, and
## a peer naming a string is not leave to commit it. Second, that identity is
## why borrowing `da6-compact`'s palette
## would have "worked" and why the missing binding went unnoticed for so long:
## the only difference between the three files was the stamp nothing checked.
## `DressingCentres.palette_binding_problem` now checks it.
##
## SUPERSEDED FROM HERE — the entry as it stood while the gap was open:
##
## ⚠⚠ AND WHICH HAVE A PALETTE — WHICH IS NOT THE SAME LIST, AND THAT IS A
## BLOCKER FOR §25 826's SECOND HALF.
##
## Measured 2026-12-05, in this tree AND on the artefact host: **the only
## `palette.json` that exists anywhere is `da6-compact`'s.** The two `ga-`
## render sets carry `centres.json` and nothing else, in every version the host
## offers. So the city and the town can be SELECTED and their tiles PLACED, and
## there is no artefact saying what colour a `residential_low` tile is in them.
##
## ⚠ AND `da6-compact`'s PALETTE IS NOT A SUBSTITUTE. It carries
## `dressing_sha256: sha256:d3da07b0…`, stamping it to that dressing — and this
## tree refuses a reference stamped with another dressing everywhere else
## (`test_a_reference_stamped_with_another_dressing_is_refused`). Borrowing it
## here would be the one exception, made silently, for the convenience of the
## person who wanted the picture.
##
## The colours are not this build's to invent — `explorer_view` says exactly that
## when a palette fails to parse — so this records the gap instead.
##
## ⚠ WHEN A `ga-` PALETTE LANDS, THIS LIST GROWS AND THE CHECK THAT READS IT
## PASSES WITHOUT EDITING: the gate compares this list against the files on
## disk, so the day the artefact arrives the list is what must change, and the
## test says so rather than needing to be rewritten.
const DRESSINGS_WITH_A_PALETTE: Array[String] = ["da6-compact", "ga-1503010406",
        "ga-1504000507"]


## A dressing's rows directory.
static func rows_dir(id: String) -> String:
    return "res://assets/dressing/%s/" % id


## The dressing a launch asked for: `{id, problem}`.
##
## ⚠ AN UNKNOWN ID IS REFUSED BY NAME, NOT DEFAULTED. Silently falling back to
## `da6-compact` would answer a typo with the wrong city and say nothing — the
## same shape as the post-war year that used to return the last pre-war state.
## The refusal lists what it would have accepted.
static func dressing_from_args(args: PackedStringArray) -> Dictionary:
    var want := ""
    for i in args.size():
        var a := str(args[i])
        if a == "--dressing" and i + 1 < args.size():
            want = str(args[i + 1])
        elif a.begins_with("--dressing="):
            want = a.substr("--dressing=".length())
    if want == "":
        return {"id": DEFAULT_DRESSING, "problem": ""}
    if not DRESSINGS.has(want):
        return {"id": DEFAULT_DRESSING,
                "problem": "`%s` is not a dressing this client carries. It has: %s."
                        % [want, ", ".join(DRESSINGS)]}
    return {"id": want, "problem": ""}

## The folded state's fields, which are the reference's own set. `tile` is NOT
## among them: it is the key a state is stored under, not part of the state.
##
## ⚠ THIS CONST IS DOCUMENTATION AND NOT A CONTRACT — §25 backlog 771. IT IS
## REFERENCED NOWHERE. Grep the tree and the only hit is this declaration: no
## fold, no comparison and no reader consults it, so editing it changes no
## behaviour whatsoever. It READS like the fold's field contract, which is worse
## than carrying no list at all: the next person to add a state field will add it
## here, see a green suite, and conclude the field is covered.
##
## **The only thing that actually enforces this set is `_state_problems` in
## `tests/run_headless.gd`**, which compares the client's fold against the
## committed reference in BOTH directions — the reference carrying a key this
## fold lacks, and this fold carrying one the reference lacks. That check is the
## contract; this list is a comment about it.
##
## TWO EXITS, AND §25 BACKLOG 771 IS FILED TO TAKE ONE OF THEM. Either make this
## the enforced contract — have the comparison derive its key set from here, so
## the list and the behaviour cannot drift — or delete it and let the test's own
## symmetry be the single statement of the set. **Not decided here**, because
## either choice changes what a red gate means and that is a row's work rather
## than a comment's.
##
## Its first real cost is already scheduled: GA-3 adds `born` and `born_class`
## per tile, and adding them to THIS list would assert nothing at all.
##
## ⚠ THAT COST HAS NOW ARRIVED, AND THE PREDICTION WAS EXACT. GA-3's merge added
## `born` and `born_class` to all four committed reference folds, this fold
## carries them as of GA-4 item 3b, AND THE TWO NAMES WERE DULY ADDED TO THE LIST
## BELOW, WHERE THEY ASSERT NOTHING -- the inert act this comment predicted, done
## by the same lane that wrote the prediction. They are here only so the list
## does not MISDESCRIBE the state, which is the lesser of the two harms §25
## backlog 771 names; the enforcement is still `_state_problems`, and this is
## still a comment about it.
##
## SO 771 IS NOT CLOSED BY THIS AND ITS CHOICE IS UNCHANGED: either make the
## comparison derive its key set from here, or delete the list and let the test's
## own symmetry be the single statement of the set. What this landing adds is
## evidence rather than a decision -- the predicted cost was paid, exactly as
## written, which is an argument for taking one of the two exits rather than
## waiting for the second cost.
const STATE_KEYS: Array[String] = ["born", "born_class", "class", "density_per_km2",
        "feature", "route", "since", "sink", "storeys", "stratum", "zone"]

## The fields an event copies from its own row when the row carries them. ORDER
## IS IRRELEVANT HERE and the set is not: a field absent from a row must keep
## its previous value rather than revert to a default.
const CARRIED: Array[String] = ["stratum", "density_per_km2", "storeys", "feature", "route"]


## One row per line, parsed once. Read once and folded many times: re-reading
## 7.2 MB per year would be four times the work for the same answer.
static func read_rows(path: String) -> Array:
    var out: Array = []
    if not FileAccess.file_exists(path):
        return out
    var text := FileAccess.get_file_as_string(path)
    for line in text.split("\n"):
        var s := (line as String).strip_edges()
        if s.is_empty():
            continue
        var parsed = JSON.parse_string(s)
        if typeof(parsed) == TYPE_DICTIONARY:
            out.append(parsed)
    return out


## `p,i,j`. A STRING AND NOT THE ARRAY ITSELF, so that two equal tiles are one
## key: a Dictionary keyed on Array compares by reference for lookup purposes in
## some engine versions, and a fold that silently split one tile into two keys
## would report a tile count that looks plausible and is wrong.
static func tile_key(t) -> String:
    var a: Array = t
    return "%d,%d,%d" % [int(a[0]), int(a[1]), int(a[2])]


## ⚠ `born` AND `born_class` ARE HERE NOW, AND AT ITEM 2 I ARGUED THEY MUST NOT
## BE. The reasoning then was that §25 backlog 730's comparison reports a key
## this fold carries and the reference lacks as loudly as the reverse, so adding
## the slice's fields would turn W2 red on every tile for something that is not a
## defect. THAT WAS CORRECT AGAINST THE REFERENCE THIS TREE HAD PINNED AND WRONG
## AGAINST THE ONE ON `main`: GA-3's merge rewrote all four committed folds to
## ADD these two fields, and this client never re-pinned, so the comparison was
## measuring against a reference two commits stale and reading green. Carrying
## them is now REQUIRED rather than forbidden.
##
## THE SEPARATE-LAYER REASONING STILL STANDS FOR EVERY OTHER SLICE FIELD. The
## reference carries none of the remaining seventeen, so `MassingFold` is still
## where the slice's input is folded; what changed is that these two are the
## reference's now, not only the slice's.
static func _default_state() -> Dictionary:
    return {"class": null, "stratum": null, "density_per_km2": 0.0, "storeys": 0,
            "feature": null, "route": null, "since": null, "sink": false, "zone": null,
            "born": null, "born_class": null}


## Each tile's state at `year`, keyed by `tile_key`.
static func fold(rows: Array, year: int) -> Dictionary:
    var state := {}
    for r: Dictionary in rows:
        if int(r["calendar_year"]) > year:
            continue
        var k := tile_key(r["tile"])
        if not state.has(k):
            state[k] = _default_state()
        var e := str(r["event"])
        if e == "cleared":
            var fresh := _default_state()
            fresh["since"] = r["calendar_year"]
            state[k] = fresh
            continue
        var s: Dictionary = state[k]
        if e == "zoned":
            s["zone"] = r["class"]
        elif e == "built" or e == "densified" or e == "filtered":
            s["class"] = r["class"]
        if e == "built" or e == "filtered" or e == "renewed":
            s["since"] = r["calendar_year"]
        for f: String in CARRIED:
            if r.has(f):
                s[f] = r[f]
        if e == "sink_designated":
            s["sink"] = true
    # ---- `born` AND `born_class`, FROM THE ONE COMPUTATION, NOT A SECOND COPY ----
    #
    # `MassingFold.born_for` already holds this rule and already agrees with the
    # oracle: it reproduces the committed reference's own `born`/`born_class` on
    # all 4,267 tiles of `fold_1890`, and the check tiles' states on all 2,650 --
    # the pre-flip population, dated in `MassingFold`'s header, which names what
    # still re-asserts it every gate run.
    # Writing the rule again here would be two implementations of one rule INSIDE
    # ONE CLIENT, which is the opposite of what W2 is for -- two independent
    # implementations are worth having across the REPOSITORY boundary and worth
    # nothing inside it, where they just drift.
    #
    # INDEXED ONCE AND THEN ONE CALL PER TILE, so the total work is a second pass
    # over the rows rather than a pass per tile: `born_for` visits only its own
    # tile's rows, and those sum to the whole.
    #
    # ⚠ THE `cleared` BRANCH ABOVE RESETS A TILE AND `born_for` DOES NOT KNOW
    # ABOUT IT. No reachable dressing carries a single `cleared` or `renewed`
    # row -- re-measured 2026-12-13 over all THREE reachable dressings, six
    # event types in each and neither of those two among them: 72,471 rows in
    # `da6-compact`, 75,018 in `ga-1503010406`, 785 in `ga-1504000507` -- so the
    # divergence is unexercised and the reference cannot witness it either. If a
    # dressing ever clears a tile, `born_for` will report the birth that the
    # clearing erased, and THE FOLD COMPARISON IS WHAT WILL SAY SO, because the
    # reference computes it the other way. Recorded rather than guessed at: the
    # rule for `born` after a clear is not published anywhere this client reads.
    #
    # ⚠ THIS SENTENCE WAS WRONG IN ITS POPULATION AND NOT ONLY IN A DIGIT, which
    # is why a staleness sweep for the number would not have caught it. It read
    # "Neither reachable dressing ... 72,471 rows in one and 70,586 in the
    # other": TWO, when there are three. `ga-1504000507` was never counted at
    # all, and `ga-1503010406` grew 70,586 -> 75,018 when §25 backlog 877 regrew
    # both `ga-*` dressings on catalogue v4. `da6-compact`'s 72,471 never moved,
    # which is exactly why the pair went on reading as current. §25 backlog 884.
    var by_tile := {}
    for r: Dictionary in rows:
        if int(r["calendar_year"]) > year:
            continue
        var k := tile_key(r["tile"])
        if not by_tile.has(k):
            by_tile[k] = []
        (by_tile[k] as Array).append(r)
    for k in state:
        var b := MassingFold.born_for(by_tile.get(k, []), year)
        var st: Dictionary = state[k]
        st["born"] = b["born"]
        st["born_class"] = b["born_class"]
    return state


## Is a row standing at `year`? Dated at or before it, and not removed by it.
##
## THE `removed` CLAUSE IS UNEXERCISED ON THIS DRESSING: no features or routes
## row carries the field, so nothing here has ever excluded anything, and the
## reference cannot witness whether this reads it correctly.
static func _standing(r: Dictionary, year: int) -> bool:
    if int(r["calendar_year"]) > year:
        return false
    if r.has("removed") and r["removed"] != null and int(r["removed"]) <= year:
        return false
    return true


## The features standing at `year`, IN THE REFERENCE'S ORDER: sorted by
## `feature_id` ALONE.
##
## ⚠ THE TWO LISTS SORT BY DIFFERENT KEYS, and neither is file order. Features
## go by `feature_id` only, so an id beginning `station-` sorts LAST even though
## its row is first in the file and earliest by year; routes (below) go by
## `(calendar_year, route)`. Sorting features by `(calendar_year, feature_id)` --
## the natural assumption, and the rule the routes really do use -- produces the
## wrong order. Measured at all four declared years rather than assumed, and
## ruled at §25 backlog 730's Q2.
static func features_at(rows: Array, year: int) -> Array:
    var out: Array = []
    for r: Dictionary in rows:
        if _standing(r, year):
            out.append(r)
    out.sort_custom(DressingFold._feature_before)
    return out


## The routes standing at `year`, in the reference's order: `(calendar_year,
## route)`. See the warning on `features_at` -- this is the OTHER rule.
static func routes_at(rows: Array, year: int) -> Array:
    var out: Array = []
    for r: Dictionary in rows:
        if _standing(r, year):
            out.append(r)
    out.sort_custom(DressingFold._route_before)
    return out


## `feature_id` is unique within a dressing, so this is a total order and the
## engine's sort needing no stability guarantee does not matter here.
static func _feature_before(a, b) -> bool:
    return str((a as Dictionary)["feature_id"]) < str((b as Dictionary)["feature_id"])


## `(calendar_year, route)`, and `route` is unique, so again a total order.
static func _route_before(a, b) -> bool:
    var ad: Dictionary = a
    var bd: Dictionary = b
    var ya := int(ad["calendar_year"])
    var yb := int(bd["calendar_year"])
    if ya != yb:
        return ya < yb
    return str(ad["route"]) < str(bd["route"])
