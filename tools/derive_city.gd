extends SceneTree

## GA-4 item 3e's NAMED STEP: the whole-city derivation, timed.
##
## ⚠ THIS IS NOT A REGISTERED TEST AND THAT IS DELIBERATE. The derivation may
## take tens of minutes, and it would then double every future gate for a
## COVERAGE claim that moves only when a dressing or the slice moves. The
## registered tests cover the rules and the assembly against the oracle's 1,088
## sampled entries; this step produces condition 3's three figures over every
## tile. It runs when a dressing or the slice changes, the way magisteria defers
## its tool-mechanics modules — proposed to the manager with the measurement
## rather than decided here.
##
## Usage: Godot --headless --script res://tools/derive_city.gd -- <year>
##
## ⚠ THE FIRST RUN IS UNMEASURED, WHICH IS WHY THE YEAR IS AN ARGUMENT. The
## dispatch says to time it, so the caller runs a RAMP — 1890, 1940, 1990, 2039,
## each about six times the last — and decides from the measured times whether
## the next step is affordable. A process per year keeps each timing clean and
## gives the caller a place to stop.

const CONTRACT := "res://assets/dressing_massing/massing_contract.json"
const CITIES := [
    ["ga-1503010406", "res://assets/dressing/ga-1503010406/",
            "res://assets/dressing_renders/ga-1503010406/"],
    ["ga-1504000507", "res://assets/dressing/ga-1504000507/",
            "res://assets/dressing_renders/ga-1504000507/"],
    ["da6-compact", "res://assets/dressing/da6-compact/",
            "res://assets/dressing_renders/da6-compact/"],
]


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        print("derive_city: a year is required")
        quit(2)
        return
    var year := int(args[0])
    # An optional second argument prints every feature's seated rectangle and its
    # share of plan area. It exists because `street_through_footprint` is a COUNT
    # and a count that disagrees with the oracle by one says nothing about which
    # feature it is: 3e's first run read 2 on da6-compact where the oracle's own
    # `feature_rect`s give 3, and this is what names the missing one.
    var dump_seats := args.size() > 1 and (str(args[1]) == "seats" or str(args[1]) == "inputs")
    var dump_inputs := args.size() > 1 and str(args[1]) == "inputs"
    var contract := _doc(CONTRACT)
    var cat := CatalogueContract.load_from()
    if contract.is_empty() or not cat.present:
        print("derive_city: REFUSED -- contract fetched: %s, catalogue present: %s"
                % [not contract.is_empty(), cat.present])
        quit(3)
        return
    print("derive_city: year %d, %d cities" % [year, CITIES.size()])
    var any := false
    for c in CITIES:
        var ca: Array = c
        var name := str(ca[0])
        var dress := str(ca[1])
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
        # ⚠ THE SEED AND THE ERAS COME FROM THE MANIFEST, CAST TO `int`. JSON
        # parses every number as a float, and a float in `h48`'s preimage changes
        # every draw while still looking like a plausible 48-bit integer.
        var seed := int(man.get("master_seed", 0))
        var era_starts: Dictionary = man.get("era_starts", {})
        if seed == 0 or era_starts.is_empty():
            print("  %-16s REFUSED -- manifest carries master_seed %d and %d era starts; a "
                    % [name, seed, era_starts.size()]
                    + "seed of 0 or no eras would make every hash and every era wrong "
                    + "SILENTLY, so this is a refusal and not a default")
            continue
        var t0 := Time.get_ticks_msec()
        var rows := DressingFold.read_rows(dress + "tiles.jsonl")
        var frows := DressingFold.read_rows(dress + "features.jsonl")
        var rrows := DressingFold.read_rows(dress + "routes.jsonl")
        var t_read := Time.get_ticks_msec() - t0
        var problems: Array = []
        var t1 := Time.get_ticks_msec()
        if dump_seats:
            MassingCity.dump_seats(year, seed, frows, rrows, centres, cat, contract, name, dump_inputs)
        var out := MassingCity.derive(year, seed, era_starts, rows, frows, rrows,
                centres, cat, contract, problems)
        var t_derive := Time.get_ticks_msec() - t1
        any = true
        print("  %-16s n_tiles_derived=%-6d box_on_street=%-6d street_through_footprint=%-3d "
                % [name, int(out["n_tiles_derived"]), int(out["box_on_street"]),
                   int(out["street_through_footprint"])]
                + "features=%-3d lots=%-7d streets=%-6d read=%.1fs derive=%.1fs"
                % [int(out["features_read"]), int(out["lots_seen"]),
                   int(out["streets_seen"]), t_read / 1000.0, t_derive / 1000.0])
        # ⚠ WITHOUT THESE TWO TOTALS, `box_on_street=0` IS UNREADABLE. Condition 3
        # wants it at zero, and zero is also what an empty `lots`, an empty
        # `streets` or a broken loop returns. The first run of this step printed
        # `box_on_street=0` on all three cities at all four years and could not
        # say which it meant.
        if int(out["lots_seen"]) == 0 or int(out["streets_seen"]) == 0:
            print("    ⚠ REFUSED AS A MEASUREMENT: %d lots and %d streets were examined, so "
                    % [int(out["lots_seen"]), int(out["streets_seen"])]
                    + "`box_on_street=%d` says nothing about whether any box is on a band."
                    % int(out["box_on_street"]))
        if not problems.is_empty():
            # DEDUPLICATED FOR THE PRINT, COUNTED IN FULL. A problem raised on
            # every tile would otherwise bury the one raised on three.
            var seen := {}
            for p in problems:
                seen[str(p)] = int(seen.get(str(p), 0)) + 1
            print("    %d problem(s), %d distinct:" % [problems.size(), seen.size()])
            for p in seen:
                print("      x%-6d %s" % [int(seen[p]), str(p)])
    if not any:
        print("derive_city: NOTHING RAN -- no city had its dressing, its pin and its centres")
        quit(4)
        return
    quit(0)


func _doc(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return {}
    var j := JSON.new()
    if j.parse(f.get_as_text()) != OK:
        return {}
    return j.data if typeof(j.data) == TYPE_DICTIONARY else {}
