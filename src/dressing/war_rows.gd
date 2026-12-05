class_name WarRows
extends RefCounted

## THE WAR'S AND THE AFTERMATH'S ROWS, READ — §25 backlogs 826 and 831, ruled by
## decision 2168 (the war), decision 2169 (the aftermath) and **decision 973
## (what crosses)**, with owner ruling 2252 on this lane's reading of them.
##
## ⚠⚠ THIS CLASS EXISTS BECAUSE THE SOURCE DOCUMENT IS MOSTLY MECHANISM AND THE
## LOOK NEEDS FIVE FIELDS OF IT. `war.json` is 56,848 bytes. Of that, the look
## reads `chain_id`, `t_war`, `last_complete_year`, `commands` and `dressings`.
## The rest is the war's own working: a per-node `contest` map (1,079 entries),
## 30 named `values` parameters, the run's `means` and `hits`, its `labels`, and
## two prose strings — `cost` and `what` — that cite decision and backlog
## numbers directly. **A reader that handed up the parsed document whole would
## put the war's parameters and the register's prose one dictionary lookup away
## from a drawn frame, a declaration or a comment.**
##
## So the whitelist is a MECHANISM AND NOT A SENTENCE. `load_from` copies the
## five fields out and the rest is never stored on this object at all; `field()`
## refuses a name outside the five. A stated limit needs something that enforces
## it, and a comment saying "we only read five fields" is a stated limit with
## nothing behind it.
##
## ⚠ AND THE ROWS CARRY RUN INTERNALS TOO, WHICH IS EASIER TO MISS. Every
## structure and every installation row carries `p`, `u` and `contest` — the
## draw's probability, the uniform variate it was compared against, and the
## node's contest value. Those are how the war decided, not what it decided, and
## `RUN_INTERNALS` is asserted absent from every projected row rather than merely
## left unread. Leaving a field unread keeps it out of the drawing; it does not
## keep it out of the next author's reach.
##
## ⚠ NO WAR OR AFTERMATH RULE IS RECOMPUTED HERE. No contest, no hit
## probability, no severity, no decay curve, no vacancy rank. Decision 973's
## crossing for this look is rows plus the catalogue contract's two state maps,
## and `CatalogueContract.row_to_state` / `decay_to_state` are the whole of the
## second half. If a state cannot be named from a row and those maps, it is not
## this client's to infer.

## The five fields of `war.json` that cross. **Anything else is refused by
## `field()` and is not stored by `load_from()`** — two independent halves,
## because a whitelist that only filters the accessor still holds the document.
const DOC_FIELDS: Array[String] = ["chain_id", "t_war", "last_complete_year",
        "commands", "dressings"]

## Fields that must never appear on a projected row. `p` and `u` are the draw and
## its variate; `contest` is the node's reach value. All three are mechanism.
const RUN_INTERNALS: Array[String] = ["p", "u", "contest"]

## How far past `t_war` the aftermath's rows run — decision 2169, the owner's
## answer of 2026-11-22. **Used only to DERIVE the declared pair from `t_war`,
## never to name a year.** See `declared_years()`.
const HORIZON_YEARS := 40

## Non-empty means REFUSED. Read it before using anything here; nothing throws.
var problem: String = ""

## The five fields, and nothing else that was in the document.
var doc: Dictionary = {}


## Read `war.json`, keeping the five fields and discarding the document.
##
## NEVER RAISES, for `CatalogueContract.load_from`'s reason: the explorer must
## still open when the artefact has not been fetched. An absent file comes back
## with an empty `doc` and no `problem`, because a clone without the bytes is a
## working clone; the GATE is where absence is refused, by the `--require` line
## in `tools/verify.sh`.
static func load_from(path: String) -> WarRows:
    var w := WarRows.new()
    if not FileAccess.file_exists(path):
        return w
    # `JSON.new().parse()` and not `JSON.parse_string()`: the instance form
    # returns an error code silently, where the static form prints an
    # ENGINE-level error that `tools/verify.sh` catches in its "errors the engine
    # raised" filter and fails the gate on. The lesson is `CatalogueContract`'s.
    var j := JSON.new()
    if j.parse(FileAccess.get_file_as_string(path)) != OK:
        w.problem = "war.json did not parse: %s (line %d)." % [
                j.get_error_message(), j.get_error_line()]
        return w
    if typeof(j.data) != TYPE_DICTIONARY:
        w.problem = "war.json parsed but is not an object."
        return w
    var parsed: Dictionary = j.data
    # ⚠ THE PROJECTION IS HERE AND IT IS THE POINT. `parsed` goes out of scope
    # with the contest map, the parameters and the two prose strings still in it;
    # only the five named fields reach `w.doc`. Nothing downstream can ask this
    # object for a field it was not given, because it does not hold one.
    for name in DOC_FIELDS:
        if parsed.has(name):
            w.doc[name] = parsed[name]
    var missing := PackedStringArray()
    for name in DOC_FIELDS:
        if not w.doc.has(name):
            missing.append(name)
    if missing.size() > 0:
        w.problem = "war.json carries none of: %s." % ", ".join(missing)
        return w
    if typeof(w.doc["t_war"]) not in [TYPE_INT, TYPE_FLOAT]:
        w.problem = "war.json's `t_war` is not a year."
        return w
    if typeof(w.doc["last_complete_year"]) not in [TYPE_INT, TYPE_FLOAT]:
        w.problem = "war.json's `last_complete_year` is not a year."
        return w
    # ⚠ DECISION 2168 DEFINES `t_war` AS THE YEAR AFTER THE RECORD'S LAST
    # COMPLETE ONE, and both numbers are in the file, so the definition is
    # CHECKABLE rather than trusted. Asserted because the two are read from one
    # document and a reader that took only `t_war` would never notice them
    # disagreeing — and `t_war` is what both declared years are derived from.
    if int(w.doc["t_war"]) != int(w.doc["last_complete_year"]) + 1:
        w.problem = "war.json's `t_war` is not the year after `last_complete_year`."
        return w
    return w


## One of the five, or `null` with `problem` set.
##
## ⚠ THE REFUSAL IS THE SECOND HALF OF THE WHITELIST. `load_from` already
## dropped everything else, so a name outside the five could only ever come back
## absent — and an absent value reads like a field the artefact did not carry,
## which is a different and much quieter thing than a field this client may not
## read. This says which it is.
func field(name: String):
    if not DOC_FIELDS.has(name):
        problem = "`%s` is not one of the five fields of war.json that cross " % name
        problem += "(decision 973); it is the war's mechanism and this client does not read it."
        return null
    return doc.get(name, null)


## `t_war`, read and never typed — decision 2168's own words. `-1` when absent.
func t_war() -> int:
    return int(doc["t_war"]) if doc.has("t_war") else -1


## The two declared post-war years, DERIVED from `t_war` — decision 2169.
##
## ⚠ NEITHER YEAR IS A LITERAL ANYWHERE IN THIS CLIENT. Row 826 names 2041 and
## 2080 and this chain's `t_war` is 2040, so the pair agrees; but the agreement
## is something a test asserts, not something this function assumes. A chain with
## another `t_war` gets another pair from the same arithmetic.
func declared_years() -> Array[int]:
    var t := t_war()
    if t < 0:
        return [] as Array[int]
    return [t + 1, t + HORIZON_YEARS] as Array[int]


## Does this row carry a run internal? The name of the first one found, or "".
##
## Used as an assertion over every projected row rather than as a filter applied
## once: a filter proves what it was pointed at, and this is pointed at the
## output.
static func run_internal_in(row: Dictionary) -> String:
    for name in RUN_INTERNALS:
        if row.has(name):
            return name
    return ""


## The fields of a `structures.jsonl` row the look reads. **A projection, so the
## three run internals cannot ride along even if a later author copies a row.**
##
## ⚠ `edge` HERE IS A NODE PAIR. In `installations.jsonl` and `materiel.jsonl`
## the SAME FIELD NAME holds a `sha256:` STRUCTURE KEY instead — one name, two
## types, across three sibling files in one directory. Measured at the landing:
## every reference resolves (366 installation, 350 materiel, 796 installation
## refs, 33 `housed_in`, zero unresolved), so nothing is broken and NOTHING IS
## NORMALISED HERE — the manager is filing it as a reader hazard for a magisteria
## lane. A client that treated `edge` uniformly would take a type error on the
## second file it opened, and this comment is the only warning in this tree.
const STRUCTURE_FIELDS: Array[String] = ["key", "family", "type", "role", "state",
        "node", "edge", "held_by", "use", "from_month", "month", "dressing"]

## The fields of a war or aftermath `tiles.<dressing>.jsonl` row the look reads.
##
## ⚠ THE SAME PROJECTION THE OTHER THREE GET, DELIBERATELY. These two files sit
## outside `war/` and `aftermath/` respectively and nothing forced them through a
## whitelist before — so a later author copying a row would have carried whatever
## the producer added. Measured at this landing: across both files' 18,365 rows
## the keys are exactly the ten below and **none of `p`, `u` or `contest`**, so
## the projection costs nothing today and is the only reason that stays true.
const TILE_FIELDS: Array[String] = ["by", "calendar_year", "cause", "class", "era",
        "event", "feature", "stage", "storeys", "tile"]

## The fields of an `installations.jsonl` row the look reads.
##
## ⚠ `position` IS A FRACTION PAIR AND NOT A COORDINATE. Both components sit in
## [0,1] and locate the installation WITHIN its node, so a drawn position needs
## the node's own geometry — which this client takes from the committed
## `assets/terrain/residence_overview.json` node index, not from anything
## fetched. Reading these two numbers as metres would place every installation
## within a metre of the basin's origin.
const INSTALLATION_FIELDS: Array[String] = ["key", "side", "type", "state",
        "permanence", "struck", "holdout", "node", "settlement", "position",
        "edge", "garrison", "housed_in", "opened", "month", "seat", "refused"]

## The fields of a `materiel.jsonl` row the look reads.
##
## Measured: materiel rows carry no run internal at all, unlike the other two.
## The assertion still runs over them — a check aimed only at the files known to
## need it says nothing about the one that might start needing it.
const MATERIEL_FIELDS: Array[String] = ["class", "condition", "count", "side",
        "node", "position", "installation", "edge", "left_at", "month"]


## Read a `.jsonl` file into projected rows, or refuse.
##
## ⚠ EVERY ROW IS PROJECTED AND THEN ASSERTED, which is two steps for one
## property on purpose. The projection is what keeps `p`, `u` and `contest` out;
## the assertion is what would notice if the projection were edited to let them
## through. A filter checked only against the input it was written for is a
## control that cannot fail.
##
## ⚠ AND ROWS ARE HETEROGENEOUS BY DESIGN. `held_by` is on 34 of 1,827 structure
## rows, `dressing` on 71, `edge` on 1,583; `refused` on 1 of 542 installations.
## An absent field is ABSENT, not unknown and not a refusal: absent `held_by`
## means the structure is not held. A reader demanding every field would refuse
## the real artefact on its first line.
static func rows_from(path: String, fields: Array[String], out_problem: Array) -> Array:
    var rows: Array = []
    if not FileAccess.file_exists(path):
        return rows
    var fh := FileAccess.open(path, FileAccess.READ)
    if fh == null:
        out_problem.append("%s could not be opened." % path.get_file())
        return rows
    var n := 0
    while not fh.eof_reached():
        var line := fh.get_line()
        n += 1
        if line.strip_edges() == "":
            continue
        var j := JSON.new()
        if j.parse(line) != OK:
            out_problem.append("%s line %d did not parse: %s." % [
                    path.get_file(), n, j.get_error_message()])
            return []
        if typeof(j.data) != TYPE_DICTIONARY:
            out_problem.append("%s line %d is not an object." % [path.get_file(), n])
            return []
        var src: Dictionary = j.data
        var row := {}
        for f in fields:
            if src.has(f):
                row[f] = src[f]
        var leak := WarRows.run_internal_in(row)
        if leak != "":
            out_problem.append(("%s line %d: the projection let `%s` through, which is "
                    + "the war's mechanism and not its result (decision 973).")
                    % [path.get_file(), n, leak])
            return []
        rows.append(row)
    return rows


## THE REFUSAL A VIEW OWES WHEN IT IS ASKED FOR A YEAR IT CANNOT ANSWER.
##
## Returns "" when the year is answerable, or the words to show when it is not.
##
## ⚠⚠ WHY THIS EXISTS, AND IT IS NOT A CONVENIENCE. A dressing's own
## `tiles.jsonl` ends before the war -- the city's last row is 2039 and `t_war`
## is 2040 -- and a fold over `calendar_year` is a PREFIX. So asking a view for
## 2041 did not refuse and did not fail: it returned the last pre-war state. The
## owner could have opened the city at a post-war year and been shown THE
## UNDAMAGED CITY, with nothing saying so. That is not a missing feature; it is a
## view answering a question it has no data for, and the prefix made the wrong
## answer indistinguishable from a right one.
##
## ⚠ `folds_war_rows` IS A DECLARATION OF CAPABILITY AND NOT A FILE CHECK, which
## is the whole of the design. The war's and the aftermath's rows ARE fetched and
## present on disk right now, and the city view still does not read them -- so a
## refusal keyed on whether the files exist would lift itself immediately and
## protect nothing. What must be true is that THE CALLER FOLDS THEM, which only
## the caller can say. When a view starts folding them its own constant flips and
## the refusal lifts for the dressings it folds, in one place.
##
## The words live here rather than in each view so that two views cannot drift
## into saying different things about the same hole.
static func post_war_refusal(what: String, year: int, last_row_year: int,
        folds_war_rows: bool) -> String:
    if last_row_year <= 0:
        return ""
    if year <= last_row_year:
        return ""
    if folds_war_rows:
        return ""
    var m := "%s cannot be shown at %d. Its own rows end at %d, " % [what, year, last_row_year]
    m += "and this view does not yet read the war's or the aftermath's rows -- so the year "
    m += "you asked for would be drawn from the last state before the war, and would look "
    m += "like an answer. The post-war years are %d and %d and they are drawn by no view " \
            % [last_row_year + 1, last_row_year + HORIZON_YEARS + 1]
    m += "yet (§25 backlog 826's second half). Ask for %d or earlier." % last_row_year
    return m


## The latest `calendar_year` in a set of rows; `-1` when there is none.
##
## Read from the rows rather than from a manifest or a constant, because what a
## dressing can answer is a property of the rows it carries and nothing else.
static func last_row_year(rows: Array) -> int:
    var last := -1
    for entry in rows:
        var r: Dictionary = entry
        if r.has("calendar_year"):
            last = maxi(last, int(r["calendar_year"]))
    return last
