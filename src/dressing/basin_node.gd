class_name BasinNode
extends Node2D

## THE BASIN PLAN VIEW, DRAWN — §25 backlog 826 ("first look in 2D", the owner's
## words), with the manager's ruling (c) on its label and the owner's choices of
## 2026-12-03: faint footprints beneath the markers, and the two dressed
## settlements shown as node markers only.
##
## ⚠ THIS LAYER DRAWS WHAT `BasinView` COMPUTED AND COMPUTES NOTHING ITSELF.
## `city_node.gd`'s pattern: every number it puts on the screen comes from a
## `BasinView` call or from a fetched row. Where it needs a rule it calls the
## arithmetic layer, so the gate can exercise the rule with no window and this
## file stays untestable only in the part that genuinely needs a screen.
##
## ⚠⚠ AND THE PRECISION BOUNDARY IS HERE, DELIBERATELY AND IN PIXEL SPACE.
## `BasinView` hands up float64 metres because the basin's x0 is
## −1,809,292.9365744274, where float32's ulp is about 0.134 m. `Vector2` is
## float32, so a drawn position must be rebased BEFORE it becomes one — and this
## layer rebases all the way to RASTER PIXELS — 0..997 by 0..1485, on the 998 x
## 1486 raster the manifest declares — where float32's ulp is around 1e-4 of a
## pixel. That is the one conversion in the whole path, it happens in `_px`, and
## after it the loss is a ten-thousandth of a drawn pixel rather than an eighth of
## a metre on a measured quantity.
##
## (The bound read "0..998 by 0..1486" until 2026-12-04: the SIZE written as the
## last index, off by one in each axis. It changed no arithmetic — nothing reads
## these numbers — but a comment is the surface decision 973 says to inspect, and
## a reader checking the precision claim would have been checking it against the
## wrong grid.)
##
## Rebasing matters more than the float width: §25 backlog 813 found the city's
## LOCAL coordinates reaching 472,200 m, where float32's step is 0.03125 m
## against a 0.0198 m lattice. Moving the origin is what makes float32 safe, not
## hoping the numbers are small.

## The fetched rows and the committed raster this view reads. None of these
## paths names a simulation repository; they are this tree's own asset layout.
const WAR_DIR := "res://assets/war/4c9fa8d461174ddf/"
const RESIDENCE_MANIFEST := "res://assets/terrain/residence_overview.json"
const RESIDENCE_IMAGE := "res://assets/terrain/residence_overview.png"

## How faint the node footprints are, which is the owner's choice of 2026-12-03
## expressed as one number. "Faint" is a look, so it belongs where the owner can
## see it changed rather than buried in a draw call.
const FOOTPRINT_ALPHA := 0.10

## ⚠ TWO CHOICES BELOW AND IN `state_colour` ARE THIS LANE'S, NOT THE OWNER'S.
## The owner ruled "markers only" for the city and town, and "faint footprints".
## They did NOT rule what the four state colours are, nor the marker sizes. Both
## are mine, both are judgeable at a glance, and both are named at the look as
## choices for the owner to keep or change — because a look that silently
## inherits a reader's taste is a look that cannot correct it.
##
## ⚠⚠ MARKER RADII IN **SCREEN PIXELS**, AND THE RENAME IS THE FIX FOR A REAL
## HAZARD. These were `MARKER_PX` and `DRESSED_MARKER_PX` at 2.5 and 4.5 — and
## they were DRAWN UNITS, so the names said "px" and meant 2,500 m and 4,500 m
## of ground. The values here are radii on the owner's SCREEN, divided by the
## live zoom in `_draw`, so a marker is the same size at every zoom.
##
## ⚠⚠ THE SIZE IS THE OWNER'S RULING OF 2026-12-04 AND NO LONGER AN INTERIM.
## They declined "larger markers" before the first look, saw it, and came back
## with **"I couldn't resolve it. make the markers bigger"** — so this is their
## number to judge now, not mine to preserve.
##
## WHY 5.0 AND NOT A GUESS. The previous radius of 1.125 drew a 2.25 px dot, and
## px here are the FRAMEBUFFER's. Their display reports 3024 physical pixels wide
## while macOS describes it to them as "looks like 1920", so one logical point is
## about 1.575 physical pixels and that dot was **1.43 points across** — roughly
## a single pixel on an ordinary screen, which is below what a coloured dot can
## carry. 5.0 draws 10 px, about 6.3 points, which is a dot a reader can see is a
## dot. Crowding was checked rather than hoped: at the fit the basin spans
## 1172 x 1746 px and the three layers have ~1,545 DISTINCT points between them,
## so 10 px discs cover about 6% of it.
const MARKER_SCREEN_PX := 5.0
const DRESSED_MARKER_SCREEN_PX := 9.0

## ⚠⚠ NOTHING DRAWS THE LARGER MARKER TODAY, AND THE OWNER WAS TOLD OTHERWISE.
## The handover note for the first look said, under "two things in this view are
## MY choice and not a ruling", that the two dressed settlements are drawn LARGER
## than other node markers. `DRESSED_MARKER_PX` was declared and **used in no
## line of code but its own declaration**, which is what the gate now reads and
## what this flag records: the city and town came through as ordinary markers, so a
## choice the owner was invited to keep or change was never on the screen they
## were looking at, and "kept" meant nothing. Nothing in this client resolves a
## dressing's `ga-` id to a residence node, and inventing that mapping to make
## the sentence true would be building a proxy for data this tree does not
## carry — so the value is kept, the prose is corrected here, and the gap goes
## back as a row rather than as a guess.
##
## ⚠ WHEN THIS FLAG FLIPS, THE GATE'S CHECK MUST BE REPLACED, NOT UPDATED.
## `CityNode.FOLDS_WAR_ROWS` carries the same instruction for the same reason: a
## declaration lies in both directions, and asserting a flag's new value only
## asserts that someone typed it. What replaces the check is that the dressed
## settlements' markers are drawn at a DIFFERENT radius from the rest, read out
## of this file's own draw calls.
const DRESSED_MARKER_IS_DRAWN := false

## A CONVEYANCE'S WIDTH IN SCREEN PIXELS, and it was a drawn unit until now.
##
## ⚠⚠ `draw_line(..., 1.0)` MEANT 1,000 m OF GROUND. A line's width is in the
## item's own space, so the camera scales it: at the first look's zoom of 0.45 it
## rendered as 0.45 of a screen pixel, which is the handover note's "thin lines",
## and **at the maximum zoom it would render as 8 screen pixels** — 1,583
## conveyances at eight pixels each, burying exactly the detail the owner asked
## to be able to resolve. The defect was dormant while the zoom could not move,
## and adding pan and zoom is what woke it.
##
## ⚠⚠ THE OWNER RULED ON THIS: "The lines are too faint". It was 0.45 px, their
## pre-look width preserved, and the measurement says faint is an understatement
## -- at the 256 dpi their display reports, **0.45 px is 0.04 mm** against a
## marker of 0.99 mm.
##
## ⚠ AND WIDTH WAS ONLY HALF THE CAUSE. The colour carried **alpha 0.5**, so the
## line was a twentieth of a millimetre at half opacity: two causes compounding,
## and raising the width alone would have left it half transparent and sent them
## back for a fourth look. Both move together: 3.0 px is 0.30 mm, alpha to 0.85.
##
## The VALUE is theirs to judge at the next look, and it is put to them in
## millimetres rather than pixels, because "0.30 mm at alpha 0.85" is something an
## eye can be asked about and "3.0 px" is not.
const CONVEYANCE_SCREEN_PX := 3.0

## How solid a conveyance is. Separated from the colour so the owner's "too
## faint" has one number per cause rather than a tuple to reason about.
const CONVEYANCE_ALPHA := 0.85

## ⚠⚠ THE HOLDOUT COLOUR, RULED BY THE OWNER: "make the holdouts bright pink so
## I can see them easier against the other features". It was
## `Color(1.0, 0.85, 0.2)` — a yellow — and their complaint has a measured cause:
## **that yellow sat 0.206 from `damaged`'s amber in RGB, the CLOSEST PAIR in the
## whole palette.** Ten holdouts in a basin of 2,369 other dots, wearing nearly
## the colour of the commonest state beside them.
##
## The pink's nearest neighbour is 0.375 (the unknown-state magenta), and the
## gate now asserts a minimum separation across every colour a reader has to tell
## apart, so no future choice can quietly reintroduce a near-collision.
## ⚠⚠ FULLY SATURATED, AND THE HUE IS THE DEVIATION — NAMED, NOT SLIPPED IN.
## The owner ruled "a complete saturated blue". Pure blue is hue 240 at
## S = 1.00, V = 1.00, and it measures **1.01 : 1 against this background** — the
## engine's default clear colour has luminance 0.073 and #0000FF has 0.072, so a
## holdout drawn in it would be **invisible**, which is the exact opposite of
## "I can't see where the holdouts are".
##
## Saturation and visibility are not actually in conflict: ANY colour whose
## lowest channel is 0 and highest is 1 has HSV saturation 1.00. So this keeps
## S = 1.00 and V = 1.00 exactly as ruled and moves the HUE from 240 to 207,
## which reads as blue and measures **2.52 : 1**. If they want literal #0000FF
## regardless, it is this one line.
const HOLDOUT_COLOUR := Color(0.0, 0.55, 1.0, 1.0)

## How much bigger an installation is than a structure, and a holdout than
## either. The owner's words: the less numerous mark "twice as big and a
## triangle", and the holdouts "three times larger than the circles".
##
## ⚠ SIZE IS THE THIRD AXIS, AFTER COLOUR AND SHAPE. Colour carries state,
## shape now separates structure from installation, and at 10 px a square and a
## disc differ by about 27% in area and almost nothing in silhouette — which the
## owner confirmed at the look and I had predicted. Scale is what was left.
const INSTALLATION_SCALE := 2.0
const HOLDOUT_SCALE := 3.0

## How thick a holdout's cross is drawn, in SCREEN pixels.
const HOLDOUT_STROKE_PX := 2.0

## ⚠⚠ THE CASING, AND IT IS THE OWNER'S RULING AFTER A MEASUREMENT INVERTED THE
## QUESTION. They asked for a saturated blue; I proposed hue 207 because pure
## blue measures 1.01 : 1 against the bare background. The manager then asked for
## the contrast against what a holdout ACTUALLY SITS ON — node footprints, whose
## boxes overlap and compound — and the table came out:
##
##     background              #0000ff      hue 207
##     bare ground             1.01 : 1     2.52 : 1
##     2 overlapping boxes     1.70 : 1     1.50 : 1
##     4 overlapping boxes     2.49 : 1     1.02 : 1
##
## **Neither blue is visible everywhere**, and each of us had been arguing for one
## of them. The ground under those ten marks varies by more than the difference
## between the two candidates. So the cross is drawn TWICE: a near-black casing
## under the blue, which is ordinary cartographic practice and which the owner
## chose over both colours. The mark then always carries its own edge, and its
## visibility stops depending on what it happens to land on.
const HOLDOUT_CASING := Color(0.02, 0.02, 0.05, 1.0)

## How much wider the casing is than the stroke it sits under.
const HOLDOUT_CASING_SCALE := 2.4

## How big a materiel dot is, against a structure's marker.
const MATERIEL_SCALE := 0.6

## The clear air between a materiel dot and the mark it belongs to, in SCREEN px.
const MATERIEL_FAN_GAP_PX := 2.0

## ⚠⚠ THE MATERIEL COLOUR, RULED BY THE OWNER AFTER A LOOK: "the color is hard
## to distinguish, but i saw them well enough" — and the cause is measurable. The
## old brown `(0.5, 0.45, 0.4)` sat **0.112 from `cleared`'s grey**, the closest
## pair in the entire view and closer than the holdout yellow (0.206) that
## prompted the distance bar in the first place.
##
## ⚠⚠ AND IT DID NOT TRIP THAT BAR BECAUSE I HAD EXEMPTED MATERIEL FROM IT, with
## a reason that was true when written: materiel was distinguished by size AND BY
## SITTING ON AN INSTALLATION, so colour was not carrying the distinction alone.
## **Then the owner ruled "Offset them", I moved materiel off its installation —
## making colour its only remaining distinguisher — and did not revisit the
## exemption in the very change that destroyed its justification.** The reason
## lived in my head; the code held only the exclusion. Materiel is now INSIDE the
## bar, so the gate reddens rather than the owner noticing.
##
## This brown clears every other colour by 0.66, the widest margin available: the
## warm end of the palette is crowded by `damaged`'s amber and `ruined`'s red, so
## a lighter brown has nowhere to go.
const MATERIEL_COLOUR := Color(0.2, 0.1, 0.0, 0.9)

## How far apart two colours a reader must distinguish have to be, in RGB.
##
## ⚠ THE OLD TEST ONLY ASSERTED THEY WERE NOT IDENTICAL — `to_html()` inequality
## — which the yellow passed while being nearly the amber. Distinctness and
## distinguishability are different claims and only the second is about a reader.
const MIN_COLOUR_DISTANCE := 0.25

## ⚠⚠ WHAT EACH MARK IS, WHICH THE SCREEN NEVER SAID UNTIL NOW. The owner looked
## at the basin and reported "I'm not sure if I'm seeing structures... circles
## which are colored depending on damage which i assumed were settlements". They
## were structures. **The view reported counts, the layer label, the spread's
## disclaimer, the scale and the controls — and never once said what a mark IS.**
##
## The legend is generated from this table, and the gate checks it both ways:
## every kind here has a bound collection behind it, and every collection the
## view draws has a row here. A planted row in a duplicate of the table must
## fail, so the coverage cannot quietly become vacuous.
const MARKS := {
    "footprint": "faint rectangle: the ground one node covers",
    "conveyance": "thin line: a conveyance, drawn between two nodes' centres",
    "structure": "SQUARE: a structure",
    "installation": "TRIANGLE, twice the size: an installation",
    "holdout": "blue CROSS (X) on a dark edge, three times the size: a holdout, where "
            + "people did not leave",
    "materiel": "small brown dot BESIDE its installation: materiel left with it — the "
            + "dot's position around the mark is DRAWN, NOT DATA",
}

## ⚠ THE FIELD IS NAMED `raster_transform`; THE MANIFEST'S KEY IS `transform`.
## `Node2D.transform` is the engine's own `Transform2D`, so a field called
## `transform` here is a REDEFINITION of a native member -- Godot refuses the
## script outright ("Member \"transform\" redefined"), and the refusal is the
## good case. The bad case was visible in the same probe: the scene still
## INSTANTIATED, with all three children, because a script that fails to compile
## simply does not attach -- so `Plan` came through as a bare `Node2D` and the
## view would have drawn NOTHING while the scene loaded cleanly.
var raster_transform: Array = []
var extents: Dictionary = {}
var structures: Array = []
var installations: Array = []
var materiel: Array = []

## Where the materiel rows can actually be drawn, from
## `BasinView.materiel_points`. **The canvas iterates this and the legend counts
## it**, so the number the owner reads is the number drawn by construction
## rather than by a second count agreeing with the first.
##
## ⚠ IT IS SHORTER THAN `materiel`, AND THE GAP IS REPORTED RATHER THAN CLOSED:
## 27 rows carry no `position`, and materiel gets no centroid fallback because
## that would draw it where its row does not claim it is.
var materiel_places: Array = []

## Where each structure is drawn, `key -> [x, y]` in map metres, from
## `BasinView.structure_points`. **Computed once at bind over the FULL table**,
## so a later per-year filter changes which structures are drawn and not where
## any of them sits.
##
## ⚠ THESE POSITIONS ARE DRAWN, NOT DATA. The row asserts a NODE of 104 to
## 2,618 km2 and nothing finer; where inside it a structure appears is this
## client's arrangement so a reader can tell two apart. The legend says exactly
## that, in those words, and nothing writes these numbers anywhere.
var structure_places: Dictionary = {}

## What the arrangement cost: `min_d` in cells, the node that was tightest, and
## any node it refused. Read by the legend so the owner is told the separation
## they actually have rather than the one the biggest stack happens to get.
var spread: Dictionary = {}

var problem: String = ""

## The camera's live zoom, so a radius wanted in SCREEN pixels can be turned
## into one in drawn units at draw time.
##
## ⚠ WRITTEN ONLY BY `BasinRoot`'s SINGLE ZOOM SETTER, which sets it and calls
## `queue_redraw()` in the same breath. That pairing is what the gate guards: a
## zoom written anywhere else leaves every marker at its PREVIOUS radius —
## correct arithmetic on a stale canvas, which no headless test can see because
## no headless test draws.
##
## The default of 1.0 is deliberately NOT a plausible fit. Before the root has
## bound and derived one there is nothing drawn to be wrong; a default that
## looked like a real zoom would hide a setter that never ran.
var screen_zoom: float = 1.0

var _year: int = -1
var _t_war: int = -1


## Read everything this view draws. NEVER RAISES; `problem` carries the refusal,
## and an absent artefact leaves the view empty rather than half-drawn.
func bind_basin() -> void:
    var f := FileAccess.open(RESIDENCE_MANIFEST, FileAccess.READ)
    if f == null:
        problem = "the residence manifest is not readable, so no node can be placed."
        return
    var doc = JSON.parse_string(f.get_as_text())
    if typeof(doc) != TYPE_DICTIONARY:
        problem = "the residence manifest did not parse."
        return
    var manifest: Dictionary = doc
    raster_transform = (manifest.get("client_layer", {}) as Dictionary).get("transform", [])
    if raster_transform.size() < BasinView.TRANSFORM_LEN:
        problem = "the residence manifest's client_layer carries no six-number `transform`."
        return
    var layer := ResidenceLayer.load_from(manifest, RESIDENCE_IMAGE)
    if not layer.is_loaded():
        problem = "the residence layer did not load, so no node has an extent."
        return
    extents = BasinView.extents(layer)
    var war := WarRows.load_from(WAR_DIR + "war.json")
    if war.doc.is_empty():
        problem = "the war's rows are not fetched."
        return
    if war.problem != "":
        problem = war.problem
        return
    _t_war = war.t_war()
    var probs: Array = []
    structures = WarRows.rows_from(WAR_DIR + "structures.jsonl",
            WarRows.STRUCTURE_FIELDS, probs)
    installations = WarRows.rows_from(WAR_DIR + "installations.jsonl",
            WarRows.INSTALLATION_FIELDS, probs)
    materiel = WarRows.rows_from(WAR_DIR + "materiel.jsonl",
            WarRows.MATERIEL_FIELDS, probs)
    if not probs.is_empty():
        problem = str(probs[0])
        return
    # ONCE, HERE: the placements every later read shares.
    materiel_places = BasinView.materiel_points(materiel, installations, extents,
            raster_transform)
    # THE STRUCTURE SPREAD, over the FULL table and never per year (A1). The
    # second raster pass is paid here, for the 523 nodes that carry structures
    # only, and never for the other 631.
    var wanted := {}
    for entry in structures:
        if typeof(entry) == TYPE_DICTIONARY:
            wanted[str((entry as Dictionary).get("node", ""))] = true
    var cells := BasinView.cells_by_node(layer, wanted)
    spread = BasinView.structure_points(structures, cells, extents, raster_transform)
    structure_places = spread["points"]
    # ⚠ A3: A NODE THAT CANNOT SEPARATE ITS STRUCTURES IS REFUSED LOUDLY. Two
    # structures sharing a cell would be two markers at one point wearing the
    # appearance of a spread, which is worse than the stack it replaced because
    # the legend would be claiming they had been told apart.
    var refused: Array = spread["refused"]
    if not refused.is_empty():
        problem = "the structure spread could not place every structure: %s" % str(refused[0])


## The two declared looks, derived and never typed.
func declared_years() -> Array[int]:
    if _t_war < 0:
        return [] as Array[int]
    return [_t_war + 1, _t_war + WarRows.HORIZON_YEARS] as Array[int]


## Which look is shown. Out-of-range is clamped to a declared year rather than
## refused: this is a view, and a year nobody declared is a caller's slip.
func set_look(year: int) -> void:
    var years := declared_years()
    if years.is_empty():
        return
    _year = year if years.has(year) else years[0]
    queue_redraw()


## Which declared year is currently shown; `-1` before `set_look`.
##
## A reader rather than a public field, and it exists because `BasinRoot` was
## reaching into `_year` directly. GDScript permits that and it is still a
## second place the view's state is known from.
func current_look() -> int:
    return _year


## ⚠ THE LABEL IS READ AND NEVER TYPED. Decision 973's ruling (c), in the
## manager's words, lives in `BasinView.basin_layer_label()`. A copy of that
## sentence here would be a second source that nothing compares, and the thing
## it would quietly stop saying is precisely the thing the owner must not be
## misled about: that the basin layer is the SAME at both looks.
func label() -> String:
    return BasinView.basin_layer_label()


## Map metres -> raster pixels -> `Vector2`. THE ONLY PLACE A `Vector2` IS MADE.
func _px(x: float, y: float) -> Vector2:
    var p := BasinView.m_to_pixel(x, y, raster_transform)
    if p.is_empty():
        return Vector2.ZERO
    return Vector2(float(p[0]), float(p[1]))


func _draw() -> void:
    if not problem.is_empty() or extents.is_empty():
        return
    # THE RADII IN DRAWN UNITS FOR THIS REDRAW'S ZOOM, computed once rather than
    # per row: 3,192 markers dividing the same two numbers would be the same two
    # divisions done 3,192 times, and one value is also one thing to read when a
    # marker comes out the wrong size.
    var marker := BasinView.drawn_for_screen_px(MARKER_SCREEN_PX, screen_zoom)
    var materiel_r := BasinView.drawn_for_screen_px(MARKER_SCREEN_PX * MATERIEL_SCALE,
            screen_zoom)
    var conveyance_w := BasinView.drawn_for_screen_px(CONVEYANCE_SCREEN_PX, screen_zoom)
    # (1) THE FOOTPRINTS, FAINT AND BENEATH EVERYTHING. The owner's choice: a
    # node is 10 to 50 km across, so a bare dot claims a precision the rows do
    # not have. Drawn first so the markers sit on top of them.
    for id in extents:
        var box := BasinView.footprint_m(extents[id], raster_transform)
        if box.is_empty():
            continue
        var a := _px(box[0], box[1])
        var b := _px(box[2], box[3])
        draw_rect(Rect2(a, b - a), Color(1, 1, 1, FOOTPRINT_ALPHA), true)
    # (2) THE CONVEYANCES, as segments between node centroids. Read ONLY from
    # the structures file, the one file where `edge` means a node pair.
    for entry in structures:
        var r: Dictionary = entry
        var e = r.get("edge", null)
        if typeof(e) != TYPE_ARRAY or (e as Array).size() != 2:
            continue
        var seg := BasinView.edge_segment(str((e as Array)[0]), str((e as Array)[1]),
                extents, raster_transform)
        if seg.is_empty():
            continue
        draw_line(_px(seg[0], seg[1]), _px(seg[2], seg[3]),
                Color(0.6, 0.6, 0.65, CONVEYANCE_ALPHA), conveyance_w)
    # (3) THE STRUCTURES, at their node anchors.
    #
    # ⚠⚠ SPREAD INSIDE THE NODE, AND THE POSITIONS ARE DRAWN AND NOT DATA.
    # `structures.jsonl` carries `node` and no `position` — measured against
    # `WarRows.STRUCTURE_FIELDS` and the artefact's own rows — so 1,827 rows
    # resolved to 523 points and 97.5% of them were painted on top of another.
    # The owner looked, could not resolve it, and chose (c): arrange them inside
    # the node's own cells so they can be told apart.
    #
    # **What the row asserts is the NODE.** Where inside it each structure sits
    # is this client's arrangement, stated as such in the legend, written
    # nowhere. The place is looked up BY KEY so that a per-year filter could
    # change which structures are drawn without moving any of them.
    for entry in structures:
        var r: Dictionary = entry
        var at: Array = structure_places.get(str(r.get("key", "")), [])
        if at.is_empty():
            continue
        # ⚠ A SQUARE, RULED BY THE OWNER: "draw structures as squares". Until now a
        # structure and an installation were the SAME 10 px dot in the SAME state
        # colours -- 2,369 marks of two kinds with nothing between them, because
        # colour was already spent on damage. Shape is the axis that was free.
        var c2 := _px(at[0], at[1])
        draw_rect(Rect2(c2.x - marker, c2.y - marker, marker * 2.0, marker * 2.0),
                state_colour(str(r.get("state", ""))), true)
    # (4) THE INSTALLATIONS, placed by their fraction inside the node, as
    # TRIANGLES at twice a structure's size -- the owner's ruling after seeing
    # squares and circles side by side: "making the less numerous one twice as
    # big and a triangle". Installations are 542 against 1,827 structures, so
    # they are the less numerous one.
    var tri := marker * INSTALLATION_SCALE
    for entry in installations:
        var r: Dictionary = entry
        if bool(r.get("holdout", false)):
            continue
        var at := _installation_point(r)
        if at.is_empty():
            continue
        var c3 := _px(at[0], at[1])
        draw_colored_polygon(PackedVector2Array([
                Vector2(c3.x, c3.y - tri),
                Vector2(c3.x - tri * 0.866, c3.y + tri * 0.5),
                Vector2(c3.x + tri * 0.866, c3.y + tri * 0.5)]),
                state_colour(str(r.get("state", ""))))
    # (4b) THE HOLDOUTS -- where people did not leave. Ten of them in the whole
    # basin, and the owner could not find them: "I can't see where the holdouts
    # are. can you make their symbol an 'X' and three times larger than the
    # circles and also a complete saturated blue color".
    #
    # ⚠ THEY ARE DRAWN LAST OF THE POINT MARKS, so nothing covers them. Ten
    # marks that a reader is hunting for must not be behind the 2,369 they are
    # not hunting for.
    var arm := marker * HOLDOUT_SCALE
    var stroke := BasinView.drawn_for_screen_px(HOLDOUT_STROKE_PX, screen_zoom)
    for entry in installations:
        var r: Dictionary = entry
        if not bool(r.get("holdout", false)):
            continue
        var at := _installation_point(r)
        if at.is_empty():
            continue
        var c4 := _px(at[0], at[1])
        var a1 := Vector2(c4.x - arm, c4.y - arm)
        var a2 := Vector2(c4.x + arm, c4.y + arm)
        var b1 := Vector2(c4.x - arm, c4.y + arm)
        var b2 := Vector2(c4.x + arm, c4.y - arm)
        # THE CASING FIRST, so the blue sits on top of its own dark edge.
        draw_line(a1, a2, HOLDOUT_CASING, stroke * HOLDOUT_CASING_SCALE)
        draw_line(b1, b2, HOLDOUT_CASING, stroke * HOLDOUT_CASING_SCALE)
        draw_line(a1, a2, HOLDOUT_COLOUR, stroke)
        draw_line(b1, b2, HOLDOUT_COLOUR, stroke)
    # (5) THE MATERIEL, same placement rule — but NOT the same fallback.
    #
    # ⚠ 27 OF THE 823 ROWS CARRY NO `position` AND ARE DRAWN NOWHERE. An
    # installation without one falls back to its node's centroid (section 4);
    # materiel does not. Measured: 796 rows carry a position, and the 823 resolve
    # to 480 distinct points.
    #
    # What changed is the REPORTING, not the drawing: the legend used to say "823
    # materiel rows" while this loop drew 796, and it now states drawn and
    # undrawn separately, from THIS list. A count that claims more than the
    # canvas holds is the same defect as implying a separation the data lacks.
    #
    # The fallback is still NOT added, and not because it would be hard: materiel
    # at a centroid is materiel drawn where its row does not claim it is. Whether
    # those 27 rows owe a position is a data question, filed for the humans lane,
    # and not a drawing decision to settle here.
    # ⚠ THE FAN RADIUS CLEARS THE HOST'S OWN MARK, and the host is not always the
    # same size: 34 of the 796 rows sit on a HOLDOUT, whose cross is 3x and
    # reaches `arm * sqrt(2)` at its corners, against a triangle's 2x. One radius
    # for both would either overlap the cross or strand the dots off the
    # triangles.
    var dot := MARKER_SCREEN_PX * MATERIEL_SCALE
    var fan_tri := BasinView.drawn_for_screen_px(BasinView.fan_radius_px(
            MARKER_SCREEN_PX * INSTALLATION_SCALE, dot, MATERIEL_FAN_GAP_PX), screen_zoom)
    var fan_x := BasinView.drawn_for_screen_px(BasinView.fan_radius_px(
            MARKER_SCREEN_PX * HOLDOUT_SCALE * sqrt(2.0), dot, MATERIEL_FAN_GAP_PX),
            screen_zoom)
    for entry in materiel_places:
        var place: Dictionary = entry
        var at: Array = place["at"]
        var fan: float = fan_x if bool(place["on_holdout"]) else fan_tri
        var off := BasinView.fan_offset(int(place["i"]), int(place["n"]), fan)
        var c5 := _px(at[0], at[1]) + Vector2(float(off[0]), float(off[1]))
        draw_circle(c5, materiel_r, MATERIEL_COLOUR)


func _installation_point(r: Dictionary) -> Array:
    var id := str(r.get("node", ""))
    if not extents.has(id):
        return []
    var pos = r.get("position", null)
    var at: Array = []
    if typeof(pos) == TYPE_ARRAY and (pos as Array).size() >= 2:
        at = BasinView.position_in_node(pos as Array, extents[id], raster_transform)
    if at.is_empty():
        at = BasinView.centroid_m(extents[id], raster_transform)
    return at


## How many of each mark the view currently holds, keyed as `MARKS` is.
##
## ⚠ THE KEY IS CHECKED AGAINST THIS, so a row in the legend that names a mark
## the view does not draw, or a layer drawn with no row naming it, is a gate
## failure rather than something the owner discovers by not recognising it.
func mark_counts() -> Dictionary:
    var conveyances := 0
    for entry in structures:
        var e = (entry as Dictionary).get("edge", null)
        if typeof(e) == TYPE_ARRAY and (e as Array).size() == 2:
            conveyances += 1
    var holdouts := 0
    for entry in installations:
        if bool((entry as Dictionary).get("holdout", false)):
            holdouts += 1
    # ⚠ THE INSTALLATION COUNT EXCLUDES HOLDOUTS, because they are no longer
    # drawn as installations. A key saying "542 triangles" over 532 triangles and
    # 10 crosses would be off by exactly the marks the owner said they could not
    # find.
    return {
        "footprint": extents.size(),
        "conveyance": conveyances,
        "structure": structures.size(),
        "installation": installations.size() - holdouts,
        "holdout": holdouts,
        "materiel": materiel_places.size(),
    }


## A state's colour, keyed by the state the CONTRACT names and not by a row.
##
## ⚠ THE FOUR COLOURS ARE THIS LANE'S CHOICE, not a ruling. What the states ARE
## is the contract's; what they look like is not, and it is named at the look as
## the owner's to change.
##
## PUBLIC because it is a pure function of a state name and the gate tests it
## with no window. A draw helper only a `_draw` can reach is a draw helper
## nothing checks, and what it maps is decision 973's crossing, not decoration.
##
## ⚠ The bridge is the contract's `row_to_state`, applied before this is called:
## the ROW is `burned` and its STATE is `ruined`, so a colour table keyed by row
## name finds nothing for the heaviest damage. `MassingFold.condition_for` and
## `WarFold.state_at` do that mapping; this takes the state.
func state_colour(state: String) -> Color:
    match state:
        "intact":
            return Color(0.55, 0.75, 0.55, 1.0)
        "damaged":
            return Color(0.90, 0.75, 0.35, 1.0)
        "ruined":
            return Color(0.80, 0.35, 0.30, 1.0)
        "cleared":
            return Color(0.45, 0.45, 0.50, 1.0)
        _:
            return Color(0.70, 0.30, 0.80, 1.0)
