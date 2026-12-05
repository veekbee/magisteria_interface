class_name CityNode
extends Node3D

## §25 backlog 813 — THE CITY'S GROUND AND MASSING IN THE 3D SCENE.
##
## The scene half of `city_view.gd`: this owns the nodes, the thread and the
## status line, and it decides no geometry. Every array it hands the renderer
## comes from `CityGround.build` and `CityMassing.build` -- the same functions the
## gate calls -- through `CityView`, which computes nothing but shading normals
## and transforms.
##
## ⚠⚠ ONE MESH MEASURED AND DRAWN (decision 2240 (2), confirmed as this item's
## debt by decision 2245 (c)). `Built` is KEPT on this node after the mesh is
## made, so the gate can compare the surface the renderer holds against the arrays
## the measurement used, ELEMENT FOR ELEMENT. Discarding `Built` would leave the
## identity claim untestable and therefore unmade.
##
## ⚠⚠ THE BAND IS BUILT OFF THE MAIN THREAD AND SWAPPED IN WHOLE. The declared
## 2039 band took 506.551864 s to build, so building it on selection would show
## the owner eight and a half minutes of nothing. The manager ruled (C) option 2:
## the domain mesh on selection, the band behind it, swapped whole, never
## partial, and the view SAYS the band is pending rather than leaving the gap
## unexplained -- the gap being at the edge of town, which is where owner ruling
## 2235 has the owner walking.
##
## ⚠ THE THREAD COMPUTES AND THE MAIN THREAD DRAWS. `CityGround.build` is pure
## GDScript over arrays and is what the worker runs; the `ArrayMesh` is made here,
## on the main thread, from what it returns. That split is deliberate: it keeps
## resource creation where the renderer expects it, and it means the background
## path and the gate's path are the SAME CALL, so threading introduces no second
## construction.
##
## ⚠ NO WINDOW AND NO PROCESS. This is a `Node3D` in a scene the suite already
## instantiates headless (`stage_the_main_scene`), it opens nothing, and it runs
## no `OS.execute`.

const GROUND_CHILD := "Ground"
const BAND_CHILD := "Band"
const MASSING_CHILD := "Massing"

## ⚠ THE VIEW'S TARGET DRESSING, IN ONE PLACE. `DressingLoad.DIR` names
## `da6-compact`, which draws NOTHING here: decision 2245 (b) declares its gate
## slots not applicable because it is the dressing arc's accepted record and no
## walk turns on it. The city is a `ga-*` dressing, and the paths are the band
## emitter's own so the view and the declaration cannot drift apart.
##
## ⚠ NOT A FOURTH HARDCODED SITE. `tests/run_headless.gd` already carries three
## literal `ga-1503010406` paths (filed, with its own settling check); these
## consts are the view's single site, and when that filed item is taken they are
## what it points at rather than a fourth copy.
const CITY := "ga-1503010406"
const CITY_DIR := "res://assets/dressing/ga-1503010406/"

## ⚠ WHETHER THIS LOADER FOLDS THE WAR'S AND THE AFTERMATH'S ROWS. **False**, and
## it is a declaration of what this view does rather than a check of what is on
## disk -- those rows ARE fetched and present, and this view still does not read
## them, so a check for the files would lift the refusal below and protect
## nothing. §25 backlog 826's second half is what flips this, and when it does
## the refusal lifts from one place.
##
## ⚠⚠ AND A DECLARATION CAN LIE IN THE OTHER DIRECTION, WHICH IS THE TRAP FOR
## WHOEVER FLIPS IT. Set to `true` by hand with nothing behind it, this lifts the
## refusal straight back into the hole it was written to close: the fold is still
## a prefix, the rows are still unread, and a post-war year would again be
## answered with the last pre-war state — only now with the refusal silenced on
## purpose. A flag is only as true as the thing it claims.
##
## SO THE TEST MUST CHANGE SHAPE WHEN THE FLAG DOES. Today
## `test_a_post_war_year_is_refused_and_a_pre_war_one_is_not` asserts this is
## `false`. The window that sets it `true` must REPLACE that with a check that
## the view ACTUALLY FOLDS — for instance, that the city at `t_war + 1` differs
## from the city at the last pre-war year on at least one tile the war struck,
## read through this loader rather than around it. Asserting the flag's new value
## would only assert that someone typed it.
## ⚠⚠ FLIPPED TO `true` ON 2026-12-05, AND THE TEST WAS REPLACED, NOT UPDATED.
## The paragraph above specified the replacement before this window existed: not
## "assert the flag is true", which only asserts that someone typed it, but a
## check that **the city at `t_war + 1` differs from the city at the last
## pre-war year on at least one tile the war struck, read through this loader**.
## That is what `test_the_loader_actually_folds_the_war_and_the_aftermath` does.
const FOLDS_WAR_ROWS := true

## The war's and the aftermath's own tile rows, one file per dressing.
##
## ⚠ TWO DIRECTORIES BECAUSE THEY ARE TWO ARTEFACTS WITH TWO LIFECYCLES, and
## `WarFold.held_log` is the one place their order is decided (decision 2168).
## Nothing here concatenates them.
const WAR_TILES := "res://assets/war/91e847f256c9cfb7/"
const AFTERMATH_TILES := "res://assets/aftermath/91e847f256c9cfb7/"
const CITY_RENDERS := "res://assets/dressing_renders/ga-1503010406/"
const CITY_DEM := "res://assets/dressing_dem/city/"
const CONTRACT := "res://assets/dressing_massing/massing_contract.json"


## Assemble the inputs for one year, in the ORDER AND BY THE CALLS THE GATE'S
## EMITTER USES, so the drawn city is the measured city's inputs and not a
## plausible second loading of them. Returns the bundle, or `{"why": ...}`.
##
## ⚠ EVERY ABSENCE IS A REFUSAL THAT NAMES ITSELF. A clone that has not run
## `tools/fetch_artefacts.py` has no dressing and no DEM, and the view must say
## so rather than draw an empty city: decision 1040's shape -- a zero count is
## refused -- applied to a loader.
static func load_city(year: int) -> Dictionary:
    var man := _json_of(CITY_DIR + "manifest.json")
    var dl := DressingLoad.load_from(CITY_DIR + "PIN", CITY_DIR)
    if man.is_empty() or not dl.is_present():
        return {"why": ("%s does not load: its manifest or its PIN is absent. A clone "
                % CITY + "without `tools/fetch_artefacts.py` has neither, and an empty "
                + "city drawn silently would read as a city with nothing in it")}
    var centres := DressingCentres.load_from(str(man.get("lattice", "")),
            dl.computed_dressing_sha256, CITY_RENDERS)
    if centres == null or not centres.is_bound() or centres.origin_m.size() != 2:
        return {"why": ("%s's centres are not bound, so the ground would sit on nothing. "
                % CITY + "The binding is the manifest's `lattice` against the computed "
                + "dressing sha, never a path")}
    var clip := DemClip.load_from(CITY_DEM)
    if clip == null or not clip.present:
        return {"why": "%s's DEM clip is absent, and `H` comes from it" % CITY}
    var rows := DressingFold.read_rows(CITY_DIR + "tiles.jsonl")
    var frows := DressingFold.read_rows(CITY_DIR + "features.jsonl")
    var rrows := DressingFold.read_rows(CITY_DIR + "routes.jsonl")
    # ⚠⚠ THE REFUSAL GOES HERE, BEFORE THE FOLD, because the fold is a PREFIX and
    # would otherwise answer a post-war year with the last pre-war state. The
    # city's rows end at 2039 and `t_war` is 2040, so `load_city(2041)` returned
    # an UNDAMAGED city and said nothing. A wrong answer that looks like a right
    # one is worse than a refusal, and the words are `WarRows`' so that two views
    # cannot drift into describing the same hole differently.
    var why := WarRows.post_war_refusal(CITY, year, WarRows.last_row_year(rows),
            FOLDS_WAR_ROWS)
    if why != "":
        return {"why": why}
    # ⚠⚠ THE WAR AND THE AFTERMATH, READ THROUGH THE SAME WHITELIST THE OTHER
    # WAR ROWS GET, so decision 973's `run_internal_in` guard covers them. These
    # two files had never been read by any view.
    var tprobs: Array = []
    var war_tiles := WarRows.rows_from(WAR_TILES + "tiles.%s.jsonl" % CITY,
            WarRows.TILE_FIELDS, tprobs)
    var after_tiles := WarRows.rows_from(AFTERMATH_TILES + "tiles.%s.jsonl" % CITY,
            WarRows.TILE_FIELDS, tprobs)
    if not tprobs.is_empty():
        return {"why": str(tprobs[0])}
    if war_tiles.is_empty() or after_tiles.is_empty():
        return {"why": ("%s's war or aftermath tile rows are not fetched (%d and %d), and "
                % [CITY, war_tiles.size(), after_tiles.size()]
                + "a city drawn undamaged at a post-war year is the hole this loader was "
                + "given a refusal for in the first place")}
    # COMPOSED, NOT FOLDED IN: see `WarFold.conditions_at` for the measurement
    # that rules this out as an extension of `DressingFold.fold`.
    var cat := CatalogueContract.load_from()
    var conditions := WarFold.conditions_at(rows, war_tiles, after_tiles, year,
            cat.row_to_state)
    var surface := MassingCity.surface_tiles(year, rows, frows, rrows)
    if surface.is_empty():
        return {"why": "%s at %d has an empty surface tile set, so there is no domain"
                % [CITY, year]}
    var contract := _json_of(CONTRACT)
    var consts: Dictionary = contract.get("constants", {})
    var tile_m := int(consts.get("dressing.tile_m", 0))
    var kerb_m := float(consts.get("ground.kerb_m", 0.0))
    var taper_m := float(consts.get("ground.taper_m", 0.0))
    if tile_m <= 0 or kerb_m <= 0.0 or taper_m <= 0.0:
        return {"why": ("the contract carries tile_m %d, kerb %.9f, taper %.9f -- any "
                % [tile_m, kerb_m, taper_m] + "missing makes every drawn metre wrong")}
    var seed := int(man.get("master_seed", 0))
    var starts: Dictionary = man.get("era_starts", {})
    if seed == 0 or starts.is_empty():
        return {"why": ("%s's manifest carries master_seed %d and %d era starts; either "
                % [CITY, seed, starts.size()] + "would make every hash or every era "
                + "wrong SILENTLY")}
    return {
        "centres": centres, "clip": clip, "surface": surface,
        "conditions": conditions["by_tile"], "outside_the_dressing": conditions["orphans"],
        "tile_m": tile_m, "kerb_m": kerb_m, "taper_m": taper_m,
        "boxes_args": {"year": year, "seed": seed, "starts": starts, "rows": rows,
                "frows": frows, "rrows": rrows, "cat": CatalogueContract.load_from(),
                "contract": contract},
    }


static func _json_of(path: String) -> Dictionary:
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
    return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

## What the suite reads, following `main.gd`'s report convention: a plain
## dictionary rather than a side effect, so a refusal is a value and not a
## printed line nobody asserts on.
var report: Dictionary = {}

## ⚠ KEPT ON PURPOSE -- see the header. These are the measurement's arrays and
## the renderer's arrays, and the whole item turns on their being the same.
var ground_built: CityGround.Built = null
var band_built: CityGround.Built = null
var boxes: CityMassing.Built = null

var band_state := CityView.BAND_NONE
var selection: CitySelection = null

var _ground_mi: MeshInstance3D = null
var _band_mi: MeshInstance3D = null
var _massing_mi: MultiMeshInstance3D = null
var _thread: Thread = null
var _band_inputs: Dictionary = {}
var _band_started_us := 0


## Bind an already-loaded city. `inputs` carries what the gate's emitter loads,
## and taking it as a bundle rather than loading it here is what lets the suite
## bind a city without the application's launch path.
##
## Required: `centres`, `clip`, `surface`, `tile_m`, `kerb_m`, `mesh_xz`.
## Optional: `boxes_args` (to draw massing), `taper_m` and `s_at` (to request a
## band), `exaggeration` (default 1.0).
func bind_city(inputs: Dictionary) -> bool:
    report = {}
    var centres = inputs.get("centres", null)
    var clip = inputs.get("clip", null)
    var surface: Dictionary = inputs.get("surface", {})
    var tile_m := int(inputs.get("tile_m", 0))
    var kerb_m := float(inputs.get("kerb_m", -1.0))
    if centres == null or clip == null or surface.is_empty() or tile_m <= 0:
        report = {"ok": false, "why": ("the city is not bound: centres, clip, a surface "
                + "tile set and tile_m are all required, and a missing one would draw a "
                + "plausible city of the wrong shape rather than refuse")}
        return false

    # ⚠ THE EXAGGERATION IS READ AND NEVER ASSUMED. It is 1.0 everywhere in this
    # project and both declarations record 1.0; reading it means a future change
    # reaches the node's transform instead of being silently ignored here.
    var exag := float(inputs.get("exaggeration", 1.0))
    var mesh_xz: Vector2 = inputs.get("mesh_xz", Vector2.ZERO)
    transform = CityView.placement(mesh_xz, exag)

    var ox := float(centres.origin_m[0])
    var oy := float(centres.origin_m[1])

    # ---- THE DOMAIN MESH, which is what selection draws ----
    ground_built = CityGround.build(surface, centres, clip, tile_m,
            DemClip.Mode.BILINEAR, ox, oy, kerb_m)
    if not ground_built.problems.is_empty():
        report = {"ok": false, "why": "the cut ground refused: %s"
                % ", ".join(PackedStringArray(ground_built.problems))}
        ground_built = null
        return false
    _ground_mi = _draw_surface(_ground_mi, GROUND_CHILD, ground_built)

    # ---- THE MASSING, as instances and not as geometry ----
    var ba = inputs.get("boxes_args", null)
    if ba != null:
        var a: Dictionary = ba
        boxes = CityMassing.build(int(a.get("year", 0)), int(a.get("seed", 0)),
                a.get("starts", {}), a.get("rows", []), a.get("frows", []),
                a.get("rrows", []), centres, clip, a.get("cat", null),
                a.get("contract", {}), DemClip.Mode.BILINEAR, surface, 0.0, 0.0)
        if not boxes.problems.is_empty():
            report = {"ok": false, "why": "the massing refused: %s"
                    % ", ".join(PackedStringArray(boxes.problems))}
            boxes = null
            return false
        # ⚠ THE CITY ORIGIN IS PASSED, because `box_xz` is absolute -- see
        # `CityView.massing_transform`'s own note. `ox`/`oy` here are the same
        # `centres.origin_m` the ground's vertices were made local to, so the two
        # halves land in one frame.
        _draw_massing(ox, oy)

    # ---- THE BAND, requested rather than built ----
    var taper_m := float(inputs.get("taper_m", 0.0))
    var s_at = inputs.get("s_at", null)
    if taper_m > 0.0 and s_at != null and (s_at as Callable).is_valid():
        _band_inputs = {"surface": surface, "centres": centres, "clip": clip,
                "tile_m": tile_m, "ox": ox, "oy": oy, "kerb_m": kerb_m,
                "taper_m": taper_m, "s_at": s_at}
        band_state = CityView.BAND_PENDING
    else:
        band_state = CityView.BAND_NONE

    # ⚠ MERGED AND NOT REPLACED. `_draw_massing` writes `predicted_frame_ms` into
    # `report` before this point, and a wholesale `report = {...}` here DISCARDED
    # it -- the probe read it back as "n/a", which is how I found it. A report
    # assembled in two places has to be merged in both.
    var summary := {
        "ok": true,
        "n_ground_vertices": ground_built.vertices.size(),
        "n_ground_triangles": ground_built.indices.size() / 3,
        "n_boxes": 0 if boxes == null else boxes.n_boxes(),
        "band_state": band_state,
        "exaggeration": exag,
        "placement": transform.origin,
    }
    for k in summary:
        report[k] = summary[k]
    return true


## Start the band's build. Separate from `bind_city` so the suite can bind a city
## and never start a thread, and so the caller decides when to spend 500 s.
func start_band() -> bool:
    if band_state != CityView.BAND_PENDING or _band_inputs.is_empty():
        return false
    if _thread != null:
        return false
    _band_started_us = Time.get_ticks_usec()
    _thread = Thread.new()
    var err := _thread.start(_build_band_on_worker.bind(_band_inputs))
    if err != OK:
        # ⚠ A THREAD THAT WOULD NOT START IS REPORTED, NOT RETRIED ON THE MAIN
        # THREAD. Building here would block for ~500 s and look like a hang,
        # which is the failure this whole path exists to avoid.
        _thread = null
        report["band_thread_error"] = err
        return false
    return true


## The worker. ⚠ IT CALLS THE SAME `CityGround.build` THE GATE CALLS and returns
## its `Built`; no mesh, no node and no resource is touched off the main thread.
func _build_band_on_worker(a: Dictionary) -> CityGround.Built:
    return CityGround.build(a["surface"], a["centres"], a["clip"], int(a["tile_m"]),
            DemClip.Mode.BILINEAR, float(a["ox"]), float(a["oy"]),
            float(a["kerb_m"]), float(a["taper_m"]), a["s_at"])


## Swap the band in if it is ready. Returns true on the swap.
##
## ⚠ PUBLIC AND NOT ONLY CALLED FROM `_process`, because `_process` does not
## necessarily run in the gate, and a path the suite cannot reach is a path with
## no check.
func poll_band() -> bool:
    if _thread == null:
        return false
    if _thread.is_alive():
        return false
    var built: CityGround.Built = _thread.wait_to_finish()
    _thread = null
    if built == null or not built.problems.is_empty():
        band_state = CityView.BAND_NONE
        report["band_why"] = ("the band refused: %s"
                % ", ".join(PackedStringArray(built.problems)) if built != null
                else "the band's worker returned nothing")
        return false
    # ⚠ WHOLE, NEVER PARTIAL. The mesh is made and attached in one step, so
    # there is no frame in which half a band is on screen.
    band_built = built
    _band_mi = _draw_surface(_band_mi, BAND_CHILD, band_built)
    band_state = CityView.BAND_DRAWN
    report["n_band_triangles"] = band_built.indices.size() / 3
    report["band_seconds"] = float(Time.get_ticks_usec() - _band_started_us) / 1000000.0
    return true


func _process(_delta: float) -> void:
    poll_band()


## The status line, for a panel to show. The wording is `CityView`'s, so it can
## be asserted without a scene.
func band_status() -> String:
    var secs := 0.0
    if band_state == CityView.BAND_PENDING and _band_started_us > 0:
        secs = float(Time.get_ticks_usec() - _band_started_us) / 1000000.0
    return CityView.band_status_text(band_state, secs)


## ⚠ `add_surface_from_arrays` OVER THE BUILT ARRAYS, AND THAT IS THE CLAIM.
## Nothing here recomputes a vertex or an index; `CityView.ground_arrays` assigns
## them.
func _draw_surface(mi: MeshInstance3D, child: String,
        built: CityGround.Built) -> MeshInstance3D:
    var mesh := ArrayMesh.new()
    if built.indices.size() > 0:
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
                CityView.ground_arrays(built))
    if mi == null:
        mi = MeshInstance3D.new()
        mi.name = child
        add_child(mi)
    mi.mesh = mesh
    return mi


## ⚠ A MULTIMESH AND NOT 12 TRIANGLES A BOX. 127,640 boxes at the city's 2039
## would be 1.53 M triangles of geometry; as instances it is one cube and a
## transform each, read from `box_xz`, `base_h` and `top_h`. The committed cost
## model (`city_massing.gd`) predicts 51.46 ms a frame at that count, which is
## REPORTED and asserted nowhere: its own caveats say every instance is in
## frustum, that the coefficient is per machine and per renderer, and that
## nothing extrapolates. The figure that counts is the one measured at the look.
func _draw_massing(origin_x: float, origin_y: float) -> void:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    var cube := BoxMesh.new()
    cube.size = Vector3.ONE
    mm.mesh = cube
    mm.instance_count = boxes.n_boxes()
    for i in boxes.n_boxes():
        mm.set_instance_transform(i,
                CityView.massing_transform(boxes, i, origin_x, origin_y))
    if _massing_mi == null:
        _massing_mi = MultiMeshInstance3D.new()
        _massing_mi.name = MASSING_CHILD
        add_child(_massing_mi)
    _massing_mi.multimesh = mm
    report["predicted_frame_ms"] = CityMassing.predicted_frame_ms(boxes.n_boxes())


## ⚠ A THREAD MUST BE JOINED BEFORE THE NODE GOES, or Godot reports a leaked
## thread at exit and the gate's log fills with it.
func _exit_tree() -> void:
    if _thread != null:
        if _thread.is_started():
            _thread.wait_to_finish()
        _thread = null
