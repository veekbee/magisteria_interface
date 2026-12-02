extends Node3D

## M1 plus M2a: the terrain viewer, with the contract inspector over it.
##
## The two halves consume different artefacts and neither reaches for the
## other's -- the inspector reads only `contract/schema.json`, the terrain only
## `assets/terrain/`. Keeping them independent is what makes each milestone's
## claim checkable: if the terrain fails, the inspector still renders, and the
## report says which one did what.

@onready var _terrain: TerrainView = $TerrainView
@onready var _city: CityNode = $CityView
@onready var _inspector: InspectorPanel = $UI/Scroll/Inspector
@onready var _controls: VBoxContainer = $UI/Controls

## §25 backlog 813. REPORTED SEPARATELY, like every milestone here: a city that
## does not load must not read as a terrain failure, and the viewer stays usable
## without one. A clone that has not fetched the dressing artefacts has no city,
## and that is a refusal with a reason rather than a blank scene.
var city_report: Dictionary = {}

var terrain_report: Dictionary = {}
var field_report: Dictionary = {}
var scrubber: FieldScrubber = null


## The year the city is drawn at. 1890 is the explorer's own default, and it is
## also the cheap end: the declared 2039 band is a ~507 s build while 1890's
## domain is 21,540 triangles against 686,292.
var _city_year_chosen := 1890


func _city_year() -> int:
    return _city_year_chosen


## §25 backlog 813's selection, through `CitySelection` so the clamp and the
## manifest check are the explorer's and not a second copy. The span is the
## COMMITTED one here -- this scene has no session -- which is why the clamp
## takes a span rather than reading one.
func set_city_year(y: int) -> void:
    var sel := CitySelection.new()
    if not sel.choose(CityNode.CITY, CityNode.CITY, y,
            ExplorerView.LO, ExplorerView.HI):
        push_warning("city: %s" % sel.refusal)
        return
    if sel.year == _city_year_chosen:
        return
    _city_year_chosen = sel.year
    city_report = _bind_the_city()


## ⚠ THE PLACEMENT COMES FROM `TerrainMesh.world_to_mesh` AND IS NOT COMPUTED
## HERE. The city's arrays are local to `centres.origin_m`; the terrain's mesh
## space is centred on its own heightfield. `world_to_mesh` is that mapping's one
## implementation and it already carries the half-texel the probes needed, so
## recomputing the offset here would be a second version of it to drift.
func _bind_the_city() -> Dictionary:
    if _city == null:
        return {"ok": false, "why": "the scene has no CityView node, so main.gd's path is stale"}
    var inputs := CityNode.load_city(_city_year())
    if inputs.has("why"):
        return {"ok": false, "why": str(inputs["why"])}
    if not terrain_report.get("ok", false) or _terrain.terrain == null \
            or _terrain.heightfield == null:
        return {"ok": false, "why": ("the terrain did not build, so there is no mesh space "
                + "to place the city in. The city is drawn in the terrain's frame, not "
                + "in its own")}
    var centres = inputs["centres"]
    inputs["mesh_xz"] = _terrain.terrain.world_to_mesh(
            Vector2(float(centres.origin_m[0]), float(centres.origin_m[1])),
            _terrain.heightfield)
    inputs["exaggeration"] = _terrain.terrain.exaggeration

    # ---- THE BAND: `S0` IS THE PYRAMID'S FINEST LEVEL, as the declaration's is ----
    # ⚠ `PyramidField.over(tp, 0)` AND NOT A HEIGHTFIELD. `S` is the 100 m
    # pyramid's field, which is what the declared seam was measured against; a
    # heightfield here would draw a band against a different `S` than the one the
    # kerb was declared under.
    var tp := TilePyramid.load_from()
    if tp != null and tp.is_loaded():
        var pf := PyramidField.over(tp, 0)
        if pf != null and pf.is_loaded():
            inputs["s_at"] = func(x: float, y: float) -> float:
                return pf.height_at_world(x, y)
    if not _city.bind_city(inputs):
        return _city.report

    # ⚠⚠ THE BAND IS ONLY ASKED FOR WHEN THIS SCENE IS THE APPLICATION, and the
    # guard is `current_scene == self` rather than an env flag. The suite STAGES
    # this scene (`stage_the_main_scene` instantiates it and adds it to the root),
    # and a ~507 s band thread started there would add its cost and its
    # nondeterminism to a 716 s gate -- and `_exit_tree` joins the thread, so the
    # gate would also BLOCK at teardown waiting for a band no test reads. The
    # manager's ruling (C) is about what the owner sees on selection, not about
    # what the suite pays for.
    if get_tree() != null and get_tree().current_scene == self:
        _city.start_band()
    return _city.report


func _ready() -> void:
    terrain_report = _terrain.build()
    if terrain_report.get("ok", false):
        print("terrain: %d verts, %d quads, %d reaches over %d orders"
                % [terrain_report["vertices"], terrain_report["quads"],
                   terrain_report["reaches_drawn"], terrain_report["flowline_orders"]])
        if terrain_report.get("reaches_offmap", 0) > 0:
            push_warning("terrain: %d reaches fall outside the valid heightfield"
                    % terrain_report["reaches_offmap"])
    else:
        push_error("terrain: %s" % terrain_report.get("why", "unknown"))

    # §25 backlog 813, AFTER the terrain and never before it: the city's
    # placement is expressed in the terrain mesh's own space, so there is nothing
    # to place it against until the mesh exists.
    city_report = _bind_the_city()
    if city_report.get("ok", false):
        print("city: %s at %d -- %d ground triangles, %d boxes, band %s"
                % [CityNode.CITY, _city_year(), city_report["n_ground_triangles"],
                   city_report["n_boxes"], city_report["band_state"]])
    else:
        # ⚠ A WARNING AND NOT AN ERROR. The basin viewer is usable with no city,
        # and a clone without the fetched dressing artefacts is the ordinary
        # case rather than a broken build.
        push_warning("city: %s" % city_report.get("why", "unknown"))

    # M2 rides on M1 and is reported separately: a fixture failure must not
    # read as a terrain failure, and the viewer stays usable without one.
    field_report = _terrain.bind_fields()
    if field_report.get("ok", false):
        scrubber = FieldScrubber.new()
        scrubber.setup(_terrain.fixture)
        scrubber.changed.connect(_on_field_changed)
        _controls.add_child(scrubber)

        # M4. The legend is built before the first paint because the paint
        # writes to it: the share of the boundary that is real is part of what
        # the layer draws, not a note about it.
        contour_report = _terrain.bind_contours()
        legend = ContourLegend.new()
        legend.setup()
        _controls.add_child(legend)
        for d in contour_report.get("sets", []):
            print("contours: %s %s @ %s %s, %d days"
                    % [d["window"], d["row"], String.num(d["threshold"], 4), d["unit"],
                       d["days"]])
        if not contour_report.get("ok", false):
            push_warning("contours: %s" % contour_report.get("why", "unknown"))

        family_report = _terrain.bind_families()
        if family_report.get("ok", false):
            print("families: %s for wire groups %s%s"
                    % [str(family_report["families"]), str(family_report["wire_groups"]),
                       "" if family_report["missing"].is_empty()
                            else ", MISSING " + str(family_report["missing"])])
            for m in family_report["missing"]:
                push_warning("families: the wire names life form %s and no family answers it" % m)
        else:
            push_warning("families: %s" % family_report.get("why", "unknown"))

        # Post-M0: the basin on screen is an ancestor trace that fails several
        # of its acceptance criteria, so the verdict belongs on the picture
        # rather than in a paragraph somebody has to remember. It is READ from
        # the manifest, and the manifest carries none today -- which the banner
        # says out loud, because a silent banner and a passing run look alike.
        verdict = AncestorVerdict.read_from(_terrain.fixture.manifest)
        provenance = ProvenanceClaim.read_from(_terrain.fixture.manifest)
        verdict_banner = VerdictBanner.new()
        verdict_banner.setup()
        _controls.add_child(verdict_banner)
        # SECOND IN THE COLUMN, ABOVE THE FOLD. The controls hold more than an
        # 800 px window shows, so something is always cut, and the order is
        # what decides WHICH. Built third, the banner ran off the bottom: the
        # fifth named fail stopped mid-sentence and the probe panel below it
        # was displaced off screen entirely -- photographed at the default size
        # every other shot in `shots/` was taken at. The disclaimer is the one
        # panel whose whole job is to survive into a screenshot, so it goes
        # where truncation cannot reach it and the interactive panels, which a
        # reader can always scroll or resize to, take the cut instead.
        _controls.move_child(verdict_banner, 1)
        verdict_banner.show_verdict(verdict)
        verdict_banner.show_provenance(provenance)
        print("verdict: %s" % verdict.headline())
        for l in verdict.staleness_lines():
            print("verdict:   %s" % l)
        for l in provenance.lines(provenance.drawable_counts(_terrain.fixture)):
            print("fixture: %s" % l)
        for l in provenance.declaration_mismatches(_terrain.fixture):
            print("fixture: DECLARED != SHIPPED -- %s" % l)
        for f in verdict.named_not_evaluable():
            print("verdict:   NOT EVALUABLE — %s" % f)
        for f in verdict.named_fails():
            print("verdict:   %s" % f)
        # WARNED ON THE REASON, NOT ON THE STATE. This fired for every state but
        # SCORED, and EQUIVALENT carries no `why` because nothing is wrong with
        # it -- so every run printed a bare `WARNING: verdict:` with nothing
        # after the colon. A warning with an unreadable reason is a warning
        # somebody learns to scroll past, and the one this file will need to be
        # read is DECLARED_STALE, arriving with a whole sentence behind it.
        if not verdict.why.is_empty():
            push_warning("verdict: %s" % verdict.why)

        probe_panel = ProbePanel.new()
        probe_panel.setup(_terrain.fixture)
        _controls.add_child(probe_panel)
        _terrain.probed.connect(_on_probed)

        var c := scrubber.current()
        if not c.is_empty():
            _on_field_changed(c["window"], c["row"], c["day"], c["group"])
        var burn := _terrain.burn_edge(str(field_report["windows"][0]), 0)
        if not burn.get("has_edge", false):
            # Decision 892 draws a burn perimeter as a real edge. This trace has
            # none, and saying so is the honest output -- contouring anyway
            # would draw a curve wherever the threshold cut the noise.
            push_warning("burn: %s" % burn.get("verdict", "no verdict"))
        print("fields: %d px resolved, %d rows, windows %s"
                % [field_report["resolved_px"], field_report["rows"].size(),
                   str(field_report["windows"])])
        for w in field_report["refused"]:
            for r in field_report["refused"][w]:
                push_warning("fixture %s: %s not carried" % [w, r])
    else:
        push_warning("fields: %s" % field_report.get("why", "unknown"))

    # THE `~` CONSOLE, built last because it binds over everything above it.
    # Its three prefixes are partitioned from birth -- see `dev_console.gd`;
    # `probe.*` reads the artefact and is absent by construction against a live
    # producer, `world.*` is a development verb and does not exist client-side
    # in production. The console decides that at REGISTRATION, so a verb this
    # build may not have is a verb that was never created.
    if field_report.get("ok", false):
        console = DevConsole.new()
        console.producer_kind = str(_terrain.bundle.producer.get("kind", "")) \
                if _terrain.bundle != null else ""
        console.dev_build = OS.is_debug_build()
        console.setup()
        $UI.add_child(console)
        verbs = ConsoleVerbs.new()
        verbs.bind(console, _terrain)
        print("console: %d verbs%s" % [console.names().size(),
                "" if console.absent_prefixes().is_empty()
                        else ", absent " + str(console.absent_prefixes().keys())])

    var doc := _inspector.document
    if doc == null:
        doc = SchemaLoader.load_from_file(InspectorPanel.ARTEFACT_PATH)
        _inspector.document = doc
        _inspector.rebuild()
    for r in doc.reports:
        push_warning("contract: %s" % r)
    if doc.refused:
        push_error("contract REFUSED: %s" % doc.refusal_reason)


var flow_report: Dictionary = {}
var burn_report: Dictionary = {}
var contour_report: Dictionary = {}
var contour_day_report: Dictionary = {}
var legend: ContourLegend = null
var probe_panel: ProbePanel = null
var probe_report: Dictionary = {}
var family_report: Dictionary = {}
var scatter_report: Dictionary = {}
var verdict: AncestorVerdict = null
var provenance: ProvenanceClaim = null
var verdict_banner: VerdictBanner = null
var console: DevConsole = null
var verbs: ConsoleVerbs = null

## Degrees of pan per pixel of mouse movement while embodied. The same quarter
## degree `free_flight.gd` uses, so a person's hand means the same thing in
## both.
const LOOK_DEGREES_PX := 0.25


## DRIVING THE BODY. Fly mode is available now; walk mode is gated on the tile
## pyramid, and `DebugPlayer.walk_available` refuses it with the arithmetic
## rather than a comment.
##
## THE ORDER HERE IS THE WHOLE CLAIM. The body moves, the producer is asked for
## a bundle for where it now stands, and the camera is placed at the
## observation point THE BUNDLE REPORTS. The camera is never told a height. If
## the producer ever answers differently -- a posture, a stature, a real
## envelope -- the view follows without a line changing here, which is what
## "the camera coincides with the observation point" has to mean to be worth
## saying.
func _process(delta: float) -> void:
    if verbs == null or verbs.body == null or _terrain.producer == null:
        return
    var body: DebugPlayer = verbs.body
    if console != null and console.visible:
        # Typing a command is not walking.
        delta = 0.0
    var intent := Vector2(
            float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
            float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S)))
    body.step(_terrain.bundle, delta, intent)
    if not body.flying:
        var here := Vector2(body.ground[0], body.ground[2])
        body.settle(_terrain.terrain.drawn_surface_y(here, _terrain.heightfield))

    _terrain.observer = body.observer()
    var moment: Dictionary = _terrain.shown
    if moment.is_empty():
        return
    _terrain.bundle = _terrain.producer.bundle_for(str(moment["window"]), int(moment["day"]),
            _terrain.observer)
    _place_camera_at_the_reported_point(body)


func _place_camera_at_the_reported_point(body: DebugPlayer) -> void:
    var cam: Camera3D = _terrain.rig.fly
    if cam == null:
        return
    var eye := _terrain.bundle.observation_point
    if eye.size() != 3:
        return
    # World metres into the coordinates the scene is drawn in. The precision
    # the bundle carried is spent HERE, at a named place, rather than lost in
    # a container three steps earlier.
    var mesh := _terrain.terrain.world_to_mesh(Vector2(eye[0], eye[2]), _terrain.heightfield)
    cam.position = Vector3(mesh.x, float(eye[1]) * _terrain.terrain.exaggeration, mesh.y)
    cam.rotation = Vector3(deg_to_rad(body.pitch_degrees), deg_to_rad(-body.heading_degrees), 0.0)


func _unhandled_input(event: InputEvent) -> void:
    if verbs == null or verbs.body == null:
        return
    if console != null and console.visible:
        return
    var motion := event as InputEventMouseMotion
    if motion != null and Input.get_mouse_button_mask() & MOUSE_BUTTON_MASK_RIGHT:
        verbs.body.heading_degrees = fmod(
                verbs.body.heading_degrees + motion.relative.x * LOOK_DEGREES_PX, 360.0)
        verbs.body.pitch_degrees = clampf(
                verbs.body.pitch_degrees - motion.relative.y * LOOK_DEGREES_PX, -85.0, 85.0)


func _on_field_changed(window: String, row: String, day: int, group: int) -> void:
    if not _terrain.show_field(window, row, day, group):
        push_warning("fields: could not paint %s/%s day %d" % [window, row, day])
    # M3: the day is one value. Flow and the field are painted from it together
    # so the rivers and the ground can never show different days.
    flow_report = _terrain.show_flow(window, day)
    if not flow_report.get("ok", false):
        push_warning("flow: %s" % flow_report.get("why", "unknown"))
    burn_report = _terrain.burn_edge(window, day)
    # M4: the same day again. The contour layer never asks the clock itself.
    contour_day_report = _terrain.show_contours(window, day)
    if legend != null:
        var cs: ContourSet = _terrain.contour_sets.get(window, null)
        if cs == null:
            legend.show_absent(window)
        else:
            legend.show_set(cs, day, contour_day_report)


## M4. The probe is assembled by the view that holds the cameras and the
## painted row; main only routes the answer to the panel.
func _on_probed(result: Dictionary) -> void:
    probe_report = result
    if probe_panel != null:
        probe_panel.show_probe(result)
    # M5 rides on the probe: the scatter needs a place to stand, and the point
    # the viewer just asked about is the one they are looking at.
    if str(result.get("state", "")) == CellProbe.RESOLVED and result.has("world"):
        # ON THE SOLVED HORIZON, like `free_flight`. The whole viewer is on
        # decision 1030's solve now (owner ruling, `owner_questions.md` row
        # 31); this panel held out one commit longer for a reason that turned
        # out to be the harness's and not the world's.
        #
        # WHAT THE REASON WAS, because it is worth not re-discovering: `k_res`
        # is a pinhole property, so a small viewport solves a small ceiling,
        # and the gate stood this scene at 64 px -- a 14.60 m ceiling, under
        # the 31.25 m placement floor for any plant shorter than ~2.1 m, which
        # dropped shrub and succulent to the field layer and cost the gate its
        # coverage of them. The 64 was Godot's default `Window.min_size`
        # standing in for a window headless does not have, not a size anyone
        # chose. The harness declares a real one now, so the ceiling here is
        # the ceiling a person gets.
        #
        # `k` IS THE FOURTH PARAMETER, and the three before it are spelled out
        # at their own defaults rather than left off. Passing the sentinel in
        # the second slot makes it a RADIUS of -1.0 -- a scatter over a
        # negative world that fails somewhere further down, describing
        # something other than what went wrong.
        scatter_report = _terrain.scatter_at(result["world"],
                TerrainView.SCATTER_HORIZON_M, VegetationScatter.NO_SCHEDULE,
                VegetationScatter.MAX_BUILT_INSTANCES,
                VegetationScatter.SOLVE_HORIZON)
        if probe_panel != null:
            probe_panel.show_scatter(scatter_report)
