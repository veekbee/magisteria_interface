extends SceneTree

## §25 817 landing 2: THE CLIENT'S DECLARATION OF THE BAND AT `ga-1503010406` 2039.
##
## Writes `measurements/band_ga-1503010406_2039.json`. The gate reads it instead
## of building this city-year, because the build costs 362 s of the four years'
## 399 s — and it refuses the declaration outright when the digests below have
## moved, so a stale figure cannot be read as a measured one.
##
## ⚠⚠ WHAT THIS CANNOT CHECK, SAID PLAINLY, in the settlement gate's own words
## because they are exactly right: A DIGEST ASSERTS SELF-CONSISTENCY, NEVER
## PROVENANCE. A file edited by hand to agree with itself would pass. The defence
## is that THIS EMITTER REFUSES RATHER THAN DEFAULTS, and that the wrapper refuses
## a dirty tree, not that the gate can tell. Written here so no reader mistakes
## the scope.
##
## ⚠ `measured_at_commit` IS MEASURED AND NOT TYPED. The wrapper passes
## `git rev-parse --short HEAD`. §23.1104: where a measurement was TAKEN and where
## bytes came to REST are different notions, and conflating them once put a wrong
## sha in a pin that then propagated consistently and passed its own
## internal-consistency test.
##
## ---------------------------------------------------------------------------
## THE SUBJECT OF THIS DECLARATION — THE MANAGER'S CONSTRUAL, RECORDED AS THEIRS
## ---------------------------------------------------------------------------
## Heading 2's sentence opens "the triangles the client BUILDS for the
## settlement's ground"; "those it draws and those it collides with" elaborates
## which built sets are measured WHERE BOTH EXIST. Neither existed when this was
## written — nothing in `src/` drew or collided this ground, and no scene carried
## a collider — and 817's own item (4) already fixed the relation: 813 draws the
## band from the arrays the gate measures. So the subject is the BUILT CUT MESH,
## and 813 inherits the obligation to draw exactly that mesh and collide with
## nothing else, or to re-measure.
##
## ⚠ AMENDED AT §25 backlog 813, WHICH IS THE OBLIGATION ABOVE BEING DISCHARGED.
## `src/dressing/city_node.gd` NOW DRAWS THIS GROUND, from `Built.vertices` and
## `Built.indices` themselves — the manager ruled (B) as identity of arrays, so
## the drawn set and the measured set are one set and the elaboration's "where
## both exist" is satisfied rather than sidestepped. STILL NO COLLIDER: no scene
## carries one, which is the "collide with nothing else" half, and adding one
## later is a re-measure and not a free change. The sentence above is left
## standing as the construal it was, dated, because a construal quietly rewritten
## once it comes true is indistinguishable from one that was always obvious.
##
## This construal is the MANAGER'S, cited at 817 item (4), and is recorded as
## theirs rather than as this file's reading. If design reads that sentence
## differently at the next rev, it reverses a NAMED construal rather than
## discovering an unstated one.
##
## ⚠ AND FIXING `pyramid_field.gd:111` WILL STALE THIS DECLARATION BY DESIGN.
## That line compares two narrowed absolute coordinates with `==` inside
## `height_at_world`, which is `S₀`'s entry — a flat spot of about an ulp around
## every pyramid node. It is in the digest set below ON PURPOSE: when it changes,
## this declaration must go stale, which is what a digest set is for. Whoever
## fixes it should EXPECT the re-emit rather than discover it.

const CONTRACT := "res://assets/dressing_massing/massing_contract.json"
const OUT_PATH := "measurements/band_ga-1503010406_2039.json"
const CITY := "ga-1503010406"
const YEAR := 2039
const DRESS := "res://assets/dressing/ga-1503010406/"
const RENDERS := "res://assets/dressing_renders/ga-1503010406/"
const DEM := "res://assets/dressing_dem/city/"

## THE DERIVED CLOSURE: every file whose bytes decide a figure below. Named
## rather than walked, because a walker would have to resolve `class_name` across
## the tree and a wrong closure that LOOKS derived is worse than a listed one that
## says it is listed.
const CODE_CLOSURE := [
    "res://src/dressing/city_ground.gd",
    "res://src/dressing/seam_blend.gd",
    "res://src/dressing/city_surface.gd",
    "res://src/dressing/dressing_centres.gd",
    "res://src/dressing/dressing_fold.gd",
    "res://src/dressing/dem_clip.gd",
    "res://src/dressing/massing_city.gd",
    "res://src/terrain/pyramid_field.gd",
    "res://src/terrain/tile_pyramid.gd",
    "res://src/terrain/heightfield.gd",
    "res://src/terrain/detail_field.gd",
]

## THE INPUTS, which a code-only digest set would miss entirely: the band's
## figures move if the DEM moves, and no amount of unchanged code would say so.
##
## ⚠ THE PINS ARE DIGESTED, NOT THE BYTES THEY NAME, and that is deliberate
## rather than lazy. `S0` reads the tile pyramid, whose PIN carries each tile's
## own digest -- so digesting the PIN covers every tile byte transitively, which
## is what "named by the PINs the client already holds" asks for, and avoids
## re-hashing hundreds of PNGs on every emit. The same holds for the DEM's PIN
## beside its clip.
const INPUT_FILES := [
    "res://assets/dressing_massing/massing_contract.json",
    "res://assets/dressing/ga-1503010406/manifest.json",
    "res://assets/dressing/ga-1503010406/tiles.jsonl",
    "res://assets/dressing/ga-1503010406/features.jsonl",
    "res://assets/dressing/ga-1503010406/routes.jsonl",
    "res://assets/dressing/ga-1503010406/PIN",
    "res://assets/dressing_dem/city/clip.json",
    "res://assets/dressing_dem/city/PIN",
    "res://assets/terrain/tiles/PIN",
]


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() < 1 or str(args[0]).strip_edges().is_empty():
        _refuse("no commit was passed. `measured_at_commit` is MEASURED by the "
                + "wrapper and never typed, so its absence is a refusal and not a default")
        return
    var sha := str(args[0]).strip_edges()

    var contract := _doc(CONTRACT)
    var consts: Dictionary = contract.get("constants", {})
    var tile_m := int(consts.get("dressing.tile_m", 0))
    var kerb_m := float(consts.get("ground.kerb_m", 0.0))
    var taper_m := float(consts.get("ground.taper_m", 0.0))
    if tile_m <= 0 or kerb_m <= 0.0 or taper_m <= 0.0:
        _refuse("the contract carries tile_m %d, kerb %.9f, taper %.9f -- any of those "
                % [tile_m, kerb_m, taper_m] + "missing makes every figure below wrong")
        return

    # ⚠ NO HEIGHTFIELD. `S0` is `PyramidField.over(tp, 0).height_at_world`, which
    # reads the TILE PYRAMID and nothing else -- the band test loads a
    # `DetailField` over the heightfield for its own other purposes, and carrying
    # that here would put a file in the digest set that decides nothing.
    var tp := TilePyramid.load_from()
    if not tp.is_loaded():
        _refuse("the tile pyramid is not loaded, and `S0` is read from it. A band "
                + "measured without `S0` would be a different quantity")
        return
    var pf := PyramidField.over(tp, 0)
    if not pf.is_loaded():
        _refuse("`PyramidField.over(tp, 0)` is not loaded -- that is S0's own finest "
                + "level and a coarser one is NOT a substitute")
        return

    # ⚠ THE CENTRES BIND TO THE DRESSING'S IDENTITY, not to a file path, and my
    # first call passed `tiles.jsonl` and the renders directory as if it were two
    # paths. `CityGround` then refused in 1 s with "the centres are not bound" --
    # which is the refusal working: it declined to measure rather than placing a
    # ground on unbound centres. The real binding is the manifest's `lattice`
    # against `DressingLoad`'s COMPUTED dressing sha, which is what the suite's
    # own `_city_centres` does and what I should have mirrored instead of
    # guessing a signature.
    var man := _doc(DRESS + "manifest.json")
    var dload := DressingLoad.load_from(DRESS + "PIN", DRESS)
    if man.is_empty() or not dload.is_present():
        _refuse("the dressing's manifest or PIN is absent, so the centres cannot bind "
                + "to an identity and the ground would sit on nothing")
        return
    var centres := DressingCentres.load_from(str(man.get("lattice", "")),
            dload.computed_dressing_sha256, RENDERS)
    if centres == null or centres.origin_m.size() != 2:
        _refuse("the dressing's centres did not load or carry no origin, so there is "
                + "no frame to measure in")
        return
    var clip := DemClip.load_from(DEM)
    if clip == null:
        _refuse("the DEM clip did not load; `H` comes from it")
        return
    var rows := DressingFold.read_rows(DRESS + "tiles.jsonl")
    var frows := DressingFold.read_rows(DRESS + "features.jsonl")
    var rrows := DressingFold.read_rows(DRESS + "routes.jsonl")
    if rows.is_empty():
        _refuse("no tile rows were read for %s, so the surface would be empty" % CITY)
        return
    var surface := MassingCity.surface_tiles(YEAR, rows, frows, rrows)
    if surface.is_empty():
        _refuse("the surface tile set is empty at %d, so there is no domain and no band"
                % YEAR)
        return

    var s0 := func(x: float, y: float) -> float:
        return pf.height_at_world(x, y)
    var t0 := Time.get_ticks_usec()
    var b := CityGround.build(surface, centres, clip, tile_m, DemClip.Mode.BILINEAR,
            float(centres.origin_m[0]), float(centres.origin_m[1]), kerb_m, taper_m, s0)
    var build_s := float(Time.get_ticks_usec() - t0) / 1000000.0
    if not b.problems.is_empty():
        _refuse("CityGround refused: %s" % ", ".join(PackedStringArray(b.problems)))
        return

    # ---- DECISION 1040: A ZERO COUNT IS REFUSED; A ZERO MAXIMUM IS NOT ----
    # ⚠⚠ AND THIS IS THE CALLER, which is the half that has been missing. A control
    # proving `_refuse_zero_count` refuses is not a control proving anything asks
    # it to. Every count that reaches the declaration passes through here, and the
    # maxima deliberately do NOT: `kerb_box_max_m` is legitimately small and a
    # maximum of 0 is a reading, while a count of 0 means nothing ran.
    var points := (int(b.n_band_points.get("vertex", 0))
            + int(b.n_band_points.get("midpoint", 0))
            + int(b.n_band_points.get("centroid", 0)))
    var n_tri := (b.indices.size() - b.band_index_start) / 3
    for pair: Array in [["kerb_seam_n", points], ["band_triangles", n_tri],
            ["n_collar_squares", b.n_collar_squares], ["n_crease_squares", b.n_crease_squares]]:
        if int(pair[1]) <= 0:
            _refuse(("%s is %d. Decision 1040 refuses a zero COUNT as it refuses an "
                    % [str(pair[0]), int(pair[1])])
                    + "absent field: a condition that reads well because nothing ran is "
                    + "the worst reading this file could publish")
            return

    var doc := {
        "_what": ("§25 817: the band at %s %d, measured once and declared, because "
                % [CITY, YEAR]) + "building it costs 362 s of the four years' 399 s.",
        "_the_limit": ("A digest asserts SELF-CONSISTENCY, never PROVENANCE. A file "
                + "edited by hand to agree with itself would pass this gate. The defence "
                + "is that the emitter refuses rather than defaults and that its wrapper "
                + "refuses a dirty tree -- not that the gate can tell."),
        "_the_subject_is_the_built_cut_mesh": ("The manager's construal, cited at 817 "
                + "item (4) and recorded as theirs: heading 2's sentence opens with the "
                + "triangles the client BUILDS, and the draws/collides clause elaborates "
                + "which built sets are measured where both exist. Neither exists yet, "
                + "and 813 draws the band from the arrays the gate measures -- so 813 "
                + "inherits the obligation to draw exactly this mesh and collide with "
                + "nothing else, or to re-measure."),
        "_pyramid_field_111_will_stale_this": ("`pyramid_field.gd` is in the closure ON "
                + "PURPOSE. Its line 111 compares two narrowed absolute coordinates with "
                + "`==` inside `height_at_world`, which is S0's entry, giving a flat spot "
                + "of about an ulp around every pyramid node. Fixing it MUST stale this "
                + "declaration, and whoever fixes it should expect the re-emit."),
        # ⚠⚠ 1.0, AND MEASURED RATHER THAN COPIED. Gate 35 went red on one
        # check out of 13,347: a measurements/ file recording metres must record
        # the vertical exaggeration those metres were taken at, because plant
        # height and relief carry the factor while horizontal distance does not,
        # so a range here would not be a range in the field and a reader could not
        # tell by how much. Every other file in measurements/ records 1.0 and I
        # did not copy that: the band's height path never touches an
        # exaggeration, and `terrain_mesh.gd` records that the space is 1:1 with
        # only the SHADING exaggerated. The band samples the DEM clip and the
        # pyramid directly and never goes through a view.
        # `measure_cross_parent.gd` is the precedent for saying so.
        #
        # ⚠ AMENDED AT §25 backlog 813. This comment used to say `exaggeration`
        # "appears NOWHERE in `src/dressing/`", and that sentence stopped being
        # true the moment 813 added `src/dressing/city_view.gd`. The claim that
        # matters is unchanged and is now stated as what it always was: NO
        # MEASURED PATH READS AN EXAGGERATION. `city_view.gd` is a drawing layer,
        # it is in neither this emitter's code closure nor the gate's derivation,
        # and it applies the factor to the NODE'S TRANSFORM rather than to a
        # vertex, precisely so the drawn vertices stay the measured ones
        # (decision 2240 (2)). A grep standing in for the claim it was evidence
        # for is how a comment outlives its own truth -- the defect §25 backlog
        # 818 was filed for, one cell wide.
        "vertical_exaggeration": 1.0,
        "_vertical_exaggeration_is": ("1.0 because this band is measured from the DEM "
                + "clip and the tile pyramid DIRECTLY, never through a view. No measured "
                + "path reads an exaggeration: the view's factor applies to the drawn "
                + "node's transform and to shading, never to a measured vertex."),
        "city": CITY,
        "year": YEAR,
        "measured_at_commit": sha,
        # ⚠ `build_seconds` IS DELIBERATELY NOT A FIELD HERE, and this line is
        # what stops it being added back as an oversight. It is a TIMING of the
        # machine the emit ran on, not a measurement of the band: it changes
        # when nothing about the geometry has, so a declaration carrying it
        # cannot be compared byte for byte across two emits of the same tree.
        # The manager's recorded deferral (§25 817 landing 2 §9) moved it out
        # into the emit's PRINTED output at the first re-emit needed anyway,
        # which is this one -- §25 backlog 813's axis change moves
        # `city_ground.gd`'s digest and so forces it. It is still reported: see
        # the `build %.3f s` line in the summary print below.
        "_build_seconds_is_printed_not_declared": ("a timing of the machine, not of the "
                + "band: it moves when the geometry does not, so it is printed by the "
                + "emit and kept out of the declaration that gets compared"),
        "contract": {"tile_m": tile_m, "kerb_m": kerb_m, "taper_m": taper_m},
        "declaration": {
            "kerb_seam_max_m": maxf(b.band_max_vertex,
                    maxf(b.band_max_midpoint, b.band_max_centroid)),
            "kerb_seam_n": points,
            "a_vertex_max_m": b.band_max_vertex,
            "b_midpoint_max_m": b.band_max_midpoint,
            "b_centroid_max_m": b.band_max_centroid,
            "n_tri_crease_inside": b.n_tri_crease_inside,
            "n_tri_crease_beyond": b.n_tri_crease_beyond,
            "n_tri_cell_line_crossed": b.n_tri_cell_line_crossed,
            "n_pair_unclassified": b.n_pair_unclassified,
            "n_face_mismatch": b.n_face_mismatch,
            "n_band_tri_inverted": b.n_band_tri_inverted,
            "n_band_tri_degenerate": b.n_band_tri_degenerate,
            "n_band_lat_disagree": b.n_band_lat_disagree,
            "n_band_narrow_would_differ": b.n_band_narrow_would_differ,
            "n_band_lat_checked": b.n_band_lat_checked,
            "n_collar_squares": b.n_collar_squares,
            "n_collar_at_zero": b.n_collar_at_zero,
            "n_collar_at_taper": b.n_collar_at_taper,
            "n_collar_between": b.n_collar_between,
            "n_crease_squares": b.n_crease_squares,
            "n_crease_cells": b.n_crease_cells,
            "n_node_concave": b.n_node_concave,
            "n_node_pinch": b.n_node_pinch,
            "band_triangles": n_tri,
            "band_area2": b.band_area2,
            "collar_area2": b.collar_area2,
            # ⚠ WHERE THE WORST READING IS, not only what it is. If
            # `kerb_seam_max_m` comes in over the kerb the LOCATION is the first
            # thing a plan needs, and a declaration carrying only the maximum
            # would send the next step back to a re-run to find it.
            "band_max_at": b.band_max_at,
            "worst_b": b.band_worst_b,
        },
        # ⚠ WHAT THE CONTEXT DOES NOT CARRY, SAID RATHER THAN OMITTED:
        # `band_worst_b` records the crease and obtuse flags, the gradient angle,
        # the kind of point and its lattice position -- from which the collar
        # square is `lu / wu` -- but NOT that square's own cut. `Built` exposes the
        # cut only as the two histograms, never per square. So a reader can place
        # the worst reading and say whether it is creased, and cannot say what cut
        # the square carried without a further instrument.
        "_worst_b_has_no_per_square_cut": ("`band_worst_b` carries creased, obtuse, "
                + "ang, kind and the lattice position, but `Built` exposes the cut "
                + "only as histograms, so the worst reading's own cut is not here."),
        "digests": _digests(),
    }

    var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
    if f == null:
        _refuse("could not open %s for writing" % OUT_PATH)
        return
    f.store_string(JSON.stringify(doc, "  ") + "\n")
    f.close()
    print("emit_band_2039: wrote %s at %s" % [OUT_PATH, sha])
    print("  kerb_seam_max_m %.9f m over kerb_seam_n %d points; crease inside %d, beyond %d"
            % [float((doc["declaration"] as Dictionary)["kerb_seam_max_m"]), points,
               b.n_tri_crease_inside, b.n_tri_crease_beyond])
    print("  (a) %.9f  (b) mid %.9f  cen %.9f   against kerb %.6f"
            % [b.band_max_vertex, b.band_max_midpoint, b.band_max_centroid, kerb_m])
    print("  worst at: %s" % b.band_max_at)
    # ⚠⚠ SORTED BEFORE SHOWING, because `band_worst_b` holds the twenty
    # largest IN ARBITRARY ORDER -- `_note_b` evicts the smallest and writes into
    # its slot, so the array is a SET of the top twenty and not a ranking. The
    # first emit printed the first five of it under the label "the top five worst
    # readings", and the declared maximum was not among them. The DATA was right
    # -- `worst_b`'s largest matched `band_max_at` exactly -- and only the label
    # was false, which is the same defect as item 1 printing a withdrawn geometry
    # under a live field's name. A label that outruns its data misleads exactly as
    # much as a wrong number.
    var ranked := b.band_worst_b.duplicate()
    # the comparator is NAMED rather than inline: a wrapped inline lambda is a
    # parse error, and that is what 0cd2e06 shipped.
    var by_d := func(x, y) -> bool:
        return float((x as Dictionary)["d"]) > float((y as Dictionary)["d"])
    ranked.sort_custom(by_d)
    var shown := 0
    for w in ranked:
        if shown >= 5:
            break
        shown += 1
        var r: Dictionary = w
        print(("    %.9f m  %s  tri@%d  lat (%d, %d)  sq (%d, %d)  crease %s obt %s"
                % [float(r["d"]), str(r["kind"]), int(r["at"]), int(r["lu"]), int(r["lv"]),
                   int(r["lu"]) / 504, int(r["lv"]) / 504,
                   "YES" if bool(r["creased"]) else "no",
                   "YES" if bool(r["obtuse"]) else "no"])
                + "  dir %.1f deg" % float(r["ang"]))
    print(("  counts: collar %d (at 0 %d, at taper %d, between %d), crease sq %d, "
            % [b.n_collar_squares, b.n_collar_at_zero, b.n_collar_at_taper,
               b.n_collar_between, b.n_crease_squares])
            + ("cell-line %d, unclassified %d, witness %d, lat_disagree %d, narrowed %d"
                    % [b.n_tri_cell_line_crossed, b.n_pair_unclassified, b.n_face_mismatch,
                       b.n_band_lat_disagree, b.n_band_narrow_would_differ]))
    print("  build %.3f s, %d band triangles, %d digests" % [build_s, n_tri,
            (doc["digests"] as Dictionary).size()])
    quit(0)


## Every digest, code and input together, keyed by path so the gate's comparison
## names the file that moved rather than reporting that something did.
##
## ⚠ A FILE THAT IS ABSENT IS A REFUSAL, NOT AN OMITTED KEY. An absent input whose
## digest is simply left out would let the declaration survive the input being
## deleted, which is the staleness this file exists to prevent.
func _digests() -> Dictionary:
    var out := {}
    for p: String in CODE_CLOSURE + INPUT_FILES:
        var d := _sha_of(p)
        if d.is_empty():
            _refuse("%s is in the digest set and could not be read. An absent file is a "
                    % p + "refusal, never an omitted key")
            return {}
        out[p] = d
    return out


func _refuse(why: String) -> void:
    print("emit_band_2039: REFUSED -- %s" % why)
    quit(3)


func _doc(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var v = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
    return v if typeof(v) == TYPE_DICTIONARY else {}


func _sha_of(path: String) -> String:
    var fa := FileAccess.open(path, FileAccess.READ)
    if fa == null:
        return ""
    var ctx := HashingContext.new()
    ctx.start(HashingContext.HASH_SHA256)
    ctx.update(fa.get_buffer(fa.get_length()))
    return "sha256:" + ctx.finish().hex_encode()
