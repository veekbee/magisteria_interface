class_name CatalogueContract
extends RefCounted

## THE CATALOGUE CONTRACT, READ — §25 backlog 765, ruled by decision 2168 (what
## the file holds), heading 4.5 (its shape, and its digest in each manifest) and
## **decision 2177 (the two year bounds, the unnamed type, and fetched-not-
## committed)**.
##
## ⚠ AN ATTRIBUTION I HAD WRONG UNTIL 2177's LANDING, CORRECTED HERE BECAUSE A
## WRONG CITATION SENDS THE NEXT READER TO THE WRONG RULING. Decision 2168 names
## the file and what it holds per type; it says NOTHING about a digest or a
## manifest. The sentence *its digest in each manifest beside the catalogue's* is
## heading 4.5's. I cited both halves to 2168 in the schema and in a report, and
## the second half was never its.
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


## Where the fetched contract is expected — THE FETCHER'S DESTINATION, and
## **not** a committed file.
##
## ⚠ RULED BY DECISION 2177 (c), AND THE REASON MATTERS MORE THAN THE PATH. The
## contract reaches this client through `tools/fetch_artefacts.py`, verified
## against the digest in the manifest, and is **not also committed here**: a
## second copy would have no digest binding it to a dressing, and it is the copy
## the suite would pass against. That is the control-that-cannot-fail defect in
## its purest form — a test green against a file nothing verifies.
##
## It sits one level above the per-dressing directories because ONE contract
## serves every dressing, which is also why it needs a PIN of its own
## (`assets/dressing/PIN`) rather than a place under a dressing's. Nothing else
## in this class depends on this constant: every entry point takes a path, so a
## ruling that moves the file changes this line and nothing more.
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

## type name -> {available_from: int, available_to: int, damage_states: Array,
## era_variants: Array}
##
## ⚠ `available_to` IS STORED AS `NO_RETIREMENT` WHEN NULL OR ABSENT, NOT AS
## NULL. One sentinel, decided once here, so no caller has to ask whether a
## missing bound is null, absent or zero — three spellings of the same thing
## that would otherwise each need handling at every comparison.
var types: Dictionary = {}

## The published map from a condition ROW's event name to the STATE it puts a
## building in: `{damaged: damaged, burned: ruined, cleared: cleared}`.
##
## ⚠ READ BECAUSE IT IS THE ONLY BRIDGE BETWEEN TWO NAMINGS, and
## `MassingFold.condition_for` carries the long form of why. The row is
## `burned`; its state is `ruined`; and the massing contract's loss constant is
## named for the STATE (`massing.loss.ruined_pm`). A reader keying losses by row
## name finds nothing for `burned` and silently takes 0 for the heaviest war
## loss. Carried as it arrives and not interpreted here: which names are rows
## and which are states is this map's content, and this reader hands up values.
##
## Empty when the contract omits it, which is a refusal at the point of use
## rather than here -- the year filter and the seat need none of it.
var row_to_state: Dictionary = {}

## The SECOND of decision 2168's two row-to-state maps: the aftermath's decay
## STAGE to the state it puts a tile in — `{1: damaged, 2: ruined, 3: cleared}`.
##
## ⚠⚠ DECISION 2168 NAMES **TWO** MAPS AND THIS READER CARRIED ONE, for as long
## as there was nothing to read with it. The v3 contract has carried
## `decay_to_state` since the war's types landed, and no caller could reach it:
## `MassingFold.condition_for` returns `decay` as an integer STAGE, and the
## stage is meaningless without this map. So the aftermath's half of the
## crossing was a field in a file this client parsed and discarded. Found while
## wiring §25 backlog 826's fold, not by any check — nothing was red, because a
## map nobody reads cannot disagree with anything.
##
## ⚠ ITS KEYS ARE STRINGS, which is JSON's doing and not a choice: `{"1": ...}`.
## A caller holding an integer stage must `str()` it, and `WarFold.state_at`
## does. An integer lookup silently misses every stage and reads as "no decay",
## which is the quiet direction.
##
## Empty when the contract omits it — a refusal at the point of use, as
## `row_to_state`'s is.
var decay_to_state: Dictionary = {}

## The stored `available_to` of a type that never retires. A year no dressing
## reaches, so `year <= NO_RETIREMENT` is true for every real pin without a
## branch, and a comparison that forgets the null case still gives the right
## answer rather than a wrong one.
const NO_RETIREMENT := 1 << 40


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
        # ⚠ `available_to` IS NULLABLE, AND IT IS NO LONGER NULL ON EVERY ROW.
        # Decision 2177 (b) said it was, and that was TRUE ON ITS DATE and stays
        # (manager, at the 826/831 ruling). The v3 contract carries 2040 on FIVE
        # rows -- the war's installation types, placeable only in the war year --
        # so absent and null are still the ordinary case and still must not be
        # refusals, while a value of the wrong TYPE is a refusal, because a
        # string year would compare as garbage rather than fail. What changed is
        # that the non-null branch below is now reached by a real file.
        var to_y = row.get("available_to", null)
        var to_i := NO_RETIREMENT
        if to_y != null:
            if typeof(to_y) not in [TYPE_INT, TYPE_FLOAT]:
                c.problem = "type %s carries an `available_to` that is not a year." % name
                return c
            to_i = int(to_y)
            # A retirement before availability names no placeable year at all.
            # Refused rather than read, because the alternative is a type the
            # view silently never offers and no one can see why.
            if to_i < int(row["available_from"]):
                var mb := "type %s retires in %d, before it becomes " % [name, to_i]
                mb += "available in %d." % int(row["available_from"])
                c.problem = mb
                return c
        # `class` AND `footprint_m` ARE READ FROM GA-4 ITEM 2 ONWARDS, and the
        # schema's "Declared, not yet read" for both is now out of date. The
        # seat needs the footprint's `w_m`/`l_m` to size a feature's rectangle,
        # and decision 2217's clause turns on whether the feature's CLASS is
        # `transport`. Both are carried AS THEY ARRIVE and neither is
        # interpreted here: this reader's job is to hand up values, and what a
        # class or a shape MEANS belongs to `MassingFold`.
        #
        # OPTIONAL, AND THE TYPE IS CHECKED WHILE THE CONTENT IS NOT. A
        # contract that omits either is read rather than refused, because this
        # reader also serves the year filter, which needs neither; a `class`
        # that is not a string or a `footprint_m` that is not an object is
        # refused by name, for `available_to`'s reason -- a wrong-typed value
        # compares as garbage instead of failing. No shape name and no class
        # name is required to be anything in particular, which is what lets the
        # synthetic fixture carry `not-a-class` and still exercise this path.
        var cls = row.get("class", "")
        if typeof(cls) != TYPE_STRING:
            c.problem = "type %s carries a `class` that is not a string." % name
            return c
        var foot = row.get("footprint_m", {})
        if typeof(foot) != TYPE_DICTIONARY:
            c.problem = "type %s carries a `footprint_m` that is not an object." % name
            return c
        c.types[name] = {
            "available_from": int(row["available_from"]),
            "available_to": to_i,
            "damage_states": (row["damage_states"] as Array).duplicate(),
            "era_variants": (variants as Array).duplicate(),
            "class": str(cls),
            "footprint_m": (foot as Dictionary).duplicate(),
        }
    # `row_to_state` IS OPTIONAL AND ITS TYPE IS NOT, for `era_variants`'
    # reason: a wrong-typed value would cast to an empty dictionary and read as
    # "the contract omits it", which is a silent 0 loss for every damaged tile.
    var r2s = doc.get("row_to_state", {})
    if typeof(r2s) != TYPE_DICTIONARY:
        c.problem = "catalogue_contract.json carries a `row_to_state` that is not an object."
        return c
    c.row_to_state = (r2s as Dictionary).duplicate()
    # The aftermath's map, on exactly `row_to_state`'s footing: optional,
    # type-checked, carried as it arrives and not interpreted here.
    var d2s = doc.get("decay_to_state", {})
    if typeof(d2s) != TYPE_DICTIONARY:
        c.problem = "catalogue_contract.json carries a `decay_to_state` that is not an object."
        return c
    c.decay_to_state = (d2s as Dictionary).duplicate()
    if c.types.is_empty():
        c.problem = "catalogue_contract.json names no types at all."
        return c
    c.present = true
    return c


## The first forbidden key found anywhere in a row, or "".
##
## ⚠ "ANYWHERE" MEANS DICTIONARIES **AND ARRAYS**, AND IT DID NOT UNTIL
## 2026-11-26. This function recursed into dictionaries only, while this very
## docstring already claimed "at any depth" -- so a forbidden key inside an
## ARRAY ELEMENT was never found, and `era_variants` is exactly that: an array
## of dictionaries, the likeliest place in a row for a `read_from`. The real
## contract on `main` carries no forbidden key by either reach (measured over
## all 46 types, both the old reach and the claimed one, and they agree there),
## so nothing was ever missed in practice. The defect was the PROSE
## OVERCLAIMING THE CODE, which decision 973 makes the surface to inspect.
## Fixed by making the code meet the claim rather than by narrowing the claim,
## because the claim is the right one.
##
## `test_a_forbidden_key_inside_an_era_variant_is_found` is the control that
## could not pass before this change. Do not "simplify" the array branch away:
## it is the only thing that test exercises.
static func _mechanism_in(row: Dictionary) -> String:
    for k in row:
        if FORBIDDEN_KEYS.has(str(k)):
            return "`%s`" % str(k)
        var deeper := CatalogueContract._mechanism_in_value(row[k])
        if deeper != "":
            return deeper
    return ""


## The first forbidden key inside a VALUE of any shape, or "". Split out so the
## array case recurses through nesting without duplicating the dictionary walk:
## an `era_variants` entry holding a list of objects is still reached, and so is
## a list of lists. Takes an untyped value on purpose -- the whole point is that
## it is called without knowing the shape.
static func _mechanism_in_value(v) -> String:
    if typeof(v) == TYPE_DICTIONARY:
        return CatalogueContract._mechanism_in(v as Dictionary)
    if typeof(v) == TYPE_ARRAY:
        for e in (v as Array):
            var deeper := CatalogueContract._mechanism_in_value(e)
            if deeper != "":
                return deeper
    return ""


## Does the contract name this type at all?
## The type's class as the contract spells it, or "" when unnamed or unread.
##
## NOT INTERPRETED HERE. Decision 2217's clause turns on `transport`, and that
## comparison belongs where the clause is implemented -- a reader that knew
## which class was special would be a second place for the clause to live, and
## the two would drift. This hands up the string.
func class_of(t: String) -> String:
    if not types.has(t):
        return ""
    return str((types[t] as Dictionary).get("class", ""))


## The type's footprint object as the contract gives it, or {} when unnamed.
##
## ⚠ FOUR OF THE 46 REAL TYPES CARRY `shape: "edge"` AND NO `l_m` AT ALL -- a
## route class is a width with no length -- so a caller that reads `l_m`
## unguarded gets a null and sizes a rectangle from it. Measured on the emitted
## contract: 42 `area` with `w_m` and `l_m`, 4 `edge` with `w_m` only. The
## caller's business, not this reader's, which is why the dictionary is handed
## up whole rather than split into two typed accessors that would both have to
## lie about the edge case.
func footprint_of(t: String) -> Dictionary:
    if not types.has(t):
        return {}
    return (types[t] as Dictionary).get("footprint_m", {})


func names(t: String) -> bool:
    return types.has(t)


## The year a type becomes available, or -1 when it is not named.
func available_from(t: String) -> int:
    if not types.has(t):
        return -1
    return int((types[t] as Dictionary)["available_from"])


## The last year a type may be placed, or `NO_RETIREMENT` when it never
## retires; `-1` when the contract does not name the type at all.
func available_to(t: String) -> int:
    if not types.has(t):
        return -1
    return int((types[t] as Dictionary)["available_to"])


## Does this type retire at all? **True for FIVE rows of the v3 contract** --
## the war's installation types, which retire in the year they arrive. This
## sentence read "False for every row in today's contract" until the war's rows
## landed, and the five are what the test on `offers()` now exercises.
func retires(t: String) -> bool:
    return types.has(t) and available_to(t) != NO_RETIREMENT


## Is this type offerable for a pin dated `year`?
##
## **BOTH BOUNDS ARE INCLUSIVE AND BOTH ARE NOW RULED** — decision 2177 (b):
## placeable in `y` iff `available_from <= y` and (`available_to` is null or
## `y <= available_to`). The inclusive reading of `available_from` was this
## lane's construal under §25 backlog 768 and is confirmed, not merely accepted;
## `construal_problems()` keeps asserting it against the file's own
## `era_variants` and has become a check on the EMITTER rather than a prop under
## a guess.
##
## ⚠ RETIREMENT GATES NEW PLACEMENT ONLY. 2177 (b): *a standing feature stays,
## with its era variant.* So this is asked of a PIN'S YEAR and must never be
## asked of an already-placed feature — nothing in the draw path consults it,
## and that is deliberate rather than an omission.
##
## ⚠ AND THE UPPER BOUND IS NO LONGER A CONTROL NO REAL FILE CAN FAIL. That is
## what this paragraph said, and it was true of every contract up to v2: 2177 (b)
## stated `available_to` was null on every row, so every emitted contract passed
## the bound vacuously, only a synthetic fixture exercised it, and a green suite
## here witnessed this arithmetic and NOTHING about any catalogue. The v3
## contract carries 2040 on five rows, so the bound is live and a real file is
## compared against it.
##
## ⚠⚠ AND THE DAY A VACUOUS CONTROL BECOMES LIVE IS NOT ANNOUNCED. Nothing
## failed when the five rows arrived; the comment simply went false and the suite
## stayed green either way. The only reason this was caught is that the landing
## re-read what the tree declared unverified. A bound no real file can fail is a
## bound no real file can fail UNTIL ONE CAN.
## A type the contract does not name is NOT offerable by year — the caller
## handles it, see `refusal_for`.
func offers(t: String, year: int) -> bool:
    if not types.has(t):
        return false
    return year >= available_from(t) and year <= available_to(t)


## Why this type may not be placed in `year`, or "" when it may.
##
## **THE UNNAMED CASE IS NOW THE RULING — decision 2177 (a).** It was this
## lane's interim under §25 backlog 768, chosen on the 755 precedent (an unknown
## route class is named on screen rather than drawn silently) while design had
## ruled none of the three shapes offered. 2177 (a) confirms it: the client draws
## such a feature as its recorded tiles **with the type's string on it** and
## offers no placement of it — it neither hides it nor offers it. The reasoning
## recorded there is worth keeping in view: a type in the artefacts and not in
## the contract is a defect on the PRODUCER's side, and the owner is the one who
## has to see it. The rejected shapes, (a) offer it unfiltered and (b) hide it,
## are closed rather than open.
##
## ⚠ THE RISK THIS COMMENT WAS WRITTEN AGAINST DID NOT HAPPEN, AND SAYING SO IS
## WORTH MORE THAN DELETING IT. It read: *the risk here is not that (c) is
## wrong, it is that the code becomes the ruling -- (c) ships, months pass, and
## the fact that it was the client's lean rather than a decision is lost.* §25
## backlog 768 is now ruled AND CLOSED, and 2177 (a) chose (c). So the lean was
## right and the record of its being a lean survived long enough to be ruled on,
## which is the only reason anyone could check it. The entry stays as the account
## of a construal that was carried openly rather than quietly kept.
func refusal_for(t: String, year: int) -> String:
    if not present:
        return ""
    if not types.has(t):
        var m := "the catalogue contract does not name the type %s, " % JSON.stringify(t)
        m += "so the year it becomes available is unpublished and this client "
        m += "will not guess it."
        return m
    # TWO BOUNDS, TWO MESSAGES, AND THAT SEPARATION IS THE POINT OF 2177 (b)
    # ASKING FOR BOTH. One sentence covering both would tell the owner that the
    # year is wrong without telling them which way to move, and "too early" and
    # "retired" are opposite corrections.
    if year < available_from(t):
        var m2 := "%s is available from %d " % [t, available_from(t)]
        m2 += "and this pin is dated %d." % year
        return m2
    if year > available_to(t):
        var m3 := "%s was retired after %d " % [t, available_to(t)]
        m3 += "and this pin is dated %d. " % year
        m3 += "A feature already standing keeps its place; only a new "
        m3 += "placement is refused."
        return m3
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
## not say what to do before the contract exists at all. Refusing every feature
## placement until a file the humans lane has not written appears would stop the
## owner's play for a reason that is not the owner's doing, so the offer stays as
## it was — unfiltered — and the view says so in words. **That is a construal
## too, and the one thing it must never be is quiet**: a filter that is not
## running must not look like a filter that found nothing to remove.
##
## ⚠ CORRECTED 2026-11-27: THIS BRANCH'S REASON CHANGED AND THE BRANCH DID NOT.
## The sentence above used to end *"and at this row's base the file is not
## emitted in the private repo either"*. That is false now — the contract is
## emitted, staged on decision 972's host and fetched (GA-4 item 1), so the
## absent case is no longer the normal case. **The branch stays, and is still
## load-bearing, for a different reason: A CLONE THAT CANNOT REACH THE HOST IS A
## VALID CLONE.** The artefact is fetched and never committed (decision 2177 (c)),
## so a fresh checkout has no contract until the transport runs, and that reader
## must still be able to open the city and place a feature. What changed is only
## which situation this code is for: it was *before the file existed anywhere*
## and it is now *before the file reached this machine*.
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
## ⚠ THIS WAS THE CONSTRUAL MADE FALSIFIABLE; **IT IS NOW A CHECK ON THE
## EMITTER** — decision 2177 (b) keeps it and says the equality *holds for every
## type by construction and the client's assertion is right*. Heading 4.5 says
## `era_variants` carries every era from `available_from` on, each with its first
## year, so the EARLIEST variant's `from` is the `available_from` itself.
##
## WHAT CHANGED IS WHAT A RED HERE MEANS, AND IT IS WORTH BEING EXACT. Before
## 2177 it meant *this lane's reading of the field may be wrong*. Now the reading
## is ruled, so a red means **the emitted file contradicts its own ruling** — a
## defect on the producer's side, reported rather than accommodated. The check
## did not become decoration by being confirmed; it changed which side it
## watches.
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
            m += "Decision 2177 (b) rules that the earliest era variant "
            m += "begins at `available_from`, so this file contradicts the "
            m += "ruling it was emitted under."
            out.append(m)
    return out


## The prefix every manifest digest carries. **MEASURED, NOT ASSUMED**, and it is
## load-bearing: the committed manifests hold
## `"catalogue": "sha256:<64 hex>"`, written from the catalogue file's own
## sha256, and `shasum -a 256` over that file returns the same hex. So a digest
## "beside the catalogue's" is this form.
##
## ⚠ WHY A PREFIX CONSTANT RATHER THAN A BARE HEX COMPARE. A comparison written
## against bare hex fails on FORMAT while the bytes are identical, and that red
## reads as a digest mismatch when it is a parsing bug. One test asserts the
## prefix is present so this cannot be "simplified" into a bare compare later.
## ⚠ AND IT IS THE FIRST NAMED CONSTANT FOR A LITERAL THIS TREE REPEATS FIVE
## TIMES. `dressing_load.gd`, `dressing_pins.gd`, `place_pin.gd` and
## `pin_file.gd` each spell `"sha256:"` inline. Consolidating all five is a row
## of its own and not this one's, so this constant is named here and the
## duplication is recorded rather than quietly added to.
const DIGEST_PREFIX := "sha256:"


## This file's digest in the manifest's own form, or "" when the file is absent.
##
## ⚠ `HashingContext` AND NOT `FileAccess.get_sha256`, WHICH IS A CONSISTENCY
## CHOICE AND ALSO A CAUTIOUS ONE. `src/dressing/dressing_pins.gd` already hashes
## one whole file this exact way for the pin file's binding, so this is the
## tree's established path for the same job, running in a suite that passes;
## `FileAccess.get_sha256` is a real engine API that NOTHING in this repository
## has ever called, and the first row to call it would be finding out at gate
## time. One way of doing one thing, and the way that is already proven here.
##
## The prefix goes on at the source, so a value from here is comparable with a
## manifest's and with a pin's without re-prefixing -- the same reasoning
## `DressingLoad._prefixed` carries.
static func file_digest(path: String) -> String:
    if not FileAccess.file_exists(path):
        return ""
    var ctx := HashingContext.new()
    ctx.start(HashingContext.HASH_SHA256)
    ctx.update(FileAccess.get_file_as_bytes(path))
    return DIGEST_PREFIX + ctx.finish().hex_encode()


## Why `manifest_value` does not bind the file at `path`, or "" when it does.
##
## DECISION 2177 (c): the contract is fetched and verified against the digest in
## the manifest, and is never committed here, because a second copy would have no
## digest binding it to a dressing and would be the copy the suite passed
## against. A fixture is this lane's to keep **only if its test compares the
## fixture's digest with a manifest's**, which is what this function is for.
##
## ⚠ THE MANIFEST'S KEY FOR THE CONTRACT IS NOT PUBLISHED ANYWHERE, SO THIS
## FUNCTION TAKES A VALUE AND NEVER LOOKS A KEY UP. Heading 4.5 says the digest
## rides *beside the catalogue's*, which settles the FORM and not the SPELLING.
## Inventing a key name here would put a string in this tree that nothing
## anywhere writes — the same mistake a fourth `FORBIDDEN_KEYS` entry nearly was,
## caught then by measuring instead of assuming. The caller supplies the value;
## when the key lands, one call site learns its name and this class does not
## change.
static func digest_problem(path: String, manifest_value) -> String:
    if typeof(manifest_value) != TYPE_STRING:
        return "the manifest carries no digest for the catalogue contract."
    var want := str(manifest_value)
    if not want.begins_with(DIGEST_PREFIX):
        var mp := "the manifest's contract digest %s does not begin " % JSON.stringify(want)
        mp += "`%s`, so it is not the form every other digest here takes." % DIGEST_PREFIX
        return mp
    var got := CatalogueContract.file_digest(path)
    if got == "":
        return "the catalogue contract is not fetched, so its digest cannot be checked."
    if got != want:
        var m := "the fetched catalogue contract does not match the manifest: "
        m += "the manifest names %s and the file hashes to %s." % [want, got]
        return m
    return ""


## The types offerable for a pin dated `year`, out of those observed.
##
## ⚠ THE RULE LIVES HERE AND NOT IN THE VIEW, WHICH IS THE WHOLE REASON THIS
## CLASS EXISTS. `tools/verify.sh` cannot build `ExplorerView`, so a filter
## written as a view method is a rule no gate can reach.
##
## TWO NUMBERS, AND THEY ARE NOT THE SAME NUMBER. **§25 backlog 766's LESSON**
## is the precedent for moving a rule out to where the gate can assert it -- it
## did exactly that with the slider's span -- and 766 itself is STRUCK, built and
## closed, its subject an unstepped play session. **§25 backlog 795 is the gap**:
## *the explorer's wiring is unreachable from the client's gate*, filed at the
## §25 backlog 793 merge from this lane's own measurement, OPEN, and marked a
## candidate that is NOT DISPATCHED -- so it is not work to start. This comment
## cited 766 alone until 795 existed, which read as though the closed row carried
## the gap. Decision 2177 (a) and (b) both land in the offer, so both come here and
## the view keeps only the wiring: which year to ask about, and what to draw.
##
## WITH NO CONTRACT, EVERYTHING OBSERVED IS OFFERED. That is this lane's
## construal, flagged and agreed rather than quietly chosen: refusing every
## placement until a file the humans lane cannot yet emit appears would stop the
## owner's play for nothing the owner did. It is never silent -- the view prints
## `no_filter_reason()` whenever this branch is taken.
func offerable_among(observed: Array, year: int) -> Array:
    if not present:
        var all: Array = []
        for t in observed:
            all.append(str(t))
        return all
    var out: Array = []
    for t in observed:
        var ty := str(t)
        if names(ty) and offers(ty, year):
            out.append(ty)
    return out
