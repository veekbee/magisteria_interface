extends SceneTree

## RUN E: TIME THE NODE-EXTENT PASS, AND MEASURE THE BAND FILTER'S COST LIVE.
##
## §25 backlog 826's basin plan view. Run headless, alone, before any gate — the
## pass over 1,483,028 raster entries is the only cost here that is not already
## known, and B's lesson is that the unknown cost is measured on its own rather
## than learned inside a 13-minute gate.
##
## ⚠ IT OPENS NO WINDOW AND STARTS NO PROCESS. `SceneTree` with `_initialize`,
## no scene, no `OS.execute`, nothing drawn — the suite's own constraints.
##
## ⚠ AND IT MEASURES THE BAND FILTER'S COST RATHER THAN CITING IT. The 152.5 m
## finding was measured in Python against the committed PNG before any of this
## was written. Here it is re-measured through the ENGINE's own decoder, so the
## gate's control has a figure derived by the code that will run rather than by
## the script that investigated. Two derivations of one quantity; if they
## disagree, the Python was measuring something the engine does not.
##
## Usage:
##   godot --headless --quiet -s tools/measure_basin_extents.gd

const MANIFEST := "res://assets/terrain/residence_overview.json"
const IMAGE := "res://assets/terrain/residence_overview.png"


func _initialize() -> void:
    var t0 := Time.get_ticks_usec()
    var doc = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
    if typeof(doc) != TYPE_DICTIONARY:
        printerr("-- REFUSED: the residence manifest did not parse.")
        quit(1)
        return
    var manifest: Dictionary = doc
    var cl: Dictionary = manifest.get("client_layer", {})
    var transform: Array = cl.get("transform", [])
    if transform.size() < 6:
        printerr("-- REFUSED: the manifest carries no six-number transform.")
        quit(1)
        return

    var layer := ResidenceLayer.load_from(manifest, IMAGE)
    if not layer.is_loaded():
        printerr("-- REFUSED: the residence layer did not load.")
        quit(1)
        return
    var t_load := Time.get_ticks_usec()

    var ext := BasinView.extents(layer)
    var t_pass := Time.get_ticks_usec()

    print("== basin extents  raster %d x %d = %d entries"
            % [layer.width, layer.height, layer.width * layer.height])
    print("   transform read from the manifest: sx %s, x0 %s, sy %s, y0 %s"
            % [str(transform[0]), str(transform[2]), str(transform[4]), str(transform[5])])
    print("   nodes named by the manifest: %d" % layer.node_of_index.size())
    print("   nodes with an extent:        %d" % ext.size())

    # Node sizes, which is what makes the owner's footprint choice a measurement.
    var sizes: Array[int] = [] as Array[int]
    for id in ext:
        sizes.append(int((ext[id] as Dictionary)["n"]))
    sizes.sort()
    if not sizes.is_empty():
        print("   node sizes in 1 km pixels: min %d, median %d, max %d"
                % [sizes[0], sizes[sizes.size() / 2], sizes[sizes.size() - 1]])

    # ⚠ THE BAND FILTER'S COST, MEASURED THROUGH THE ENGINE'S OWN DECODER.
    # Built a second time using the BAND-FILTERED reader, and compared. This is
    # the quantity the gate's control will assert, so it is derived here by the
    # same class rather than carried from the investigation.
    var filtered := {}
    for row in layer.height:
        for col in layer.width:
            var k := layer.key_at(col, row)
            if k.is_empty():
                continue
            var id: String = layer.node_of_index.get(k[0], "")
            if id == "":
                continue
            if not filtered.has(id):
                filtered[id] = {"n": 0, "sum_col": 0, "sum_row": 0,
                        "min_col": col, "min_row": row, "max_col": col, "max_row": row}
            var e: Dictionary = filtered[id]
            e["n"] = int(e["n"]) + 1
            e["sum_col"] = int(e["sum_col"]) + col
            e["sum_row"] = int(e["sum_row"]) + row
            e["min_col"] = mini(int(e["min_col"]), col)
            e["min_row"] = mini(int(e["min_row"]), row)
            e["max_col"] = maxi(int(e["max_col"]), col)
            e["max_row"] = maxi(int(e["max_row"]), row)
    var dropped := 0
    var moved := 0
    var worst := 0.0
    var worst_id := ""
    var vanished := 0
    for id in ext:
        var a: Dictionary = ext[id]
        if not filtered.has(id):
            vanished += 1
            continue
        var b: Dictionary = filtered[id]
        dropped += int(a["n"]) - int(b["n"])
        if int(a["n"]) == int(b["n"]):
            continue
        var ca := BasinView.centroid_m(a, transform)
        var cb := BasinView.centroid_m(b, transform)
        if ca.is_empty() or cb.is_empty():
            continue
        var dx: float = ca[0] - cb[0]
        var dy: float = ca[1] - cb[1]
        var d := sqrt(dx * dx + dy * dy)
        moved += 1
        if d > worst:
            worst = d
            worst_id = id
    print("   BAND FILTER'S COST, measured here: pixels dropped %d, nodes whose centroid "
            % dropped + "MOVES %d, nodes that VANISH %d" % [moved, vanished])
    print("     worst shift %.1f m" % worst)
    print("     (vanish 0 is why nothing would have failed: the anchors would simply be wrong)")

    var t1 := Time.get_ticks_usec()
    print("   TIMING  load %.3f s, extent pass %.3f s, band comparison %.3f s, TOTAL %.3f s"
            % [float(t_load - t0) / 1e6, float(t_pass - t_load) / 1e6,
                    float(t1 - t_pass) / 1e6, float(t1 - t0) / 1e6])
    print("   ENTRIES-PER-SECOND over the extent pass: %.0f"
            % (float(layer.width * layer.height) / maxf(1e-6, float(t_pass - t_load) / 1e6)))
    quit(0)
