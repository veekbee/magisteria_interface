class_name ExplorerView
extends Node2D

## THE EXPLORER'S VIEW — G-9 W3, and the surface owner ruling 2130 Q2 asks the
## owner to rule on: DA-6's compact dressing drawn with its pins, folded to any
## year in [1877, 2039], at the four declared years at least.
##
## EVERYTHING DRAWN HERE COMES FROM A FETCHED, PINNED ARTEFACT. The tiles and
## their classes come from the dressing through `DressingFold`; the colours from
## the committed `palette.json`; the positions from §25 backlog 732's
## `centres.json`; the pins from the committed pin file. **No second fold, no
## retyped palette, no invented geometry** (the dispatch's words, and decision
## 2129 (b), (f)). The one display constant this file's drawing layer copies is
## named in `DressingDraw`'s header with the drift it risks.
##
## ⚠ A REFUSAL IS SHOWN ON SCREEN AND NOT ONLY LOGGED. If a binding fails or a
## tile has no centre, this draws the reason in words instead of drawing a city.
## The owner is being asked to rule on what they see; a view that quietly
## omitted a piece, or drew a partial city because a file was short, would be
## asking them to rule on something nobody had verified. A blank screen with a
## sentence on it is a worse demonstration and a better instrument.
##
## ⚠ WORLD COORDINATES STAY float64 UNTIL THE SUBTRACTION. EPSG:5070 metres do
## not fit a float32 without losing about 0.125 m (`Vector2` is float32), so the
## origin is subtracted in float64 and only the small local offset becomes a
## `Vector2`. `DressingCentres.local_of` is the single place that narrows. This
## is the same trap that produced a real defect in this window's `edit_list`.
##
## NOTHING IS PLACED AND NOTHING IS WRITTEN. Moving a pin builds an edit list in
## memory; emitting goes through the Python emitter and the placement is the
## simulation's, not this repo's (decision 2075's rejection, G-8).

const LO := 1877

## THE SPAN'S UPPER END, 2079 SINCE THE SPAN PLAN -- owner ruling 2289's
## selection, confirmed with the owner as a plan on 2026-12-09 and built as
## Landing A of `godot_interface_patches/2026-12-09-span-plan-post-2039.md`.
##
## ⚠⚠ IT IS 2079 BECAUSE THAT IS THE LAST YEAR ANY FETCHED DRESSING'S
## CONDITIONS ARE DATED, AND THE FIRST ANSWER WAS 2073 BECAUSE A FIGURE WAS
## QUOTED WITHOUT ITS POPULATION. Measured across BOTH dressings that carry a
## war, which is the measurement that should have been taken first:
##
##     ga-1503010406   18,365 rows   2040 .. 2073
##     ga-1504000507      451 rows   1914 .. 2079
##
## The owner was given 2073 as "the last aftermath row" and chose it in those
## terms -- *"the end of the aftermath phase isn't critical, 2073 works"* -- but
## 2073 is the CITY's end alone. At 2073 the town's last six years of damage,
## 2074..2079, would have been unreachable: the very "the damage exists and the
## span cannot reach it" state this landing exists to end, moved to a different
## dressing and left there knowingly. Re-measured and put back to the owner, who
## chose 2079.
##
## ⚠ THE SUPERSEDED REASON IS KEPT RATHER THAN DELETED, because it is the
## useful half: a count or a bound quoted without naming the set it was taken
## over is the same error as dividing damaged tiles by the damaged-tile count
## instead of the dressing's, which this lane made the same afternoon. The guard
## is not a rule to remember; it is that
## `test_a_dressings_damage_is_reachable_or_its_absence_is_reported` now asserts
## `latest <= HI` for EVERY dressing with a war, so the next dressing whose tail
## falls outside the span goes red instead of going quiet. That check is what
## caught this one, before the gate rather than after it.
##
## ⚠ WHAT THIS MOVED, AND WHAT IT DID NOT. It moved the LAST DRAWABLE YEAR from
## 2039 to 2079. It did NOT move the fabric: the city carries no tile row later
## than 2039 and no feature row later than 2030, so `DressingFold.fold` -- which
## discards rows dated after the year asked for -- returns THE SAME BUILT SET at
## 2040 and at 2079 as it does at 2039. That identity is the data's and not a
## clamp, which is why owner ruling 2289's "last built city" needed no code.
## What varies across the new years is the CONDITIONS alone.
const HI := 2079

## THE KEYBOARD BANDS: number key N jumps to `DECLARED[N - 1]`.
##
## ⚠⚠ THIS IS NOT THE SAME LIST AS `DressingFoldMemo.DECLARED`, AND SINCE THE
## SPAN PLAN THE TWO DELIBERATELY DIFFER. This one is what the owner can jump
## to; that one is what the fold memo keeps resident, bounded by a MEASURED
## memory figure under owner ruling 2141. They held the same four values for so
## long that the names read as synonyms, and they are not.
## `test_the_bands_and_the_memo_s_resident_years_are_related_as_declared` holds
## the relation so a later edit to either cannot quietly assume the other.
##
## ⚠ AND IT IS NOT THE TEST SUITE'S `DECLARED_YEARS` EITHER, which is the years
## an emitted REFERENCE FOLD exists for -- `fold_1890`, `fold_1940`, `fold_1990`
## and `fold_2039`, and nothing at 2040 or 2073. A band is a place the owner can
## stand; a reference year is a place the client can be judged. Adding a band
## does not create a reference, and this list growing must never be read as
## licence to look for `fold_2040.json`.
##
## 2040 is the war's end -- the owner's words, *"2040 is the end of the war
## phase since the war actions are less than a year long"* -- and the rows agree:
## all 339 of the city's war tile rows carry calendar year 2040 and no other.
## 2073 is the CITY's settled end and 2079 the LAST of either dressing's, and
## both are bands because they are different facts: a jump to 2073 is a jump to
## the city finished decaying, and a jump to 2079 is a jump to the end of the
## record. Keeping only the later one would have made the city's own end
## unreachable by key.
const DECLARED := [1890, 1940, 1990, 2039, 2040, 2073, 2079]

var _load: DressingLoad
var _centres: DressingCentres
var _pins: DressingPins

## ⚠⚠ WHICH DRESSING THIS VIEW HAS OPEN. Ruled 2026-12-05, in the owner's own
## words: "keep the default on da6-compact and let me select the city". Chosen at
## LAUNCH (`--dressing <id>` after a `--`), not switched mid-session: re-binding
## this view's eight bound things while a session is open is a larger change to
## the owner's main instrument than §25 826's second half needs, and it is not
## what they asked for.
##
## It exists because the war's and the aftermath's tile rows are for
## `ga-1503010406` and `ga-1504000507` only, and this — the one view that draws
## tiles — opened `da6-compact`, which has none. The damaged tiles had nowhere to
## be drawn.
var _dressing := DressingFold.DEFAULT_DRESSING

## The war's and the aftermath's own tile rows for the open dressing, and the
## per-tile conditions folded from them at `_year`. Empty for `da6-compact`,
## which carries no war rows at all.
var _war_tiles: Array = []
var _after_tiles: Array = []
## ---- THE DAMAGE LAYER: the span plan's Landing E ----
##
## The owner, 2026-12-09: *"I would like a zoom function as well as a layer
## showing the damage that I can toggle between to see the contrast"* and, of the
## war's placed installations, *"show them, add them to the aftermath layer so
## they can be toggled"*.
##
## ⚠ ONE FLAG FOR BOTH, BECAUSE THE OWNER ASKED FOR ONE LAYER. The conditions and
## the installations go on and off together; two toggles would be a structure
## they did not ask for and a second thing to explain.
##
## ⚠ AND IT STARTS **ON**, which is the state every year before this landing
## drew. Starting off would silently change what the committed view shows, and a
## toggle's default is not a quiet matter -- it is what the owner sees when they
## open the city without pressing anything.
var _damage: bool = true

## feature id -> its tile keys INSIDE this dressing, sorted. From
## `WarFold.installations_at`; never derived here.
var _installations: Dictionary = {}

## Tile key -> true, flattened from `_installations` once per year so the draw
## loop is a lookup rather than a scan of five arrays per tile.
var _installation_tiles: Dictionary = {}

## ⚠ FEATURE IDS WITH ROWS AT THIS YEAR AND NOT ONE TILE IN THIS DRESSING, AND
## THEY ARE DRAWN ON SCREEN. On `ga-1503010406` there is one, and its sibling of
## the same kind is wholly inside -- so saying nothing would show the owner one
## of a pair with no way to learn there were two. The ids come from the data at
## runtime and are NEVER written into this tree: those names are forbidden here.
var _installations_absent: Array = []

var _conditions: Dictionary = {}
var _severity: Array[String] = [] as Array[String]

## Tiles the war or the aftermath names that this dressing does not have. NOT
## DRAWN and NOT dropped silently: counted and said. Measured on the city: six,
## all carrying one field base the war built outside the city's extent.
var _outside: Array = []
var _palette: Dictionary = {}
var _tiles: Array = []
var _features: Array = []
var _routes: Array = []

var _year: int = 1890
var _refusal: String = ""
var _unknown_classes: Dictionary = {}

## World origin in EPSG:5070 metres, float64, subtracted before any Vector2.
var _ox: float = 0.0
var _oy: float = 0.0

## ⚠ THE EFFECTIVE SCALE, AND IT IS DERIVED -- `_fit_scale * _zoom`, assigned
## ONLY in `_clamp_view`. It stays because everything already drawn from it (the
## tile `side`, and the outline widths taken from that) then follows the zoom
## with no edit. ASSIGNING IT ANYWHERE ELSE SPLITS THE ZOOM IN TWO: the
## transform reads `_fit_scale` and `_zoom` directly, so a `_scale` set by hand
## would move the tile squares and leave their positions behind.
var _scale: float = 1.0

## pin_id -> Array of [x, y] float64, as moved by the owner. Empty until a drag.
var _moved: Dictionary = {}
var _dragging: String = ""

## §25 backlog 742. The fold is computed once per (rows identity, year) instead
## of once per frame: `_draw()` runs every frame while a pin is dragged, and the
## fold depends on nothing a redraw changes.
##
## THE IDENTITY IS THE LOADER'S ALREADY-VERIFIED DIGEST OF `tiles.jsonl`, not a
## second hash of the same bytes. `DressingLoad` recomputes it from the file and
## checks it against the PIN before this view draws anything, so taking it from
## there keeps one source of truth for the claim "these are those rows". When
## DA-11's session supplies rows instead, the identity becomes whatever that
## session's reader can state, and the memo clears itself when it moves.
var _memo := DressingFoldMemo.new()
var _rows_digest: String = ""


## §25 backlog 752: a play session's directory, when one is named.
##
## NAMED BY THE ENVIRONMENT AND OPTIONAL BY DESIGN. A session lives in a
## git-ignored directory on the owner's machine, so its path cannot be committed
## and must not be guessed. With nothing set, this view is exactly what it was
## before 752 -- the committed dressing, drawn from fetched artefacts.
##
## ⚠ A SESSION THAT FAILS TO READ DOES NOT BLOCK THE CITY. The refusal is drawn
## in the panel's place instead. That asymmetry is deliberate: the dressing's
## bindings gate the drawing because the owner is being asked to rule on what
## they see, while a panel is a readout beside it -- and a session the owner
## pointed at wrongly should say so without taking the city away.
const SESSION_ENV := "MAGISTERIA_SESSION"

var _session: SessionRead = null
var _panel: Array = []

## §25 backlog 753: the session's own city, for the year on screen.
##
## A SESSION'S FOLD IS ALREADY FOLDED. `year_<Y>/fold.json` carries the per-tile
## state that `DressingFold` computes from the committed `tiles.jsonl`, so on the
## session path there is no fold to compute and 742's memo is not used at all --
## it stays for the no-session path, where it is still what makes dragging
## possible. Nothing here re-folds, re-sorts by its own rule, or derives a tile's
## state: the session hands over a year and this draws it.
var _session_fold: Dictionary = {}
var _session_features: Array = []
var _session_routes: Array = []

## The route classes the palette does not name, collected rather than assumed.
##
## SEPARATE FROM `_unknown_classes` ON PURPOSE: a tile class and a route class
## are different vocabularies and a reader told only that "some class" was
## unnamed cannot tell which drawing is wrong.
var _unknown_routes: Dictionary = {}

## The command issued and not yet answered, and what came back.
const POLL_S := 0.5
var _pending_stem: String = ""
var _pending_verb: String = ""
var _pending_confirm: Dictionary = {}
## The payload as issued, so a priced answer can be re-issued as ITSELF.
##
## ⚠ NOT RECONSTRUCTED FROM THE VIEW. A priced `remove` must come back as the
## same `pin_id`, and a priced `rewind` as the same `to_year` -- and the year on
## screen can have moved between the price and the confirm. Rebuilding the
## payload from the current view would confirm a different command than the one
## that was priced.
var _pending_payload: Dictionary = {}
var _notice: String = ""
var _poll_accum: float = 0.0

## §25 backlog 754: the placing tools. Owner ruling at this row -- RECTANGLES
## FIRST: one drag makes an axis-aligned four-vertex polygon for `zone`, `cap`,
## `renew` and a polygon `feature`; free shapes come later.
##
## A FEATURE'S GEOMETRY FOLLOWS THE GESTURE RATHER THAN A SECOND KEY: a drag is
## a polygon, a click is a point. The kind admits either, and the owner's key set
## is the six ruled letters, so the alternative was a modifier nobody asked for.
const TOOLS := {KEY_Z: "zone", KEY_F: "feature", KEY_C: "centre", KEY_T: "route",
        KEY_K: "cap", KEY_W: "renew"}
## A press and release closer than this in metres is a click, not a drag.
const CLICK_M := 60.0


## ---- THE ZOOM: §25 backlog 848's first half, and the span plan's Landing D ----
##
## The owner's words, 2026-12-09: *"I would like a zoom function as well as a
## layer showing the damage that I can toggle between to see the contrast"*.
##
## ⚠⚠ WHY A CEILING OF 40 SCREEN PIXELS PER TILE, AND WHY IT IS NOT A GUESS.
## §25 backlog 848 is a measurement: at a 900 px viewport a tile draws 39.10 px
## in the town and about 3.25 px in the city, and at 3.25 px the condition
## weights for gravities 2, 3 and 4 ALL draw 1.62 px -- so severity is not
## expressible there at any colour. The owner looked at the town AT 39.10 px and
## ruled *"the damage was legible, it looks good to me"* (owner ruling 2304). So
## 40 px is the tile size at which this owner has already confirmed severity
## reads. The ceiling is that confirmation, carried over.
##
## ⚠ AND IT IS A TILE SIZE, NOT A ZOOM FACTOR, so it does not go stale when the
## city's extent or the viewport changes. `max_zoom_for` divides it by whatever
## a tile actually measures at the fit, which is why no zoom multiple is written
## down anywhere here.
const MAX_TILE_PX := 40.0

## How much of a tile's side the installation pip takes, Landing E.
##
## ⚠ A FRACTION OF THE TILE AND NOT A PIXEL COUNT, so the mark rides the zoom
## exactly as the tile does and needs no second rule. A third of the side keeps
## it clear of the condition outline on the perimeter, whose widest weight is
## 8 px against a tile that is at least 24 px by the time this is readable.
##
## ⚠ PROVISIONAL, LIKE THE TREATMENT IT SERVES. The owner rules the look; if
## they choose a different mark this number goes with it.
const INSTALLATION_PIP_FRACTION := 0.34

## Vertical screen space the chrome reserves. TWO NUMBERS BECAUSE THE CODE HAS
## ALWAYS USED TWO: the fit keeps 80 px clear (header and slider), while the
## centring offsets by 40. They were bare literals in `_fit` and `_to_screen`
## and are named here because the pixel audit of Landing D had to decide, for
## each one, whether a zoom scales it. Neither does: reserved furniture does not
## grow when the map does.
const CHROME_FIT_PX := 80.0
const CHROME_CENTRE_PX := 40.0

## The fit, at zoom 1.0 -- screen pixels per world metre with the whole dressing
## contained. `_scale` below stays the EFFECTIVE scale, `_fit_scale * _zoom`, so
## every quantity already derived from it (the tile `side`, and the outline
## widths taken from that) follows the zoom with no edit. That is the whole
## reason the audit found only six sites to move.
var _fit_scale: float = 1.0

## 1.0 is the fit and is the FLOOR: this view has no reason to show less than
## the dressing it was opened on.
var _zoom: float = 1.0

## The world point at the view's centre, in metres. Distinct from `_ox`/`_oy`,
## which stay the DATA's centre as `_fit` measured it; panning moves this and
## leaves that alone, so "re-centre" remains expressible.
var _cam_x: float = 0.0
var _cam_y: float = 0.0

## The dressing's extent, `[minx, miny, maxx, maxy]` -- BasinView's bbox order,
## so its camera clamp can be called without reordering at the call site.
var _bbox: Array = []

## Whether `_fit` has run. ⚠ IT EXISTS SO A YEAR CHANGE DOES NOT THROW THE ZOOM
## AWAY. `_fit` runs on every bind, and the owner's stated purpose is to zoom in
## and then move between years to see the contrast; resetting the zoom each time
## would make that impossible while looking like a redraw.
var _fitted: bool = false

## Pan in progress, by middle-drag.
var _panning: bool = false

var _tool: String = ""
var _tool_choice: int = 0
var _drag_a: Array = []
var _points: Array = []
var _selected: String = ""
## The session's own working pin file, drawn so a placement is visible at once.
var _session_pins: Array = []

## §25 backlog 765's `available_from` half: the published contract, or absent.
##
## ⚠ AN ABSENT CONTRACT IS NOT A REFUSAL, UNLIKE EVERY OTHER LOAD IN `_ready`.
## The dressing, the centres, the pin file and the palette are all refusals
## because a city drawn without them would be a wrong city. This file is
## different: it narrows an offer. Refusing the view on it would shut the
## explorer for a reader whose clone has not fetched it. The offer therefore
## stays as §25 backlog 755 left it -- unfiltered -- and the view SAYS SO IN
## WORDS. See `CatalogueContract.no_filter_reason`.
##
## ⚠⚠ THIS FIELD'S BEHAVIOUR CHANGED AT GA-4 ITEM 1 AND NO CHECK COVERS THE
## CHANGE. READ THIS BEFORE TRUSTING THE EXPLORER'S OFFER.
##
## The comment above used to say the contract was *"not emitted yet ... (its row
## 10, held until R-FR's launch tag)"*, and the filter had therefore NEVER RUN in
## a real session: every explorer run to date took the absent branch and offered
## every observed type unfiltered. The contract is now emitted, staged and
## fetched, so `CatalogueContract.load_from()` at `_ready` -- the ONLY call of
## this class anywhere that uses the DEFAULT path, every test passing an explicit
## fixture -- now returns a present contract of 46 real types, and the year
## filter is live in the owner's play session for the first time.
##
## **AND `tools/verify.sh` CANNOT BUILD THIS VIEW, SO NOTHING IN THE GATE
## EXERCISES THAT.**
##
## ⚠ THAT FACT HAS NO OPEN ROW, AND THIS COMMENT CITED ONE THAT DOES NOT EXIST.
## It read *"(§25 backlog 766)"* as though 766 were the open row carrying the
## gap. Checked in the register at the dispatch base: **§25 backlog 766 is
## STRUCK — `~~766~~`, "BUILT and closed" at the 2026-11-20 merge — and its
## subject is `SessionRead.open_dir` refusing an unstepped play session.** What
## 766 really gives is two LESSONS, both still worth citing and neither an open
## row: it moved the span rule out into `SessionRead.slider_span()` *"so the
## client's gate can assert it"*, which is the precedent for putting a rule where
## the gate can reach it; and its first green was VOID because three new tests
## were never registered, which is why
## `test_every_test_function_is_registered_with_the_runner` exists. **The claim
## that the gate cannot build this view is THIS LANE'S OWN MEASUREMENT and is
## filed nowhere.** The manager is filing a candidate row for it; when that
## number lands, this comment and the other two citations in this tree
## (`explorer_view.gd`'s header and `catalogue_contract.gd`'s) re-point to
## "766's lesson" plus the new number.
##
## The rules themselves are covered: they live in
## `CatalogueContract` precisely so the gate can reach them, and they are green
## against the fixture, the synthetic controls and -- since item 1 -- the real
## manifest's digest binding. What is NOT covered is this wiring: that the offer
## the owner sees is the filtered one, that `no_filter_reason` stops being
## printed when a contract arrives, and that `_types_unnamed` is populated from a
## real 46-type contract rather than from an empty one.
##
## `tools/explorer.sh` runs straight from the working tree, so this is a LIVE
## DELIVERY SURFACE and the change reaches the owner on the next launch without
## passing a check. Stated here rather than discovered there. The owner's look is
## not this window's to take (GA-4's `Retires`), so the first real exercise of
## this path is a person's step, and it should be watched for: a type absent from
## the offer that used to appear is the filter working, not a regression.
var _contract: CatalogueContract = null

## The observed feature types the contract does not name, collected rather than
## assumed -- the same shape as `_unknown_classes` and for the same reason.
var _types_unnamed: Dictionary = {}


func _ready() -> void:
    # ⚠ THE SELECTION IS RESOLVED BEFORE ANYTHING IS BOUND, and an unknown id is
    # REFUSED BY NAME rather than defaulted. Falling back silently would answer a
    # typo with the wrong city and say nothing.
    var pick := DressingFold.dressing_from_args(OS.get_cmdline_user_args())
    if str(pick["problem"]) != "":
        _refusal = str(pick["problem"])
        return
    _dressing = str(pick["id"])
    var rows_dir := DressingFold.rows_dir(_dressing)
    var renders_dir := DressingCentres.renders_dir(_dressing)
    _load = DressingLoad.load_from(rows_dir + "PIN", rows_dir)
    if not _load.is_present():
        _refusal = "The dressing is not fetched.\n\n%s" % _load.why_absent
        return
    if not _load.identity_holds():
        _refusal = "The dressing failed its identity:\n\n%s" % "\n".join(
                PackedStringArray(_load.identity_problems))
        return
    _centres = DressingCentres.load_from(_lattice_of_manifest(),
            _load.computed_dressing_sha256, renders_dir)
    if not _centres.is_present():
        _refusal = "The tile centres are not fetched.\n\n%s" % _centres.why_absent
        return
    if not _centres.is_bound():
        _refusal = "The tile centres are not this dressing's:\n\n%s" % "\n".join(
                PackedStringArray(_centres.problems))
        return
    _pins = DressingPins.load_from(_load.pins_digest())
    if _pins.is_present() and not _pins.is_bound():
        _refusal = "The pin file is not this dressing's:\n\n%s" % "\n".join(
                PackedStringArray(_pins.problems))
        return
    var pal = JSON.parse_string(FileAccess.get_file_as_string(
            renders_dir + "palette.json"))
    # ⚠ THE PALETTE IS BOUND, NOT MERELY PARSED (§25 826's third guard half,
    # decision 2252). Until this call the whole check was `typeof(pal)`: it
    # parsed, therefore it was used -- while the file carried a
    # `dressing_sha256` nobody read, and this pin asserted in writing that the
    # client checked it. The three palettes are byte-identical apart from that
    # stamp, which is why a wrong one would have drawn a plausible city in
    # another settlement's hues and why nothing had ever caught it.
    var pal_problem := DressingCentres.palette_binding_problem(
            pal, _load.computed_dressing_sha256)
    if pal_problem != "":
        _refusal = pal_problem
        return
    _palette = pal
    _tiles = DressingFold.read_rows(rows_dir + "tiles.jsonl")
    _rows_digest = str(_load.per_file.get("tiles.jsonl", {}).get("computed", ""))
    if _rows_digest.is_empty():
        # UNREACHABLE AS WIRED, AND CHECKED ANYWAY. `identity_holds()` above
        # already refuses a dressing whose per-file digests were not recomputed,
        # so this cannot fire today; it is here because the memo without an
        # identity silently stops memoising, and a view that got slower for a
        # reason nobody could see is worse than one that says why.
        _refusal = ("The tile rows arrived without the identity the fold is keyed on, so "
                + "this view cannot tell one rows set from another.")
        return
    _features = DressingFold.read_rows(rows_dir + "features.jsonl")
    _routes = DressingFold.read_rows(rows_dir + "routes.jsonl")
    # ⚠ THE WAR AND THE AFTERMATH, ONLY WHERE THEY EXIST. `da6-compact` carries
    # no war rows, so these stay empty and every tile's gravity is 0 -- which is
    # exactly what the gate asserts, because "a war row never reaches the default
    # dressing" is the way a crossed selection would show itself.
    if DressingFold.DRESSINGS_WITH_A_WAR.has(_dressing):
        var tprobs: Array = []
        _war_tiles = WarRows.rows_from(CityNode.WAR_TILES + "tiles.%s.jsonl" % _dressing,
                WarRows.TILE_FIELDS, tprobs)
        _after_tiles = WarRows.rows_from(
                CityNode.AFTERMATH_TILES + "tiles.%s.jsonl" % _dressing,
                WarRows.TILE_FIELDS, tprobs)
        if not tprobs.is_empty():
            _refusal = str(tprobs[0])
            return
    # NOT GUARDED BY A REFUSAL, FOR THE REASON AT `_contract`'s declaration.
    _contract = CatalogueContract.load_from()
    # The severity order, from the contract and never typed: `gravity_of` ranks
    # a damage state against it.
    var types: Array = []
    for name in _contract.types:
        types.append({"type": name,
                "damage_states": (_contract.types[name] as Dictionary)["damage_states"]})
    _severity = WarFold.severity_order(types)
    _refresh_unnamed_types()
    set_year(_year)
    _open_session()


## Open the session named by the environment, if any, and build its panel.
func _open_session() -> void:
    var dir := OS.get_environment(SESSION_ENV)
    if dir.is_empty():
        return
    _session = SessionRead.open_dir(dir)
    if not _session.is_present():
        _panel = ["session %s" % dir, _session.problem]
        return
    # ⚠ THE SESSION'S BASE DRESSING MUST BE THE ONE THIS CLONE FETCHED, and the
    # check is by id because the identity cannot be used: `centres.json` is
    # stamped with the COMMITTED dressing's `dressing_sha256`, and a session's
    # city is not that dressing. What makes the centres usable for a session's
    # tiles is the LATTICE -- a tile is an index into it, so a tile's position
    # depends on the lattice and not on the city -- and the centres' load
    # already refuses a lattice that is not the manifest's. So the lattice half
    # is enforced upstream; the half that was missing is this one.
    # ⚠ THE RULE MOVED TO `CitySelection` AT §25 backlog 813 AND DID NOT CHANGE.
    # The 3D view must refuse the same disagreement, and a second copy of this
    # test is the thing 813 exists to stop. The wording is unchanged to the
    # letter: it is what a person reads when their clone and their session
    # disagree, and the `want != ""` guard is inside `mismatch_refusal` for the
    # reason it was here -- absence is not disagreement.
    # ⚠⚠ AND IT STAYS CONDITIONAL. Assigning the result straight into `_refusal`
    # reads better and is wrong: `_refusal` is also set by the palette and the
    # tile-rows guards, so an unconditional assignment here would CLEAR an
    # earlier refusal and let a build with no palette draw in invented colours.
    # I wrote it that way first. The conditional shape is the original's and is
    # behaviour-identical whatever order `_ready` runs these in, which is what
    # the ruling's "its existing checks stay green" requires.
    var want := _manifest_field("dressing_id")
    var mismatch := CitySelection.mismatch_refusal(_session.base_dressing_id, want)
    if mismatch != "":
        _refusal = mismatch
        return
    # ⚠ AN UNSTEPPED SESSION HAS NO CITY OF ITS OWN, AND THAT IS NOT A FAULT.
    # Its year is the arc's first less one, there is no `year_<Y>/` yet, and so
    # there is no fold, no stats and nothing of this session's to draw. The
    # committed city STAYS ON SCREEN -- the header's asymmetry: the dressing's
    # bindings gate the drawing, a panel is a readout beside it. And `_year` is
    # left where it is on purpose: no city exists at the session's year, here or
    # anywhere, so moving the view to it would show an empty map and call it the
    # session's.
    if _session.unstepped:
        _panel = ["session %s" % _session.session_name,
                "not advanced yet, so nothing is built.",
                "the arc starts at %d; press `a` to build it." % _session.first_year]
        _load_session_pins()
        return
    _year = _session.year
    var stats := _session.stats_of(_session.year)
    var built := StatsPanel.of(stats)
    if built.problem != "":
        _panel = ["session %s at %d" % [_session.session_name, _session.year], built.problem]
        return
    _panel = ["session %s" % _session.session_name] + built.lines
    _load_session_pins()


## The pin ids the session's own fold already draws, so the pin stands down.
##
## BOTH KINDS THAT GET A FOLD ROW, matched the way the generator writes them --
## see `SessionRead.ids_drawn_by_fold`, which holds the rule and the reason it is
## not a date.
func _ids_the_fold_draws() -> Dictionary:
    return SessionRead.ids_drawn_by_fold(_session_features, _session_routes)


## The session's working pin file. Empty when there is none, which is a state.
func _load_session_pins() -> void:
    _session_pins = []
    if _session == null or not _session.is_present():
        return
    var doc := SessionRead.read_json(_session.dir + "pins.json")
    var rows = doc.get("pins", [])
    if typeof(rows) == TYPE_ARRAY:
        _session_pins = rows


## Draw the session's panel down the right, or nothing when no session is open.
func _draw_panel(vp: Vector2) -> void:
    if _panel.is_empty():
        return
    var w := 420.0
    var x := vp.x - w - 16.0
    draw_rect(Rect2(Vector2(x - 12, 12), Vector2(w + 12, vp.y - 72)), Color(0, 0, 0, 0.55))
    var y := 34.0
    for line in _panel:
        _text(Vector2(x, y), str(line), Color(0.92, 0.92, 0.88))
        y += 17.0


func _lattice_of_manifest() -> String:
    return _manifest_field("lattice")


## One top-level field of the fetched manifest, or "".
func _manifest_field(name: String) -> String:
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(
            DressingLoad.DIR + "manifest.json"))
    if typeof(parsed) != TYPE_DICTIONARY:
        return ""
    return str((parsed as Dictionary).get(name, ""))


## The eras and their first years, for the slider's ticks. A year carrying two
## eras names both (see `DressingLoad.era_ticks`).
## THE SPAN IS THE SESSION'S WHEN THERE IS ONE, and that is not cosmetic: a
## session has folds only for the years it has stepped, so a slider running to
## 2039 would offer years with no city behind them. It runs to the session's
## current year and grows as the owner advances -- and SHRINKS after a rewind,
## which deletes the year directories above its target.
func _span_lo() -> int:
    if _session == null or not _session.has_span():
        return LO
    return _session.slider_span().x


## ⚠ AN UNSTEPPED SESSION HAS NO SPAN AT ALL, and the obvious code returns its
## year -- which is the arc's first LESS ONE, so the slider's high end would sit
## BELOW its low end and the axis would run backwards. Both ends therefore fall
## back to the committed span together, which is the city actually on screen in
## that state; splitting them would label a committed city with a session's arc.
func _span_hi() -> int:
    if _session == null or not _session.has_span():
        return HI
    return _session.slider_span().y


## The eras and their first years, for the slider's ticks. A year carrying two
## eras names both (see `DressingLoad.era_ticks`).
##
## Only the ticks INSIDE the span are drawn: early in a session most era starts
## lie beyond it, and a tick drawn outside the axis it belongs to is a label
## pointing at nothing.
func era_ticks() -> Array:
    if _load == null:
        return []
    return DressingLoad.era_ticks(_load.era_starts(), _span_lo(), _span_hi())


func set_year(y: int) -> void:
    # The same clamp the 3D view applies, §25 backlog 813: `clampi`, with the
    # span still this scene's own (the session's, which grows and shrinks).
    _year = CitySelection.clamp_year(y, _span_lo(), _span_hi())
    if _refusal != "":
        return
    if _session != null and _session.is_present() and not _load_session_year(_year):
        queue_redraw()
        return
    var fold := _fold_now()
    # ⚠⚠ THE CONDITIONS ARE RECOMPUTED HERE BECAUSE THEY MOVE WITH THE YEAR, and
    # that is the whole point of §25 826's second half: the city at 2041 is not
    # the city at 2039, and at 2080 the aftermath's decay has run. Computing them
    # once at bind would draw the same damage at every year -- the mirror of the
    # defect the post-war refusal was written for, where every year drew the same
    # UNdamaged city.
    if not _war_tiles.is_empty() or not _after_tiles.is_empty():
        var got := WarFold.conditions_at(_tiles, _war_tiles, _after_tiles, _year,
                _contract.row_to_state)
        _conditions = got["by_tile"]
        _outside = got["orphans"]
    # ⚠ THE INSTALLATIONS MOVE WITH THE YEAR TOO, and for the same reason the
    # conditions do: every `feature_placed` row on this city is dated 2040, so a
    # fold computed once at bind would show the war's installations standing in
    # 1890. Computed here, they appear in the year they were placed and not
    # before. ⚠ AND THE DRESSING'S OWN ROWS ARE PASSED because membership is what
    # `absent` is measured against -- see `installations_at`.
    #
    # ⚠ THE COST IS NAMED RATHER THAN GUESSED AT: this walks the dressing's own
    # rows to build a membership set, which is the same work `conditions_at`
    # above already does, so a year change now pays it TWICE. On
    # `ga-1503010406` that is 48,051 keys per fold. It is left as it is because
    # the alternative -- passing a prebuilt set in -- couples this fold to the
    # caller's order of operations for a saving nobody has measured on a running
    # view, and a flight is a person's step. If a year change ever feels slow,
    # THIS is the first thing to measure and the note is here to say so.
    if not _war_tiles.is_empty():
        var inst := WarFold.installations_at(_tiles, _war_tiles, _year)
        _installations = inst["placed"]
        _installations_absent = inst["absent"]
        _installation_tiles = {}
        for fid in _installations:
            for k in (_installations[fid] as Array):
                _installation_tiles[str(k)] = true
    # ⚠ THE REFUSAL, BEFORE ANYTHING IS DRAWN. A tile the centres do not place
    # is not skipped: a city drawn with pieces silently missing is exactly what
    # the owner cannot detect by looking, which is the one thing they are here
    # to do.
    var missing := _centres.missing(fold.keys())
    if not missing.is_empty():
        _refusal = ("%d of %d tiles at %d have no centre in centres.json, so this "
                + "view refuses to draw rather than show a city with pieces "
                + "missing.\n\nFirst: %s")\
                % [missing.size(), fold.size(), _year,
                ", ".join(missing.slice(0, mini(5, missing.size())))]
        queue_redraw()
        return
    _fit(fold)
    queue_redraw()


## The year's fold: the session's, already folded, or the committed dressing's.
func _fold_now() -> Dictionary:
    if _session != null and _session.is_present():
        return _session_fold
    return _memo.fold(_tiles, _rows_digest, _year)


## Read one of the session's years and bind it. False means refused.
##
## ⚠ A FOLD THAT FAILS ITS BINDING IS A REFUSAL, not a skipped draw. The owner
## is being asked to look at a city; a fold from another session, or stepped
## under a pin file this session never had, would be a different city drawn
## under this one's name.
func _load_session_year(y: int) -> bool:
    if not _session.years_present().has(y):
        _refusal = ("This session has no fold for %d. It stands at %d, and a rewind deletes "
                + "the years above its target rather than keeping a city no pin file "
                + "regrows.") % [y, _session.year]
        return false
    var doc := _session.fold_of(y)
    var why := _session.fold_problem(doc)
    if why != "":
        _refusal = "Year %d's fold is not this session's:\n\n%s" % [y, why]
        return false
    _session_fold = SessionRead.state_of_fold(doc)
    _session_features = doc.get("features", [])
    _session_routes = doc.get("routes", [])
    # THE OBSERVED SET JUST CHANGED, so what the contract does not name may have
    # too: a session's own features are a different set from the committed
    # dressing's, and a year's rows are a different set from another year's.
    _refresh_unnamed_types()
    return true


## Fit the year's extent to the viewport, in float64 before any narrowing.
func _fit(fold: Dictionary) -> void:
    var minx := INF
    var maxx := -INF
    var miny := INF
    var maxy := -INF
    for key in fold:
        var c := _centres.centre_of(str(key))
        if c.is_empty():
            continue
        minx = minf(minx, c[0])
        maxx = maxf(maxx, c[0])
        miny = minf(miny, c[1])
        maxy = maxf(maxy, c[1])
    if minx == INF:
        return
    _ox = (minx + maxx) * 0.5
    _oy = (miny + maxy) * 0.5
    var vp := get_viewport_rect().size
    _bbox = [minx, miny, maxx, maxy]
    # CALLED, NOT COPIED -- see `fit_scale_for`. A `0.0` back means the window is
    # unmeasurable; the previous fit is kept rather than replaced by a scale
    # that would collapse the city to a point.
    var fs := ExplorerView.fit_scale_for(_bbox, _centres.tile_m, vp.x, vp.y,
            CHROME_FIT_PX)
    if fs > 0.0:
        _fit_scale = fs
    # ⚠ THE ZOOM AND THE CAMERA SURVIVE A RE-FIT. `_fit` runs on every bind, and
    # the owner's purpose is to zoom in and THEN move between years; throwing the
    # zoom away each time would defeat the feature while looking like a redraw.
    # Only the first fit seats the camera.
    if not _fitted:
        _cam_x = _ox
        _cam_y = _oy
        _zoom = 1.0
        _fitted = true
    # ⚠ BUT BOTH ARE RE-CLAMPED, because the extent and the fit both move with
    # the year: an early year occupies fewer tiles, so the same `_zoom` is a
    # different number of pixels and a camera that was inside the old extent can
    # be outside the new one.
    _clamp_view()


## Bring the zoom and the camera inside what the data and the window allow, and
## republish `_scale`. THE ONE PLACE `_scale` IS ASSIGNED.
##
## ⚠ THE CAMERA CLAMP IS `BasinView.clamp_camera_px`, CALLED AND NOT COPIED, and
## the units work out because that function is unit-agnostic: it divides a
## viewport length by a "pixels per bbox unit" figure to get half the visible
## rect in bbox units. There that figure is a Camera2D zoom over drawn units;
## here it is `_scale` over metres. Same arithmetic, same two regimes -- clamped
## so the visible rect stays inside the extent when zoomed in, PINNED TO THE
## EXTENT'S CENTRE when the view already contains it, which is what makes the
## fit unpannable without a second rule saying so.
##
## ⚠ THE HEIGHT PASSED IS THE DRAWABLE HEIGHT, `vp.y - CHROME_FIT_PX`, not the
## window's. Passing the window's would let the clamp count the header and the
## slider as space the city may occupy, and the bottom rows would sit under the
## axis at the extent's edge.
func _clamp_view() -> void:
    var vp := get_viewport_rect().size
    # `_centres` is null until the lattice loads, and `tile_m` is read below.
    if _centres == null:
        return
    if _fit_scale <= 0.0 or vp.x <= 0.0 or vp.y <= CHROME_FIT_PX:
        # Unmeasurable: leave the view alone rather than publish a scale derived
        # from a window that is not there. `_draw` refuses on the same test.
        return
    var z := ExplorerView.zoom_clamped(_zoom, _centres.tile_m, _fit_scale)
    if z > 0.0:
        _zoom = z
    _scale = _fit_scale * _zoom
    if _bbox.size() == 4:
        var c := BasinView.clamp_camera_px(_cam_x, _cam_y, _scale, vp.x,
                vp.y - CHROME_FIT_PX, _bbox)
        if not c.is_empty():
            _cam_x = float(c[0])
            _cam_y = float(c[1])


## Multiply the zoom, holding the world point under `at` in place. `at` outside
## the viewport is harmless -- the clamp owns the outcome either way.
func _zoom_by(factor: float, at: Vector2) -> void:
    if factor <= 0.0 or not _fitted:
        return
    var vp := get_viewport_rect().size
    var w := _to_world(at)
    _zoom = _zoom * factor
    var cam := ExplorerView.camera_holding(w[0], w[1], at.x, at.y, _fit_scale,
            ExplorerView.zoom_clamped(_zoom, _centres.tile_m, _fit_scale),
            vp.x, vp.y, CHROME_CENTRE_PX)
    if not cam.is_empty():
        _cam_x = float(cam[0])
        _cam_y = float(cam[1])
    _clamp_view()
    queue_redraw()


## Back to the fit: zoom 1.0, camera on the extent's centre.
func _zoom_reset() -> void:
    if not _fitted:
        return
    _zoom = 1.0
    _cam_x = _ox
    _cam_y = _oy
    _clamp_view()
    queue_redraw()


## Where the camera centre lands on screen -- the one point a zoom change does
## not move. Derived from `screen_of`'s own offsets so the two cannot disagree.
func _camera_on_screen() -> Vector2:
    var vp := get_viewport_rect().size
    return Vector2(vp.x * 0.5, (vp.y - CHROME_CENTRE_PX) * 0.5)


## How the zoom reads, in the unit its ceiling is written in.
##
## ⚠ TILE PIXELS AND NOT A BARE MULTIPLE, because the multiple answers no
## question the owner has. §25 backlog 848's complaint was that severity is
## indistinguishable at 3.25 px a tile and legible at 39.10; this line says
## which of those the screen is showing, so "zoom until the damage reads" is a
## thing that can be done by looking rather than by guessing.
func _zoom_label() -> String:
    if _centres == null:
        return "zoom x%.2f" % _zoom
    return "zoom x%.2f (tile %.1f px)" % [_zoom, _centres.tile_m * _scale]


## ---- THE TRANSFORM AS PURE FUNCTIONS, so the gate can exercise it ----
##
## ⚠⚠ NO GATE TEST MAY OPEN A WINDOW, and the transform used to read instance
## state and the live viewport, so nothing could exercise it at all. Everything
## it needs is a parameter here, on the same footing as `conditions_notice_for`
## taking `year` and `span_hi`. **`_to_screen` and `_to_world` below CALL these.**
## That is not tidiness: a copy of the arithmetic beside the test is a copy the
## test keeps green while the view drifts away from it.
##
## ⚠⚠ AND THEY REFUSE RATHER THAN RETURN A NUMBER. An empty result means the
## arguments do not describe a view: a scale or zoom at or below zero, or a
## viewport with no area. `BasinView.drawn_for_screen_px` returns `0.0` in that
## case, and that would be WRONG here -- A MISSING VIEWPORT IS NOT A TINY ONE,
## and a 0.0 scale puts every tile at the view's centre, which looks like data.
## Refusing makes the caller say what it wants to do about it.
##
## THE INVERSE IS EXACT, and `test_the_screen_and_world_transforms_are_exact_inverses`
## asserts it at the clamp bounds as well as inside them.
static func screen_of(wx: float, wy: float, cam_x: float, cam_y: float,
        fit_scale: float, zoom: float, vp_w: float, vp_h: float,
        chrome_px: float) -> PackedFloat64Array:
    if fit_scale <= 0.0 or zoom <= 0.0 or vp_w <= 0.0 or vp_h <= 0.0:
        return PackedFloat64Array()
    var scale := fit_scale * zoom
    var out := PackedFloat64Array()
    out.append((wx - cam_x) * scale + vp_w * 0.5)
    # y is inverted: EPSG:5070 northing rises, screen y falls.
    out.append((cam_y - wy) * scale + (vp_h - chrome_px) * 0.5)
    return out


## The inverse of `screen_of`, refusing on the same conditions. float64
## throughout so a drag lands where the owner pointed rather than 0.125 m away.
static func world_of(px: float, py: float, cam_x: float, cam_y: float,
        fit_scale: float, zoom: float, vp_w: float, vp_h: float,
        chrome_px: float) -> PackedFloat64Array:
    if fit_scale <= 0.0 or zoom <= 0.0 or vp_w <= 0.0 or vp_h <= 0.0:
        return PackedFloat64Array()
    var scale := fit_scale * zoom
    var out := PackedFloat64Array()
    out.append((px - vp_w * 0.5) / scale + cam_x)
    out.append(cam_y - (py - (vp_h - chrome_px) * 0.5) / scale)
    return out


## The highest zoom worth offering: the one that puts `MAX_TILE_PX` on a tile.
##
## ⚠ `0.0` MEANS REFUSED AND IS NOT AMBIGUOUS HERE, unlike a refusing scale: a
## usable answer is never below 1.0, because 1.0 is the fit and the floor. So a
## caller can read `<= 0.0` as "no zoom range can be derived" without having to
## distinguish it from a very small one.
static func max_zoom_for(tile_m: float, fit_scale: float) -> float:
    if tile_m <= 0.0 or fit_scale <= 0.0:
        return 0.0
    return maxf(1.0, MAX_TILE_PX / (tile_m * fit_scale))


## Pixels per metre with the whole extent contained and one tile of padding on
## each side; `0.0` when the extent or the window cannot be measured.
##
## ⚠ EXTRACTED SO THE CEILING CAN BE CHECKED AGAINST THE DATA IT WAS MEASURED
## ON. §25 backlog 848's figures -- 3.25 px a tile in the city, 39.10 in the
## town -- were read off a running window; with the fit as a pure function the
## suite can feed the REAL extent and confirm that `MAX_TILE_PX` is above the
## city's fit, so the zoom has somewhere to go. Left inline in `_fit`, that was
## a number in a backlog note with nothing holding the code to it.
##
## ⚠ WHAT THE SUITE DOES **NOT** CHECK, SO NOBODY READS MORE INTO IT: that 40 px
## is near the TOWN's 39.10. This view loads the compact city only, and the town
## is a different dressing with its own extent; the suite has no fit for it to
## compare against. The 39.10 figure is the owner's own look at owner ruling
## 2304 and is a cited measurement, not an asserted one.
##
## ⚠ `maxf(w, 1.0)` IS NOT A TOLERANCE, it is a divide-by-zero guard inherited
## from the inline version: a single-tile dressing has a zero-width extent
## before the padding is added. The padding makes `w` at least `2 * pad`, so the
## clamp is unreachable for any real extent -- it is kept because "unreachable"
## rests on `pad > 0`, which is `tile_m`, which a refused centres file can leave
## at 0.0.
static func fit_scale_for(bbox: Array, pad: float, vp_w: float, vp_h: float,
        chrome_px: float) -> float:
    if bbox.size() < 4 or vp_w <= 0.0 or vp_h <= chrome_px:
        return 0.0
    var w := (float(bbox[2]) - float(bbox[0])) + pad * 2.0
    var h := (float(bbox[3]) - float(bbox[1])) + pad * 2.0
    return minf(vp_w / maxf(w, 1.0), (vp_h - chrome_px) / maxf(h, 1.0))


## A zoom brought inside the usable range; `0.0` when no range can be derived.
##
## ⚠ `BasinView.clamp_zoom` IS DELIBERATELY NOT REUSED, and the reason is both
## ends of the range. Its floor is `fit_zoom(view, bbox)` recomputed per call,
## because there a Camera2D zoom is an absolute number that has to be compared
## against the basin's extent; here the fit IS 1.0 by construction, so the floor
## is the literal 1.0 and nothing can drift out of step with it. Its ceiling is
## `MAX_ZOOM = 8.0`, a measurement in that view's drawn units about separating
## node footprints -- it says nothing about a dressing tile. Calling it would
## import two numbers measured for other data.
##
## ⚠ THE FLOOR IS THE FIT, which is the property worth naming: zooming out
## cannot lose the dressing, because the furthest out the view goes is the view
## that contains it. There is no "where did it go" state, and `0` is for
## returning to the fit deliberately rather than for rescue.
static func zoom_clamped(zoom: float, tile_m: float, fit_scale: float) -> float:
    var hi := max_zoom_for(tile_m, fit_scale)
    if hi <= 0.0:
        return 0.0
    return clampf(zoom, 1.0, hi)


## The camera centre that puts world point (`wx`, `wy`) at screen (`px`, `py`).
## Empty when the arguments do not describe a view, on `screen_of`'s conditions.
##
## THIS IS WHAT MAKES THE WHEEL ZOOM AT THE CURSOR: read the world point under
## the pointer BEFORE changing the zoom, then ask for the camera that holds it
## there AFTER. It is `screen_of` solved for the camera, so
## `screen_of(w, camera_holding(w, p, ...), ...) == p` -- asserted, rather than
## two sign conventions hand-checked against each other.
##
## ⚠ THE CLAMP CAN STILL MOVE IT, AND THAT IS CORRECT, NOT A BUG TO CHASE. At
## the extent's edge the dressing-stays-on-screen bound outranks the cursor
## anchor, so the point under the pointer slides. The alternative is panning off
## into void to honour a gesture.
static func camera_holding(wx: float, wy: float, px: float, py: float,
        fit_scale: float, zoom: float, vp_w: float, vp_h: float,
        chrome_px: float) -> PackedFloat64Array:
    if fit_scale <= 0.0 or zoom <= 0.0 or vp_w <= 0.0 or vp_h <= 0.0:
        return PackedFloat64Array()
    var scale := fit_scale * zoom
    var out := PackedFloat64Array()
    out.append(wx - (px - vp_w * 0.5) / scale)
    # y inverted, as in `screen_of`.
    out.append(wy + (py - (vp_h - chrome_px) * 0.5) / scale)
    return out


## World metres to screen. The subtraction is float64; only the result narrows.
##
## ⚠ THE REFUSAL BRANCH IS LOUD RATHER THAN SILENT. `_draw` returns before any
## drawing when the viewport has no usable area, so this should be unreachable
## from there; if it is ever reached the view would otherwise stack every tile
## at one point and look like a city of one block.
func _to_screen(x: float, y: float) -> Vector2:
    var vp := get_viewport_rect().size
    var q := ExplorerView.screen_of(x, y, _cam_x, _cam_y, _fit_scale, _zoom,
            vp.x, vp.y, CHROME_CENTRE_PX)
    if q.is_empty():
        printerr("explorer: the transform refused -- scale %f zoom %f viewport %s"
                % [_fit_scale, _zoom, str(vp)])
        return Vector2.ZERO
    return Vector2(float(q[0]), float(q[1]))


func _draw() -> void:
    var vp := get_viewport_rect().size
    if _refusal != "":
        # ⚠ THE REFUSAL IS DRAWN BEFORE THE WINDOW IS JUDGED, and that order is
        # deliberate: it uses no transform, and a refusal nobody can read is the
        # one state this view must never reach.
        draw_rect(Rect2(Vector2.ZERO, vp), Color(0.1, 0.1, 0.12))
        _text(Vector2(28, 56), _refusal, Color(1, 0.85, 0.3))
        return
    # ⚠ AN UNUSABLE WINDOW DRAWS NOTHING, AND THIS GUARD IS WHAT MAKES THE
    # TRANSFORM'S REFUSAL A STATED LIMIT WITH A MECHANISM. `screen_of` refuses a
    # zero-area viewport rather than returning 0.0; without this test the
    # refusal would be reached once per tile, print once per tile, and stack the
    # whole city at the origin -- a drawing that looks like data. Returning here
    # means that branch is unreachable from `_draw`, which is the point of
    # having written it.
    if vp.x <= 0.0 or vp.y <= CHROME_FIT_PX or _fit_scale <= 0.0:
        return
    draw_rect(Rect2(Vector2.ZERO, vp), DressingDraw.background_color(_palette))
    var fold := _fold_now()
    var side := maxf(_centres.tile_m * _scale, 1.0)
    var in_session := _session != null and _session.is_present()

    _unknown_classes.clear()
    _unknown_routes.clear()
    # ⚠⚠ THE LAYER IS TURNED OFF BY WITHHOLDING THE CONDITIONS, NOT BY SKIPPING
    # THE DRAWING. `tile_rows` computes each row's `gravity` from this argument,
    # and `condition_width` returns 0.0 at gravity 0, so an empty dictionary
    # makes the whole outline pass draw nothing THROUGH THE PATH IT ALREADY HAS.
    # A second code path guarded by the flag would be a way for the two states to
    # disagree about anything other than the damage -- which is precisely what
    # the owner wants to compare, so it must be the ONLY difference.
    var shown: Dictionary = _conditions if _damage else {}
    for row: Dictionary in DressingDraw.tile_rows(fold, _palette,
            float(_palette.get("density_ref", 1.0)), _unknown_classes,
            shown, _severity):
        var c := _centres.centre_of(str(row["key"]))
        var p := _to_screen(c[0], c[1])
        var r := Rect2(p - Vector2(side, side) * 0.5, Vector2(side, side))
        draw_rect(r, row["color"])
        # ⚠⚠ THE WAR AND THE AFTERMATH, AS AN OUTLINE WEIGHTED BY SEVERITY — the
        # owner's ruling of 2026-12-05, after a measurement showed the two
        # obvious axes were already spent: **hue carries the tile's class and
        # lightness carries its density**, and at full density every class
        # collapses to a luminance of 0.022..0.135, so a damaged tile drawn
        # darker is indistinguishable from its neighbours. Outline, pattern and
        # symbol were what remained.
        #
        # Weighted rather than coloured because the distribution is skewed past
        # anything a colour can serve: decay stage 1 alone is 17,569 tiles, a
        # third of the city, while stage 3 is TWO. A weight is quiet for the one
        # and loud for the other; a colour loud enough for two tiles repaints
        # seventeen thousand.
        var w := DressingDraw.condition_width(int(row.get("gravity", 0)), side)
        if w > 0.0:
            # THE CASING FIRST, WIDER, THEN THE LINE OVER IT. Neither colour
            # separates from every fill on its own -- white is 1.27:1 against
            # residential_wealthy at zero density, the casing 1.35:1 against
            # transport at full -- but one of the two always does, and the pair's
            # worst case is 4.48:1 with no exemption for any class. Drawing the
            # casing second would hide the line it exists to carry.
            draw_rect(r, DressingDraw.CONDITION_CASING, false,
                    w + DressingDraw.CONDITION_CASING_PX * 2.0)
            draw_rect(r, DressingDraw.CONDITION_LINE, false, w)
        # ⚠⚠ THE WAR'S PLACED INSTALLATIONS -- **PROVISIONAL TREATMENT, AND THE
        # OWNER HAS NOT RULED IT.** The manager's instruction was that if a
        # default is needed to run at all it must be one that SHOWS BOTH, marked
        # provisional. This is that default and nothing more.
        #
        # ⚠ IT AUTHORS NO COLOUR, DELIBERATELY. The look and any authored value
        # are the owner's under ruling 2252, so this mark differs from the
        # condition outline by POSITION AND SHAPE -- a pip at the tile's centre
        # against an outline on its perimeter -- and reuses the very same
        # casing/line pair, whose worst-case contrast is a measured 4.48:1
        # against every fill this view can draw with no exemption. A new colour
        # here would be me choosing the look.
        #
        # ⚠ AND SHOWING BOTH IS NOT A COSMETIC PREFERENCE: on `ga-1503010406` one
        # installation's tiles are damaged TO THE LAST TILE, and it is the only
        # overlap between the 60 placed rows and the war's 279 condition rows. A
        # treatment where damage wins erases that installation; one where the
        # footprint wins hides that it was hit. Both are real losses, which is
        # why the choice is the owner's at the look and not mine here.
        #
        # ⚠ WHAT THE OWNER MUST BE TOLD, AND IT IS WHY THE ZOOM LANDED FIRST: at
        # the fit a tile is 5.99 px on their own window, so this pip is about
        # 2 px and sits under the condition outline. The installations are
        # legible ZOOMED IN, which is what `(tile N px)` in the header is for.
        if _damage and _installation_tiles.has(str(row["key"])):
            var pip := side * INSTALLATION_PIP_FRACTION
            if pip >= 1.0:
                var q := Rect2(p - Vector2(pip, pip) * 0.5, Vector2(pip, pip))
                draw_rect(q, DressingDraw.CONDITION_CASING, false,
                        DressingDraw.CONDITION_CASING_PX * 2.0)
                draw_rect(q, DressingDraw.CONDITION_LINE, false,
                        DressingDraw.CONDITION_CASING_PX)

    var edge := DressingDraw.edge_color(_palette)
    # THE SAME TWO SORT RULES EITHER WAY. A session's rows are already standing
    # at their year, so the filter is idempotent -- but `features_at` and
    # `routes_at` also impose §25 backlog 730's two DIFFERENT sort orders
    # (features by `feature_id` alone, routes by `(calendar_year, route)`), and
    # drawing a session's rows in file order would be a second ordering rule
    # nobody ruled.
    for f: Dictionary in DressingFold.features_at(
            _session_features if in_session else _features, _year):
        var keys: Array = []
        for t in f.get("tiles", []):
            keys.append(DressingFold.tile_key(t))
        # ⚠ A DETERMINISTIC ANCHOR FOR THE LABEL BELOW, AND NOT "WHICHEVER TILE
        # CAME LAST". The topmost-then-leftmost drawn tile is the same tile on
        # every redraw and at every zoom, so the string does not hop between
        # tiles as the view moves. `outline_keys` returns a subset in its own
        # order, which is not an order this view may rely on.
        var label_at := Vector2.ZERO
        var anchored := false
        for k in DressingDraw.outline_keys(keys, _centres):
            var c := _centres.centre_of(str(k))
            var p := _to_screen(c[0], c[1])
            if not anchored or p.y < label_at.y or (p.y == label_at.y and p.x < label_at.x):
                label_at = p
                anchored = true
            draw_rect(Rect2(p - Vector2(side, side) * 0.5, Vector2(side, side)), edge, false,
                    maxf(side * 0.18, 1.0))
        # §25 backlog 765, DECISION 2177 (a): a feature whose type the contract
        # does not name is drawn as its recorded tiles **with the type's string
        # on it**, and no placement of that type is offered.
        #
        # ⚠ THE HUD LINE IS NOT THIS, WHICH IS WHY THIS EXISTS. The line at the
        # screen edge lists the unnamed types collectively; it does not tell the
        # owner WHICH outline on the map is the unnamed one, and 2177 (a) exists
        # because *the owner is the one who has to see it* -- a type in the
        # artefacts and not in the contract is a defect on the producer's side.
        # I had counted the collective line as satisfying this and it does not.
        #
        # ONLY UNNAMED TYPES ARE LABELLED, AND THAT IS THIS LANE'S READING: a
        # string on every feature would bury the one signal 2177 (a) asks for.
        # Flagged in the hand-back; the manager agreed, and design reading it
        # otherwise is a one-line change here.
        #
        # ⚠ ASKED OF THE CONTRACT DIRECTLY, AND **NOT** OF `_types_unnamed`,
        # BECAUSE THOSE TWO CAN DISAGREE ABOUT WHICH ROWS THEY DESCRIBE. The
        # cached set is built by `_refresh_unnamed_types` from
        # `_observed_types()`, which picks its rows on
        # `_session_features.size() > 0`; THIS loop picks its rows on
        # `in_session`. The two conditions are not the same one, so a session
        # that is loaded but holds no features -- or stale session rows under a
        # session no longer present -- would have the cache describing one
        # collection while the map draws the other, and the label would land on
        # the wrong feature or not at all. Asking per feature cannot drift from
        # what is being drawn, because it IS what is being drawn. The cache
        # keeps its own job, the collective HUD line.
        var ftype := str(f.get("type", ""))
        if anchored and ftype != "" and _contract != null and _contract.present \
                and not _contract.names(ftype):
            _text(label_at + Vector2(side * 0.5 + 4.0, -side * 0.5 - 4.0),
                    ftype, Color(0.8, 0.1, 0.6))

    # ⚠ A ROUTE IS DRAWN FROM ITS LAID TILES, NOT ITS GEOMETRY (§25 backlog 755:
    # *a route as its laid tiles from the session's regenerated rows -- the client
    # derives none*). The row carries both, and they are not the same claim: the
    # geometry is the line the router was given, and the tiles are the ground it
    # actually laid. Drawing the line would show the owner a route where no tile
    # was taken -- the client deciding what a route covers, which is the thing
    # this client does not do. The straight line survives only as the PLACING
    # preview, where it is explicitly not yet a route.
    for r: Dictionary in DressingFold.routes_at(
            _session_routes if in_session else _routes, _year):
        var col := DressingDraw.route_color(_palette, str(r.get("class", "")), _unknown_routes)
        for tv in r.get("tiles", []):
            var k := DressingFold.tile_key(tv)
            if not _centres.has_centre(k):
                continue
            var c := _centres.centre_of(k)
            var q := _to_screen(c[0], c[1])
            draw_rect(Rect2(q - Vector2(side, side) * 0.5, Vector2(side, side)), col)

    # A SESSION'S PINS ARE ITS OWN FILE'S, AND THIS ROW DOES NOT DRAW THEM.
    # `pins.json` in a session directory is the working pin file; drawing it is
    # §25 backlog 754's, with the placing tools. The committed pin file is drawn
    # only when no session is open, so the owner is never shown one city's
    # outlines over another's tiles.
    if in_session:
        # THE OWNER'S OWN PINS, SO A PLACEMENT IS VISIBLE AT ONCE. Without this a
        # placement shows nothing until the next advance -- the worst moment to
        # have no feedback. A pin the session has already applied is drawn in the
        # edge colour; one dated after the year on screen is PENDING and drawn in
        # the notice colour, because `from` is Y + 1 and the owner would
        # otherwise see no difference between asked-for and built.
        var drawn_by_the_fold := _ids_the_fold_draws()
        for pin: Dictionary in _session_pins:
            var kind := str(pin.get("kind", ""))
            var applied := int(pin.get("from", 0)) <= _year
            # ⚠ WHO DRAWS WHAT, AND IT DIFFERS BY KIND BECAUSE THE FOLD DIFFERS.
            #   zone, cap, renew  the fold NEVER carries them -- a zone pin
            #                     writes no tile row, it sets the allowed-class
            #                     mask -- so the pin is the only drawing there
            #                     will ever be, applied or not. A missing zone
            #                     colour is not a missing zone.
            #   centre            likewise: it founds a subcentre and writes no
            #                     row, so it stays a marker from the pin.
            #   feature           once applied, the fold's own row is drawn (its
            #                     tiles ARE the catalogue footprint the generator
            #                     chose), so the pin stands down; matched by
            #                     `pin_id`, which a session's feature rows carry.
            #   route             once laid, the fold's laid tiles are drawn --
            #                     matched by the row's `route` BEING the pin's
            #                     id, with `by` = "pin", and NOT by date. The
            #                     generator lays routes of its own in the same
            #                     years, so a date match drew a rule-laid route
            #                     as the owner's: real session, 1880, two routes,
            #                     both "rule".
            var pid := str(pin.get("pin_id", ""))
            if (kind == "feature" or kind == "route") and drawn_by_the_fold.has(pid):
                continue
            _draw_pin(pin, edge if applied else Color(1, 0.9, 0.4), side)
    elif _pins != null and _pins.is_present():
        for pin: Dictionary in _pins.at(_year):
            _draw_pin(pin, edge, side)
    _draw_preview(side)
    _chrome(vp)
    _draw_panel(vp)


## The gesture in progress, drawn as decision 2149 (5) describes it: a route as
## a straight line while it is being placed, a polygon as its outline, a point as
## a marker. Nothing here is a pin yet.
func _draw_preview(side: float) -> void:
    if _tool == "" or _points.is_empty():
        return
    var col := Color(0.4, 1.0, 0.6)
    if _tool == "route":
        var pts := PackedVector2Array()
        for v in _points:
            var xy: Array = v
            pts.append(_to_screen(float(xy[0]), float(xy[1])))
        for q in pts:
            draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), col)
        if pts.size() >= 2:
            draw_polyline(pts, col, maxf(side * 0.3, 1.0))
        return
    if _points.size() == 1:
        var xy0: Array = _points[0]
        var c := _to_screen(float(xy0[0]), float(xy0[1]))
        draw_line(c - Vector2(8, 0), c + Vector2(8, 0), col, 2.0)
        draw_line(c - Vector2(0, 8), c + Vector2(0, 8), col, 2.0)
        return
    var ring := PackedVector2Array()
    for v in _points:
        var xy: Array = v
        ring.append(_to_screen(float(xy[0]), float(xy[1])))
    ring.append(ring[0])
    draw_polyline(ring, col, maxf(side * 0.3, 2.0))


func _draw_pin(pin: Dictionary, edge: Color, side: float) -> void:
    var pid := str(pin.get("pin_id", ""))
    # `base_of` RATHER THAN `polygon`, so a point kind draws as its point. Before
    # §25 backlog 754 a `centre` reported itself undrawable here, which was honest
    # and is now avoidable. §25 backlog 755 still owns drawing what the GENERATOR
    # made of a pin, from the fold; this draws the pin the owner wrote.
    var verts: Array = _moved[pid] if _moved.has(pid) else PlacePin.base_of(pin)
    if verts.is_empty():
        # NAMED, NOT SKIPPED: a kind whose geometry this build cannot draw is
        # reported on screen rather than quietly absent.
        _text(Vector2(28, get_viewport_rect().size.y - 92),
                "pin %s (kind %s) has no polygon this build can draw"
                        % [pid, str(pin.get("kind", "?"))], Color(1, 0.85, 0.3))
        return
    var pts := PackedVector2Array()
    for v in verts:
        var xy: Array = v
        pts.append(_to_screen(float(xy[0]), float(xy[1])))
    var kind := str(pin.get("kind", "?"))
    if pts.size() == 1:
        # A marker: a one-vertex outline is not a shape.
        draw_line(pts[0] - Vector2(7, 7), pts[0] + Vector2(7, 7), edge, 2.0)
        draw_line(pts[0] - Vector2(7, -7), pts[0] + Vector2(7, -7), edge, 2.0)
        var label := "%s  %s" % [kind, pid]
        # ⚠ THE ONE PLACE "EVERY FIRST-VERSION KIND DRAWN" IS NARROWER THAN IT
        # SOUNDS, said on screen rather than left as a silence. A POINT feature
        # dated after the year on screen has no fold row yet, so its catalogue
        # footprint does not exist to be drawn: the generator decides it at the
        # next advance. A marker and these words are the honest drawing.
        if kind == "feature":
            label += "  (footprint is the generator's, at the next advance)"
        _text(pts[0] + Vector2(10, -8), label, edge)
        return
    # A ROUTE IS AN OPEN LINE. Closing it would draw a ring through ground the
    # router was never asked about.
    if kind != "route":
        pts.append(pts[0])
    draw_polyline(pts, edge, maxf(side * 0.5, 2.0))
    _text(pts[0] + Vector2(6, -8), "%s  %s" % [str(pin.get("kind", "?")), pid], edge)


func _chrome(vp: Vector2) -> void:
    var edge := DressingDraw.edge_color(_palette)
    var in_session := _session != null and _session.is_present()
    # ⚠ THE DRESSING IS NAMED FROM `_dressing` AND IS NO LONGER A LITERAL. It
    # read "DA-6 compact" at every selection, which is a label that can be WRONG
    # -- `--dressing` repoints the view and the default is only one of the three
    # this tree can open. A view that names the wrong city while drawing the
    # right one is the kind of error a person cannot catch by looking, and this
    # lane has just paid for exactly that mistake in its own notes.
    #
    # ⚠ AND THE LAYER'S STATE IS ON SCREEN BECAUSE A TOGGLE WITHOUT A READOUT IS
    # UNREADABLE AT ITS QUIET END. "Damage off" and "a year with no damage in it"
    # draw the same picture -- at 1890 they ARE the same picture -- so without
    # this line the owner cannot tell a working toggle from a broken one.
    # ⚠⚠ A DRESSING WITH NO WAR ROWS SAYS SO, AND THAT IS NOT COSMETIC. On such a
    # dressing -- which includes `DressingFold.DEFAULT_DRESSING`, the one that
    # opens when `--dressing` is not passed -- pressing the toggle changes
    # NOTHING on screen, because there is no damage to withhold. "A working
    # toggle on a city with no war" and "a broken toggle" are then the same
    # picture, and the owner has no way to tell them apart. So the view names the
    # reason instead of offering a state that cannot move.
    var layer := "damage ON" if _damage else "damage off"
    if not DressingFold.DRESSINGS_WITH_A_WAR.has(_dressing):
        layer = "no war rows for this dressing"
    var head := "%s   %d   %s   %s" % [_dressing, _year, _zoom_label(), layer]
    if in_session:
        head = "session %s   %s   %d   (built to %d)   %s   %s" % [
                _session.session_name, _dressing, _year, _session.year,
                _zoom_label(), layer]
    _text(Vector2(20, 24), head, edge)
    var y := vp.y - 30.0
    draw_line(Vector2(20, y), Vector2(vp.x - 20, y), edge, 1.0)
    var lo := _span_lo()
    var hi := _span_hi()
    # ⚠ A SESSION AT ITS FIRST YEAR HAS A SPAN OF ZERO, which is a real state
    # (open a session, step nothing) and would divide by zero here. The axis is
    # still drawn, with the one year at its start, rather than skipped.
    var span := float(hi - lo)
    if span > 0.0:
        for t: Dictionary in era_ticks():
            var fx := 20.0 + (vp.x - 40.0) * (float(int(t["year"]) - lo) / span)
            draw_line(Vector2(fx, y - 7), Vector2(fx, y + 7), edge, 1.0)
            _text(Vector2(fx - 10, y + 24), "%d %s" % [int(t["year"]),
                    " ".join(t["eras"] as PackedStringArray)], edge)
    var hx := 20.0 + (vp.x - 40.0) * ((float(_year - lo) / span) if span > 0.0 else 0.0)
    draw_line(Vector2(hx, y - 12), Vector2(hx, y + 12), Color(0.85, 0.2, 0.2), 2.0)
    # THE AXIS'S END IS THE SESSION'S CURRENT YEAR, not the arc's last: the
    # slider cannot reach a year the session has not stepped.
    _text(Vector2(vp.x - 80, y + 24), "%d" % hi, edge)
    var line_y := 44.0
    if not _unknown_classes.is_empty():
        _text(Vector2(20, line_y), "classes the palette does not name: %s"
                % ", ".join(PackedStringArray(_unknown_classes.keys())),
                Color(0.8, 0.1, 0.6))
        line_y += 18.0
    # ⚠ NAMED, NOT SILENTLY COLOURED. Before §25 backlog 753 a route of a class
    # the palette does not name was drawn in the UNKNOWN colour with nothing
    # said, while unknown TILE classes were named above -- an asymmetry that let
    # the owner see an oddly coloured line with no words for it. The committed
    # compact dressing carries two such classes today, so this line appears on
    # the no-session path too. Colouring them is the generator's palette's to
    # change and would move committed renders, so it is not done here.
    if not _unknown_routes.is_empty():
        _text(Vector2(20, line_y), "route classes the palette does not name: %s"
                % ", ".join(PackedStringArray(_unknown_routes.keys())),
                Color(0.8, 0.1, 0.6))
        line_y += 18.0
    # §25 backlog 765, DECISION 2177 (a): NAMED, NOT HIDDEN, AND NOT OFFERED.
    # The type is removed from the tool's offer (`_types_offered`), the feature
    # stays drawn and carries its type's string on the map, and
    # `CatalogueContract.refusal_for` guards the write behind both.
    #
    # ⚠ THIS LINE IS THE COLLECTIVE LIST AND IS NOT THE RULING'S REQUIREMENT.
    # It answers "are there unnamed types at all"; the string drawn on the
    # feature answers "which one is it", which is what 2177 (a) asks for. Do not
    # delete the per-feature label as redundant with this line -- it is not.
    # ⚠⚠ AN INSTALLATION THIS DRESSING DOES NOT PLACE IS **NAMED**, NOT SKIPPED.
    # Measured on `ga-1503010406`: of five placed installations one has every one
    # of its tiles outside the dressing, and another of the same kind is wholly
    # inside -- so a silent skip shows the owner one of a pair and gives them no
    # way to learn there were two. This is the same standard as the lines above
    # it: *a city with pieces silently missing is the one defect a person cannot
    # catch by looking.*
    #
    # ⚠ THE IDS COME FROM THE DATA AND ARE NOT WRITTEN ANYWHERE IN THIS TREE.
    # Those names are forbidden here, so the notice can only ever be built at
    # runtime from the rows -- which is also the only form that stays correct
    # when the artefact is re-staged.
    #
    # ⚠ AND IT IS SHOWN ONLY WHILE THE LAYER IS ON, because that is when the
    # other four are drawn. A notice about a missing member of a layer nobody is
    # looking at would be noise, and the owner's toggle is how they choose to
    # look.
    if _damage and not _installations_absent.is_empty():
        _text(Vector2(20, line_y), "war installations with no tile in %s: %s"
                % [_dressing, ", ".join(PackedStringArray(_installations_absent))],
                Color(0.8, 0.1, 0.6))
        line_y += 18.0
    if not _types_unnamed.is_empty():
        _text(Vector2(20, line_y), "feature types the catalogue contract does not name: %s"
                % ", ".join(PackedStringArray(_types_unnamed.keys())),
                Color(0.8, 0.1, 0.6))
        line_y += 18.0
    # ⚠ A FILTER THAT IS NOT RUNNING MUST NOT LOOK LIKE ONE THAT FOUND NOTHING.
    # Said whenever the contract is absent or unusable, so a complete offer is
    # never mistaken for a narrowed one.
    # ⚠ THE CONDITION IS NOW THE NOTICE ITSELF BEING NON-EMPTY, which is one fact
    # instead of two agreeing ones: `filter_notice_for` returns "" exactly when a
    # filter is in force, so the line is drawn iff there are words to draw.
    var filter_notice := ExplorerView.filter_notice_for(_contract)
    if filter_notice != "":
        _text(Vector2(20, line_y), "no year filter: %s" % filter_notice,
                Color(0.9, 0.6, 0.2))
        line_y += 18.0
    # ⚠ WHY THERE IS NO DAMAGE, WHENEVER THERE IS NONE (§25 826's second guard
    # half). Drawn in the same amber as the other absences, and drawn iff there
    # are words to draw -- the same one-fact condition as the filter line above.
    # An undamaged city and an undamageABLE one are indistinguishable by looking,
    # and the owner lost a look to exactly that.
    # ⚠ OWNER RULING 2289's REQUIREMENT, IN WORDS. Past the last year the fabric
    # changes, the picture stops moving and nothing on screen says why -- a
    # frozen fabric and a broken slider look identical. The year is derived from
    # this dressing's own rows, so the town (whose fabric stops at 2000) gets its
    # own number rather than the city's.
    var fab_notice := ExplorerView.fabric_notice_for(_dressing, _year,
            ExplorerView.last_fabric_year(_tiles, _features, _routes))
    if fab_notice != "":
        _text(Vector2(20, line_y), fab_notice, Color(0.6, 0.8, 1))
        line_y += 18.0
    var cond_notice := ExplorerView.conditions_notice_for(
            _dressing, _war_tiles, _after_tiles, _conditions, _year, _span_hi())
    if cond_notice != "":
        _text(Vector2(20, line_y), "no damage drawn: %s" % cond_notice,
                Color(1, 0.75, 0.3))
        line_y += 18.0
    if _tool != "":
        var choices := _tool_choices()
        var choice := str(choices[_tool_choice]) if _tool_choice < choices.size() else "-"
        _text(Vector2(20, line_y), "tool %s  [%s]  %d point(s)"
                % [_tool, choice, _points.size()], Color(0.4, 1, 0.6))
        line_y += 18.0
    if _selected != "":
        _text(Vector2(20, line_y), "selected %s  (x removes it)" % _selected,
                Color(0.6, 0.9, 1))
        line_y += 18.0
    if _notice != "":
        _text(Vector2(20, line_y), _notice, Color(1, 0.9, 0.4))


func _text(at: Vector2, s: String, col: Color) -> void:
    var f := ThemeDB.fallback_font
    var line := 0
    for part in s.split("\n"):
        draw_string(f, at + Vector2(0, line * 20), str(part), HORIZONTAL_ALIGNMENT_LEFT,
                -1, 14, col)
        line += 1


## World metres under a screen point. The inverse of `_to_screen`, done in
## float64 so a drag lands where the owner pointed rather than 0.125 m away.
func _to_world(p: Vector2) -> PackedFloat64Array:
    var vp := get_viewport_rect().size
    var q := ExplorerView.world_of(p.x, p.y, _cam_x, _cam_y, _fit_scale, _zoom,
            vp.x, vp.y, CHROME_CENTRE_PX)
    if q.is_empty():
        # ⚠ THE VIEW'S CENTRE, AND SAID OUT LOUD. Callers index [0] and [1], so
        # an empty return here would crash a drag rather than refuse it; the
        # centre is a defined point and the printerr makes the state visible
        # instead of letting a pin quietly land in the middle of the city.
        printerr("explorer: the inverse transform refused -- scale %f zoom %f viewport %s"
                % [_fit_scale, _zoom, str(vp)])
        var fallback := PackedFloat64Array()
        fallback.append(_cam_x)
        fallback.append(_cam_y)
        return fallback
    return q


## Which pin's polygon contains a screen point, or "".
func _pin_at(p: Vector2) -> String:
    var pins := _drawn_pins()
    if pins.is_empty():
        return ""
    for pin: Dictionary in pins:
        var pid := str(pin.get("pin_id", ""))
        var verts: Array = _moved[pid] if _moved.has(pid) else pin.get("polygon", [])
        if verts.is_empty():
            continue
        var poly := PackedVector2Array()
        for v in verts:
            var xy: Array = v
            poly.append(_to_screen(float(xy[0]), float(xy[1])))
        if Geometry2D.is_point_in_polygon(p, poly):
            return pid
    # ⚠ AND THEN BY DISTANCE, OR `remove` WOULD WORK ON FOUR OF THE SIX KINDS.
    # The loop above tests CONTAINMENT, and a `centre` or a point `feature` has
    # no polygon to contain anything -- the same blind spot the point-kind guards
    # cover on the drag. Half a tile, in float64 metres, so the pick does not
    # depend on the zoom.
    #
    # ⚠ THAT LAST SENTENCE WAS HYPOTHETICAL WHEN IT WAS WRITTEN AND IS NOW LIVE:
    # there was no zoom, so "does not depend on the zoom" named a property
    # nothing could test. Landing D makes it a real one, and it holds -- the
    # radius is in metres, so the same ground area is picked at every
    # magnification. The direction of the consequence is worth stating: at the
    # fit half a tile is about 3 screen pixels, which is a hard pick, and
    # zooming in does not enlarge the pick area but DOES enlarge the pin, so a
    # containment hit (the loop above) gets easier while this fallback stays
    # exactly as generous. That is the right way round.
    var w := _to_world(p)
    return PlacePin.point_pick(pins, w[0], w[1], _centres.tile_m * 0.5)


## The edit list for everything the owner moved, as float64 bit patterns.
##
## EMPTY UNTIL A DRAG, and that is the point: a pin nobody touched must not
## appear here at all, so the emitter re-emits its numbers from the author's own
## characters rather than from anything this engine parsed (G-8's finding).
func edit_list() -> Dictionary:
    return DressingPins.edit_list(_moved)


func _unhandled_input(e: InputEvent) -> void:
    if _refusal != "":
        return
    if e is InputEventMouseButton:
        var mb := e as InputEventMouseButton
        # ⚠ THE ZOOM AND PAN BUTTONS ARE READ BEFORE THE LEFT-BUTTON GUARD
        # BELOW, which returns on everything else. They were free: nothing in
        # this view has ever bound the wheel or the middle button, so
        # zoom-at-cursor and middle-drag pan displace no existing gesture --
        # and the LEFT button keeps dragging pins at every zoom, which is why
        # `_to_world` had to stay exact rather than gain a zoom factor.
        if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom_by(BasinView.ZOOM_STEP_WHEEL, mb.position)
            return
        if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom_by(1.0 / BasinView.ZOOM_STEP_WHEEL, mb.position)
            return
        if mb.button_index == MOUSE_BUTTON_MIDDLE:
            _panning = mb.pressed
            return
        if mb.button_index != MOUSE_BUTTON_LEFT:
            return
        if _tool != "":
            _tool_click(mb)
            return
        if mb.pressed:
            _dragging = _pin_at(mb.position)
            _selected = _dragging
        else:
            _dragging = ""
        return
    if e is InputEventMouseMotion and _panning:
        var pm := e as InputEventMouseMotion
        # THE DELTA IS TWO WORLD POINTS SUBTRACTED, not a screen delta divided
        # by the scale -- the same reason the pin drag below gives: the division
        # happens inside `world_of` in float64, and the signs (including the
        # inverted y) live in ONE place instead of being re-derived here with a
        # chance of being re-derived wrongly.
        var pa := _to_world(pm.position - pm.relative)
        var pb := _to_world(pm.position)
        _cam_x -= pb[0] - pa[0]
        _cam_y -= pb[1] - pa[1]
        _clamp_view()
        queue_redraw()
        return
    if e is InputEventMouseMotion and _dragging != "":
        var mm := e as InputEventMouseMotion
        # THE OFFSET IS COMPUTED IN float64 METRES, not from the screen delta
        # scaled afterwards: two world points subtracted keep their precision,
        # where a float32 screen delta divided by the scale would not.
        var a := _to_world(mm.position - mm.relative)
        var b := _to_world(mm.position)
        var dx := b[0] - a[0]
        var dy := b[1] - a[1]
        # ⚠ THE FIRST POINT-KIND GUARD: AN EMPTY BASE IS REFUSED. `base_of`
        # gives a point kind its own point (the second guard), so an empty base
        # now means a pin with no geometry at all -- and a gesture that recorded
        # one would put a zero-vertex pin into the edit list, which is a pin
        # whose geometry a drag had deleted. Refused, and said out loud.
        var base: Array = _moved[_dragging] if _moved.has(_dragging) \
                else _base_of(_dragging)
        if base.is_empty():
            _notice = "pin %s has no geometry to move" % _dragging
            _dragging = ""
            queue_redraw()
            return
        var out: Array = []
        for v in base:
            var xy: Array = v
            out.append([float(xy[0]) + dx, float(xy[1]) + dy])
        _moved[_dragging] = out
        queue_redraw()
        return
    if e is InputEventKey and (e as InputEventKey).pressed:
        var k := (e as InputEventKey).keycode
        if k == KEY_LEFT:
            set_year(_year - 1)
        elif k == KEY_RIGHT:
            set_year(_year + 1)
        elif k >= KEY_1 and k < KEY_1 + DECLARED.size():
            # ⚠ THE BOUND IS DERIVED FROM THE ARRAY AND NOT WRITTEN TWICE. It
            # read `k <= KEY_4` while `DECLARED` held four years, which is two
            # facts that have to agree and no mechanism making them: the span
            # plan added a fifth and sixth band, and a bound left at KEY_4 would
            # have made the sixth unreachable with nothing going red, while a
            # bound raised past the array's length is an invalid index. Derived,
            # they are one fact.
            #
            # ⚠ THE CEILING IS NINE BANDS. `KEY_1`..`KEY_9` are consecutive, so
            # this holds while `DECLARED` has at most nine entries; a tenth
            # would run off the digits.
            set_year(int(DECLARED[k - KEY_1]))
        # ⚠ ALL THREE SPELLINGS OF EACH, A LESSON ALREADY PAID FOR IN
        # `basin_view.gd`: on a US layout shift+= arrives as `KEY_EQUAL`, not
        # `KEY_PLUS`, so a binding written only for `KEY_PLUS` passes a test
        # that constructs `KEY_PLUS` and does nothing at all under a hand.
        #
        # ⚠ AND THE KEYBOARD ZOOM ANCHORS WHERE THE CAMERA ALREADY IS, which is
        # `(vp.x / 2, (vp.y - CHROME_CENTRE_PX) / 2)` by `screen_of` -- not the
        # window's centre. Anchoring at the window's centre would walk the
        # camera a little further every press, by half the chrome reserve.
        elif k == KEY_EQUAL or k == KEY_PLUS or k == KEY_KP_ADD:
            _zoom_by(BasinView.ZOOM_STEP_KEY, _camera_on_screen())
        elif k == KEY_MINUS or k == KEY_KP_SUBTRACT:
            _zoom_by(1.0 / BasinView.ZOOM_STEP_KEY, _camera_on_screen())
        elif k == KEY_0 or k == KEY_KP_0:
            _zoom_reset()
        elif k == KEY_D:
            # ⚠ THE GESTURE THE OWNER ASKED FOR: *"a layer showing the damage
            # that I can toggle between to see the contrast"*. One key, both
            # ways, and the year does NOT move -- the contrast they want is
            # between two drawings of the SAME year, so a toggle that also
            # changed the year would answer a different question.
            #
            # ⚠ AND IT DOES NOT TOUCH THE ZOOM EITHER. Landing D made the zoom
            # survive a year change for this exact gesture; a toggle that reset
            # it would undo that at the moment it matters most.
            _damage = not _damage
            queue_redraw()
        elif k == KEY_A:
            _issue("advance", {"years": 1})
        elif k == KEY_R:
            # THE GESTURE IS: SLIDE BACK, THEN PRESS R. The target is the year on
            # screen, so the owner rewinds to what they are looking at. Nothing
            # is done by this: the session answers with a price and `Y` confirms.
            _issue("rewind", {"to_year": _year})
        elif k == KEY_Y:
            _confirm()
        elif TOOLS.has(k):
            _tool = str(TOOLS[k])
            _tool_choice = 0
            _drag_a = []
            _points = []
            _notice = "%s: %s" % [_tool, _tool_hint()]
            queue_redraw()
        elif k == KEY_ESCAPE:
            if _tool != "":
                _tool = ""
                _drag_a = []
                _points = []
                _notice = "no tool"
                queue_redraw()
        elif k == KEY_ENTER or k == KEY_KP_ENTER:
            _commit_place()
        elif k == KEY_BRACKETLEFT or k == KEY_BRACKETRIGHT:
            var choices := _tool_choices()
            if not choices.is_empty():
                var step := 1 if k == KEY_BRACKETRIGHT else -1
                _tool_choice = posmod(_tool_choice + step, choices.size())
                _notice = "%s: %s" % [_tool, str(choices[_tool_choice])]
                queue_redraw()
        elif k == KEY_X:
            _issue_remove()


## What the current tool is waiting for, in words.
func _tool_hint() -> String:
    match _tool:
        "route":
            return "click the two ends, clicks between them are waypoints, Enter to place"
        "centre":
            return "click a point, Enter to place"
        "feature":
            return "drag a rectangle or click a point, Enter to place"
        _:
            return "drag a rectangle, Enter to place"


## The classes or types this tool cycles with `[` and `]`.
##
## ⚠ DERIVED FROM THE FETCHED ARTEFACTS, AND NAMED NOWHERE IN THIS SOURCE. The
## zone's classes come from the palette's own map, the route's from the palette's
## route map, a feature's types from the reference's own feature rows. §25
## backlog 755 lays the plain labels over them and rules the names it needs; this
## row names none, so it needs no vocabulary entry at all -- and a class the
## generator stops using stops being offered without anyone editing a list.
func _tool_choices() -> Array:
    var out: Array = []
    match _tool:
        "zone":
            # ⚠ THE RULED TEN, NOT THE PALETTE'S. §25 backlog 754 derived this
            # from the render palette and was wrong both ways: the palette offers
            # `transport`, which the format refuses, and omits the umbrella,
            # which it accepts. The labels are design's
            # (`notes/epoch-T/da11-play-loop.md` line 130) and the class the pin
            # carries is the register's, unchanged.
            out = PlacePin.zone_labels()
        "route":
            var rt = _palette.get("ROUTE", {})
            if typeof(rt) == TYPE_DICTIONARY:
                out = (rt as Dictionary).keys()
        "feature":
            out = _types_offered(_observed_types())
    out.sort()
    return out


## The observed feature types this tool should offer for the year a pin would
## carry — §25 backlog 765's `available_from` half, decision 2168.
##
## FOUR CASES NOW, AND THREE OF THEM REMOVE SOMETHING FROM THE OFFER:
##   * the contract names the type and the pin's year is within both bounds —
##     offered, which is the point of the row;
##   * named and NOT YET available — REMOVED, which is the defect §25 backlog
##     755 left open (*feature types offered unfiltered by year*), where the
##     owner drew a placement the session then refused;
##   * named and RETIRED (`available_to` passed) — REMOVED, decision 2177 (b).
##     **Null on every row today, so this case removes nothing from any real
##     contract and only a fixture exercises it;**
##   * the contract does not name it — REMOVED FROM THE OFFER, decision
##     2177 (a), while the feature itself stays drawn and carries its type's
##     string on the map.
##
## ⚠ THE FOURTH CASE CHANGED AT 2177 AND THE OLD BEHAVIOUR WAS MINE. Under the
## interim this lane chose while §25 backlog 768 was unruled, an unnamed type
## STAYED in the offer and the placement was refused at Enter. 2177 (a) rules
## otherwise: the client *offers no placement of it; it neither hides it nor
## offers it* — the FEATURE is not hidden, the TYPE is not offered. So the
## removal happens here and the refusal in `CatalogueContract.refusal_for` stays
## as the guard behind it, because a tool is not the only way a placement could
## ever reach `_commit_place`.
##
## ⚠ HOW THIS GAP WAS FOUND, BECAUSE IT IS THE REASON DECISION 973 ASKS FOR
## COMMENT PROSE AT EVERY LANDING: the stale sentence *"the type stays in the
## offer and the placement is refused at Enter"* in `_draw`'s HUD block still
## described the interim after 2177 had replaced it. Reading the prose found the
## behaviour, not the other way round.
##
## ⚠ WHICH BRANCH IS LIVE, STATED PRECISELY, BECAUSE THIS PROSE USED TO NAME THE
## WRONG ONE. The reachable case is a contract that is PRESENT == FALSE: nothing
## is removed, nothing is named, the year filter is simply not running, and the
## view says that in words -- `no_filter_reason` supplies them -- rather than
## leaving a narrowed-looking list that was never narrowed.
## The `_contract == null` branch below is DEFENSIVE AND UNREACHABLE once the load
## path has run: `CatalogueContract.load_from` never returns null, it returns a
## constructed object even when the file is absent, and `_contract` is assigned
## from nothing else. It is kept because a null here would otherwise crash the
## offer, not because it is a case the owner can reach.
## ⚠ The earlier wording said the view "says that in words" of the NULL case,
## while the drawing guard deliberately excludes it -- a comment describing an
## unreachable branch as the live one, which is the same class of defect as the
## false guarantee `city_massing.gd` carried for six commits. It reads as a bug
## until you check, and then it is only prose. Checked, and corrected here.
## ⚠⚠ THE OFFER'S YEAR AND THE COMMIT'S YEAR, FROM ONE FUNCTION, SO THEY CANNOT
## DRIFT. §25 backlog 795's seam, option (b).
##
## This rule had TWO COPIES -- `_types_offered` asked one year and `_commit_place`
## stamped another -- and nothing in the tree compared them. They agreed, but
## agreement maintained by hand is a coincidence with a maintenance schedule: an
## edit to either would have offered a type the session then refused, or withheld
## one it would have accepted, with no check able to see it. Both sites now call
## this.
##
## ⚠ `from` IS Y + 1, AND THAT IS THIS CLIENT'S RESTRICTION RATHER THAN THE RULE.
## Decision 2149 (3) allows any `from >= Y + 1`; the first version offers only the
## next year, because the owner is playing year by year and a later date has no
## use yet. A pin dated at or before Y is refused by the session with `rewind to
## from - 1 first`. (This paragraph travelled here from `_commit_place`, where it
## was written; it belongs with the rule it describes.)
##
## ⚠ WITH NO SESSION THE ANSWER IS THE VIEW'S OWN YEAR AND NOT `session + 1`.
## That asymmetry is deliberate and is the only reason this takes three arguments:
## the offer still has to be computed for the committed dressing, where there is
## no session to date a placement from, while `_commit_place` returns before
## reaching here when no session is present. So the fallback is the offer's
## business alone -- it is not a default for the commit.
##
## STATIC, SO THE GATE CAN REACH IT. `ExplorerView` is a scene node needing a tree
## and a fetched dressing, which is row 795's complaint and is still true; a static
## function on it needs none of that, and `class_name ExplorerView` already makes
## it addressable without an import pass.
static func offer_from_year(session_present: bool, session_year: int, view_year: int) -> int:
    if not session_present:
        return view_year
    return session_year + 1


## The distinct feature types in whichever row set the view is drawing.
##
## ⚠ THE SESSION'S ROWS WIN WHENEVER IT HAS ANY, AND THE FALLBACK IS ALL-OR-
## NOTHING. With a session open the committed dressing is not drawn at all -- one
## city on screen, never two -- so the two sets are never mixed. A session with
## zero rows falls back entirely, which is the case that is invisible on screen:
## it looks the same as a session whose rows happen to carry no types.
static func observed_types_of(session_rows: Array, committed_rows: Array) -> Array:
    var seen := {}
    for f: Dictionary in (session_rows if session_rows.size() > 0 else committed_rows):
        var ty := str(f.get("type", ""))
        if ty != "":
            seen[ty] = true
    return seen.keys()


## Which observed types the contract does not name, as a set.
##
## ⚠ EMPTY WHEN THERE IS NO USABLE CONTRACT, AND THAT IS NOT THE SAME CLAIM AS
## "every type is named". An absent contract names nothing, so every type is
## unnamed by it -- but printing all of them as unnamed would tell the owner the
## catalogue rejected them, when in fact it never spoke. The no-filter notice is
## what covers that case, which is why this returns empty rather than everything.
static func unnamed_among_observed(cat: CatalogueContract, observed: Array) -> Dictionary:
    var out := {}
    if cat == null or not cat.present:
        return out
    for t in cat.unnamed_among(observed):
        out[str(t)] = true
    return out


## The words for the no-year-filter notice, or "" when a filter IS running.
##
## ⚠ A FILTER THAT IS NOT RUNNING MUST NOT LOOK LIKE ONE THAT FOUND NOTHING, which
## is the whole reason this string exists. Empty means "a filter is in force and
## the offer you see is narrowed"; non-empty means "nothing was narrowed".
static func filter_notice_for(cat: CatalogueContract) -> String:
    if cat == null or cat.present:
        return ""
    return cat.no_filter_reason()


## ---- §25 826's SECOND GUARD HALF: AN ABSENCE OF DAMAGE IS REPORTED (2291) ----
##
## Why this view shows no damage, when it shows none; `""` when it draws some.
##
## ⚠ THIS FUNCTION EXISTS BECAUSE OF A WASTED LOOK, AND THAT IS THE WHOLE
## JUSTIFICATION. The owner opened `da6-compact` at 2039, asked *"I can't easily
## see where the damage is"*, then *"I'm just not seeing it"* — and they were
## right twice: `da6-compact` carries NO war rows and NO aftermath rows, so
## there was never a single outline to see. This lane answered by making the
## outlines heavier and measuring their contrast to four significant figures, on
## a city with nothing to outline. A view that draws an undamaged city and an
## undamageABLE one identically cannot be told apart by looking, which is the
## one thing the owner is here to do.
##
## ⚠ AND THE SECOND BRANCH IS THE ONE THE FIRST WOULD HAVE MISSED.
## `ga-1503010406` has 18,026 aftermath rows and still draws nothing inside this
## view, because every one of them is dated 2040..2073 and the span ends at
## 2039. "Has rows" and "has rows you can reach" are different claims, and
## reporting only the first would have left the city looking exactly as broken
## as it did before, with a notice saying everything was fine.
##
## The `year` and `span_hi` are passed rather than read so this is pure and the
## gate can exercise it without opening a window.
static func conditions_notice_for(dressing: String, war_rows: Array, after_rows: Array,
        conditions: Dictionary, year: int, span_hi: int) -> String:
    var n_rows := war_rows.size() + after_rows.size()
    if n_rows == 0:
        return (("`%s` carries no war and no aftermath rows: no damage can appear at ANY year. "
                + "Nothing is hidden and nothing failed to load — this settlement was not in "
                + "the war.") % dressing)
    var drawn := 0
    for k in conditions:
        var c = conditions[k]
        if typeof(c) != TYPE_DICTIONARY:
            continue
        var cd: Dictionary = c
        if cd.get("damage", null) != null or int(cd.get("decay", 0)) > 0:
            drawn += 1
    if drawn > 0:
        return ""
    var earliest := _earliest_condition_year(war_rows, after_rows)
    if earliest > span_hi:
        return (("`%s` has %d war and aftermath rows and NONE of them is reachable here: the "
                + "earliest is dated %d and this view's last year is %d. The damage exists and "
                + "the span cannot reach it.") % [dressing, n_rows, earliest, span_hi])
    return (("`%s` has %d war and aftermath rows and none of them has taken effect by %d; the "
            + "earliest is dated %d.") % [dressing, n_rows, year, earliest])


## ---- THE FABRIC NOTICE: owner ruling 2289, the span plan's Landing B ----
##
## The ruling requires the view to *say in words that the fabric is 2039's*. A
## year past the last year this dressing's fabric changes draws that last year's
## city, and the view states it instead of leaving the owner to infer it from a
## picture that stops moving.
##
## ⚠⚠ AND THE YEAR IS **DERIVED**, NOT WRITTEN AS 2039. The ruling names 2039
## because the owner was speaking about the ground-arc city. MEASURED across the
## three dressings this tree can open:
##
##   `ga-1503010406`   tiles to 2039, features to 2030, routes to 1912  -> **2039**
##   `da6-compact`     tiles to 2039, features to 2030, routes to 1912  -> **2039**
##   `ga-1504000507`   tiles to **2000**, features to 1935, routes to 1912 -> **2000**
##
## **THE TOWN'S FABRIC FREEZES AT 2000, THIRTY-NINE YEARS EARLIER**, and its
## conditions run to 2079 -- so it has seventy-nine years of frozen fabric where
## the city has forty. A notice carrying the literal 2039 would be correct on two
## dressings and would LIE on the third, in a view the owner can select it in.
## That is a figure quoted without its population, which is the error this lane
## has now made three times in this plan alone; so the number comes from the rows.
##
## ⚠ ALL THREE ROW KINDS, because "the fabric" is not only the tiles. A feature
## or a route dated after the last tile row would mean the city still changes,
## and a notice reading only `tiles.jsonl` would say it had stopped. Today the
## tiles are last on every dressing, so this is a guard against a future
## re-emission rather than a live correction -- which is exactly when a guard has
## to already exist.
static func last_fabric_year(tile_rows: Array, feature_rows: Array,
        route_rows: Array) -> int:
    var best := -1
    for source in [tile_rows, feature_rows, route_rows]:
        for entry in (source as Array):
            var r: Dictionary = entry
            # ⚠ `calendar_year` AND NOTHING ELSE. `_earliest_condition_year`'s
            # comment below records what guessing this key cost once already: a
            # histogram under `year`/`y`/`t` matched nothing, the empty result
            # read as "no data", and the outlines reported unreachable by
            # construction. A guessed key's miss is not an absence.
            if r.has("calendar_year") and r["calendar_year"] != null:
                best = maxi(best, int(r["calendar_year"]))
    return best


## The words for the year on screen; `""` when there is nothing to say.
##
## ⚠ THE REFUSAL IS LOUD AND IS NOT SILENCE. `last_fabric` of -1 means no row
## carried a year at all, and the honest answer there is NOT "the fabric is
## current" -- it is that the view cannot tell. Returning `""` would make an
## underivable year look exactly like a year inside the fabric's own span, which
## is the absence-read-as-a-pass shape this tree keeps meeting.
static func fabric_notice_for(dressing: String, year: int, last_fabric: int) -> String:
    if last_fabric < 0:
        return (("`%s` carries no tile, feature or route row with a `calendar_year`, so the "
                + "last year its fabric changes cannot be derived. The city drawn here may "
                + "be any year's.") % dressing)
    if year <= last_fabric:
        return ""
    return (("the buildings are %d's. `%s` carries no tile, feature or route row dated after "
            + "%d, so every year from %d to %d draws the same fabric -- what changes past "
            + "%d is the damage, not the city.")
            % [last_fabric, dressing, last_fabric, last_fabric, year, last_fabric])


## The earliest `calendar_year` across both row sets, or a year above any span
## when neither carries one. ⚠ THE FIELD IS `calendar_year` AND NOTHING ELSE:
## this lane once histogrammed these rows under `year`/`y`/`t`, matched nothing,
## read the empty result as "no data" and reported the outlines unreachable by
## construction. A guessed key's miss is not an absence.
static func _earliest_condition_year(war_rows: Array, after_rows: Array) -> int:
    var best := 1 << 30
    for source in [war_rows, after_rows]:
        for entry in (source as Array):
            var r: Dictionary = entry
            if r.has("calendar_year") and r["calendar_year"] != null:
                best = mini(best, int(r["calendar_year"]))
    return best


func _types_offered(observed: Array) -> Array:
    if _contract == null:
        return observed.duplicate()
    # The year a placement would carry, which is the year the filter must ask
    # about -- NOT the year on screen. `_commit_place` dates a pin at the
    # session's year plus one, so a type arriving next year is offerable now.
    #
    # ⚠ THE DECISION ITSELF MOVED TO `CatalogueContract.offerable_among` AND THIS
    # IS NOW WIRING ONLY. The gate cannot build this class (§25 backlog 795; 766
    # is struck and carries only the lesson), so
    # a rule written here is a rule nothing tests; what is left here is the one
    # thing only the view knows, which year to ask about.
    # ⚠ THE SAME FUNCTION `_commit_place` USES. The guard is computed once and
    # `session_year` is only read when it holds, so a null session cannot reach
    # `.year` here.
    var present := _session != null and _session.is_present()
    var from_year := ExplorerView.offer_from_year(present,
            _session.year if present else 0, _year)
    return _contract.offerable_among(observed, from_year)


## The distinct feature types this view has observed — the session's own rows
## when it has them, the committed dressing's otherwise.
func _observed_types() -> Array:
    return ExplorerView.observed_types_of(_session_features, _features)


## Recompute which observed types the contract does not name.
##
## ⚠ CALLED FROM THE LOAD PATH AND NOT FROM `_tool_choices`, WHICH IS WHERE IT
## FIRST LIVED AND WAS WRONG IN TWO DIRECTIONS. `_tool_choices` runs only while
## a tool is active and only reaches the feature branch for the feature tool, so
## the on-screen line said nothing at all until the owner pressed `f` — and then
## kept its last value after they switched to another tool, because nothing
## cleared it. **A line the owner has to go looking for is not a line that
## names anything**, and §25 backlog 753's whole lesson was that an unknown class
## must be named on screen rather than left to be noticed.
func _refresh_unnamed_types() -> void:
    _types_unnamed = ExplorerView.unnamed_among_observed(_contract, _observed_types())


## One click or release with a tool active.
func _tool_click(mb: InputEventMouseButton) -> void:
    var w := _to_world(mb.position)
    if _tool == "route":
        if mb.pressed:
            _points.append([w[0], w[1]])
            _notice = "route: %d point(s), Enter to place" % _points.size()
            queue_redraw()
        return
    if mb.pressed:
        _drag_a = [w[0], w[1]]
        return
    # THE RELEASE DECIDES WHAT THE GESTURE WAS: a drag is a rectangle, a press
    # and release in the same place is a point.
    if _drag_a.is_empty():
        return
    var dx := w[0] - float(_drag_a[0])
    var dy := w[1] - float(_drag_a[1])
    if sqrt(dx * dx + dy * dy) < CLICK_M:
        _points = [[float(_drag_a[0]), float(_drag_a[1])]]
        _notice = "%s: a point, Enter to place" % _tool
    else:
        _points = PlacePin.rect(float(_drag_a[0]), float(_drag_a[1]), w[0], w[1])
        _notice = "%s: a rectangle, Enter to place" % _tool
    _drag_a = []
    queue_redraw()


## Mint the pin the gesture describes and write it as a `place`.
func _commit_place() -> void:
    if _tool == "" or _session == null or not _session.is_present():
        return
    if _points.is_empty():
        _notice = "%s: nothing placed yet" % _tool
        queue_redraw()
        return
    # ⚠⚠ THE SAME FUNCTION THE OFFER USES, WHICH IS THE POINT. This was a second
    # copy of `_session.year + 1`, and the paragraph explaining it now lives with
    # `offer_from_year`. `true` is passed because the guard at the top of this
    # function has already returned when no session is present -- so the offer's
    # view-year fallback is unreachable from here, and that is stated rather than
    # relied on silently.
    var from_year := ExplorerView.offer_from_year(true, _session.year, _year)
    var fields := {}
    var choices := _tool_choices()
    var choice := str(choices[_tool_choice]) if _tool_choice < choices.size() else ""
    match _tool:
        "route":
            if _points.size() < 2:
                _notice = "route: two ends are needed"
                queue_redraw()
                return
            fields["endpoints"] = [_points[0], _points[_points.size() - 1]]
            if _points.size() > 2:
                fields["waypoints"] = _points.slice(1, _points.size() - 1)
            fields["class"] = choice
        "centre":
            fields["point"] = _points[0]
        "feature":
            # §25 backlog 765, BEFORE THE GEOMETRY IS BUILT. The year asked
            # about is `from_year`, the year the pin carries, not the year on
            # screen.
            #
            # ⚠ AN EMPTY OFFER IS NOW REACHABLE AND IT IS MY OWN CHANGE THAT
            # MADE IT SO. Until decision 2177 (a) an unnamed type stayed in the
            # offer, so a view that had observed any feature always had at least
            # one type to place. Now every observed type can be filtered out --
            # all unnamed, or all retired, or all not yet available -- and
            # `choice` is then "". Without this branch, `refusal_for("")` would
            # print *the contract does not name the type ""*, which reads as a
            # contract defect and is nothing of the kind. Say what is true
            # instead: there is no type to place in this year.
            if choice == "":
                var types_seen := _observed_types().size()
                var mt := ("no feature type is offerable in %d" % from_year)
                if types_seen > 0:
                    mt += " -- all %d observed are unnamed by the contract, " % types_seen
                    mt += "retired, or not yet available"
                _notice = "refused before writing: %s." % mt
                queue_redraw()
                return
            # 2177 (a) REMOVES AN UNNAMED TYPE FROM THE OFFER, so this refusal is
            # no longer how the owner meets one -- it is the guard behind the
            # offer, kept because a tool is not the only way a placement could
            # reach here, and because the year bounds refuse through it too.
            var why_type := ("" if _contract == null
                    else _contract.refusal_for(choice, from_year))
            if why_type != "":
                _notice = "refused before writing: %s" % why_type
                queue_redraw()
                return
            fields["type"] = choice
            if _points.size() == 1:
                fields["point"] = _points[0]
            else:
                fields["polygon"] = _points
        _:
            fields["polygon"] = _points
            if _tool == "zone":
                # THE LABEL IS WHAT THE OWNER PICKED; THE CLASS IS WHAT THE FILE
                # GETS. A pin carrying "shops and offices" would be refused by
                # the format, which knows only the register's names.
                fields["class"] = PlacePin.class_of_label(choice)
    var id := PlacePin.next_id(_tool, from_year, PlacePin.ids_of(_session_pins))
    var row := PlacePin.row(_tool, from_year, id, fields)
    # REFUSED HERE BEFORE IT IS WRITTEN, by `PinFile`'s own rules rather than a
    # second copy of them. The session will check it again, and so will the
    # emission tool; this one only saves a round trip the owner would wait on.
    var why := PlacePin.refusal_of(row)
    if why != "":
        _notice = "refused before writing: %s" % why
        queue_redraw()
        return
    _issue("place", {"pins": [row]})
    _points = []
    _drag_a = []


## Remove the selected pin, priced if the session has applied it.
func _issue_remove() -> void:
    if _selected == "":
        _notice = "nothing selected to remove"
        queue_redraw()
        return
    _issue("remove", {"pin_id": _selected})


## Issue one command, if a session is open and none is outstanding.
func _issue(verb: String, payload: Dictionary) -> void:
    if _session == null or not _session.is_present():
        return
    if _pending_stem != "":
        _notice = "waiting on %s already; one command at a time" % _pending_verb
        queue_redraw()
        return
    var got := SessionCommands.write(_session.dir, verb, payload)
    if not bool(got["ok"]):
        _notice = str(got["problem"])
        queue_redraw()
        return
    _pending_stem = str(got["stem"])
    _pending_verb = verb
    _pending_payload = payload.duplicate(true)
    _pending_confirm = {}
    _notice = "%s issued as %s; the session is working" % [verb, _pending_stem]
    queue_redraw()


## Re-issue a priced command with `confirm`, under a NEW seq.
##
## ⚠ A NEW FILE, NOT THE SAME ONE. A command is consumed by being renamed into
## `commands/done/`, so re-writing the priced command's own name would be
## refused as consumed already. The confirm is its own command.
func _confirm() -> void:
    if _pending_confirm.is_empty():
        return
    var verb := str(_pending_confirm["verb"])
    var payload: Dictionary = _pending_confirm["payload"]
    payload["confirm"] = true
    _pending_confirm = {}
    _issue(verb, payload)


## Poll for the outstanding command's answer. Never blocks a frame.
func _process(delta: float) -> void:
    if _session == null or _pending_stem == "":
        return
    _poll_accum += delta
    if _poll_accum < POLL_S:
        return
    _poll_accum = 0.0
    var answer := SessionCommands.answer_of(_session.dir, _pending_stem)
    if answer.is_empty():
        return
    _on_answer(answer)


## One answer, read and acted on.
func _on_answer(answer: Dictionary) -> void:
    var verb := _pending_verb
    _pending_stem = ""
    _pending_verb = ""
    if not bool(answer.get("ok", false)):
        # ⚠ VERBATIM. The session's refusal names what it refused and why, and a
        # paraphrase would be this client's guess at the generator's reasoning.
        _notice = "refused: %s" % str(answer.get("refusal", "(no reason given)"))
        queue_redraw()
        return
    var cost := SessionCommands.priced_cost(answer)
    if cost >= 0.0:
        # PRICED: NOTHING WAS DONE. A rewind replays from the arc's start and can
        # cost the whole build, so it is never confirmed automatically.
        _pending_confirm = {"verb": verb, "payload": _pending_payload.duplicate(true)}
        _notice = "that %s costs about %.0f s -- press Y to confirm" % [verb, cost]
        queue_redraw()
        return
    _reread()
    _notice = "%s done" % verb
    queue_redraw()


## Re-read the session after a command that changed it, and clamp the year.
##
## ⚠ THE YEAR IS CLAMPED DOWN BECAUSE A REWIND DELETES YEARS. The session removes
## `year_<y>/` above a rewind's target, so the year on screen can cease to exist
## while it is being looked at. Re-reading `session.json` and clamping is what
## stops the view holding a city the session no longer has.
func _reread() -> void:
    var dir := _session.dir
    _session = SessionRead.open_dir(dir)
    if not _session.is_present():
        _refusal = "The session stopped reading after a command:\n\n%s" % _session.problem
        return
    var stats := _session.stats_of(_session.year)
    var built := StatsPanel.of(stats)
    _panel = ["session %s" % _session.session_name]
    _panel += built.lines if built.problem == "" else [built.problem]
    _load_session_pins()
    set_year(mini(_year, _session.year))


func _polygon_of(pin_id: String) -> Array:
    for pin: Dictionary in _drawn_pins():
        if str(pin.get("pin_id", "")) == pin_id:
            return pin.get("polygon", [])
    return []


## A pin's drag base: its polygon, or its own point for a point kind.
##
## THE SECOND POINT-KIND GUARD, via `PlacePin.base_of` so that the rule has one
## implementation rather than one here and one in the minting class.
func _base_of(pin_id: String) -> Array:
    for pin: Dictionary in _drawn_pins():
        if str(pin.get("pin_id", "")) == pin_id:
            return PlacePin.base_of(pin)
    return []


## The pins on screen: the session's working file, or the committed one.
func _drawn_pins() -> Array:
    if _session != null and _session.is_present():
        return _session_pins
    if _pins != null and _pins.is_present():
        return _pins.at(_year)
    return []
