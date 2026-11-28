extends SceneTree

## GA-4 item 6, STEP 1: THE TWO GROUNDS, MEASURED — no drawing, no ruling.
##
## The city's heights and the mesh's heights come from two different artefacts
## on two different grids:
##
##   the massing's ground  the DEM clip. Decision 2170 makes its interpolant THE
##                         surface, and item 4 built it: exact at 453 tile
##                         centres, worst difference 0 m. Cells are
##                         92.618533 x 82.786516 m -- non-square, and the
##                         `dem_100m_*` name is wrong, which its pin records.
##   the mesh's ground     the terrain export's heightfield, whose own pin says
##                         the GeoTIFFs it derives from are REPROJECTED ONTO THE
##                         HEIGHT PYRAMID'S GRID, not relabelled.
##
## ⚠ `src/terrain/terrain_view.gd` ALREADY REFUSES a scatter whose ground and the
## mesh's disagree. So if these two differ, item 6's wiring does not merely look
## wrong -- an existing refusal fires. This measures the difference BEFORE
## anything is drawn, so the ruling on which ground the city stands on is made on
## a number rather than on an expectation.
##
## ⚠⚠ IT RULES NOTHING. Reading (2) -- the mesh wins -- would re-found item 4 and
## move every plinth, since condition 2's plinth figures were measured against
## the clip. That choice is the manager's and design's. This tool reports.
##
## ⚠⚠⚠ AND IT COMPARES AGAINST THE PYRAMID'S NATIVE LEVEL, NOT THE OVERVIEW.
## A first cut of this tool sampled `Heightfield` -- `heightfield_overview.png`,
## whose manifest reads `pixel_size_m: 1000.0`. Against a 92.6 x 82.8 m clip that
## measures RESOLUTION and not reprojection, and it measures a number this
## repository already has: `NearFieldPatch`'s own header records that a plant on
## the overview's drawn plane stands a median 42.5 m from the ground the data
## holds, p95 252 m, worst 427 m. Re-deriving 42.5 m would have looked like an
## answer to the two-grounds question and been an answer to a solved one.
##
## The ground the owner stands on near the city is the near-field patch, built
## over the pyramid's NATIVE level: `z=0` at 100.0 m, of which the overview is
## the 10x10 `average`. So the comparison that the ruling turns on is the clip's
## interpolant against `TilePyramid.height_at_world(x, y, 0)` -- two ~100 m grids,
## one native to the source GeoTIFF and one reprojected. The overview is reported
## too, LABELLED AS THE KNOWN BASELINE, so a reader can see how much of any
## disagreement is resolution rather than grid.
##
## Usage: Godot --headless --script res://tools/measure_two_grounds.gd -- <year>
##
## Headless is CORRECT here and not a shortcut: nothing is drawn. The heightfield
## is a data class (`height_at_world`), the same one the graders sample, and no
## mesh, camera or window is built. The refusal of `--headless` belongs to the
## LOOK, not to a measurement.

const CONTRACT := "res://assets/dressing_massing/massing_contract.json"
const TERRAIN_DIR := "res://assets/terrain/"
const KERB_M := 0.3  ## `ground.kerb_m`, read from the contract below; this is the fallback.

## The look is on ga-1503010406 (owner rulings 2171 and 2180). The other two are
## measured as context and labelled so: the two-grounds question applies wherever
## a city would be drawn, but only the first decides the look.
const CITIES := [
    ["ga-1503010406", "res://assets/dressing/ga-1503010406/",
            "res://assets/dressing_renders/ga-1503010406/",
            "res://assets/dressing_dem/city/", true],
    ["ga-1504000507", "res://assets/dressing/ga-1504000507/",
            "res://assets/dressing_renders/ga-1504000507/",
            "res://assets/dressing_dem/ga-1504000507/", false],
    ["da6-compact", "res://assets/dressing/da6-compact/",
            "res://assets/dressing_renders/da6-compact/",
            "res://assets/dressing_dem/city/", false],
]


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        print("measure_two_grounds: a year is required")
        quit(2)
        return
    var year := int(args[0])
    # ⚠⚠ `measured_at_commit` IS MEASURED BY THE WRAPPER AND PASSED IN, NEVER
    # TYPED AND NEVER DERIVED HERE. §25 backlog 803 step A adds it because this
    # file published a `measured_at_utc` ONLY -- a timestamp names no bytes, and
    # these figures were quoted in a design record. §23.1104 is the row where a
    # wrong sha propagated consistently and passed the internal-consistency test;
    # a timestamp cannot even be checked that far.
    #
    # ⚠ A MISSING SECOND ARGUMENT IS A REFUSAL, NOT A BLANK. Writing the file with
    # an empty provenance field would publish a measurement that claims to name its
    # bytes and does not, which is worse than the `measured_at_utc`-only file it
    # replaces.
    if args.size() < 2 or str(args[1]).strip_edges() == "":
        print("measure_two_grounds: REFUSED -- no commit was passed. Run it through "
                + "tools/measure_two_grounds.sh, which measures HEAD and refuses a dirty "
                + "tree; a provenance field this tool filled in for itself would name "
                + "whatever happened to be checked out.")
        quit(2)
        return
    var at_commit := str(args[1]).strip_edges()
    var contract := _doc(CONTRACT)
    var cat := CatalogueContract.load_from()
    if contract.is_empty() or not cat.present:
        print("measure_two_grounds: REFUSED -- contract fetched: %s, catalogue present: %s"
                % [not contract.is_empty(), cat.present])
        quit(3)
        return
    var consts: Dictionary = contract.get("constants", {})
    var tile_m := int(consts.get("dressing.tile_m", 100))
    var kerb := float(consts.get("ground.kerb_m", KERB_M))

    var manifest := _doc(TERRAIN_DIR + "terrain_export.json")
    if manifest.is_empty():
        print("measure_two_grounds: REFUSED -- the terrain export's manifest is not fetched, "
                + "and it IS the mesh's ground. Without it there is nothing to compare the "
                + "clip against, and reporting the clip alone would answer a different "
                + "question while looking like an answer to this one.")
        quit(3)
        return
    var hf := Heightfield.load_from(manifest, TERRAIN_DIR + "heightfield_overview.png")
    if hf == null:
        print("measure_two_grounds: REFUSED -- the heightfield did not load")
        quit(3)
        return
    # THE GROUND THE RULING TURNS ON. 496 files, and `tools/verify.sh` calls the
    # pyramid genuinely optional -- so its absence is a REFUSAL here and never a
    # quiet fall back to the overview, which would answer the solved question
    # while looking like an answer to this one.
    var pyr := TilePyramid.load_from()
    if pyr == null or not pyr.is_loaded():
        print("measure_two_grounds: REFUSED -- the tile pyramid is not fetched. It is the "
                + "pyramid's NATIVE level (z=0, 100 m) that the near-field patch is built "
                + "over, and therefore the ground the city would stand on. The 1 km overview "
                + "is present but is NOT a substitute: comparing a 92.6 m clip against it "
                + "measures resolution, and NearFieldPatch already records that number "
                + "(median 42.5 m). Fetch the pyramid and run again.")
        quit(3)
        return
    var rows_out := {}
    print("measure_two_grounds: year %d, kerb bound %.3f m, tile %d m" % [year, kerb, tile_m])
    print("  native level z=0 pixel %.1f m; overview pixel %.1f m (the 10x10 average)"
            % [pyr.pixel_size_of(0), 1000.0])

    for c in CITIES:
        var ca: Array = c
        var name := str(ca[0])
        var dress := str(ca[1])
        var is_look := bool(ca[4])
        if not FileAccess.file_exists(dress + "tiles.jsonl"):
            print("  %-16s SKIPPED -- its dressing is not fetched" % name)
            continue
        var man := _doc(dress + "manifest.json")
        var load := DressingLoad.load_from(dress + "PIN", dress)
        if man.is_empty() or not load.is_present():
            print("  %-16s SKIPPED -- its dressing does not load" % name)
            continue
        var centres := DressingCentres.load_from(str(man.get("lattice", "")),
                load.computed_dressing_sha256, str(ca[2]))
        if centres == null or not centres.is_bound():
            print("  %-16s SKIPPED -- its centres are not bound" % name)
            continue
        var clip := DemClip.load_from(str(ca[3]))
        if not clip.present:
            print("  %-16s SKIPPED -- its DEM clip is not fetched" % name)
            continue
        var rows := DressingFold.read_rows(dress + "tiles.jsonl")
        var frows := DressingFold.read_rows(dress + "features.jsonl")
        var rrows := DressingFold.read_rows(dress + "routes.jsonl")
        var surface := MassingCity.surface_tiles(year, rows, frows, rrows)
        var zc := {}
        var diffs: Array = []
        var over_diffs: Array = []
        var off_surface := 0
        var tiles_of: Array = []      ## the tile key beside each difference
        var off_field := 0
        for k in surface:
            var tkey := str(k)
            var ctr := centres.centre_of(tkey)
            if ctr.size() < 2:
                continue
            var q: Array = []
            # ⚠⚠⚠ `CitySurface.h_at`, AND THIS IS THE REWIRE THAT MOVES THE
            # PUBLISHED QUANTILES. `off_surface` was the HULL's refusal, and
            # `n + off_surface` equalled the surface tile count exactly in all six
            # emitted rows -- 32 + 526 = 558, 12702 + 4796 = 17498, 38 + 103 = 141,
            # 53 + 105 = 158. So the p50/p90/worst in the committed files were
            # taken over the hull's INTERIOR and excluded between 24% and 94% of
            # each surface, and the excluded part is the domain BOUNDARY, which is
            # exactly where the terrain has not been re-seated. The figures move
            # and their direction is not predictable from the old spread.
            var a := CitySurface.h_at(ctr[0], ctr[1], centres.origin_m[0],
                    centres.origin_m[1], tile_m, clip, zc, q)
            if is_nan(a):
                # ⚠ THE FIELD KEEPS ITS NAME AND LOSES ITS OLD MEANING. It is no
                # longer "off the surface" -- heading 2 (iv) puts every surface
                # tile inside `H`. It can now only mean the CLIP has no datum
                # under a lattice centre `H` needs, which is true of none today,
                # so this is staked to emit 0 in all six rows.
                off_surface += 1
                continue
            var b := pyr.height_at_world(ctr[0], ctr[1], 0)
            var b_over := hf.height_at_world(ctr[0], ctr[1])
            # ⚠ OUTSIDE THE HEIGHTFIELD IS COUNTED, NEVER TREATED AS ZERO. The
            # gate log already carries "18 reaches fall outside the valid
            # heightfield", so this case is real here. A 0 would read as perfect
            # agreement at exactly the places where there is no answer.
            if is_nan(b):
                off_field += 1
                continue
            diffs.append(a - b)
            tiles_of.append(tkey)
            if not is_nan(b_over):
                over_diffs.append(a - b_over)
        if diffs.is_empty():
            print("  %-16s NO COMPARABLE CENTRE: %d off the surface, %d outside the "
                    % [name, off_surface, off_field] + "heightfield -- nothing measured")
            continue
        var absd: Array = []
        for d in diffs:
            absd.append(absf(float(d)))
        absd.sort()
        var over := 0
        for d in absd:
            if float(d) > kerb:
                over += 1
        print("  %-16s %s n=%-6d |diff| max=%-9.3f p50=%-8.3f p90=%-8.3f over %.2f m=%-6d (%.1f%%)"
                % [name, ("LOOK   " if is_look else "context"), diffs.size(),
                   float(absd[absd.size() - 1]), _q(absd, 0.50), _q(absd, 0.90),
                   kerb, over, 100.0 * float(over) / float(diffs.size())]
                + "  refused: %d off-surface, %d off-field" % [off_surface, off_field])
        rows_out[name] = {"n": diffs.size(), "tiles": tiles_of, "diff_m": diffs,
                "off_surface": off_surface, "off_field": off_field,
                "diff_overview_m": over_diffs, "is_look": is_look}
        # SIGNED, because a city floating above the mesh and one sunk into it are
        # different defects and |diff| cannot tell them apart.
        var signed_sorted: Array = diffs.duplicate()
        signed_sorted.sort()
        print("  %-16s          signed: min=%.3f p50=%.3f max=%.3f  (positive = the clip's "
                % ["", float(signed_sorted[0]), _q(signed_sorted, 0.50),
                   float(signed_sorted[signed_sorted.size() - 1])]
                + "surface sits ABOVE the pyramid's native ground)")
        # THE OVERVIEW, LABELLED. Not the comparison the ruling turns on; printed
        # so the resolution share is visible rather than guessed at.
        if not over_diffs.is_empty():
            var oa: Array = []
            for d in over_diffs:
                oa.append(absf(float(d)))
            oa.sort()
            print("  %-16s          vs the 1 km OVERVIEW (known baseline, not the ruling's "
                    % "" + "ground): |diff| max=%.3f p50=%.3f p90=%.3f"
                    % [float(oa[oa.size() - 1]), _q(oa, 0.50), _q(oa, 0.90)])
    _write_artefact(year, kerb, tile_m, pyr.pixel_size_of(0), rows_out, at_commit)
    quit(0)


## ⚠ THE PER-CENTRE DISTRIBUTION, WRITTEN OUT, AND WHY THAT IS THE REMEDY.
##
## This tool printed its quantiles and not its values. When heading 6.4 turned
## out to declare a different rank rule from the one coded here, THE REPORTED p90
## COULD NOT BE CORRECTED -- there was nothing to re-rank, only a summary, so a
## three-second re-run was the only route to a number that arithmetic should have
## given. Every other measurement tool in this tree writes its distribution to
## `measurements/` for exactly this reason. Now so does this one.
##
## ⚠ WORLD COORDINATES ARE DELIBERATELY NOT WRITTEN, only the tile key and the
## difference. `tools/check_decimals.py` records that at EPSG:5070 magnitudes a
## decimal with ten digits after the point is ALREADY one ulp wrong through
## Godot's reader -- measured on two coordinates of one committed ring, one wrong
## and one right. A centre position is such a magnitude; a difference of a few
## metres is not. Writing the differences keeps every value far from that edge,
## and the tile key recovers the position exactly through `centres.json`'s own
## relation whenever it is wanted.
##
## ⚠ SIX DECIMALS, which is a micrometre: far finer than any quantile or kerb
## comparison needs, and far coarser than the digit count that makes a decimal
## unsafe to read back.
## ⚠ `at_commit` IS A PARAMETER AND NOT A SCRIPT-LEVEL VAR, DELIBERATELY. A
## member would let this function emit the artefact with an empty provenance field
## if `_init` ever stopped setting it, and the file would look complete. Passed
## in, the signature makes that a parse error instead.
func _write_artefact(year: int, kerb: float, tile_m: int, native_m: float,
        rows_out: Dictionary, at_commit: String) -> void:
    var doc := {
        "_what": ("The clip's interpolant against the tile pyramid's native level, per surface "
                + "tile centre, for one year. The difference is the client's own ground "
                + "against the ground the terrain mesh is built over."),
        "_why_the_values_are_here_and_not_only_the_quantiles": ("because a quantile rule can "
                + "be wrong. This tool read `ceil(p * n) - 1` where the reference declares "
                + "`sorted(v)[int(p * (n - 1))]`, and with only the summaries written the "
                + "reported p90 could not be re-ranked -- it had to be re-measured. The "
                + "values make that an arithmetic correction instead of a run."),
        "_why_no_world_coordinates": ("a centre's position is an EPSG:5070 magnitude, and "
                + "tools/check_decimals.py records that ten digits after the point is already "
                + "one ulp wrong through this engine's reader at that scale. The tile key "
                + "plus centres.json's relation recovers the position exactly, so nothing is "
                + "lost by leaving the coordinate out."),
        "_the_quantile_rule_is": ("the reference's own, heading 6.4 of the condition-2 note: "
                + "`sorted(v)[int(p * (n - 1))]`, the lower nearest rank. Not interpolated."),
        "ruled_by": ["decision 2170", "decision 2226", "§25 backlog 801", "§25 backlog 803"],
        # ⚠ REQUIRED: every `_m`-suffixed key here is a distance in metres, and the suite
        # refuses a measurements file that names metres without declaring the exaggeration
        # they were taken at. 1.0, as the directory's other artefacts all read, and correct on
        # its own terms: both grounds are read as data and no view factor reaches either.
        "vertical_exaggeration": 1.0,
        "measured_at_utc": Time.get_datetime_string_from_system(true),
        # ⚠ BOTH, AND THEY ANSWER DIFFERENT QUESTIONS. The timestamp says WHEN the
        # run happened; the commit says WHICH BYTES ran. Only the second can be
        # checked by anyone later, which is why it is the one that was missing.
        "measured_at_commit": at_commit,
        "_measured_at_commit_is": ("the short sha of HEAD when this was measured, taken by "
                + "tools/measure_two_grounds.sh from the working tree and refused if the "
                + "tree was dirty. It is where the MEASUREMENT was taken and is a different "
                + "notion from a vendoring pin's `commit`, which is where the BYTES came to "
                + "rest -- §23.1104 records conflating the two."),
        "year": year,
        "kerb_m": kerb,
        "tile_m": tile_m,
        "native_pixel_m": native_m,
        "overview_pixel_m": 1000.0,
        "dressings": {},
    }
    for name in rows_out:
        var r: Dictionary = rows_out[name]
        var d6: Array = []
        for v in (r["diff_m"] as Array):
            d6.append(snappedf(float(v), 0.000001))
        var o6: Array = []
        for v in (r["diff_overview_m"] as Array):
            o6.append(snappedf(float(v), 0.000001))
        (doc["dressings"] as Dictionary)[name] = {
            "is_look": r["is_look"], "n": r["n"],
            "off_surface": r["off_surface"], "off_field": r["off_field"],
            "tiles": r["tiles"], "diff_m": d6, "diff_overview_m": o6,
        }
    var path := "res://measurements/two_grounds_%d.json" % year
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        # ⚠ NAMED, not silent. `measure_relief` prints its results and exits 0 when
        # its write fails, which is how an absent artefact reads as a clean run.
        push_error("measure_two_grounds: could not write %s" % path)
        print("measure_two_grounds: ⚠ COULD NOT WRITE %s -- the figures above are real but "
                % path + "no artefact was produced")
        return
    f.store_string(JSON.stringify(doc, "  ") + "\n")
    f.close()
    print("measure_two_grounds: wrote %s" % path)


## Nearest-rank on a sorted array. No interpolation: an interpolated quantile of
## a difference distribution invents a value no centre has.
##
## ⚠ CORRECTED to the reference's own rule. This read `ceil(p * n) - 1`, which is
## a DIFFERENT RANK from the one heading 6.4 of the condition-2 note declares:
## `sorted(v)[int(p * (n - 1))]`. Measured, the two agree at p50 on every size
## this lane uses and differ by ONE RANK at p90 on most of them -- so the p90
## figures this tool reported before this correction are one rank out. The max
## and the share over a bound never depended on the rule and are unaffected.
## `MassingCity` already used the reference's rule, which is why `surface_grade`
## agreed with the reference on all twelve pairs; this tool was the one place
## that did not.
func _q(sorted_a: Array, p: float) -> float:
    if sorted_a.is_empty():
        return NAN
    return float(sorted_a[int(p * float(sorted_a.size() - 1))])


func _doc(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var v = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
    return v if typeof(v) == TYPE_DICTIONARY else {}
