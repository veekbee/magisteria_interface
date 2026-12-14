extends SceneTree

## GA-4 item 5: THE CLIENT'S DECLARATION — decision 2170's settlement gate.
##
## Writes `measurements/settlement_gate.json`, which the reference vendors
## byte-identical into its own client-interface directory and pins there.
## ⚠ THAT DESTINATION IS A SIMULATION-REPO PATH AND IS NOT WRITTEN HERE: decision
## 2170 names it, and this tree cites the decision instead.
## Decision 2170 holds, per `(dressing_id, year)`: condition 1,
## the contract's and the check file's sha256 with `n_equal == n_tiles`;
## condition 2, the two kerb maxima and the kerb value read; condition 3, the
## counts of a box on a street and a street through a footprint over every tile,
## zero on both sides, with equal tile counts against the reference's readout.
##
## ⚠ NOT A REGISTERED TEST, for `derive_city.gd`'s reason: the whole-city
## derivation runs twelve times here and would double every future gate. The
## registered tests check this file's CONTENT against a live derivation; this
## tool produces it.
##
## ⚠⚠ IT REFUSES RATHER THAN EMITS A PARTIAL FILE. Decision 2170 makes a missing
## entry "a refusal naming it", and decision 1040 REJECTED defaulting an absent
## declaration. A gate file with a dressing or a year quietly missing is the
## worst shape here: the conjunction would read over fewer settlements than it
## claims and nothing would say so. So any absent input quits non-zero with the
## name, and no file is written.
##
## Usage: Godot --headless --script res://tools/emit_settlement_gate.gd -- <sha>
##
## ⚠ THE SHA IS REQUIRED AND IT IS `measured_at_commit` — where the MEASUREMENT
## WAS TAKEN. It is NOT the commit the bytes come to rest at, which cannot be
## known here because this file is committed after it is written. See §23.1104:
## conflating those two notions once produced a wrong provenance record that
## propagated consistently into a derived artefact and passed the
## internal-consistency test. The wrapper passes `git rev-parse --short HEAD`
## rather than letting it be typed.

const CONTRACT := "res://assets/dressing_massing/massing_contract.json"
const OUT_PATH := "measurements/settlement_gate.json"

## ⚠ `is_ground_arc_settlement` IS A ROLE AND NOT A MEASUREMENT. da6-compact is a
## DA-6 check dressing, not a ground-arc settlement, so the owner's walk does not
## turn on it (the manager's ruling at item 5's plan). It is carried because
## condition 3 reads FALSE on it and a reader who did not know the role would
## read a true negative as the gate shutting on the owner's city.
const CITIES := [
    ["ga-1503010406", "res://assets/dressing/ga-1503010406/",
            "res://assets/dressing_renders/ga-1503010406/",
            "res://assets/dressing_readout/ga-1503010406/massing_readout.json", true],
    ["ga-1504000507", "res://assets/dressing/ga-1504000507/",
            "res://assets/dressing_renders/ga-1504000507/",
            "res://assets/dressing_readout/ga-1504000507/massing_readout.json", true],
    ["da6-compact", "res://assets/dressing/da6-compact/",
            "res://assets/dressing_renders/da6-compact/",
            "res://assets/dressing_readout/da6-compact/massing_readout.json", false],
]


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        _refuse("a measured_at_commit sha is required as the first user argument; see this "
                + "file's header on why it is passed and not typed")
        return
    var commit := str(args[0])
    # ⚠⚠ THE 2039 SEAM SENTENCE'S FIGURES ARE DERIVED HERE, NOT TYPED INTO IT.
    # It carried "committed at e6f8488 and measured at 5b52f38" and a literal "20
    # digests". Both shas were stale and had been for a week -- they were
    # 375c1da/6151924 on 2026-12-05 and 0ed6bf5/2e55171 by 2026-12-13 -- because
    # the declaration they describe is RE-EMITTED, so every typed pair restales at
    # the next emission. Re-typing today's pair would have fixed nothing. Read
    # BEFORE the output document is built, so the value cannot depend on the order
    # the document's keys happen to be evaluated in.
    var band_doc := _doc(BAND_DECL)
    var band_measured_at := str(band_doc.get("measured_at_commit", ""))
    var band_digest_n := int((band_doc.get("digests", {}) as Dictionary).size())
    var contract := _doc(CONTRACT)
    var cat := CatalogueContract.load_from()
    if contract.is_empty() or not cat.present:
        _refuse("contract fetched: %s, catalogue present: %s -- condition 1 names the "
                % [not contract.is_empty(), cat.present]
                + "contract's own digest, so neither can be absent")
        return
    var contract_sha := _sha_of(CONTRACT)
    var consts: Dictionary = contract.get("constants", {})
    var fixed: Dictionary = contract.get("fixed", {})
    var eras: Array = contract.get("eras", [])
    var ground_kind: Dictionary = contract.get("ground_kind", {})
    var lot_classes: Array = contract.get("lot_classes", [])
    var widths := {}
    for cls in ground_kind:
        widths[str(cls)] = int((cat.footprint_of(str(cls))).get("w_m", 0))

    # ⚠⚠ CONDITION 2's INPUTS, LOADED ONCE. `S0` is the tile pyramid at its
    # finest level and `seam_mismatch_m` needs the detail field over it, so the
    # terrain trio is hoisted rather than rebuilt per pair. Each is REFUSED when
    # absent rather than skipped: a condition that reads well because nothing ran
    # is the worst thing this file could publish.
    var tile_m := int(consts.get("dressing.tile_m", 0))
    var kerb_m := float(consts.get("ground.kerb_m", 0.0))
    var taper_m := float(consts.get("ground.taper_m", 0.0))
    if tile_m <= 0 or kerb_m <= 0.0 or taper_m <= 0.0:
        _refuse("the contract carries tile_m %d, kerb %.9f, taper %.9f; condition 2's "
                % [tile_m, kerb_m, taper_m] + "three maxima are all compared against the "
                + "kerb and its absence would make every `holds` below meaningless")
        return
    var tp := TilePyramid.load_from()
    var hf_man := _doc("res://assets/terrain/terrain_export.json")
    var hf := Heightfield.load_from(hf_man,
            "res://assets/terrain/heightfield_overview.png") if not hf_man.is_empty() else null
    if not tp.is_loaded() or hf == null or not hf.is_loaded():
        _refuse("the tile pyramid or the heightfield is absent, and condition 2's seam "
                + "fields are measured against `S` which is read from them")
        return
    var pf := PyramidField.over(tp, 0)
    var base_df := DetailField.load_from(hf, DetailField.ROWS_PATH, 0.0, null)
    if not pf.is_loaded() or base_df == null or not base_df.is_loaded():
        _refuse("`PyramidField.over(tp, 0)` or the detail field is not loaded -- that is "
                + "`S0`'s own finest level and a coarser one is NOT a substitute")
        return
    var df := base_df.for_parent(pf.pixel_size_m)

    var dressings := {}
    var all_years := {}
    for c in CITIES:
        var ca: Array = c
        var name := str(ca[0])
        var dress := str(ca[1])
        var chk_path := "res://assets/dressing_massing/%s/massing_check.json" % name
        var chk := _doc(chk_path)
        if chk.is_empty():
            _refuse("%s: its check tiles are not fetched, and condition 1 is their digest" % name)
            return
        var readout := _doc(str(ca[3]))
        if readout.is_empty():
            _refuse("%s: its readout is not fetched, and condition 3's tile count is an "
                    % name + "EQUALITY against it -- without it the comparison would be "
                    + "skipped, and a condition that reads zero because nothing ran is the "
                    + "control that cannot fail")
            return
        var man := _doc(dress + "manifest.json")
        var load := DressingLoad.load_from(dress + "PIN", dress)
        if man.is_empty() or not load.is_present():
            _refuse("%s: its dressing does not load" % name)
            return
        var centres := DressingCentres.load_from(str(man.get("lattice", "")),
                load.computed_dressing_sha256, str(ca[2]))
        if centres == null or not centres.is_bound():
            _refuse("%s: its centres are not bound" % name)
            return
        var seed := int(man.get("master_seed", 0))
        var era_starts: Dictionary = man.get("era_starts", {})
        if seed == 0 or era_starts.is_empty():
            _refuse("%s: manifest carries master_seed %d and %d era starts; either would "
                    % [name, seed, era_starts.size()]
                    + "make every hash or every era wrong SILENTLY")
            return
        var chk_seed := int(chk.get("master_seed", 0))
        var chk_starts: Dictionary = chk.get("era_starts", {})
        var years: Array = chk.get("years", [])
        if years.is_empty():
            _refuse("%s: its check file declares no years" % name)
            return
        for y in years:
            all_years[int(y)] = true
        var rows := DressingFold.read_rows(dress + "tiles.jsonl")
        var frows := DressingFold.read_rows(dress + "features.jsonl")
        var rrows := DressingFold.read_rows(dress + "routes.jsonl")

        # ---- condition 1, per year: n_equal over THAT year's check entries ----
        var n_tiles_by_year := {}
        var n_equal_by_year := {}
        for y in years:
            n_tiles_by_year[int(y)] = 0
            n_equal_by_year[int(y)] = 0
        for e in (chk.get("tiles", []) as Array):
            var entry: Dictionary = e
            var ey := int(entry["year"])
            if not n_tiles_by_year.has(ey):
                _refuse("%s: a check entry carries year %d, which its own `years` does not "
                        % [name, ey] + "declare -- the per-year split would drop it silently")
                return
            n_tiles_by_year[ey] = int(n_tiles_by_year[ey]) + 1
            var problems: Array = []
            var mine := MassingSlice.tile_output(entry["state"], entry["neighbours"], chk_seed,
                    consts, fixed, eras, chk_starts, ground_kind, widths, lot_classes,
                    cat.row_to_state, problems)
            var got := MassingSlice.digest_of(mine, problems)
            if not problems.is_empty():
                _refuse("%s at %d: the slice or the serializer reported a problem on a check "
                        % [name, ey] + "tile: %s" % ", ".join(PackedStringArray(problems)))
                return
            var want := str(entry.get("out_sha256", ""))
            # The oracle prefixes `sha256:`. Compared both ways rather than
            # stripping, so a file that drops the prefix does not read as 1,088
            # mismatches.
            if want == got or want == "sha256:" + got:
                n_equal_by_year[ey] = int(n_equal_by_year[ey]) + 1

        # ---- condition 3, per year: the whole-city derivation ----
        var ryears: Dictionary = readout.get("years", {})
        var year_rows := {}
        for y in years:
            var yi := int(y)
            var problems: Array = []
            var out := MassingCity.derive(yi, seed, era_starts, rows, frows, rrows,
                    centres, cat, contract, problems)
            # ⚠ WITHOUT THESE TWO TOTALS, `box_on_street == 0` IS UNREADABLE: zero
            # is also what an empty lot set or a broken loop returns.
            if int(out["lots_seen"]) == 0 or int(out["streets_seen"]) == 0:
                _refuse("%s at %d: %d lots and %d streets were examined, so a zero count is "
                        % [name, yi, int(out["lots_seen"]), int(out["streets_seen"])]
                        + "not a measurement")
                return
            var ryear: Dictionary = ryears.get(str(yi), {})
            var c3r: Dictionary = ryear.get("condition_3", {})
            if c3r.is_empty():
                _refuse("%s at %d: the readout carries no `condition_3` block, and decision "
                        % [name, yi] + "2170 reads condition 3 at every declared year -- a "
                        + "missing entry is a refusal naming it, not a pass")
                return
            var bos := int(out["box_on_street"])
            var stf := int(out["street_through_footprint"])
            var ntd := int(out["n_tiles_derived"])
            # COMPARED AS INTEGERS. Godot's JSON parses every number as a FLOAT.
            var ref_ntd := int(c3r.get("n_tiles_derived", -1))
            var tile_counts_agree := ntd == ref_ntd
            var c1_holds := int(n_equal_by_year[yi]) == int(n_tiles_by_year[yi])
            var c3_holds := bos == 0 and stf == 0 and tile_counts_agree
            var row := {
                "condition_1": {
                    "n_equal": int(n_equal_by_year[yi]),
                    "n_tiles": int(n_tiles_by_year[yi]),
                    "holds": c1_holds,
                },
                "condition_2": _cond2_slot(name, dress, str(ca[2]), yi, contract, cat,
                        tile_m, kerb_m, taper_m, rows, frows, rrows, seed, chk_starts,
                        pf, df),
                "condition_3": {
                    "box_on_street": bos,
                    "street_through_footprint": stf,
                    "n_tiles_derived": ntd,
                    "tile_count_agrees_with_reference": tile_counts_agree,
                    "holds": c3_holds,
                },
            }
            # ⚠ THE CONJUNCTION IS `null` WHERE IT IS NOT DETERMINABLE, AND THAT
            # IS NOT THE SAME AS FALSE. Condition 2 is HELD, so a conjunction over
            # three conditions cannot be computed -- EXCEPT where another
            # condition already reads false, because false AND anything is false
            # whatever the held term turns out to be. So a false here is a real
            # answer and a null is an honest absence; neither is a default, which
            # decision 1040 rejected.
            if not c1_holds or not c3_holds:
                row["conjunction"] = false
                row["_conjunction_is_false_because"] = ("condition %s reads false, and false "
                        % ("1" if not c1_holds else "3")
                        + "conjoined with anything is false whatever condition 2 turns out "
                        + "to be -- so this is determinable while condition 2 is HELD")
            else:
                # ⚠⚠ CONDITION 2 IS NOW MEASURED ON FOUR PAIRS, so the
                # conjunction is DETERMINABLE there and stays null on the other
                # eight. `status` is present only when a slot is HELD, so its
                # absence is the test -- and `holds` is read from the slot rather
                # than recomputed here, because two places computing one verdict
                # is how they come to disagree.
                var c2: Dictionary = row["condition_2"]
                if c2.has("status"):
                    row["conjunction"] = null
                    row["_conjunction_is_null_because"] = ("conditions 1 and 3 hold and "
                            + "condition 2 is HELD here, so the conjunction is NOT "
                            + "DETERMINABLE. It is null and not true: a true here would "
                            + "publish a walk admitted on two conditions out of three")
                elif bool(c2.get("holds", false)):
                    row["conjunction"] = true
                    row["_conjunction_is_true_because"] = ("all three conditions hold at "
                            + "this (dressing, year). \u26a0 THAT IS AN ENTRY AND NOT A "
                            + "VERDICT: a settlement's verdict is the conjunction over its "
                            + "DECLARED YEARS, computed by the reader, and these settlements' "
                            + "declared years include 1940 and 1990 where condition 2 is "
                            + "still HELD. So no walk is admitted by this entry")
                else:
                    row["conjunction"] = false
                    row["_conjunction_is_false_because"] = ("condition 2 is measured here "
                            + "and does NOT hold: one of its three maxima is over "
                            + "ground.kerb_m, or kerb_m_read does not equal the register")
            if stf > 0:
                # The reason, written beside the false and citing the record, so
                # nobody reads it as this client's defect.
                #
                # ⚠⚠ THE FEATURE TYPES ARE NOT COPIED OUT OF THE READOUT, AND AN
                # EARLIER CUT OF THIS LINE DID COPY THEM. It read the oracle's
                # `crossed_features` and joined their `type` values into this
                # string -- and the leak guard refused the result, because one of
                # the three is on §25 backlog 741's forbidden list. The one-off
                # fix would have been to drop that name. The DEFECT was that this
                # line laundered WHATEVER the oracle happened to carry into a
                # committed public file: a catalogue change could introduce a
                # forbidden name later with no edit here, and the guard would
                # fail on a file nobody had touched. So the count and the
                # citations are published and the names are not. The reference's
                # own readout names them, which is where a reader should look.
                var n_crossed := int((ryear.get("crossed_features", []) as Array).size())
                row["_street_through_footprint_is_not_a_client_defect"] = ("the reference's "
                        + "own readout reads %d here and this client derives %d -- they "
                        % [int(c3r.get("street_through_footprint", -1)), stf]
                        + "AGREE, and the readout lists %d crossed features to match. They "
                        % n_crossed
                        + "are industrial features that decision 2217's transport clause does "
                        + "not reach, measured by the reference and recorded on §25 backlog "
                        + "792, where this dressing's count went from 1/4/4/4 to 0/3/3/3. It "
                        + "is a TRUE NEGATIVE ALREADY ON THE RECORD, not a derivation fault "
                        + "here. Their type names are deliberately not written into this "
                        + "file: they are the reference's own catalogue names and §25 backlog "
                        + "741 forbids some of them in this tree")
            year_rows[str(yi)] = row
        dressings[name] = {
            "_role": ("a ground-arc settlement" if bool(ca[4])
                    else "A DA-6 CHECK DRESSING AND NOT A GROUND-ARC SETTLEMENT, so the "
                    + "owner's walk does not turn on it (the manager's ruling at item 5's "
                    + "plan). Condition 3 reads false on it at three years; a reader who did "
                    + "not know the role would read a true negative as the gate shutting on "
                    + "the owner's city"),
            "is_ground_arc_settlement": bool(ca[4]),
            "contract_sha256": contract_sha,
            "check_sha256": _sha_of(chk_path),
            "declared_years": _ints(years),
            "years": year_rows,
        }

    var years_sorted: Array = []
    for y in all_years:
        years_sorted.append(int(y))
    years_sorted.sort()

    var doc := {
        "_what": ("The client's declaration of decision 2170's settlement gate: the three "
                + "conditions, per dressing and year, measured by the client that draws the "
                + "surface. The reference vendors these bytes byte-identical and pins them."),
        # ⚠ 801 IS KEPT. A row that held a question and was answered is part of
        # how this file came to say what it says; dropping it would make the
        # record read as though the hold had never been there.
        "ruled_by": ["decision 2170", "decision 1040", "decision 2217", "decision 986",
                "decision 2226", "§25 backlog 792", "§25 backlog 801",
                "§25 backlog 803", "§23.1104"],
        # ⚠ REQUIRED, AND A PRE-EXISTING GUARD FOUND IT MISSING. Every key here
        # ending `_m` or containing `_m_` is a distance in metres --
        # `kerb_m_read`, `kerb_max_outer_edge_m`, `kerb_max_plinth_m` -- and the
        # suite refuses a measurements file that names metres without saying what
        # vertical exaggeration they were taken at: the view's factor rides on
        # vertical distance and not on horizontal, so a range here would not be a
        # range in the field. The whole directory agrees on 1.0 and this must too,
        # because the guard's second half compares the files against each other --
        # one artefact at a different scale is a relic, not a measurement.
        #
        # 1.0 IS NOT A FORMALITY HERE: the gate reads the DEM clip's own heights
        # through the interpolant, and the view's factor is applied at mesh build
        # and does not reach this path. The slots are null today, so nothing is
        # scaled either way -- but the factor must be declared before a kerb
        # maximum is ever published into them, not after.
        "vertical_exaggeration": 1.0,
        "measured_at_commit": commit,
        "_measured_at_commit_is": ("where the MEASUREMENT WAS TAKEN. ⚠ IT IS NOT THE COMMIT "
                + "THESE BYTES COME TO REST AT, which cannot be known while the file is "
                + "being written because the commit follows it. A vendoring pin's own "
                + "`commit` field means the second thing. §23.1104: those two notions were "
                + "conflated once, the wrong one was copied into a pin, and the error "
                + "propagated CONSISTENTLY into a derived artefact and passed the "
                + "internal-consistency test -- nothing built was wrong, the provenance "
                + "record was. Do not fill a pin's `commit` from this field."),
        "_keyed_by_dressing_id_and_NOT_by_settlement": ("decision 2170 reads the gate per "
                + "SETTLEMENT over a CHAIN FILE's dressings and years -- a simulation-repo "
                + "path this tree cites by decision rather than naming. ⚠ THAT FILE DOES "
                + "NOT EXIST YET (GA-8). So this file is keyed by "
                + "`dressing_id`, which is what can actually be named here, and the "
                + "settlement grouping is absent rather than assumed: each reference readout "
                + "names only its own dressing in `settlements_read`, so nothing in this "
                + "tree maps dressings into settlements. A reader must not take a dressing "
                + "for a settlement."),
        "_years_are_the_four_declared_ONLY": ("decision 2170's year set per settlement is the "
                + "four declared years, the settlement's record peak year where it is none "
                + "of them, AND THE TWO POST-WAR YEARS. ⚠ The peak year and the two "
                + "post-war years are UNAVAILABLE -- not computed differently and not "
                + "omitted by choice, but unnameable, because the chain file that declares "
                + "them is absent (GA-8). Named here because decision 2170 makes a missing "
                + "entry a refusal naming it. The GA-4 plan ruling covers this: item 5 "
                + "covers each dressing's four declared years only."),
        "_condition_2_is_measured_on_four_pairs_and_HELD_on_eight": ("Decision 2226 (a) "
                + "restated condition 2 as THREE maxima -- kerb_surface_max_m, "
                + "kerb_seam_max_m, kerb_box_max_m -- each at or under ground.kerb_m, with "
                + "kerb_m_read equal to the register's value, and the eight declared fields "
                + "are the contract's own `declaration` array. §25 backlog 810's acceptance "
                + "line is those eight on BOTH ga-* dressings at 1890 and 2039, and that is "
                + "what is filled here: four (dressing, year) pairs. THE OTHER EIGHT ARE "
                + "HELD, present with nulls in the same eight-field shape -- never dropped, "
                + "because a MISSING (dressing_id, year) entry is a refusal naming it while "
                + "a held one is not."),
        "_status_present_means_HELD": ("A condition_2 slot carries `status` ONLY when it is "
                + "held. Its ABSENCE is what says the slot is measured, and a filled slot "
                + "carries `holds` and its fields and nothing else -- exactly condition_1's "
                + "and condition_3's shape. Read the absence of `status` as `measured`."),
        "_what_the_declaration_subject_is": ("The manager's construal, recorded as theirs "
                + "and cited at §25 817 item (4): heading 2's sentence opens with the "
                + "triangles the client BUILDS, and the draws/collides clause elaborates "
                + "which built sets are measured where both exist. Neither exists in a "
                + "scene yet, and 813 draws the band from the arrays the gate measures -- so "
                + "813 inherits the obligation to draw exactly that mesh and collide with "
                + "nothing else, or to re-measure. If design reads that sentence differently "
                + "at the next rev it reverses a NAMED construal rather than discovering an "
                + "unstated one."),
        "_ga_1503010406_2039_seam_is_read_not_rebuilt": ("That band costs about 500 s to "
                + "build, so its seam pair is READ from measurements/"
                + "band_ga-1503010406_2039.json, measured at "
                + (band_measured_at if band_measured_at != "" else
                        "AN UNRECORDED COMMIT -- that declaration carries no "
                        + "measured_at_commit field, which is itself the finding")
                + ". Its COMMITTING commit is deliberately not named here: it cannot be "
                + "known at emission, because this file is committed after it is written "
                + "(see this emitter's header and §23.1104). That declaration carries "
                + ("%d digests" % band_digest_n)
                + " of its own code closure and "
                + "inputs, and the suite REFUSES it when any has moved. Every other value "
                + "in condition 2 is measured here, and kerb_m_read is read from the "
                + "register. ⚠ A digest asserts self-consistency, never provenance: the "
                + "defence is that the emitter refuses rather than defaults and its wrapper "
                + "refuses a dirty tree, not that a test can tell."),
        "_seam_mismatch_m_gates_nothing": ("Owner ruling 2229: reported, not gated. It is "
                + "one of heading 2.8's two statistics, declared beside the three maxima, "
                + "entering no conjunction. A large value there is NOT a breach of "
                + "ground.kerb_m. Its sibling plinth_exposed_m is the reference's and is "
                + "not in this file at all."),
        "_the_conjunction_may_be_null": ("`conjunction` is null where it is NOT DETERMINABLE "
                + "-- conditions 1 and 3 hold and condition 2 is held -- and false where "
                + "another condition already reads false, since false conjoined with "
                + "anything is false whatever the held term becomes. ⚠ Null is not false and "
                + "neither is a default: decision 1040 rejected defaulting an absent "
                + "declaration. Walk is admitted only where the conjunction HOLDS, so a null "
                + "admits nothing."),
        "_what_this_file_does_not_carry": ("No surface height, no grade statistic, no plinth "
                + "figure and no tile. `surface_grade` gates nothing (decision 2170) and the "
                + "plinth spread measured at item 4 is not published here: it is measured and "
                + "gates nothing, which is the only form it was cleared in. ⚠ Decision 2226 "
                + "names two statistics, `plinth_exposed_m` and `seam_mismatch_m`, and "
                + "NEITHER IS PUBLISHED HERE EITHER: whether they belong in the contract's "
                + "`statistics` array is §25 backlog 805, a design question, and both are "
                + "measured and printed by the client meanwhile."),
        "declared_years": years_sorted,
        "dressings": dressings,
    }

    # ⚠⚠ NOTHING IS WRITTEN AFTER A REFUSAL. `quit()` only requests exit at
    # the end of the frame, so a refusal from a nested function prints and then
    # execution CARRIES ON to here. Without this the emitter would publish a file
    # carrying an empty condition_2 slot into the tree the reference vendors.
    if _refused:
        print("emit_settlement_gate: NOT WRITTEN -- a refusal was raised above")
        return
    var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
    if f == null:
        _refuse("could not open %s for writing" % OUT_PATH)
        return
    f.store_string(JSON.stringify(doc, "  ") + "\n")
    f.close()
    print("emit_settlement_gate: wrote %s for %d dressings x %d years at %s"
            % [OUT_PATH, dressings.size(), years_sorted.size(), commit])
    for name in dressings:
        var d: Dictionary = dressings[name]
        var line := "  %-16s" % name
        for y in years_sorted:
            var r: Dictionary = (d["years"] as Dictionary).get(str(y), {})
            var cj = r.get("conjunction")
            # ⚠⚠ THREE VALUES, NOT TWO. This read `"false" if cj == false else "null"`,
            # written when the conjunction could only be false or null because
            # condition 2 was held everywhere. When `true` became possible it fell
            # through to "null", so the first flip's emit PRINTED
            # "1890=null 2039=null" for the ga-* dressings while the FILE carried
            # true — and I nearly reported the flip as broken on the strength of
            # it. A diagnostic whose vocabulary is narrower than its data
            # MISREPORTS rather than fails, which is worse than crashing: it
            # produces a confident wrong answer in the shape of a right one.
            var cj_text := "null"
            if cj == true:
                cj_text = "true"
            elif cj == false:
                cj_text = "false"
            line += "  %d=%s" % [int(y), cj_text]
        print(line)
    quit(0)


## ⚠ A REFUSAL WRITES NO FILE AND EXITS NON-ZERO. The header says why.
## ⚠⚠ THE DEM DIRECTORY PER DRESSING, which `CITIES` does not carry because
## nothing here needed it until condition 2. `ga-1503010406`'s clip lives under
## `city/` rather than under its own name, which is why this is a map and not a
## pattern.
const DEM_OF := {
    "ga-1503010406": "res://assets/dressing_dem/city/",
    "ga-1504000507": "res://assets/dressing_dem/ga-1504000507/",
}

## THE FOUR PAIRS CONDITION 2 IS MEASURED ON, which is exactly §25 backlog 810's
## acceptance line: both ga-* dressings at 1890 and 2039. Every other
## (dressing, year) stays HELD, present with nulls -- never dropped, because
## design's own text makes a MISSING entry a refusal naming it while a held one
## is not.
const COND2_FILLED := {
    "ga-1503010406": [1890, 2039],
    "ga-1504000507": [1890, 2039],
}

## The band at `ga-1503010406` 2039 costs about 500 s to build, which is the whole
## reason it is declared rather than measured here. Its seam is READ from that
## declaration; the other three pairs' seams are built.
const BAND_DECL := "measurements/band_ga-1503010406_2039.json"


## CONDITION 2's SLOT for one (dressing, year): filled on the four pairs §25
## backlog 810 names, HELD in 2226's shape on the other eight.
##
## ⚠⚠ HELD MEANS PRESENT WITH NULLS, NEVER DROPPED. `ga2-design-pass.md`
## makes a MISSING `(dressing_id, year)` entry a refusal naming it, so dropping
## the eight would BE the refusal while holding them is not. And they carry 2226's
## EIGHT FIELD NAMES rather than the pre-2226 pair, so the file has one shape
## whether a slot is filled or held.
##
## ⚠ `status` IS PRESENT ONLY WHEN HELD, and its absence is what says a slot is
## measured. A filled slot carries `holds` and its fields and nothing else, which
## is exactly `condition_1`'s and `condition_3`'s shape. The rule is stated in the
## file's own top-level text so the absence carries its meaning explicitly.
func _cond2_slot(name: String, dress: String, renders: String, year: int,
        contract: Dictionary, cat, tile_m: int, kerb_m: float, taper_m: float,
        rows: Array, frows: Array, rrows: Array, seed: int, starts: Dictionary,
        pf: PyramidField, df: DetailField) -> Dictionary:
    var filled: Array = COND2_FILLED.get(name, [])
    if year in filled:
        return _cond2_for(name, dress, renders, year, contract, cat, tile_m, kerb_m,
                taper_m, rows, frows, rrows, seed, starts, pf, df)
    var why := ""
    if COND2_FILLED.has(name):
        why = ("§25 backlog 803 -- not measured; condition 2 for these years is a "
                + "separate item; this settlement's walk verdict waits on it")
    else:
        why = ("§25 backlog 803 -- a DA-6 check dressing, not a ground-arc settlement; "
                + "whether condition 2 applies to it is a question filed for design")
    return {
        "status": "HELD",
        "held_on": why,
        "holds": null,
        "kerb_m_read": null,
        "kerb_surface_max_m": null,
        "kerb_surface_n": null,
        "kerb_seam_max_m": null,
        "kerb_seam_n": null,
        "kerb_box_max_m": null,
        "kerb_box_n": null,
        "seam_mismatch_m": null,
    }


## CONDITION 2's EIGHT FIELDS for one (dressing, year), or `{}` after refusing.
##
## ⚠⚠ THREE PATHS, AND WHICH ONE EACH VALUE TAKES IS NOT COSMETIC. 26 of the
## 32 values across the four pairs are measured here; 4 are `kerb_m_read` READ
## FROM THE REGISTER; and 2 -- `ga-1503010406` 2039's seam pair -- come from the
## committed declaration, because that band is a 500 s build. The suite's
## comparison mirrors those paths exactly: live against live, register against
## register, published against the declaration's exact double.
##
## ⚠ `seam_mismatch_m` GATES NOTHING -- owner ruling 2229, heading 2.8's "two
## statistics, which gate nothing". It is declared beside the three maxima and
## enters no conjunction, and its 20.163286 m at 2039 is NOT a breach of the
## 0.300000 m kerb. Its sibling statistic `plinth_exposed_m` is the reference's and
## is not here at all. I read that sibling as condition 2's bound earlier in this
## window and reported the condition false at 17 to 103 times the kerb on figures
## that gate nothing; the note travels with the field so the next reader does not.
func _cond2_for(name: String, dress: String, renders: String, year: int,
        contract: Dictionary, cat, tile_m: int, kerb_m: float, taper_m: float,
        rows: Array, frows: Array, rrows: Array, seed: int, starts: Dictionary,
        pf: PyramidField, df: DetailField) -> Dictionary:
    var centres := _centres_of(dress, renders)
    if centres == null or centres.origin_m.size() != 2:
        _refuse("%s: the centres are not bound, so condition 2 has no frame" % name)
        return {}
    var clip := DemClip.load_from(str(DEM_OF.get(name, "")))
    if clip == null or not clip.present:
        _refuse("%s: its DEM clip is absent, and `H` comes from it" % name)
        return {}
    var surface := MassingCity.surface_tiles(year, rows, frows, rrows)
    if surface.is_empty():
        _refuse("%s at %d: the surface tile set is empty" % [name, year])
        return {}
    var ox := float(centres.origin_m[0])
    var oy := float(centres.origin_m[1])

    # ---- kerb_surface_max_m / n: THE CUT MESH, which is the ground `G` names ----
    var cut := CityGround.build(surface, centres, clip, tile_m,
            DemClip.Mode.BILINEAR, ox, oy, kerb_m)
    if not cut.problems.is_empty():
        _refuse("%s at %d: the cut ground refused: %s"
                % [name, year, ", ".join(PackedStringArray(cut.problems))])
        return {}
    var surf_max := float(cut.max_miss_m)
    var surf_n := cut.indices.size() / 3

    # ---- kerb_box_max_m / n: 2.7 over four corners per standing box ----
    var boxes := CityMassing.build(year, seed, starts, rows, frows, rrows, centres,
            clip, cat, contract, DemClip.Mode.BILINEAR, surface, 0.0, 0.0)
    if not boxes.problems.is_empty():
        _refuse("%s at %d: the massing refused: %s"
                % [name, year, ", ".join(PackedStringArray(boxes.problems))])
        return {}
    var kb := CityMassing.kerb_box(boxes, cut)
    if int(kb["refused"]) != 0:
        _refuse(("%s at %d: the cut mesh does not cover %d box corners inside the "
                % [name, year, int(kb["refused"])]) + "domain, so kerb_box_max_m would "
                + "be a maximum over the corners that happened to resolve")
        return {}

    # ---- kerb_seam_max_m / n: built, or READ for the 500 s pair ----
    var seam_max := 0.0
    var seam_n := 0
    var seam_from := "built"
    if name == "ga-1503010406" and year == 2039:
        var decl := _doc(BAND_DECL)
        var dd: Dictionary = decl.get("declaration", {})
        if dd.is_empty():
            _refuse("%s is absent or carries no declaration, and ga-1503010406 2039's "
                    % BAND_DECL + "seam is READ from it rather than built -- that band is "
                    + "a 500 s measurement and this emitter does not repeat it")
            return {}
        seam_max = float(dd["kerb_seam_max_m"])
        seam_n = int(dd["kerb_seam_n"])
        seam_from = "declaration " + BAND_DECL
    else:
        var s0 := func(x: float, y: float) -> float:
            return pf.height_at_world(x, y)
        var band := CityGround.build(surface, centres, clip, tile_m,
                DemClip.Mode.BILINEAR, ox, oy, kerb_m, taper_m, s0)
        if not band.problems.is_empty():
            _refuse("%s at %d: the band refused: %s"
                    % [name, year, ", ".join(PackedStringArray(band.problems))])
            return {}
        seam_max = maxf(band.band_max_vertex,
                maxf(band.band_max_midpoint, band.band_max_centroid))
        seam_n = (int(band.n_band_points.get("vertex", 0))
                + int(band.n_band_points.get("midpoint", 0))
                + int(band.n_band_points.get("centroid", 0)))
        if band.n_tri_crease_inside != 0 or band.n_face_mismatch != 0:
            _refuse(("%s at %d: the band reads %d crease crossings inside the taper and "
                    % [name, year, band.n_tri_crease_inside])
                    + ("%d disagreeing faces. A seam maximum from a band that fails its "
                            % band.n_face_mismatch)
                    + "own stakes is not a declaration")
            return {}

    # ---- seam_mismatch_m: 2.8's edge points, in 6.4's distribution form ----
    var idx := CitySurface.indices_of(surface, centres)
    var pts := CitySurface.edge_points(CitySurface.domain_edges(idx), tile_m)
    if pts.is_empty():
        _refuse("%s at %d: 2.8's edge point set is empty" % [name, year])
        return {}
    var zc := {}
    var probs: Array = []
    var vals: Array = []
    var before := pf.n_refused
    for key in pts:
        var pa: Array = pts[key]
        var wx := ox + float(pa[0])
        var wy := oy + float(pa[1])
        var h := CitySurface.h_at(wx, wy, ox, oy, tile_m, clip, zc, probs)
        var s_lat := pf.height_at_world(wx, wy)
        if is_nan(h) or is_nan(s_lat):
            _refuse(("%s at %d: `H` or `S` is NaN at an edge point. THE DECLARATION IS "
                    % [name, year]) + "REFUSED while any point refuses: a maximum over the "
                    + "points that happened to resolve is a figure about this clone's fetch "
                    + "state wearing the name of a figure about the basin")
            return {}
        vals.append(absf(h - (s_lat + df.detail_at(Vector2(wx, wy)))))
    if pf.n_refused != before:
        _refuse("%s at %d: `S` refused %d edge points" % [name, year, pf.n_refused - before])
        return {}
    vals.sort()
    var seen := {}
    for v in vals:
        seen[snappedf(float(v), 0.000001)] = true

    # ⚠ `holds` IS COMPUTED, NEVER TYPED: the three maxima at or under the
    # register's kerb, and `kerb_m_read` equal to the register. `seam_mismatch_m`
    # is not in it.
    var holds := (surf_max <= kerb_m and seam_max <= kerb_m
            and float(kb["max_m"]) <= kerb_m)
    return {
        "holds": holds,
        "kerb_m_read": kerb_m,
        "kerb_surface_max_m": surf_max,
        "kerb_surface_n": surf_n,
        "kerb_seam_max_m": seam_max,
        "kerb_seam_n": seam_n,
        "kerb_box_max_m": float(kb["max_m"]),
        "kerb_box_n": int(kb["n"]),
        "seam_mismatch_m": {
            "count": vals.size(),
            "p10": CitySurface.quantile(vals, 0.1),
            "p50": CitySurface.quantile(vals, 0.5),
            "p90": CitySurface.quantile(vals, 0.9),
            "distinct": seen.size(),
            "max_m": float(vals[vals.size() - 1]),
        },
        "_seam_mismatch_m_gates_nothing": ("Owner ruling 2229 and heading 2.8's two "
                + "statistics which gate nothing: it is declared beside the three maxima, "
                + "enters no conjunction, and a large value here is NOT a breach of "
                + "ground.kerb_m. Condition 2's verdict is the three maxima and "
                + "kerb_m_read."),
        "_kerb_seam_max_m_from": seam_from,
    }


## The centres, bound to the dressing's identity rather than to a path -- the
## manifest's `lattice` against `DressingLoad`'s computed sha. Passing paths here
## is what made `CityGround` refuse "the centres are not bound" in the band
## emitter's first run.
func _centres_of(dress: String, renders: String) -> DressingCentres:
    var man := _doc(dress + "manifest.json")
    var dl := DressingLoad.load_from(dress + "PIN", dress)
    if man.is_empty() or not dl.is_present():
        return null
    return DressingCentres.load_from(str(man.get("lattice", "")),
            dl.computed_dressing_sha256, renders)


## ⚠⚠ `quit()` REQUESTS EXIT AT THE END OF THE FRAME AND DOES NOT STOP
## EXECUTION. Every `_refuse` in `_init` is followed by a `return`, which was
## enough while refusals only happened there. Condition 2 refuses from a NESTED
## function, where a `return` exits that function only -- so without this flag the
## emitter would print REFUSED and then carry on and WRITE THE FILE anyway, with
## an empty condition_2 slot in it. The write is guarded on `_refused` for that
## reason, and this is the same shape as a launcher that exits 0 on a red.
var _refused := false


func _refuse(why: String) -> void:
    _refused = true
    print("emit_settlement_gate: REFUSED -- %s" % why)
    quit(3)


func _doc(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var txt := FileAccess.open(path, FileAccess.READ).get_as_text()
    var v = JSON.parse_string(txt)
    return v if typeof(v) == TYPE_DICTIONARY else {}


func _sha_of(path: String) -> String:
    var fa := FileAccess.open(path, FileAccess.READ)
    if fa == null:
        return ""
    var ctx := HashingContext.new()
    ctx.start(HashingContext.HASH_SHA256)
    ctx.update(fa.get_buffer(fa.get_length()))
    return "sha256:" + ctx.finish().hex_encode()


## Years come from JSON as FLOATS. An un-cast year would render `1890.0` into a
## pinned file and move its digest.
func _ints(a: Array) -> Array:
    var out: Array = []
    for v in a:
        out.append(int(v))
    return out
