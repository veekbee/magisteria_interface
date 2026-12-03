class_name BasinRoot
extends Node2D

## THE SCENE THE OWNER OPENS FOR §25 backlog 826's look. Nothing but wiring.
##
## ⚠ IT BINDS ONLY WHEN IT IS THE SCENE BEING RUN, which is `main.gd`'s rule and
## was learned the expensive way at §25 backlog 813: a staged suite that loads
## every scene would otherwise pay the raster pass and the row reads for a view
## nobody is looking at, and would block at teardown. The gate exercises
## `BasinView` and `BasinNode` directly and never through a scene, so this guard
## costs the suite nothing and saves it everything.
##
## ⚠ AND THE LEGEND'S SENTENCE IS READ, NOT TYPED. The one thing the owner must
## not be misled about is that the basin layer is the SAME at both looks, which
## is the manager's ruling (c). Its words live in
## `BasinView.basin_layer_label()`; a copy here would be a second source that
## nothing compares, and what it would quietly stop saying is exactly that.

## Which look opens first. The year itself is NOT typed — this is an index into
## the declared pair, which `WarRows` derives from `t_war`.
const OPENS_AT_FIRST_LOOK := 0

var _plan: BasinNode = null
var _legend: Label = null


func _ready() -> void:
    _plan = get_node_or_null("Plan") as BasinNode
    _legend = get_node_or_null("Legend") as Label
    if get_tree().current_scene != self:
        # Loaded as a dependency rather than run: bind nothing.
        if _legend != null:
            _legend.text = "not the running scene; the basin is not bound"
        return
    if _plan == null:
        push_error("basin: the Plan node is missing, so there is nothing to draw on")
        return
    _plan.bind_basin()
    if not _plan.problem.is_empty():
        _say("the basin cannot be drawn: %s" % _plan.problem)
        return
    var years := _plan.declared_years()
    if years.is_empty():
        _say("the basin's declared looks are unknown, so no year can be shown")
        return
    _plan.set_look(years[OPENS_AT_FIRST_LOOK])
    _say_bound(years[OPENS_AT_FIRST_LOOK], years)


func _say(what: String) -> void:
    if _legend != null:
        _legend.text = what
    print("basin: %s" % what)


func _say_bound(year: int, years: Array[int]) -> void:
    var lines := PackedStringArray()
    lines.append("%d  (the declared looks are %s)" % [year, str(years)])
    # The label, READ from the arithmetic layer.
    lines.append(_plan.label())
    lines.append("%d nodes, %d structures, %d installations, %d materiel rows"
            % [_plan.extents.size(), _plan.structures.size(),
                    _plan.installations.size(), _plan.materiel.size()])
    lines.append("the two dressed settlements are shown as node markers only; "
            + "their tiles are the city view's")
    _say("\n".join(lines))


## Switch looks. Wired to nothing yet: the owner's step is to LOOK, and what the
## controls should be is part of what their eye decides (§25 backlog 826's row
## closes on an `[OWNER RULING]` recording the look).
func show_other_look() -> void:
    if _plan == null:
        return
    var years := _plan.declared_years()
    if years.size() < 2:
        return
    var next: int = years[1] if _plan.current_look() == years[0] else years[0]
    _plan.set_look(next)
    _say_bound(next, years)
