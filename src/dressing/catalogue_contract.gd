class_name CatalogueContract
extends RefCounted

## THE CATALOGUE CONTRACT, READ — §25 backlog 765's `available_from` half,
## ruled by decision 2168 (`notes/epoch-T/ga2-design-pass.md` heading 4.5).
##
## One file, `catalogue_contract.json`, emitted in the private repo from the
## catalogue and nothing else. Per type it holds a year and a list: the
## `available_from` in force and the admitted `damage_states`. **Values, never
## their sources** — decision 2168 rejects a contract carrying brackets or
## register row names, because those are reasoning and reasoning does not cross
## (decision 973).
##
## ⚠ WHY THIS CLASS EXISTS AT ALL, AND IT IS NOT CONVENIENCE. Before it, the
## feature tool offered every type it had ever observed in a fold row, because
## nothing public said when a type became available (§25 backlog 755's note:
## *feature types offered unfiltered by year*). The session then refused an
## early placement verbatim, after the owner had drawn it. **The first-appearance
## year was never a usable stand-in**: a type first appears in the artefacts at
## or AFTER its `available_from`, never before, so a filter derived from
## observed rows is wrong in the one direction that silently hides legal
## placements. That is why no proxy was built and this waited for a published
## source.
##
## ⚠ THE SHAPE IS DECLARED HERE; NO TYPE'S VALUES ARE. What this repository
## commits is `contract/catalogue_contract_schema.json`, this reader, and a
## synthetic contract authored from that schema
## (`tests/catalogue_contract_fixture/`) whose every type name and year is
## invented. **So the suite proves this reader against the schema and never
## against the catalogue.** The first emitted contract is the first integration.


## Where the fetched contract is expected.
##
## ⚠ PROVISIONAL, AND THE OPEN HALF OF §25 BACKLOG 768. Decision 2168 names the
## file `data/dressing/catalogue_contract.json` in the private repo, one level
## above the per-dressing directories because one contract serves every
## dressing, and says its digest rides in each manifest beside the catalogue's.
## What is NOT ruled is where it lands HERE — fetched like the dressing's four
## files, or committed. This path is the straight mirror of the private one and
## is the cheapest thing to change when 768 rules; nothing else in this class
## depends on it, because every entry point takes a path.
const PATH := "res://assets/dressing/catalogue_contract.json"

## The keys a row may not carry. THESE ARE THE MECHANISM'S OWN SPELLINGS, and a
## contract carrying any of them is refused rather than read.
##
## ⚠ THIS CONTROL CAN FIRE, WHICH IS WHY IT IS HERE. The catalogue the contract
## is emitted FROM holds the same types with `available_from` as
## `{value, read_from}`, `class` as `{value, register_row}` and `footprint_m`
## carrying a `bracket` — the reasoning decision 2168 strips. So the live error
## this guards is not a malformed file: it is **the wrong file**, vendored in
## place of the contract, which would otherwise parse far enough to look right.
##
## THREE KEYS AND NOT FOUR, MEASURED RATHER THAN GUESSED. A fourth was very
## nearly added for the catalogue's row pointer, on the assumption that it was
## spelled separately; it is not — the pointer key IS `register_row`, so the two
## are one key and inventing a second spelling would have put a name in this tree
## that nothing anywhere writes.
const FORBIDDEN_KEYS: Array[String] = ["read_from", "register_row", "bracket"]


## True once a contract has been read and found well formed.
var present: bool = false

## Why the contract is unusable, or "" when it is usable. Empty AND not present
## means simply absent, which is not an error — see `no_filter_reason()`.
var problem: String = ""

## type name -> {available_from: int, damage_states: Array, era_variants: Array}
var types: Dictionary = {}


## Read a contract, or come back absent. NEVER RAISES, because the explorer must
## still open when the file has not been emitted yet.
static func load_from(path: String = PATH) -> CatalogueContract:
    var c := CatalogueContract.new()
    if not FileAccess.file_exists(path):
        return c
    # ⚠ `JSON.new().parse()` AND NOT `JSON.parse_string()`, AND THE GATE IS WHAT
    # TAUGHT ME THE DIFFERENCE. `parse_string` prints an ENGINE-level
    # `ERROR: Parse JSON failed` on malformed input, which `tools/verify.sh`
    # catches in its "errors the ENGINE raised" filter and fails the gate on —
    # correctly, because an engine error is never this client's own message. The
    # instance form returns an error code instead and says nothing, so a
    # malformed contract produces the refusal below AND NOTHING ELSE.
    #
    # It also reads better for the owner: the parser's own complaint and its line
    # number go into `problem`, so a contract that arrives broken says WHERE it
    # is broken rather than only that it is.
    var j := JSON.new()
    if j.parse(FileAccess.get_file_as_string(path)) != OK:
        var m0 := "catalogue_contract.json did not parse: %s" % j.get_error_message()
        c.problem = m0 + " (line %d)." % j.get_error_line()
        return c
    if typeof(j.data) != TYPE_DICTIONARY:
        c.problem = "catalogue_contract.json parsed but is not an object."
        return c
    var doc: Dictionary = j.data
    var rows = doc.get("types", null)
    if typeof(rows) != TYPE_ARRAY:
        c.problem = "catalogue_contract.json carries no `types` array."
        return c
    for entry in (rows as Array):
        if typeof(entry) != TYPE_DICTIONARY:
            c.problem = "a `types` entry is not an object."
            return c
        var row: Dictionary = entry
        var name := str(row.get("type", ""))
        if name == "":
            c.problem = "a `types` entry carries no `type` name."
            return c
        var leak := CatalogueContract._mechanism_in(row)
        if leak != "":
            var m := "type %s carries %s, which is reasoning and not a value. " % [name, leak]
            m += "Decision 2168 strips it; this is the catalogue itself rather "
            m += "than the contract emitted from it."
            c.problem = m
            return c
        if typeof(row.get("available_from", null)) not in [TYPE_INT, TYPE_FLOAT]:
            c.problem = "type %s carries no `available_from` year." % name
            return c
        if typeof(row.get("damage_states", null)) != TYPE_ARRAY:
            c.problem = "type %s carries no `damage_states` list." % name
            return c
        # `era_variants` IS OPTIONAL BUT ITS TYPE IS NOT. Absent is a skip for
        # the construal check; present-and-not-an-array would cast to null and
        # take `.duplicate()` down with it, so it is refused by name here rather
        # than crashing the explorer on a malformed contract.
        var variants = row.get("era_variants", [])
        if typeof(variants) != TYPE_ARRAY:
            c.problem = "type %s carries an `era_variants` that is not an array." % name
            return c
        c.types[name] = {
            "available_from": int(row["available_from"]),
            "damage_states": (row["damage_states"] as Array).duplicate(),
            "era_variants": (variants as Array).duplicate(),
        }
    if c.types.is_empty():
        c.problem = "catalogue_contract.json names no types at all."
        return c
    c.present = true
    return c


## The first forbidden key found anywhere in a row, at any depth, or "".
static func _mechanism_in(row: Dictionary) -> String:
    for k in row:
        if FORBIDDEN_KEYS.has(str(k)):
            return "`%s`" % str(k)
        var v = row[k]
        if typeof(v) == TYPE_DICTIONARY:
            var deeper := CatalogueContract._mechanism_in(v as Dictionary)
            if deeper != "":
                return deeper
    return ""


## Does the contract name this type at all?
func names(t: String) -> bool:
    return types.has(t)


## The year a type becomes available, or -1 when it is not named.
func available_from(t: String) -> int:
    if not types.has(t):
        return -1
    return int((types[t] as Dictionary)["available_from"])


## Is this type offerable for a pin dated `year`?
##
## ⚠ THE INCLUSIVE READING IS A CONSTRUAL AND IS FLAGGED AS ONE. §25 backlog
## 768 asks design to confirm or correct it. The contract's value is read as the
## FIRST year offered, so `year == available_from` is offered; the dispatch's own
## wording is *offer a type from its `available_from`*. The opposite reading
## would make the field a year-before-availability, which no wording supports.
##
## It is not left at a comment, though: `construal_problems()` asserts the
## reading against the file's own `era_variants`, so a wrong construal fails
## rather than silently filtering. A type the contract does not name is NOT
## offerable by year — the caller handles it, see `refusal_for`.
func offers(t: String, year: int) -> bool:
    if not types.has(t):
        return false
    return year >= available_from(t)


## Why this type may not be placed in `year`, or "" when it may.
##
## ⚠ THE UNNAMED CASE IS INTERIM PENDING §25 BACKLOG 768, NOT A RULING. Addendum
## 1's point 2 offered design three shapes for a type the contract does not name:
## (a) offer it unfiltered, (b) hide it, (c) name it on screen and refuse the
## placement. **Design ruled none of them**; the dispatch sets (c) for this
## window, which is this lane's own 755 precedent (an unknown route class is
## named on screen rather than drawn silently). (a) and (b) REMAIN OPEN.
##
## This comment exists because the risk here is not that (c) is wrong. It is
## that the code becomes the ruling: (c) ships, months pass, and the fact that
## it was the client's lean rather than a decision is lost. If 768 rules (a) or
## (b), this function is the one place that changes.
func refusal_for(t: String, year: int) -> String:
    if not present:
        return ""
    if not types.has(t):
        var m := "the catalogue contract does not name the type %s, " % JSON.stringify(t)
        m += "so the year it becomes available is unpublished and this client "
        m += "will not guess it."
        return m
    if not offers(t, year):
        var m2 := "%s is available from %d " % [t, available_from(t)]
        m2 += "and this pin is dated %d." % year
        return m2
    return ""


## The types this contract does not name, out of those observed in a fold.
func unnamed_among(observed: Array) -> Array:
    var out: Array = []
    for t in observed:
        if not types.has(str(t)):
            out.append(str(t))
    return out


## Why no year filter is in force, or "" when one is.
##
## ⚠ AN ABSENT CONTRACT IS NOT AN UNNAMED TYPE, AND IT IS SAID ON SCREEN RATHER
## THAN ACTED ON. The dispatch refuses a type the contract does not name; it does
## not say what to do before the contract exists at all, and at this row's base
## the file is not emitted in the private repo either. Refusing every feature
## placement until a file the humans lane has not written appears would stop the
## owner's play for a reason that is not the owner's doing, so the offer stays as
## it was — unfiltered — and the view says so in words. **That is a construal
## too, and the one thing it must never be is quiet**: a filter that is not
## running must not look like a filter that found nothing to remove.
func no_filter_reason() -> String:
    if present:
        return ""
    if problem != "":
        return problem
    var m := "the catalogue contract is not fetched, so no `available_from` "
    m += "filter is in force and every observed type is offered."
    return m


## Does the file's own `era_variants` agree with the inclusive reading?
##
## ⚠ THIS IS THE CONSTRUAL MADE FALSIFIABLE, AND IT IS THE WHOLE REASON POINT 3
## WAS NOT LEFT AT A COMMENT. Heading 4.5 says the client offers a type from its
## `available_from`, and that `era_variants` carries every era from
## `available_from` on, each with its first year. Those two together mean the
## EARLIEST variant's `from` is the `available_from` itself. If that holds across
## the emitted file, the inclusive reading is the only coherent one; if it fails
## for even one type, this reading is wrong OUT LOUD, at gate time, instead of
## quietly refusing a legal placement.
##
## A contract with no `era_variants` at all returns no problems: the field is
## optional in 4.5's shape, and an absent witness is not a contradiction. That is
## deliberate and is also this check's limit.
func construal_problems() -> PackedStringArray:
    var out := PackedStringArray()
    for t in types:
        var row: Dictionary = types[t]
        var variants: Array = row["era_variants"]
        if variants.is_empty():
            continue
        var lowest := 0
        var seen := false
        for v in variants:
            if typeof(v) != TYPE_DICTIONARY:
                out.append("type %s has an era variant that is not an object" % str(t))
                break
            var from_y = (v as Dictionary).get("from", null)
            if typeof(from_y) not in [TYPE_INT, TYPE_FLOAT]:
                out.append("type %s has an era variant with no `from` year" % str(t))
                break
            if not seen or int(from_y) < lowest:
                lowest = int(from_y)
                seen = true
        if not seen:
            continue
        var af := int(row["available_from"])
        if lowest != af:
            var m := "type %s: available_from is %d " % [str(t), af]
            m += "and its earliest era variant begins %d. " % lowest
            m += "The inclusive reading of `available_from` is a construal "
            m += "(§25 backlog 768) and this file contradicts it."
            out.append(m)
    return out
