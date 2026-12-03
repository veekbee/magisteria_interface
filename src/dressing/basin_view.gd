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
