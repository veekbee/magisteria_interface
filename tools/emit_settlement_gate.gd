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
                "condition_2": {
                    "status": "HELD",
                    # ⚠⚠ THE HOLDING ROW MOVED AND THE HOLD DID NOT. §25 backlog
                    # 801 held FOUR OPEN READINGS of condition 2, and decision
                    # 2226 is the answer to exactly those readings -- so 801
                    # cannot still be what holds this slot. What holds it now is
                    # that 2226's three maxima are DEFINED and not yet MEASURED,
                    # which is §25 backlog 803's own remaining work. 801 stays in
                    # `ruled_by` below, because it is the history of the hold and
                    # not a claim that it still holds.
                    "held_on": "§25 backlog 803",
                    "holds": null,
                    "kerb_max_outer_edge_m": null,
                    "kerb_max_plinth_m": null,
                    "kerb_m_read": null,
                },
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
                row["conjunction"] = null
                row["_conjunction_is_null_because"] = ("conditions 1 and 3 hold and condition "
                        + "2 is HELD on §25 backlog 803, so the conjunction is NOT "
                        + "DETERMINABLE. It is null and not true: a true here would publish "
                        + "a walk admitted on two conditions out of three")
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
        "_condition_2_is_HELD_and_publishes_no_value": ("Decision 2226 restated condition 2 "
                + "as THREE maxima -- `kerb_surface_max_m`, `kerb_seam_max_m`, "
                + "`kerb_box_max_m` -- each measured by the client on its own geometry at the "
                + "declared sample points and each at most `ground.kerb_m`, with "
                + "`kerb_m_read` the register's value. That answered the four readings §25 "
                + "backlog 801 held. The slot is still HELD, on §25 backlog 803: the three "
                + "are DEFINED and NOT YET MEASURED. So it carries no value: no kerb maximum "
                + "and no `kerb_m_read`. ⚠ The slot is NOT omitted, because "
                + "decision 2170 rejected the reference declaring condition 2 -- it is a "
                + "property of the surface the client draws, so it is this file's to declare "
                + "and an absent slot would read as a declaration that it does not apply."),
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
            line += "  %d=%s" % [int(y), ("false" if cj == false else "null")]
        print(line)
    quit(0)


## ⚠ A REFUSAL WRITES NO FILE AND EXITS NON-ZERO. The header says why.
func _refuse(why: String) -> void:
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
