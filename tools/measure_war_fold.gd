extends SceneTree

## RUN B: TIME THE HELD-LOG FOLD ON ONE DRESSING, AND NOTHING ELSE.
##
## §25 backlogs 826 and 831. Run headless, one settlement per invocation, so the
## TOWN can be measured before the city is attempted and the city's cost
## estimated from a measurement rather than from a number I chose.
##
## ⚠ WHY A SEPARATE SCRIPT AND NOT THE GATE. The gate folds both cities inside
## `test_the_four_fields_are_verified_against_the_war_and_aftermath_rows`, so
## running the gate to find out what the fold costs would be asking for the
## answer by paying the whole bill. This measures the one thing whose cost is
## unknown, on the small dressing first, which is the owner's condition.
##
## ⚠ IT OPENS NO WINDOW AND STARTS NO PROCESS. `SceneTree` with `_initialize`,
## no scene, no `OS.execute`, nothing drawn — the same constraints the suite is
## under, because a measurement that needed a window could not be run this way
## at all.
##
## ⚠ AND IT MEASURES, IT DOES NOT ASSERT. The counts it prints are compared
## against the gate's pinned expectations by the gate, not here. A measuring
## script that also judged would be the second place those numbers live.
##
## Usage (the dressing id is the one argument):
##   godot --headless --quiet -s tools/measure_war_fold.gd -- ga-1504000507

## 2369 (e) removed the chain segment from both paths: the rows now sit directly
## in the parent, and the chain id is carried by each PIN rather than by a
## directory name. These two constants are the only place this script names them.
const WAR_DIR := "res://assets/war/"
const AFT_DIR := "res://assets/aftermath/"


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        printerr("-- REFUSED: name the dressing, e.g. -- ga-1504000507")
        quit(2)
        return
    var city := str(args[0])
    var t0 := Time.get_ticks_usec()

    var c := CatalogueContract.load_from()
    if c.types.is_empty():
        printerr("-- REFUSED: the catalogue contract is not fetched.")
        quit(1)
        return
    if c.decay_to_state.is_empty():
        printerr("-- REFUSED: the contract carries no `decay_to_state`, so a decay stage "
                + "cannot be turned into a state.")
        quit(1)
        return
    var w := WarRows.load_from(WAR_DIR + "war.json")
    if w.doc.is_empty():
        printerr("-- REFUSED: the war's rows are not fetched.")
        quit(1)
        return
    if w.problem != "":
        printerr("-- REFUSED: %s" % w.problem)
        quit(1)
        return
    var t_contract := Time.get_ticks_usec()

    var dr := DressingFold.read_rows("res://assets/dressing/%s/tiles.jsonl" % city)
    var wr := DressingFold.read_rows(WAR_DIR + "tiles.%s.jsonl" % city)
    var ar := DressingFold.read_rows(AFT_DIR + "tiles.%s.jsonl" % city)
    if dr.is_empty() or wr.is_empty() or ar.is_empty():
        printerr("-- REFUSED: a tile source is missing for %s (dressing %d, war %d, aftermath %d)"
                % [city, dr.size(), wr.size(), ar.size()])
        quit(1)
        return
    var t_read := Time.get_ticks_usec()

    var held := WarFold.held_log(dr, wr, ar)
    var t_held := Time.get_ticks_usec()

    var rows: Array = []
    for name in c.types:
        rows.append({"type": name, "damage_states": (c.types[name] as Dictionary)["damage_states"]})
    var order := WarFold.severity_order(rows)

    print("== %s  t_war %d  looks %s" % [city, w.t_war(), str(w.declared_years())])
    print("   rows read: dressing %d, war %d, aftermath %d" % [dr.size(), wr.size(), ar.size()])
    print("   held log: %d tiles" % held.size())
    print("   severity order: %s" % str(order))
    for year in w.declared_years():
        var ty0 := Time.get_ticks_usec()
        var struck := 0
        var with_aftermath := 0
        var milder := 0
        var disagree := 0
        for k in held:
            var tr: Array = held[k]
            var ws := WarFold.war_state(tr, year, c.row_to_state)
            if ws == "":
                continue
            struck += 1
            var ruled := WarFold.state_at(tr, year, c.row_to_state, c.decay_to_state)
            var gravest := WarFold.gravest_at(tr, year, order, c.row_to_state, c.decay_to_state)
            if ruled != gravest:
                disagree += 1
            if WarFold.rank(order, ruled) < WarFold.rank(order, ws):
                milder += 1
            if int(MassingFold.condition_for(tr, year, c.row_to_state).get("decay", 0)) > 0:
                with_aftermath += 1
        var ty1 := Time.get_ticks_usec()
        print("   %d: struck %d, with an aftermath row %d, milder %d, readings disagree %d  [%.3f s]"
                % [year, struck, with_aftermath, milder, disagree, float(ty1 - ty0) / 1e6])
    var t1 := Time.get_ticks_usec()
    print("   TIMING  contract %.3f s, read %.3f s, held log %.3f s, TOTAL %.3f s"
            % [float(t_contract - t0) / 1e6, float(t_read - t_contract) / 1e6,
                    float(t_held - t_read) / 1e6, float(t1 - t0) / 1e6])
    print("   ROWS-PER-SECOND %.0f over %d rows, which is what the next dressing's"
            % [float(dr.size() + wr.size() + ar.size()) / maxf(1e-6, float(t1 - t0) / 1e6),
                    dr.size() + wr.size() + ar.size()]
            + " estimate is built from")
    quit(0)
