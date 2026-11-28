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
        var off_field := 0
        for k in surface:
            var tkey := str(k)
            var ctr := centres.centre_of(tkey)
            if ctr.size() < 2:
                continue
            var q: Array = []
            var a := MassingCity.surface_height_strict(ctr[0], ctr[1], surface, centres,
                    clip, tile_m, DemClip.Mode.BILINEAR, zc, q)
            if is_nan(a):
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
    quit(0)


## Nearest-rank on a sorted array. No interpolation: an interpolated quantile of
## a difference distribution invents a value no centre has.
func _q(sorted_a: Array, p: float) -> float:
    if sorted_a.is_empty():
        return NAN
    var i := int(ceil(p * float(sorted_a.size()))) - 1
    return float(sorted_a[clampi(i, 0, sorted_a.size() - 1)])


func _doc(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var v = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
    return v if typeof(v) == TYPE_DICTIONARY else {}
