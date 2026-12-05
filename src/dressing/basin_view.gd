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
## spacing.
##
## ⚠ AND THAT CONSEQUENCE WAS PAID ALREADY. The first look kept the owner's
## previous on-screen size, 2.25 px across, because they had declined larger
## markers before seeing it. Their verdict afterwards was "I couldn't resolve it.
## make the markers bigger", so the size is now THEIRS and lives in `BasinNode`.
## The sentence above is why that was a constant and not a rework.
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


## Where each materiel row is drawn: `{at, i, n, on_holdout}` per row.
##
## ⚠⚠ THE LIST THE CANVAS ITERATES AND THE NUMBER THE LEGEND REPORTS ARE THE
## SAME LIST. The legend used to say "823 materiel rows" while `_draw` skipped
## every row without a `position` — 27 of them, drawn nowhere, counted anyway. A
## second count computed beside the draw loop would be a replica of it, the shape
## that let a view ship unopenable earlier in this row.
##
## ⚠⚠ AND THE FAN IS THE OWNER'S RULING OF 2026-12-04: "Offset them". Measured
## on the artefact, **all 796 drawn rows sit at the EXACT coordinates of an
## installation** — 100%, not approximately — so drawn on top they only ever
## turned installation markers into rings and contributed no position of their
## own. The owner saw the rings in a screenshot and asked for the two to be told
## apart.
##
## ⚠ A SINGLE FIXED OFFSET WOULD NOT HAVE DONE IT. 796 rows occupy 454 distinct
## points and **181 of those carry more than one row**, up to five: one nudge
## would have moved the collision rather than resolved it, for a quarter of the
## layer. So each point's rows fan around their host at `i / n` of a turn.
##
## ⚠ THE SLOT IS DRAWN, NOT DATA, and the key says so. The row's `position`
## places materiel AT its installation; the angle is this client's arrangement so
## a reader can count what is there. Without that sentence a drawn convenience
## becomes a claimed location, which is the harm the structure spread's label
## exists to prevent.
##
## ⚠ ORDER COMES FROM THE ROW'S OWN CONTENT, never file order: **materiel rows
## carry no `key`** — measured against `WarRows.MATERIEL_FIELDS` and the artefact
## — so the sort is over the whitelisted fields. Rows identical in all of them are
## interchangeable, so their order cannot matter. The missing identity is filed
## as a data row rather than engineered around further.
##
## ⚠ COMPUTED OVER THE FULL ROW SET, never a year's subset. Nothing filters
## materiel by year today (`_draw` never reads `_year`), but if it did, `n` at a
## point would change between 2041 and 2080 and **every dot in that fan would
## move** — a basin implying its materiel rearranged itself over forty years in
## which the rows say nothing happened.
static func materiel_points(rows: Array, installations: Array,
        extents_by_id: Dictionary, transform: Array) -> Array:
    var holdout_at := {}
    for entry in installations:
        if typeof(entry) != TYPE_DICTIONARY:
            continue
        var h: Dictionary = entry
        if not bool(h.get("holdout", false)):
            continue
        var hp = h.get("position", null)
        if typeof(hp) == TYPE_ARRAY and (hp as Array).size() >= 2:
            holdout_at["%s|%.9f|%.9f" % [str(h.get("node", "")), float((hp as Array)[0]),
                    float((hp as Array)[1])]] = true
    # Group by the point they share, keyed on the row's own node and position.
    var by_point := {}
    for entry in rows:
        if typeof(entry) != TYPE_DICTIONARY:
            continue
        var r: Dictionary = entry
        var id := str(r.get("node", ""))
        if not extents_by_id.has(id):
            continue
        var pos = r.get("position", null)
        if typeof(pos) != TYPE_ARRAY or (pos as Array).size() < 2:
            continue
        var key := "%s|%.9f|%.9f" % [id, float((pos as Array)[0]), float((pos as Array)[1])]
        if not by_point.has(key):
            by_point[key] = []
        (by_point[key] as Array).append(r)
    var out: Array = []
    var points: Array = by_point.keys()
    points.sort()
    for key in points:
        var group: Array = by_point[key]
        group.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
            return _materiel_order(a) < _materiel_order(b))
        for i in group.size():
            var r: Dictionary = group[i]
            var id := str(r.get("node", ""))
            var at := position_in_node(r.get("position") as Array, extents_by_id[id], transform)
            if at.is_empty():
                continue
            out.append({"at": at, "i": i, "n": group.size(),
                    "on_holdout": holdout_at.has(key)})
    return out


## A materiel row's sort key, from its own whitelisted content.
static func _materiel_order(r: Dictionary) -> String:
    return "%s|%s|%s|%s|%s|%s|%s" % [str(r.get("class", "")), str(r.get("condition", "")),
            str(r.get("count", "")), str(r.get("side", "")), str(r.get("left_at", "")),
            str(r.get("month", "")), str(r.get("installation", ""))]


## How far a fan sits from its host, in SCREEN pixels: clear of the host's own
## outer edge, plus the dot's radius, plus a gap.
##
## ⚠ DERIVED FROM THE HOST'S SIZE AND NOT TYPED, because the host changed twice
## in one evening — installations went to 2x and holdouts to 3x on the owner's
## rulings. **A typed radius would have put the fan back on top of the mark it
## was offset from**, which is the ring again by another route.
static func fan_radius_px(host_extent_px: float, dot_radius_px: float,
        gap_px: float) -> float:
    return host_extent_px + dot_radius_px + gap_px


## Slot `i` of `n` around a host, as `[dx, dy]` at `radius`.
##
## ⚠ A FUNCTION RATHER THAN TWO LINES INSIDE `_draw`, for the reason the input
## mapping is one: **the arithmetic that was unreachable by the gate is exactly
## the arithmetic that shipped broken.** A fan computed inline would be testable
## only by opening a window, and this lane has now twice declared something
## untestable that was merely unseparated.
##
## `n <= 1` still returns a full-radius offset rather than zero: a lone materiel
## row must move off its installation too, or the ring it was drawn as survives
## for every point that carries exactly one — which is 273 of the 454.
static func fan_offset(i: int, n: int, radius: float) -> Array:
    if radius <= 0.0:
        return [0.0, 0.0]
    var ang := TAU * float(i) / float(maxi(n, 1))
    return [cos(ang) * radius, sin(ang) * radius]


## How many rows share a value of one field:## How many rows share a value of one field: `{rows, points, worst}`.
##
## ⚠ IT MEASURES THE DATA'S OWN GRANULARITY, NOT THE DRAWING — and the
## distinction is the whole reason the legend can be honest. `structures.jsonl`
## carries `node` and no `position`, so **the rows resolve to 1,827 over 523
## nodes, 97.5% of them not alone, 38 at the densest**: that is a fact about the
## artefact and stays true whatever the view does with it.
##
## Until the owner chose (c) it was also a fact about the canvas, because each
## structure was drawn at its node's centroid — one point however many rows, which
## is what they could not resolve. They are now spread inside the node's own cells
## by `structure_points`, so the canvas separates what the data does not. **The
## legend reports both**: the granularity from here, and the separation from the
## spread, because reporting only the second would imply the rows located each
## structure and reporting only the first would imply the view still stacks them.
##
## The numbers are derived at bind time and never written down here, because a
## count typed into a legend is a claim about a run rather than a reading of one.
static func stacking(rows: Array, field: String) -> Dictionary:
    var per := {}
    for entry in rows:
        if typeof(entry) != TYPE_DICTIONARY:
            continue
        var key := str((entry as Dictionary).get(field, ""))
        if key == "":
            continue
        per[key] = int(per.get(key, 0)) + 1
    var worst := 0
    for key in per:
        worst = maxi(worst, int(per[key]))
    return {"rows": rows.size(), "points": per.size(), "worst": worst}


# --------------------------------------------------------------------------
# THE STRUCTURE SPREAD -- owner's choice (c) of 2026-12-04, manager's mechanism
# rulings 2252 with amendments A1-A4.
#
# ⚠⚠ WHY THIS EXISTS: `structures.jsonl` CARRIES NO `position`. Measured on the
# fetched artefact -- 1,827 rows over 523 distinct nodes, 97.5% of rows not alone
# at their node, 38 at the worst -- so drawing each at its node's centroid put
# most of them exactly on top of one another, and the owner's verdict after the
# look was "I couldn't resolve it". A bigger marker could not fix that and no
# zoom could either.
#
# ⚠⚠ AND WHAT IS DRAWN HERE IS NOT WHAT THE DATA SAYS. The row asserts a NODE,
# which is 104 to 2,618 square kilometres. Where inside it a structure appears is
# this client's arrangement, chosen so a reader can tell two structures apart --
# it is **drawn, not data**, the legend says so in those words, and it is written
# to no artefact, export or pin. If it is ever mistaken for a position, the view
# has done harm that no amount of accuracy elsewhere repairs.
# --------------------------------------------------------------------------

## Every cell each wanted node covers, as `node id -> Array[Vector2]` of
## `(col, row)`.
##
## ⚠ A SECOND RASTER PASS, AND IT IS NOT FREE: ~314k cells over the 523 nodes
## that carry structures, a few megabytes and a second or two at bind. `extents`
## keeps only sums and bounds, which is right for a centroid and useless for a
## spread, because a node's footprint is a NON-CONVEX set of 1 km cells -- the
## worst stack's node is 63% of its own bounding box. Placing inside the box
## would put structures in the 37% that is not the node.
##
## ⚠ `Vector2` IS SAFE HERE AND NOWHERE ELSE IN THIS FILE. These are CELL
## INDICES, 0..997 by 0..1485, which float32 represents exactly; the file's ban on
## `Vector2` is about MAP METRES, where the basin's x0 of -1,809,292.9 makes the
## ulp 0.125 m. Cells become metres through `pixel_centre_m` at the end, in
## float64, once.
##
## Plain `Array` and not `PackedVector2Array` during accumulation on purpose: a
## packed array is a copy-on-write VALUE in GDScript, so `dict[key].append(x)`
## silently mutates a temporary, and growing one through a dictionary 314k times
## would copy it each time.
static func cells_by_node(layer: ResidenceLayer, wanted: Dictionary) -> Dictionary:
    var out := {}
    if layer == null or not layer.is_loaded():
        return out
    for row in layer.height:
        for col in layer.width:
            var n := layer.node_index_at(col, row)
            if n == 0:
                continue
            var id: String = layer.node_of_index.get(n, "")
            if id == "" or not wanted.has(id):
                continue
            if not out.has(id):
                out[id] = []
            (out[id] as Array).append(Vector2(float(col), float(row)))
    return out


## A node's cells ordered by distance from its own centroid, ties by raster order.
##
## ⚠ THE ORDER IS THE AMENDMENT A4 FIX, AND THE ARTEFACT IT AVOIDS IS VISIBLE.
## Walking raster order would make the first accepted cell the node's
## top-left-most, so every SINGLETON -- 45 of them -- would sit against the upper
## left edge of its area, in a line, which a reader would read as data. Ordering
## from the centroid outward puts a lone structure at the centre of its node and
## lets stacks grow outward from there. Still a total order, so still
## deterministic: the tie-break on (row, col) is unique per cell.
static func _cells_from_centre(cells: Array, cx: float, cy: float) -> Array:
    var sorted := cells.duplicate()
    sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool:
        var da := (a.x - cx) * (a.x - cx) + (a.y - cy) * (a.y - cy)
        var db := (b.x - cx) * (b.x - cx) + (b.y - cy) * (b.y - cy)
        if da != db:
            return da < db
        if a.y != b.y:
            return a.y < b.y
        return a.x < b.x)
    return sorted


## `needed` cells from a node, as far apart as the node allows:
## `{cells, d}` where `d` is the minimum separation achieved, in cells.
##
## Greedy: walk the centre-outward order and accept a cell only when it is at
## least `d` from every cell already accepted, starting at
## `floor(sqrt(cells / needed))` and stepping down until `needed` fit.
##
## ⚠ IT ALWAYS TERMINATES AT `d >= 1`, which is a property and not a hope: two
## DISTINCT cells are at least 1 apart, so `d = 1` accepts every cell in order
## and reaches `needed` whenever `needed <= cells.size()`. Capacity is the
## caller's to refuse -- see `structure_points` -- and `d = -1` reports it here
## rather than overlapping silently.
##
## No RNG, no clock, **no year**: the inputs are a cell set, a centroid and a
## count. Amendment A1's deeper requirement -- that the COUNT not vary by year --
## is the caller's, and `structure_points` takes the full table.
static func spread_cells(cells: Array, cx: float, cy: float, needed: int) -> Dictionary:
    if needed <= 0 or cells.is_empty():
        return {"cells": [], "d": 0.0}
    if needed > cells.size():
        return {"cells": [], "d": -1.0}
    var ordered := _cells_from_centre(cells, cx, cy)
    var d := int(floor(sqrt(float(cells.size()) / float(needed))))
    if d < 1:
        d = 1
    while d >= 1:
        var acc: Array = []
        for c in ordered:
            var ok := true
            for a in acc:
                if (c as Vector2).distance_squared_to(a as Vector2) < float(d * d):
                    ok = false
                    break
            if ok:
                acc.append(c)
                if acc.size() == needed:
                    break
        if acc.size() == needed:
            return {"cells": acc, "d": float(d)}
        d -= 1
    return {"cells": [], "d": -1.0}


## Where each structure is drawn, as `key -> [x, y]` float64 map metres, plus
## what the arrangement cost: `{points, min_d, min_d_node, refused}`.
##
## ⚠ A1: THE LAYOUT IS COMPUTED OVER THE FULL TABLE AND NEVER PER YEAR. "No
## year argument" is not enough on its own: fed only the rows visible in a drawn
## year, a node's `needed` would change between 2041 and 2080, `d` would change
## with it, and **every structure in that node would move** -- a view implying
## the basin rearranged itself in forty years when the rows say nothing happened.
## Nothing filters by year today (`_draw` never reads `_year`), so this is a guard
## for the data that will. Positions are looked up BY KEY at draw time, so a
## later year filter changes which are drawn and not where any of them is.
##
## ⚠ THE WITHIN-NODE ORDER IS A SORT ON `key`, which the artefact carries on
## every row and which is unique across all 1,827 -- measured, not assumed. Never
## file order: a re-emitted artefact with the same rows in another order would
## otherwise move every structure.
##
## ⚠ A3: CAPACITY IS REFUSED, NOT ABSORBED. A node with fewer cells than
## structures cannot separate them at all, and the caller must say so rather than
## quietly stack two in one cell.
static func structure_points(structures: Array, cells: Dictionary,
        extents_by_id: Dictionary, transform: Array) -> Dictionary:
    var keys_by_node := {}
    for entry in structures:
        if typeof(entry) != TYPE_DICTIONARY:
            continue
        var r: Dictionary = entry
        var node := str(r.get("node", ""))
        var key := str(r.get("key", ""))
        if node == "" or key == "":
            continue
        if not keys_by_node.has(node):
            keys_by_node[node] = []
        (keys_by_node[node] as Array).append(key)
    var points := {}
    var refused: Array = []
    var min_d := INF
    var min_d_node := ""
    for node in keys_by_node:
        var keys: Array = keys_by_node[node]
        keys.sort()
        if not cells.has(node) or not extents_by_id.has(node):
            refused.append("%s: no cells were collected for it" % node)
            continue
        var cs: Array = cells[node]
        var e: Dictionary = extents_by_id[node]
        var n := int(e.get("n", 0))
        if n <= 0 or cs.size() < keys.size():
            refused.append("%s carries %d structures and only %d cells"
                    % [node, keys.size(), cs.size()])
            continue
        var cx := float(e["sum_col"]) / float(n)
        var cy := float(e["sum_row"]) / float(n)
        var got := spread_cells(cs, cx, cy, keys.size())
        var placed: Array = got["cells"]
        if placed.size() != keys.size():
            refused.append("%s: the spread placed %d of %d structures"
                    % [node, placed.size(), keys.size()])
            continue
        if float(got["d"]) < min_d:
            min_d = float(got["d"])
            min_d_node = node
        for i in keys.size():
            var c: Vector2 = placed[i]
            points[str(keys[i])] = pixel_centre_m(c.x, c.y, transform)
    return {"points": points, "min_d": 0.0 if min_d == INF else min_d,
            "min_d_node": min_d_node, "refused": refused}


## The zoom at which a separation of `d` cells reaches a marker's diameter.
##
## ⚠ A2: THE HONEST SEPARATION FIGURE IS THE TIGHTEST NODE'S, NOT THE BIGGEST
## STACK'S. A node with few cells and three structures can end up closer together
## than the 38-structure node does, so the number the owner is given comes from
## the minimum `d` over every node, and this converts it into the thing they
## actually experience: the zoom at which those two markers stop touching.
static func zoom_to_separate(d_cells: float, marker_screen_px: float) -> float:
    if d_cells <= 0.0:
        return 0.0
    return 2.0 * marker_screen_px / d_cells


# --------------------------------------------------------------------------
# THE CONTROLS, AS A PURE MAPPING -- and this section exists because of a defect
# that cost the owner two looks.
#
# ⚠⚠ THE FIRST BUILD BOUND A SCROLL WHEEL AND A LEFT-DRAG. **THE OWNER HAS NO
# MOUSE.** On a Mac trackpad a two-finger scroll arrives as
# `InputEventPanGesture` and a pinch as `InputEventMagnifyGesture`, neither of
# which the handler touched, and no key zoomed at all -- only `0` reset. So the
# view had no reachable zoom on their hardware, while the legend said
# "wheel = zoom" to someone with no wheel. They reported "I couldn't resolve it"
# twice, and the second time that was the cause.
#
# ⚠⚠ AND THE PLAN HAD NAMED THIS HOLE: "what these tests CANNOT see: that the
# drag actually pans, that the wheel is bound... those are the look's job." It
# was the one part of this view left as a stated limit with no mechanism, while
# the redraw trap next door got a guard for the same reason.
#
# ⚠⚠ **AND THE LIMIT WAS FALSE.** Every one of these event classes is
# constructible with no window -- `InputEventPanGesture.new()` and friends are
# RefCounted -- so whether an event MAPS to an action is testable headlessly.
# Only whether a window DELIVERS it is not. The untestable layer was never the
# mapping; it was the dispatch, and the two had simply not been separated. So
# the mapping lives here, as a function of an event and nothing else, and the
# gate exercises every binding the owner might reach for.
# --------------------------------------------------------------------------

## What one wheel notch or one key press does to the zoom. Ratios, not steps, so
## a gesture feels the same at 851 m/px and at 125 m/px.
const ZOOM_STEP_WHEEL := 1.15
const ZOOM_STEP_KEY := 1.25

## How far an arrow key pans, as a fraction of the viewport's SHORT side.
##
## ⚠ A FRACTION AND NOT A PIXEL COUNT, so the step is a tenth of the view
## whatever window the owner opens. On their 2782 x 1746 window that is 175 px a
## press, and the same keypress covers the same PROPORTION of a smaller one.
const PAN_STEP_FRACTION := 0.1

## The step used when the viewport is unknown, in screen pixels.
##
## Only reached when a caller does not pass a viewport — the production path
## always does. It exists so the mapping stays a pure function of an event and
## does not have to refuse one for want of a window.
const PAN_STEP_PX := 120.0

## What one unit of a trackpad pan gesture is worth in screen pixels.
##
## ⚠ A CALIBRATION, AND THE ONLY NUMBER HERE THE LOOK HAS TO JUDGE. Godot's
## `InputEventPanGesture.delta` is in scroll units whose size is the platform's,
## not ours, so this converts rather than describes. If the next look reports
## panning that crawls or bolts, this is the one number to move.
const PAN_GESTURE_PX := 16.0

## Every action the view offers, and the devices that reach it.
##
## ⚠⚠ THE LEGEND IS GENERATED FROM THIS TABLE AND SO IS THE GATE'S COVERAGE
## CHECK, WHICH IS THE POINT. The legend previously promised a wheel the owner
## did not have; a legend written by hand beside a handler is a second source,
## and what it quietly stops saying is which controls exist. The gate asserts
## both directions: every action named here is produced by at least one
## constructed event, and every action `action_for` can return is named here.
const ACTIONS := {
    "pan": "drag, two-finger scroll or the arrow keys to pan",
    "zoom": "pinch, the wheel, or + and - to zoom",
    "reset": "0 for the whole basin",
}


## The one-line legend of the controls, from `ACTIONS` and never typed twice.
static func controls_label() -> String:
    var parts := PackedStringArray()
    for kind in ["pan", "zoom", "reset"]:
        parts.append(str(ACTIONS[kind]))
    return "   ·   ".join(parts)


## What an input event means, or `kind: ""` for nothing.
##
## `{kind, factor, dx, dy, x, y, at_cursor}`:
## - `kind` is `pan`, `zoom`, `reset` or empty;
## - `factor` multiplies the zoom;
## - `dx`/`dy` are SCREEN pixels the content should move;
## - `x`/`y` with `at_cursor` say to anchor a zoom at a point rather than the
##   view's centre.
##
## ⚠ FLOATS AND NOT `Vector2`, consistent with this file: these are screen
## deltas rather than map metres, so precision is not the issue -- but a `Vector2`
## here would be the one in the file that a reader has to check the units of, and
## the ban exists so nobody has to.
static func action_for(event: InputEvent, view_short_px: float = 0.0) -> Dictionary:
    var none := {"kind": "", "factor": 1.0, "dx": 0.0, "dy": 0.0,
            "x": 0.0, "y": 0.0, "at_cursor": false}
    if event == null:
        return none
    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if not mb.pressed:
            return none
        if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
            return {"kind": "zoom", "factor": ZOOM_STEP_WHEEL, "dx": 0.0, "dy": 0.0,
                    "x": mb.position.x, "y": mb.position.y, "at_cursor": true}
        if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            return {"kind": "zoom", "factor": 1.0 / ZOOM_STEP_WHEEL, "dx": 0.0, "dy": 0.0,
                    "x": mb.position.x, "y": mb.position.y, "at_cursor": true}
        return none
    if event is InputEventMouseMotion:
        var mm := event as InputEventMouseMotion
        if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
            return none
        # The content follows the hand.
        return {"kind": "pan", "factor": 1.0, "dx": mm.relative.x, "dy": mm.relative.y,
                "x": 0.0, "y": 0.0, "at_cursor": false}
    if event is InputEventPanGesture:
        # TWO-FINGER SCROLL. The content moves OPPOSITE to the scroll, as a
        # document does: scrolling down moves the page up.
        var pg := event as InputEventPanGesture
        return {"kind": "pan", "factor": 1.0,
                "dx": -pg.delta.x * PAN_GESTURE_PX, "dy": -pg.delta.y * PAN_GESTURE_PX,
                "x": 0.0, "y": 0.0, "at_cursor": false}
    if event is InputEventMagnifyGesture:
        # PINCH, anchored where the fingers are.
        var mg := event as InputEventMagnifyGesture
        var f := mg.factor
        if f <= 0.0:
            return none
        return {"kind": "zoom", "factor": f, "dx": 0.0, "dy": 0.0,
                "x": mg.position.x, "y": mg.position.y, "at_cursor": true}
    if event is InputEventKey:
        var k := event as InputEventKey
        if not k.pressed:
            return none
        # ⚠⚠ AUTO-REPEAT ACTS, AND THAT IS THE AMENDMENT THE OWNER'S HARDWARE
        # FORCED. With no mouse the keyboard is their instrument, and a keyboard
        # user HOLDS an arrow to cross the basin and HOLDS + to zoom in. Inert
        # echo makes each press one step, so traversing 1,486 km becomes dozens
        # of taps -- the same "bound but not usable by their hand" defect as the
        # wheel, one level down.
        #
        # It cannot cause the twitch the other negatives guard against, because
        # an echo only arrives while a key is held. The RESET is the exception
        # below: a reset does not repeat, and a held 0 fighting a pan would be
        # the view undoing the owner mid-gesture.
        # ⚠ THREE KEYCODES FOR "ZOOM IN", AND THE REASON IS A REAL TRAP. On a US
        # layout the key the owner presses for "+" is SHIFT and `=`, which arrives
        # as `KEY_EQUAL`; a binding written only for `KEY_PLUS` would pass a test
        # that constructed `KEY_PLUS` and do nothing at all under their hand.
        if k.keycode == KEY_EQUAL or k.keycode == KEY_PLUS or k.keycode == KEY_KP_ADD:
            return {"kind": "zoom", "factor": ZOOM_STEP_KEY, "dx": 0.0, "dy": 0.0,
                    "x": 0.0, "y": 0.0, "at_cursor": false}
        if k.keycode == KEY_MINUS or k.keycode == KEY_KP_SUBTRACT:
            return {"kind": "zoom", "factor": 1.0 / ZOOM_STEP_KEY, "dx": 0.0, "dy": 0.0,
                    "x": 0.0, "y": 0.0, "at_cursor": false}
        if k.keycode == KEY_0 or k.keycode == KEY_KP_0:
            if k.echo:
                return none
            return {"kind": "reset", "factor": 1.0, "dx": 0.0, "dy": 0.0,
                    "x": 0.0, "y": 0.0, "at_cursor": false}
        var step := view_short_px * PAN_STEP_FRACTION if view_short_px > 0.0 else PAN_STEP_PX
        if k.keycode == KEY_LEFT:
            return {"kind": "pan", "factor": 1.0, "dx": step, "dy": 0.0,
                    "x": 0.0, "y": 0.0, "at_cursor": false}
        if k.keycode == KEY_RIGHT:
            return {"kind": "pan", "factor": 1.0, "dx": -step, "dy": 0.0,
                    "x": 0.0, "y": 0.0, "at_cursor": false}
        if k.keycode == KEY_UP:
            return {"kind": "pan", "factor": 1.0, "dx": 0.0, "dy": step,
                    "x": 0.0, "y": 0.0, "at_cursor": false}
        if k.keycode == KEY_DOWN:
            return {"kind": "pan", "factor": 1.0, "dx": 0.0, "dy": -step,
                    "x": 0.0, "y": 0.0, "at_cursor": false}
    return none

