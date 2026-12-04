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
const WAR_DIR := "res://assets/war/91e847f256c9cfb7/"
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
## live zoom in `_draw`, so a marker is the same size at every zoom. The interim
## values are today's on-screen sizes at the first look's fit zoom of 0.45:
## 2.5 x 0.45 = 1.125 and 4.5 x 0.45 = 2.025, i.e. 2.25 px and 4.05 px across.
## The owner declined "larger markers", so the size is PRESERVED rather than
## chosen again; `BasinView.drawn_for_screen_px` carries the consequence.
const MARKER_SCREEN_PX := 1.125
const DRESSED_MARKER_SCREEN_PX := 2.025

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
## 0.45 is today's on-screen width preserved, by the same rule as the marker
## radii and for the same reason: the owner ruled neither, so the interim keeps
## what they saw rather than choosing for them. It is now one number in one
## place, named for its unit.
const CONVEYANCE_SCREEN_PX := 0.45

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
    var materiel_r := BasinView.drawn_for_screen_px(MARKER_SCREEN_PX * 0.6,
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
                Color(0.6, 0.6, 0.65, 0.5), conveyance_w)
    # (3) THE STRUCTURES, at their node anchors.
    for entry in structures:
        var r: Dictionary = entry
        var id := str(r.get("node", ""))
        if not extents.has(id):
            continue
        var c := BasinView.centroid_m(extents[id], raster_transform)
        if c.is_empty():
            continue
        draw_circle(_px(c[0], c[1]), marker, state_colour(str(r.get("state", ""))))
    # (4) THE INSTALLATIONS, placed by their fraction inside the node.
    for entry in installations:
        var r: Dictionary = entry
        var id := str(r.get("node", ""))
        if not extents.has(id):
            continue
        var pos = r.get("position", null)
        var at: Array = []
        if typeof(pos) == TYPE_ARRAY and (pos as Array).size() >= 2:
            at = BasinView.position_in_node(pos as Array, extents[id], raster_transform)
        if at.is_empty():
            at = BasinView.centroid_m(extents[id], raster_transform)
        if at.is_empty():
            continue
        var col := state_colour(str(r.get("state", "")))
        if bool(r.get("holdout", false)):
            col = Color(1.0, 0.85, 0.2, 1.0)
        draw_circle(_px(at[0], at[1]), marker, col)
    # (5) THE MATERIEL, same placement rule.
    for entry in materiel:
        var r: Dictionary = entry
        var id := str(r.get("node", ""))
        if not extents.has(id):
            continue
        var pos = r.get("position", null)
        var at: Array = []
        if typeof(pos) == TYPE_ARRAY and (pos as Array).size() >= 2:
            at = BasinView.position_in_node(pos as Array, extents[id], raster_transform)
        if at.is_empty():
            continue
        draw_circle(_px(at[0], at[1]), materiel_r,
                Color(0.5, 0.45, 0.4, 0.8))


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
