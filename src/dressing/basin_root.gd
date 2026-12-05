class_name BasinRoot
extends Node2D

## THE SCENE THE OWNER OPENS FOR §25 backlog 826's look. Nothing but wiring.
##
## ⚠ IT BINDS ONLY WHEN IT IS THE SCENE BEING RUN, which is `main.gd`'s rule and
## was learned the expensive way at §25 backlog 813: a staged suite that loads
## every scene would otherwise pay the raster pass and the row reads for a view
## nobody is looking at, and would block at teardown. The gate exercises
## `BasinView` and `BasinNode` directly and never through a scene, so this guard
## costs the suite nothing and saves it everything.
##
## ⚠ AND THE LEGEND'S SENTENCE IS READ, NOT TYPED. The one thing the owner must
## not be misled about is that the basin layer is the SAME at both looks, which
## is the manager's ruling (c). Its words live in
## `BasinView.basin_layer_label()`; a copy here would be a second source that
## nothing compares, and what it would quietly stop saying is exactly that.
##
## ⚠⚠ THE FRAME IS DERIVED HERE AND TYPED NOWHERE. The first look came back
## "the resolution of the map is too small, I can't resolve the details", and the
## owner picked "Pan and zoom" and "Full screen / bigger window". The scene file
## used to carry a typed `zoom = Vector2(0.45, 0.45)` and a typed camera
## position; both are GONE, because a typed frame is a second source that no
## window shape agrees with twice. The window is read from the display, the fit
## comes from the measured extents, and the numbers the owner's own machine
## produced are printed into the legend rather than guessed at in a comment.

## Which look opens first. The year itself is NOT typed — this is an index into
## the declared pair, which `WarRows` derives from `t_war`.
const OPENS_AT_FIRST_LOOK := 0

## ⚠⚠ THE CONTROLS AND THEIR LEGEND BOTH LIVE IN `BasinView` NOW, AND THE REASON
## IS A DEFECT THAT COST THE OWNER TWO LOOKS. This file used to carry a
## `WHEEL_STEP`, a hand-written `GESTURES` string reading "drag = pan · wheel =
## zoom · 0 = the whole basin", and a handler that bound a wheel and a left-drag.
## **The owner has no mouse.** The legend promised a wheel to someone who had
## none, and nothing on their trackpad or keyboard could zoom at all.
##
## So the mapping is `BasinView.action_for`, the legend is
## `BasinView.controls_label()` generated from the same table, and this file only
## dispatches. The one thing that stays here is the comment explaining why: a
## legend written beside its handler was supposed to make drift visible, and it
## did not, because both were mine and both were wrong together.

## ⚠⚠ THE LEGEND LIVES UNDER A `CanvasLayer`, AND THAT IS A FIX, NOT A TIDY-UP.
## A `Label` parented to this `Node2D` is in the camera's own canvas, so it is
## translated and scaled by the camera like everything else. At the typed zoom of
## 0.45 it happened to sit near the top-left of the screen and looked fine — and
## **the first pan or wheel notch would have taken it off the screen entirely**,
## with the gestures, the counts, the label and the m/px on it. A `CanvasLayer`
## with `follow_viewport_enabled` false is not governed by the camera, which is
## the mechanism rather than the hope.
##
## ⚠ AND THE PATH IS A CONSTANT BECAUSE LOSING THE LEGEND FAILS NOTHING. `_say`
## tolerates a null legend by design (it still prints), so a reparented or renamed
## label would leave the view silent with every check green. The gate reads this
## constant against where the Label actually sits in the scene.
const LEGEND_PATH := "Hud/Legend"

var _plan: BasinNode = null
var _legend: Label = null
var _camera: Camera2D = null

## The drawn-space box of every node, from `BasinView.bbox_px`. The frame's
## single source: the fit, both clamps and the reset all read it.
var _bbox: Array = []

## The live zoom, kept beside the camera's own so that no arithmetic has to read
## a `Vector2` back out of a float32 property to know what it just set.
var _zoom: float = 0.0

var _view_w: float = 0.0
var _view_h: float = 0.0

## What the display read actually found, for the legend. Empty until it runs.
var _found: String = ""

## Which input event classes have been seen, so each is reported once.
var _seen_events: Dictionary = {}


func _ready() -> void:
    _plan = get_node_or_null("Plan") as BasinNode
    _legend = get_node_or_null(LEGEND_PATH) as Label
    # ⚠ THE LEGEND MUST NOT EAT A DRAG. `Label` should default to
    # MOUSE_FILTER_IGNORE, and its rect now covers 1180 x 148 of the view's top
    # left -- the first place a hand lands. Set rather than assumed, because the
    # last thing I assumed about input cost two looks.
    if _legend != null:
        _legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _camera = get_node_or_null("Camera") as Camera2D
    if get_tree().current_scene != self:
        # Loaded as a dependency rather than run: bind nothing.
        if _legend != null:
            _legend.text = "not the running scene; the basin is not bound"
        return
    if _plan == null:
        push_error("basin: the Plan node is missing, so there is nothing to draw on")
        return
    if _camera == null:
        push_error("basin: the Camera node is missing, so no frame can be derived")
        return
    # THE WINDOW FIRST, so the raster pass below runs behind a window that is
    # already the right size and the viewport read after it is the real one.
    _size_the_window()
    _plan.bind_basin()
    if not _plan.problem.is_empty():
        _say("the basin cannot be drawn: %s" % _plan.problem)
        return
    var years := _plan.declared_years()
    if years.is_empty():
        _say("the basin's declared looks are unknown, so no year can be shown")
        return
    # THE FRAME, DERIVED: the box from the extents, the viewport from the engine,
    # the zoom from the two of them.
    _bbox = BasinView.bbox_px(_plan.extents)
    if _bbox.size() < 4:
        _say("the basin's nodes have no measurable extent, so no frame can be derived")
        return
    _read_viewport()
    reset_view()
    # ⚠ AND IT FOLLOWS THE WINDOW AFTERWARDS. Without this, a window the owner
    # resizes keeps the fit derived for the old viewport: the basin is drawn at
    # the wrong scale and the camera clamp holds it against a boundary that is no
    # longer there. The handler re-derives through the same setter, so the guarded
    # path stays the only path.
    get_viewport().size_changed.connect(_on_viewport_resized)
    _plan.set_look(years[OPENS_AT_FIRST_LOOK])
    _say_bound(years[OPENS_AT_FIRST_LOOK], years)


## Open at the display's size rather than at the project's 1152 x 648.
##
## ⚠ THE SIZE IS NOT IN `project.godot` AND MUST NOT BE. That file's own comment
## says it is minimal by intent and that the engine strips every comment when it
## rewrites it, so a window size placed there is a decision stored in the one
## file that cannot keep the reason for it. Here it is a reading of the display
## the owner is actually using, and what it found goes in the legend.
func _size_the_window() -> void:
    var screen := DisplayServer.screen_get_usable_rect(
            DisplayServer.window_get_current_screen())
    var want := BasinView.window_size_for(screen.size.x, screen.size.y)
    if want.size() < 2:
        _found = "the display could not be measured, so the window is the project's default"
        return
    var size := Vector2i(int(want[0]), int(want[1]))
    DisplayServer.window_set_size(size)
    DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)
    _found = "display %d x %d, window %d x %d" % [screen.size.x, screen.size.y,
            size.x, size.y]


## The viewport the camera actually projects into.
##
## ⚠ THE VIEWPORT AND NOT THE WINDOW, even though `stretch/mode` is `disabled`
## and they are equal. The fit is only correct for the surface being drawn on; if
## a later window ever turns stretching on, reading the window here would derive
## a fit for a surface that is then scaled again, and the error would look like a
## basin that is simply the wrong size.
func _read_viewport() -> void:
    var r := get_viewport_rect()
    _view_w = r.size.x
    _view_h = r.size.y


func _on_viewport_resized() -> void:
    _read_viewport()
    # Through the setter, which re-clamps: a viewport that grew raises the fit,
    # and a zoom below the new fit is pulled up to it rather than leaving a
    # margin the owner would read as the view being broken again.
    _set_zoom(_zoom)


## Back to the whole basin, which is what `0` does.
func reset_view() -> void:
    if _bbox.size() < 4:
        return
    _set_zoom(BasinView.fit_zoom(_view_w, _view_h, _bbox))
    _set_camera(Vector2((float(_bbox[0]) + float(_bbox[2])) * 0.5,
            (float(_bbox[1]) + float(_bbox[3])) * 0.5))


## ⚠⚠ THE ONLY PLACE THE CAMERA'S ZOOM IS WRITTEN, AND THE GATE ENFORCES THAT.
##
## `_draw` is not re-run when a camera's zoom changes. With marker radii computed
## as `screen_px / zoom`, a zoom written without a redraw leaves every marker at
## its PREVIOUS radius — correct arithmetic, stale canvas, and **no headless test
## can see it because no headless test draws**. That is the class of fault which
## reaches a look instead of a gate, and this window has already produced one of
## those: a view that could not open at all passed 13,626 checks.
##
## So the remedy is not this comment. The remedy is that there is no second path:
## the clamp and the `queue_redraw()` are here, and a test reads every `.gd` file
## under `src/` and fails if the camera's zoom is assigned anywhere else — with a
## planted assignment in a synthetic string proving the matcher can see one. What
## that converts is the failure mode: a zoom path that skips the redraw becomes a
## gate failure rather than something the owner notices for me.
func _set_zoom(z: float) -> void:
    if _camera == null:
        return
    var clamped := BasinView.clamp_zoom(z, _view_w, _view_h, _bbox)
    if clamped <= 0.0:
        # The frame is not derivable, so no zoom is written at all. An
        # unmeasurable basin leaves the camera alone rather than taking it
        # somewhere arithmetic nobody can check put it.
        return
    _zoom = clamped
    _camera.zoom = Vector2(clamped, clamped)
    if _plan != null:
        _plan.screen_zoom = clamped
        _plan.queue_redraw()
    # AND THE CAMERA IS RE-CLAMPED, because zooming OUT widens the view and can
    # strand a legal position against a boundary that has moved.
    _set_camera(_camera.position)


## The camera's centre, in drawn pixels, clamped so the basin stays on screen.
func _set_camera(at: Vector2) -> void:
    if _camera == null:
        return
    var c := BasinView.clamp_camera_px(at.x, at.y, _zoom, _view_w, _view_h, _bbox)
    if c.is_empty():
        return
    _camera.position = Vector2(float(c[0]), float(c[1]))


func _unhandled_input(event: InputEvent) -> void:
    # The viewport's short side goes in so an arrow key pans a TENTH OF THE VIEW
    # rather than a typed number of pixels -- the same proportion in any window.
    var act := BasinView.action_for(event, minf(_view_w, _view_h))
    # ⚠ LOGGED BEFORE THE GUARD AND BEFORE THE MATCH, INCLUDING EVENTS THAT MAP
    # TO NOTHING. Those are the ones worth seeing: if this trackpad sends
    # something other than the pan and magnify gestures I expect, the log names
    # it and the next fix comes from data rather than from my model of macOS.
    # The previous two looks produced an impression where a counter would have
    # produced a cause.
    _note_event(event, act)
    if _camera == null or _bbox.size() < 4:
        return
    match str(act["kind"]):
        "zoom":
            # A1: EVERY ZOOM SOURCE GOES THROUGH THE ONE SETTER. A key zoom
            # anchors at the view's centre, which is the same call with the
            # centre as its point -- so there is no second zoom path to guard.
            var at := Vector2(_view_w, _view_h) * 0.5
            if bool(act["at_cursor"]):
                at = Vector2(float(act["x"]), float(act["y"]))
            _zoom_at(at, float(act["factor"]))
        "pan":
            # The division by the zoom is what makes a gesture cover the same
            # GROUND per screen pixel at every scale.
            _set_camera(_camera.position
                    - Vector2(float(act["dx"]), float(act["dy"])) / _zoom)
        "reset":
            reset_view()


## Print each event class the first time it arrives, with what it mapped to.
##
## ⚠ ONCE PER CLASS, so a stream of mouse motion cannot flood the log, and
## deliberately including the classes that map to nothing.
func _note_event(event: InputEvent, act: Dictionary) -> void:
    if event == null:
        return
    var cls := event.get_class()
    if _seen_events.has(cls):
        return
    _seen_events[cls] = true
    var kind := str(act["kind"])
    print("basin input: first %s -> %s" % [cls, kind if kind != "" else "(nothing)"])


## Zoom about the cursor, so the ground under it stays under it.
##
## Zooming about the screen's centre instead would be the obvious version and
## would fight the owner at every notch: the thing they are leaning towards
## slides away as the view closes in, and they would have to pan after each
## notch to get it back.
func _zoom_at(screen_pos: Vector2, factor: float) -> void:
    var before := _zoom
    var was := _camera.position
    _set_zoom(before * factor)
    if _zoom == before or before <= 0.0:
        return
    var off := screen_pos - Vector2(_view_w, _view_h) * 0.5
    _set_camera(was + off / before - off / _zoom)


func _say(what: String) -> void:
    if _legend != null:
        _legend.text = what
        # ⚠⚠ THE RECT FOLLOWS THE TEXT, BECAUSE THE TEXT GREW AND THE RECT DID
        # NOT. The legend was sized for eight lines three builds ago; the key
        # took it to fifteen, and the owner's verdict was "the legend is
        # overflowing". `clip_text` is false so nothing was lost, but it drew
        # past its box over the top-left of the map.
        #
        # Sizing it from `get_minimum_size()` is the fix that cannot go stale:
        # a number chosen for today's line count is a number to forget the next
        # time a line is added, and I have now forgotten it once.
        var want := _legend.get_minimum_size()
        _legend.offset_right = _legend.offset_left + maxf(want.x, 600.0)
        _legend.offset_bottom = _legend.offset_top + want.y
    print("basin: %s" % what)


func _say_bound(year: int, years: Array[int]) -> void:
    var lines := PackedStringArray()
    lines.append("%d  (the declared looks are %s)" % [year, str(years)])
    # The label, READ from the arithmetic layer.
    lines.append(_plan.label())
    # ⚠ THE COUNTS SAY WHAT IS DRAWN, NOT WHAT WAS READ. The materiel line used
    # to report every row while the canvas drew only the ones with a `position`.
    var drawn_mat: int = _plan.materiel_places.size()
    var undrawn_mat: int = _plan.materiel.size() - drawn_mat
    lines.append("%d nodes, %d structures, %d installations, %d materiel drawn"
            % [_plan.extents.size(), _plan.structures.size(),
                    _plan.installations.size(), drawn_mat]
            + ("; %d carry no position and are not drawn" % undrawn_mat
                    if undrawn_mat > 0 else ""))
    # ⚠⚠ THE SPREAD'S LABEL, AND IT MUST SAY "NOT DATA" PLAINLY. Structures carry
    # a node and no position, so until the owner chose (c) a node's structures
    # were ONE point however many rows -- 1,827 at 523 points, which is what they
    # could not resolve. They are now arranged inside the node's own cells so they
    # can be told apart, and **that arrangement is this client's, not the rows'**.
    # A reader who mistook it for a position would be reading a 2,618 km2 claim as
    # a street address, which no accuracy elsewhere in this view would repair.
    var stack := BasinView.stacking(_plan.structures, "node")
    lines.append("structures are spread inside their node's own area so they can be told "
            + "apart; where each sits within it is DRAWN, NOT DATA")
    # ⚠ THE SEPARATION IS THE TIGHTEST NODE'S, NOT THE DENSEST ONE'S (A2), and
    # the figure that matters to a reader is the ZOOM at which two markers stop
    # touching -- which is above the fit, so the whole-basin view stays merged and
    # the legend says both numbers rather than implying the spread fixed it.
    var min_d := float(_plan.spread.get("min_d", 0.0))
    lines.append(("%d structures over %d nodes, %d at the densest; the tightest node parts "
            + "them by %d km, so they separate at zoom %.1f and the whole basin sits at "
            + "%.2f")
            % [int(stack["rows"]), int(stack["points"]), int(stack["worst"]), int(min_d),
                    BasinView.zoom_to_separate(min_d, BasinNode.MARKER_SCREEN_PX), _zoom])
    lines.append("the two dressed settlements are shown as node markers only; "
            + "their tiles are the city view's")
    # ⚠⚠ THE KEY. The owner looked at this basin and could not tell what the
    # marks were -- "I'm not sure if I'm seeing structures" -- because the legend
    # reported counts and never said what a mark IS. Generated from
    # `BasinNode.MARKS` and the view's own counts, so a mark cannot be described
    # here and drawn differently there.
    var counts := _plan.mark_counts()
    for kind in BasinNode.MARKS:
        lines.append("    %s  (%d)" % [str(BasinNode.MARKS[kind]), int(counts.get(kind, 0))])
    # AND THE COLOURS, read from the same function that draws them, with the
    # state names from the contract rather than typed here.
    lines.append("    colour is the state: %s" % _state_colours_line())
    # ⚠ THE SCALE IS STATED IN METRES PER SCREEN PIXEL, which is the unit the
    # owner's complaint was in. Both numbers are measured on the machine the look
    # happens on: the first is this display's fit, the second the closest the
    # zoom goes, and neither is a number from a plan.
    lines.append("%s · the whole basin at %d m per screen pixel, down to %d m at the "
            % [_found, int(round(BasinView.metres_per_screen_px(_zoom))),
                    int(round(BasinView.metres_per_screen_px(BasinView.MAX_ZOOM)))]
            + "closest zoom")
    # ⚠⚠ THE DISPLAY'S OWN NUMBERS, PRINTED BECAUSE A MARKER'S SIZE IS IN
    # FRAMEBUFFER PIXELS AND NOBODY IN THIS LANE HAS EVER READ THE SCALE.
    # `screen_get_usable_rect` returned PHYSICAL pixels at the last look, so
    # `MARKER_SCREEN_PX` is framebuffer pixels — which on a Retina panel is about
    # half the size a reader expects, and may be most of "I couldn't resolve it".
    # The ruled follow-up is to convert sizes through the scale; it is NOT done
    # here, because dividing by a number nobody has printed is how a 27% error
    # gets built in silently on a SCALED Retina mode, where the backing factor
    # (likely 2.0) is not the ratio the eye sees (3024/1920 = 1.575).
    #
    # ⚠ THE pt AND mm BELOW ARE DERIVED FROM THE PRINTED FIGURES, NOT MEASURED.
    # They are arithmetic on whatever the engine just reported, and they are
    # labelled so because the whole reason this line exists is that an unread
    # number was about to be trusted.
    lines.append(_display_scale_line())
    lines.append(BasinView.controls_label())
    _say("\n".join(lines))


## Switch looks. Wired to nothing yet: the owner's step is to LOOK, and what the
## controls should be is part of what their eye decides (§25 backlog 826's row
## closes on an `[OWNER RULING]` recording the look).
func show_other_look() -> void:
    if _plan == null:
        return
    var years := _plan.declared_years()
    if years.size() < 2:
        return
    var next: int = years[1] if _plan.current_look() == years[0] else years[0]
    _plan.set_look(next)
    _say_bound(next, years)


## What the display reports, and what the marker size comes to under it.
##
## Read at the moment it is printed, never carried from a plan: see the line this
## replaces in `basin_view.gd`'s frame section, where a number quoted from a plan
## missed by 13% and a number guessed from an API missed by 80%.
func _display_scale_line() -> String:
    var i := DisplayServer.window_get_current_screen()
    var scale := DisplayServer.screen_get_scale(i)
    var size := DisplayServer.screen_get_size(i)
    var dpi := DisplayServer.screen_get_dpi(i)
    var across := 2.0 * BasinNode.MARKER_SCREEN_PX
    var pt := across / scale if scale > 0.0 else 0.0
    var mm := across / float(dpi) * 25.4 if dpi > 0 else 0.0
    return ("scale %.2f, screen %d x %d, %d dpi · a marker is %.1f px across, "
            + "which these figures imply is %.1f pt / %.2f mm (derived, not measured)") \
            % [scale, size.x, size.y, dpi, across, pt, mm]


## The state colours, named and read from the drawing layer.
##
## ⚠ THE NAMES COME FROM THE CONTRACT AND THE COLOURS FROM `state_colour`, so
## neither is typed here. A key that named its own states would drift from the
## catalogue the moment one changed, and what it would quietly stop saying is
## which state a reader is looking at.
func _state_colours_line() -> String:
    var parts := PackedStringArray()
    var c := CatalogueContract.load_from()
    var rows: Array = []
    for name in c.types:
        rows.append({"type": name,
                "damage_states": (c.types[name] as Dictionary)["damage_states"]})
    for state in WarFold.severity_order(rows):
        parts.append("%s %s" % [str(state), _plan.state_colour(str(state)).to_html(false)])
    parts.append("holdout %s" % BasinNode.HOLDOUT_COLOUR.to_html(false))
    parts.append("a state this client does not know %s"
            % _plan.state_colour("zz_not_a_state").to_html(false))
    return ", ".join(parts)
