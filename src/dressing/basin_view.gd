class_name BasinView
extends RefCounted

## THE BASIN PLAN VIEW'S ARITHMETIC — §25 backlog 826, ruled by owner ruling 2277
## (the theatre), decision 973 (what crosses) and the manager's split of
## 2026-12-03: this class AGGREGATES, `ResidenceLayer` DECODES.
##
## Nothing here draws, allocates a node, or touches a scene, so the gate can
## exercise all of it with no window — the constraint `city_view.gd` is built
## under and for the same reason.
##
## ⚠⚠ EVERY MAP COORDINATE HERE IS float64 AND NEVER `Vector2`, AND THAT IS NOT
## FASTIDIOUSNESS. The basin's transform puts x0 at −1,809,292.9365744274 m.
## Godot's `Vector2` is float32, whose ulp at 1.8 × 10⁶ is **0.125 m** — so a
## centroid routed through a `Vector2` is quantised to an eighth of a metre
## before anything draws it, and two nodes 0.1 m apart become the same point.
## §25 backlog 813 found exactly this at 1.8 × 10⁶ m against a 0.0198 m lattice
## step, and the lesson is this lane's most expensive. So positions are
## `Array[float]` pairs (float64 in GDScript) up to the drawing boundary, and
## the conversion to `Vector2` happens THERE, once, where the loss is a drawn
## pixel rather than a measured quantity.
##
## ⚠ AND NO CENTROID IS COMMITTED. The pass below is cheap and derived; a
## committed table of 1,154 centroids would be a second source that nothing
## compares against the raster it came from.

## The transform's six numbers, as `residence_overview.json` carries them:
## `[sx, 0, x0, 0, sy, y0]`, with **sy negative** because the raster's rows run
## north to south. Read from the manifest and never reconstructed — the
## artefact's own note says two independently derived grids agree until one
## changes a rounding rule, and the failure is every field one pixel out
## against its own terrain.
const TRANSFORM_LEN := 6


## A pixel's CENTRE in map metres, as `[x, y]` float64.
##
## The `+ 0.5` is the pixel's centre rather than its corner. At 1 km pixels that
## is a 500 m difference, so it is not a rounding detail: a corner reading would
## put every node half a kilometre north-west of itself.
static func pixel_centre_m(col: float, row: float, transform: Array) -> Array:
    if transform.size() < TRANSFORM_LEN:
        return []
    var sx := float(transform[0])
    var x0 := float(transform[2])
    var sy := float(transform[4])
    var y0 := float(transform[5])
    return [x0 + sx * (col + 0.5), y0 + sy * (row + 0.5)]


## Map metres back to a fractional pixel, the inverse of `pixel_centre_m`.
##
## Exists so the round-trip is testable rather than assumed. A transform that
## does not invert is a transform read wrongly, and the gate asserts the trip.
static func m_to_pixel(x: float, y: float, transform: Array) -> Array:
    if transform.size() < TRANSFORM_LEN:
        return []
    var sx := float(transform[0])
    var x0 := float(transform[2])
    var sy := float(transform[4])
    var y0 := float(transform[5])
    if sx == 0.0 or sy == 0.0:
        return []
    return [(x - x0) / sx - 0.5, (y - y0) / sy - 0.5]


## ONE PASS over the raster: every node's pixel count, centroid and bounding box.
##
## Returns `node id -> {n, sum_col, sum_row, min_col, min_row, max_col, max_row}`
## in PIXEL space. Metres come later, from `centroid_m` and `footprint_m`, so
## that a caller measuring the pass cannot accidentally measure the projection
## too.
##
## ⚠ IT READS `node_index_at`, THE BAND-INDEPENDENT READER, AND MUST. Routed
## through `key_at`/`huc10_at` instead it would silently drop the 325 band-0
## pixels — 193 nodes, worst centroid shift 152.5 m, and not one node lost
## entirely, so nothing would fail. That is why the reader exists and why the
## gate controls this against a hand-computed centroid for such a node.
static func extents(layer: ResidenceLayer) -> Dictionary:
    var out := {}
    if layer == null or not layer.is_loaded():
        return out
    for row in layer.height:
        for col in layer.width:
            var n := layer.node_index_at(col, row)
            if n == 0:
                continue
            var id: String = layer.node_of_index.get(n, "")
            if id == "":
                continue
            if not out.has(id):
                out[id] = {"n": 0, "sum_col": 0, "sum_row": 0,
                        "min_col": col, "min_row": row, "max_col": col, "max_row": row}
            var e: Dictionary = out[id]
            e["n"] = int(e["n"]) + 1
            e["sum_col"] = int(e["sum_col"]) + col
            e["sum_row"] = int(e["sum_row"]) + row
            e["min_col"] = mini(int(e["min_col"]), col)
            e["min_row"] = mini(int(e["min_row"]), row)
            e["max_col"] = maxi(int(e["max_col"]), col)
            e["max_row"] = maxi(int(e["max_row"]), row)
    return out


## A node's centroid in map metres, `[x, y]` float64; `[]` when unknown.
static func centroid_m(extent: Dictionary, transform: Array) -> Array:
    var n := int(extent.get("n", 0))
    if n <= 0:
        return []
    return pixel_centre_m(float(extent["sum_col"]) / float(n),
            float(extent["sum_row"]) / float(n), transform)


## A node's footprint in map metres as `[x_min, y_min, x_max, y_max]` float64.
##
## ⚠ THE OWNER CHOSE THE FOOTPRINT OVER A BARE MARKER (2026-12-03), and the
## reason is a measurement: node extents run 104 to 2,618 one-kilometre pixels,
## median 607, so a node is roughly 10 to 50 km across. A dot says "here" and is
## wrong by up to about 25 km; the footprint drawn faintly beneath the marker
## says "somewhere in here", which is what the rows actually assert — 136
## installations have no geometry but their node.
##
## The corners are the OUTER edges of the extreme pixels, not their centres, so
## the box covers the ground the node covers.
static func footprint_m(extent: Dictionary, transform: Array) -> Array:
    if extent.is_empty() or transform.size() < TRANSFORM_LEN:
        return []
    var lo := pixel_centre_m(float(extent["min_col"]) - 0.5,
            float(extent["min_row"]) - 0.5, transform)
    var hi := pixel_centre_m(float(extent["max_col"]) + 0.5,
            float(extent["max_row"]) + 0.5, transform)
    if lo.is_empty() or hi.is_empty():
        return []
    return [minf(lo[0], hi[0]), minf(lo[1], hi[1]),
            maxf(lo[0], hi[0]), maxf(lo[1], hi[1])]


## A row's `position` placed inside its node, `[x, y]` float64 in map metres.
##
## ⚠ `position` IS A FRACTION PAIR IN [0,1]², NOT A COORDINATE. Both components
## locate the thing WITHIN its node. Read as metres they would put every
## installation within a metre of the basin's origin, which is in another state
## entirely — so this function exists to make the interpretation one place
## instead of a habit at each call site.
##
## Out-of-range components are CLAMPED rather than refused: a fraction slightly
## outside [0,1] is a generator's rounding, not a broken row, and refusing the
## row would lose a real installation over a thousandth.
static func position_in_node(position: Array, extent: Dictionary,
        transform: Array) -> Array:
    var box := footprint_m(extent, transform)
    if box.is_empty() or position.size() < 2:
        return []
    var fx := clampf(float(position[0]), 0.0, 1.0)
    var fy := clampf(float(position[1]), 0.0, 1.0)
    return [box[0] + (box[2] - box[0]) * fx, box[1] + (box[3] - box[1]) * fy]


## A conveyance as a segment between two nodes' centroids, `[x0, y0, x1, y1]`.
##
## ⚠ THE PAIR COMES FROM `structures.jsonl`'s `edge` AND ONLY FROM THERE. In the
## installation and materiel files the same field name holds a `sha256:`
## STRUCTURE KEY instead, which resolves INTO that file and then yields the pair.
## One name, two types, across three sibling files; every reference resolves, so
## nothing is broken and nothing is normalised here — the naming is filed as a
## reader hazard for a magisteria lane.
static func edge_segment(node_a: String, node_b: String, extents_by_id: Dictionary,
        transform: Array) -> Array:
    if not extents_by_id.has(node_a) or not extents_by_id.has(node_b):
        return []
    var a := centroid_m(extents_by_id[node_a], transform)
    var b := centroid_m(extents_by_id[node_b], transform)
    if a.is_empty() or b.is_empty():
        return []
    return [a[0], a[1], b[0], b[1]]


## What the view says about its own two looks.
##
## ⚠ THE BASIN LAYER IS IDENTICAL AT BOTH DECLARED YEARS and the view must say
## so. Measured: `structures`, `installations` and `materiel` carry no
## `calendar_year` at all — every row is dated `t_war` — and decision 2169's
## clocks write tile rows INSIDE A DRESSING only, so nothing decays a basin
## structure and the era is the same at both years. Two identical plans labelled
## forty years apart would imply forty years in which nothing happened anywhere,
## which is the opposite of what the rows say. The manager ruled the label; this
## is where its words live, so the scene cannot drift from them.
## ⚠ ONE UNBROKEN LITERAL, ON ONE LINE, AND THE LINE LENGTH IS THE POINT.
## It was written wrapped -- a string, a newline, a `+`, another string -- and
## gate 46 FAILED on it: the assembled sentence does not appear contiguously in
## this file, so the gate's "it has exactly one source" search found ZERO
## carriers and said so. The test was right and the source was wrong. A claim
## about where a sentence lives can only be checked if the sentence is somewhere
## to be found, and concatenation puts it nowhere. 23 lines under `src/` already
## exceed 100 characters and the longest is 148, so one long line is the cheap
## half of this fix.
static func basin_layer_label() -> String:
    return "the basin layer shows the war's year; the aftermath acts inside the two dressings only"


# --------------------------------------------------------------------------
# THE FRAME: WHAT IS VISIBLE, AT WHAT SCALE, AND HOW BIG THE WINDOW IS
#
# The owner's picks of 2026-12-03, in their own labels: "Pan and zoom
# (Recommended)" and "Full screen / bigger window", after the first look at
# the basin plan returned "the resolution of the map is too small, I can't
# resolve the details". The manager's mechanism rulings 2252: the fit is
# DERIVED from the measured extents and the live viewport and never typed, the
# window follows the display, and marker sizes are screen pixels.
#
# ⚠⚠ A BIGGER WINDOW ON ITS OWN GIVES NO MORE DETAIL, AND THAT IS WHY THESE
# TWO CHANGES ARE ONE. `project.godot` sets `stretch/mode` to `disabled`, so
# the root viewport is resized to the window rather than scaled to it: a larger
# window shows MORE AREA at the same scale. Enlarging the window alone would
# have grown the 703 px of empty margin instead of closing it. The detail comes
# from re-deriving the zoom for the new viewport, which is what `fit_zoom`
# below is for, and the owner — who picked the bigger window expecting detail —
# would have been right to expect it only because the fit was ruled with it.
#
# Nothing here draws, allocates a node, reads a window or makes a `Vector2`.
# The display read and the camera writes live in `basin_root.gd`, one layer up,
# so every rule below is exercisable by a gate that opens no window.
# --------------------------------------------------------------------------

## One drawn unit is one raster pixel is one kilometre of ground.
##
## `BasinNode._px` rebases metres to RASTER PIXELS before anything becomes a
## `Vector2`, so the drawing space is the 1 km residence grid and a Camera2D
## `zoom` of 1.0 puts one kilometre on one screen pixel. That is the whole
## reason m/px can be stated as a division: **m/px = 1000 / zoom**.
const METRES_PER_DRAWN_UNIT := 1000.0

## The closest the view can be taken, as a `zoom`, which is 125 m per screen
## pixel.
##
## ⚠ IT IS A MAXIMUM BECAUSE OF THE DATA, NOT BECAUSE OF TASTE. At zoom 8 a
## median node footprint (607 pixels, ~35 drawn units across) is about 280 px
## wide and the installations sitting at distinct `position` fractions inside
## one node separate cleanly. Past that there is nothing further to resolve:
## the footprints are quantised to the 1 km raster they are derived from, so
## more magnification enlarges a block without adding information. The
## blockiness is honest — those rectangles are the actual outer pixel edges —
## but it is not detail, and a zoom that keeps going implies detail that is not
## in the artefact.
const MAX_ZOOM := 8.0

## How much of the display's usable rect the window takes.
##
## Not 1.0: a window exactly the usable rect has its own chrome pushed off the
## screen on macOS, and the owner's step is to LOOK, which needs the title bar
## they close it with. The number is a fraction of a measured display rather
## than a size, which is the point — see `window_size_for`.
const WINDOW_FILL := 0.92


## The drawn-space bounding box of every node, as
## `[min_x, min_y, max_x, max_y]` in RASTER PIXELS; `[]` when nothing is bound.
##
## ⚠ THE EDGES ARE THE OUTER EDGES OF THE EXTREME PIXELS, matching
## `footprint_m`'s convention and for the same reason: a box over pixel CENTRES
## is half a kilometre short on each side, and the fit derived from it would
## clip the basin's own border by exactly that.
##
## ⚠ AND IT IS THE NODES' BOX, NOT THE RASTER'S. The image is 998 x 1487
## pixels; the nodes do not fill it. Fitting the image would waste the margin
## the owner is complaining about, which is why this takes the extents — the
## same measured dictionary the footprints are drawn from — and why the gate
## asserts the box is SMALLER than the image it came from.
static func bbox_px(extents_by_id: Dictionary) -> Array:
    var lo_x := INF
    var lo_y := INF
    var hi_x := -INF
    var hi_y := -INF
    for id in extents_by_id:
        var e: Dictionary = extents_by_id[id]
        if int(e.get("n", 0)) <= 0:
            continue
        if not (e.has("min_col") and e.has("min_row")
                and e.has("max_col") and e.has("max_row")):
            continue
        lo_x = minf(lo_x, float(e["min_col"]) - 0.5)
        lo_y = minf(lo_y, float(e["min_row"]) - 0.5)
        hi_x = maxf(hi_x, float(e["max_col"]) + 0.5)
        hi_y = maxf(hi_y, float(e["max_row"]) + 0.5)
    if lo_x > hi_x or lo_y > hi_y:
        return []
    return [lo_x, lo_y, hi_x, hi_y]


## The zoom at which the whole basin is CONTAINED by the viewport; `0.0` when
## it cannot be derived.
##
## ⚠ RULED (2252): FIT-TO-CONTAIN, `min(w / bbox_w, h / bbox_h)`, AND THE
## RECORD SHOULD SAY SO RATHER THAN CALLING IT A DEVIATION. On today's numbers
## the two candidate rules agree exactly: a 997 x 1486 basin in any landscape
## window is height-limited, so the `min` selects the height term and the
## result IS fit-to-height's number. They diverge only when the window is
## narrower than the basin's aspect — at which point fit-to-height pushes the
## basin's sides out of view. Fit-to-contain is the same decision that survives
## a window shape nobody predicted, and surviving an unpredicted shape is the
## entire reason this is derived instead of typed.
##
## A zero or negative extent returns `0.0` rather than dividing: an unmeasurable
## basin must refuse to produce a zoom, because the alternative is `INF` reaching
## a camera.
static func fit_zoom(view_w: float, view_h: float, bbox: Array) -> float:
    if bbox.size() < 4 or view_w <= 0.0 or view_h <= 0.0:
        return 0.0
    var w := float(bbox[2]) - float(bbox[0])
    var h := float(bbox[3]) - float(bbox[1])
    if w <= 0.0 or h <= 0.0:
        return 0.0
    return minf(view_w / w, view_h / h)


## A zoom brought inside the reachable range; `0.0` when the range is unknown.
##
## ⚠ THE MINIMUM IS THE FIT ZOOM ITSELF, which is the property worth naming:
## zooming out cannot lose the basin, because the furthest out the view goes is
## the view that contains it. There is no "where did it go" state to recover
## from, and the reset key exists for returning to it deliberately rather than
## for rescue.
##
## `maxf(lo, MAX_ZOOM)` keeps the range non-empty if a window is ever large
## enough that the whole basin already exceeds 125 m/px — then the fit IS the
## closest useful zoom and must stay reachable. `clampf` with lo > hi would
## otherwise return the wrong end.
static func clamp_zoom(zoom: float, view_w: float, view_h: float,
        bbox: Array) -> float:
    var lo := fit_zoom(view_w, view_h, bbox)
    if lo <= 0.0:
        return 0.0
    return clampf(zoom, lo, maxf(lo, MAX_ZOOM))


## Ground metres per screen pixel at a zoom; `0.0` when the zoom is unusable.
##
## Exists so the owner's complaint and the fix are stated in the same unit. The
## first look was 2,294 m/px; the closest zoom is 125 m/px; the fit on their own
## display is read at runtime and printed into the legend rather than guessed at
## here.
static func metres_per_screen_px(zoom: float) -> float:
    if zoom <= 0.0:
        return 0.0
    return METRES_PER_DRAWN_UNIT / zoom


## One axis of the camera clamp. Centres when the view is wider than the box.
static func _clamp_axis(c: float, lo: float, hi: float, half: float) -> float:
    if 2.0 * half >= hi - lo:
        return (lo + hi) * 0.5
    return clampf(c, lo + half, hi - half)


## A camera centre in drawn pixels, brought somewhere the basin is still on
## screen; `[]` when the frame is unknown.
##
## Two regimes, and the second is the one that matters for a reset:
## - **zoomed in** (the view is narrower than the box on that axis): the centre
##   is clamped so the VISIBLE RECT stays inside the box, so a drag cannot pan
##   off into void;
## - **zoomed out** (the view already contains the box on that axis): the
##   centre is pinned to the box's centre, because any other value would push
##   the basin off to one side of a window that could show all of it.
##
## The axes are independent on purpose: at the fit zoom one axis is exactly
## contained and the other is usually wider, and treating them together would
## either forbid legal panning or allow the basin to drift into a corner.
static func clamp_camera_px(cx: float, cy: float, zoom: float, view_w: float,
        view_h: float, bbox: Array) -> Array:
    if bbox.size() < 4 or zoom <= 0.0 or view_w <= 0.0 or view_h <= 0.0:
        return []
    var half_w := view_w / (2.0 * zoom)
    var half_h := view_h / (2.0 * zoom)
    return [_clamp_axis(cx, float(bbox[0]), float(bbox[2]), half_w),
            _clamp_axis(cy, float(bbox[1]), float(bbox[3]), half_h)]


## A length in DRAWN units for a length wanted in SCREEN pixels.
##
## ⚠ IT IS NOT ONLY FOR RADII, AND THE NAME SAYS SO AFTER COSTING A FINDING.
## Written as `marker_radius_drawn` it covered the two circle radii and left the
## CONVEYANCE LINE WIDTH behind: `draw_line(..., 1.0)` is 1.0 drawn unit, which
## is **1,000 m of ground**. At the fit that renders as about half a screen pixel
## — the handover note's "thin lines" — and at the maximum zoom it becomes 8
## screen pixels, so 1,583 conveyances would each be eight pixels wide and bury
## the detail the zoom exists to reveal. One conversion with two uses; a second
## function doing the same division would have been the same hazard twice.
##
## ⚠ THE CONSEQUENCE THE OWNER MUST BE TOLD: markers stay the same size on
## screen at every zoom. That is the point — a radius fixed in drawn units
## inflates each dot into a blob as the view closes in, re-hiding exactly what
## the zoom was for — but it means **zooming in separates the markers without
## enlarging them**. What grows is the footprints, the conveyances and the
## spacing. The owner declined "larger markers", so the interim keeps today's
## on-screen size; if 2.25 px across still reads too small at the next look, it
## is now one number in one place, named for its unit.
##
## A non-positive zoom returns `0.0` — nothing drawn — rather than a radius
## that would cover the basin. An invisible marker is a visible failure; a
## screen-filling disc at an unusable zoom looks like a rendering bug anywhere
## else in the view.
static func drawn_for_screen_px(screen_px: float, zoom: float) -> float:
    if zoom <= 0.0 or screen_px <= 0.0:
        return 0.0
    return screen_px / zoom


## The window to open on a display of this size, as `[w, h]`; `[]` if the
## display cannot be measured.
##
## ⚠ NOTHING ABOUT THIS GOES IN `project.godot`. That file's own comment says it
## is minimal by intent and that the engine strips every comment when it
## rewrites it, so a window size placed there is a decision stored in the one
## file that cannot keep the reason for it. The size is set in code, from the
## display read at runtime, and the numbers the owner's machine produced are
## printed into the legend.
##
## ONE RULE AND NO FLOOR. A minimum window size would be a number with no
## measurement behind it, and it is not needed: fit-to-contain derives a working
## zoom for any viewport, so there is no size at which this view breaks — only
## sizes at which it is small. The fraction is applied to both axes equally, so
## the window keeps the display's own shape and the gate can assert that rather
## than two independent numbers.
static func window_size_for(screen_w: int, screen_h: int) -> Array:
    if screen_w <= 0 or screen_h <= 0:
        return []
    return [int(floor(float(screen_w) * WINDOW_FILL)),
            int(floor(float(screen_h) * WINDOW_FILL))]
