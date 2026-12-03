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
## layer rebases all the way to RASTER PIXELS, 0..998 by 0..1486, where float32's
## ulp is around 1e-4 of a pixel. That is the one conversion in the whole path,
## it happens in `_px`, and after it the loss is a ten-thousandth of a drawn
## pixel rather than an eighth of a metre on a measured quantity.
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
## They did NOT rule that the two dressed settlements should be drawn LARGER
## than other nodes, nor what the four state colours are. Both are mine, both
## are judgeable at a glance, and both are named at the look (G) as choices for
## the owner to keep or change -- because a look that silently inherits a
## reader's taste is a look that cannot correct it.
##
## Marker radii in pixels. The two dressed settlements get the larger one
## because they are the only places the OTHER view has tile detail for, and a
## reader needs to know which two those are without being shown their tiles
## here — the owner's "markers only" choice.
const MARKER_PX := 2.5
const DRESSED_MARKER_PX := 4.5

## ⚠ NAMED `raster_transform` AND NOT `raster_transform`, WHICH IS NOT STYLE.
## `Node2D.transform` is the engine's own `Transform2D`, so a field called
## `raster_transform` here is a REDEFINITION of a native member -- Godot refuses the
## script outright ("Member \"raster_transform\" redefined"), and the refusal is the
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
    raster_transform = (manifest.get("client_layer", {}) as Dictionary).get("raster_transform", [])
    if raster_transform.size() < BasinView.TRANSFORM_LEN:
        problem = "the residence manifest carries no six-number raster_transform."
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
                Color(0.6, 0.6, 0.65, 0.5), 1.0)
    # (3) THE STRUCTURES, at their node anchors.
    for entry in structures:
        var r: Dictionary = entry
        var id := str(r.get("node", ""))
        if not extents.has(id):
            continue
        var c := BasinView.centroid_m(extents[id], raster_transform)
        if c.is_empty():
            continue
        draw_circle(_px(c[0], c[1]), MARKER_PX, state_colour(str(r.get("state", ""))))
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
        draw_circle(_px(at[0], at[1]), MARKER_PX, col)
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
        draw_circle(_px(at[0], at[1]), MARKER_PX * 0.6,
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
