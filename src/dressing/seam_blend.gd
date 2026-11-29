class_name SeamBlend
extends RefCounted

## §25 backlog 803 step B: THE SEAM BETWEEN THE TWO GROUNDS.
##
## Decision 2226, heading 2's seam, paraphrased and not quoted: outside the
## domain's edge the ground is a declared blend over `ground.taper_m` — `s` is the
## distance from the point to the surface's domain and is 0 on and inside the
## edge, `t = min(1, s / taper_m)`, the declared smooth weight is `w = 3t² − 2t³`,
## and `G* = (1 − w)·H + w·S` for `S` the client's terrain as it draws it, detail
## included. `G* = H` on the edge and `G* = S` from `taper_m` outward, with no
## step at either end.
##
## ⚠⚠⚠ `G*` IS TOTAL AND UNAMBIGUOUS EVERYWHERE, AND THE SAMPLE POINTS ARE NOT.
## That split is the whole of what this file has to get right.
##
## `s` is a distance to a SET — the union of the surface's tiles — so it has one
## value at every point of the plane, with no dependence on which part of the
## boundary is nearest or on how the boundary is decomposed into curves. `t`, `w`
## and `G*` inherit that. **So the ground this client draws and walks is well
## defined at every point, including at every corner and at every pinch.**
##
## What is NOT defined is heading 2's seam SAMPLE SET, which places two samples
## `taper_m / 2` and `taper_m` outward from an edge point "along the edge's
## normal". A boundary node has one normal only where its two sides are
## COLLINEAR. Measured on the committed artefacts, across the eight (dressing,
## year) pairs:
##
##     boundary nodes  22,848
##       straight       9,644   two collinear sides -- ONE normal, usable
##       convex         7,780   90 degrees of domain -- two normals, 90 apart
##       concave        5,012   270 degrees of domain -- two normals
##       pinch            412   degree 4, two corners meeting
##
## ⚠ SO 13,204 OF 22,848 BOUNDARY NODES -- 57.8% -- HAVE NO ONE NORMAL, and the
## 412 pinches are 1.8% of that problem rather than the whole of it. An earlier
## cut of this plan treated the pinches as the exception; the corners are the rule.
##
## ⚠⚠ AND AT A CONCAVE CORNER THERE IS NO READING THAT WORKS, which is why this is
## a design question and not a construal to be chosen. Step outward from a concave
## node along either side's own normal and the point lands ON THE OTHER LEG of the
## boundary, so `s` there is 0 rather than the intended offset. Step along the
## bisector of the 90-degree complement wedge and `s` is `d·sin 45° ≈ 0.707·d`.
## Neither is the declared offset, and neither is wrong under the text — the text
## does not say which direction "the edge's normal" means where there are two.
##
## ⚠ THIS FILE THEREFORE CHOOSES NOTHING. It samples the two outward points only
## where the normal is unique — the interior of a side, and straight nodes — and
## it COUNTS AND RETURNS every node it skipped, by class. A skipped-and-counted
## sample is a refusal; a sample placed on a guessed normal would be a construal,
## and construals are the design side's to mint.
##
## ⚠ The ON-EDGE sample needs no normal at all (`s = 0`, so `G* = H` there
## whatever the geometry), so it is taken at EVERY declared edge point, corners
## included. Only the outward pair is withheld.


## The node classes. `OFF` is a node no tile of the domain touches.
## ⚠⚠ `NodeKind` AND NOT `Node`: `Node` IS A NATIVE CLASS AND SHADOWING IT IS A
## PARSE ERROR -- and a quiet one in the worst way. With `enum Node` declared, the
## signature `-> Node` resolved to the ENGINE's Node rather than to this enum, so
## the error read "Cannot return value of type SeamBlend.Node because the function
## return type is Node". A reader skimming that would see the same word twice.
## Found by the stderr-reading parse check, which is the only instrument here that
## sees it: `--check-only` exits 0 on this.
enum NodeKind {OFF, CONVEX, STRAIGHT, CONCAVE, PINCH, INTERIOR}


## The declared smooth weight, `w = 3t² − 2t³`.
##
## ⚠ WRITTEN AS THE TEXT WRITES IT, not factored to `t²(3 − 2t)`. The two agree in
## exact arithmetic and this lane has already lost a day to a re-derived formula
## that agreed with its source on the cases it was checked against.
static func w_of(t: float) -> float:
    return 3.0 * t * t - 2.0 * t * t * t


## `t = min(1, s / taper_m)`, with the degenerate taper refused rather than
## divided by.
static func t_of(s: float, taper_m: float) -> float:
    if taper_m <= 0.0:
        return 1.0 if s > 0.0 else 0.0
    return minf(1.0, s / taper_m)


## `G* = (1 − w)·H + w·S`.
##
## ⚠ THE ARGUMENTS ARE HEIGHTS AND A DISTANCE, NOT POSITIONS, so this function
## cannot silently sample the wrong ground: the caller has already decided what
## `H` and `S` are at the point. It is the blend and nothing else.
static func g_star(h: float, s_height: float, s: float, taper_m: float) -> float:
    var w := w_of(t_of(s, taper_m))
    return (1.0 - w) * h + w * s_height


## Which class a lattice node belongs to, from the FOUR TILES INCIDENT TO IT.
##
## A node at `(nx, ny)` is the shared corner of the tiles `(nx-1, ny-1)`,
## `(nx, ny-1)`, `(nx-1, ny)` and `(nx, ny)`. With `n` of them in the domain:
##   n = 4  INTERIOR -- not on the boundary at all
##   n = 3  CONCAVE  -- the domain subtends 270 degrees
##   n = 2  STRAIGHT if the two are edge-adjacent, PINCH if they are diagonal
##   n = 1  CONVEX   -- the domain subtends 90 degrees
##   n = 0  OFF
##
## ⚠ THIS IS THE SAME CLASSIFICATION AS THE DEGREE CENSUS AND AGREES WITH IT,
## which is the point of computing it this way rather than by counting incident
## boundary sides: `CONVEX + STRAIGHT + CONCAVE` reproduces the degree-2 count and
## `PINCH` the degree-4 count, on all eight pairs. Two routes to one classification.
static func node_class(nx: int, ny: int, surface_idx: Dictionary) -> NodeKind:
    var sw := surface_idx.has(Vector2i(nx - 1, ny - 1))
    var se := surface_idx.has(Vector2i(nx, ny - 1))
    var nw := surface_idx.has(Vector2i(nx - 1, ny))
    var ne := surface_idx.has(Vector2i(nx, ny))
    var n := int(sw) + int(se) + int(nw) + int(ne)
    if n == 4:
        return NodeKind.INTERIOR
    if n == 3:
        return NodeKind.CONCAVE
    if n == 1:
        return NodeKind.CONVEX
    if n == 0:
        return NodeKind.OFF
    if (sw and ne) or (se and nw):
        return NodeKind.PINCH
    return NodeKind.STRAIGHT


## ⚠⚠ THE DISTANCE FROM A POINT TO THE DOMAIN — the contract's own `s`, computed
## as a distance to a SET and not to a chosen piece of boundary.
##
## The domain is a union of closed 100 m squares, so the distance to it is the
## least distance to any one of them, and the distance to an axis-aligned box is
## the length of the component-wise overshoot. A point inside any tile gives 0,
## which is what heading 2 asks for on and inside the edge.
##
## ⚠ SEARCHED OVER A BOUNDED NEIGHBOURHOOD, AND THE BOUND IS DERIVED RATHER THAN
## PICKED. Every caller here asks about points at most `taper_m` outside the
## domain, and `taper_m` is 10 m against a 100 m tile, so a nearer tile cannot lie
## more than one tile away from the point's own cell. `reach` tiles each way is
## therefore sufficient for any query within `reach * tile_m` of the domain, and
## the caller passes the reach so this function never silently assumes the
## constant it was written against.
static func distance_to_domain(px: float, py: float, origin_x: float, origin_y: float,
        tile_m: int, surface_idx: Dictionary, reach: int) -> float:
    var t := float(tile_m)
    var cx := int(floor((px - origin_x) / t))
    var cy := int(floor((py - origin_y) / t))
    var best := INF
    for gx in range(cx - reach, cx + reach + 1):
        for gy in range(cy - reach, cy + reach + 1):
            if not surface_idx.has(Vector2i(gx, gy)):
                continue
            var x0 := origin_x + float(gx) * t
            var y0 := origin_y + float(gy) * t
            var dx := maxf(maxf(x0 - px, 0.0), px - (x0 + t))
            var dy := maxf(maxf(y0 - py, 0.0), py - (y0 + t))
            var d := sqrt(dx * dx + dy * dy)
            if d < best:
                best = d
            if best == 0.0:
                return 0.0
    return best


## THE SEAM'S SAMPLE POINTS, with the skipped nodes counted by class.
##
## Returns:
##   `on_edge`  -- `[[x, y], …]` every declared edge point, corners included,
##                 because `s = 0` there needs no normal
##   `outward`  -- `[[x, y, s_intended], …]` the two offsets, ONLY where the
##                 normal is unique: the interior of a side, and STRAIGHT nodes
##   `skipped`  -- `{CONVEX: n, CONCAVE: n, PINCH: n}`, the nodes whose outward
##                 pair was withheld
##
## ⚠ `edges` CARRIES THE OUTWARD SIGN FROM STEP A, so the direction is read from
## the boundary's own construction rather than re-derived here. A second
## derivation of "which way is out" is a second thing to go wrong.
static func sample_points(edges: Array, surface_idx: Dictionary, tile_m: int,
        origin_x: float, origin_y: float, taper_m: float) -> Dictionary:
    var t := float(tile_m)
    var on_edge := {}
    var outward: Array = []
    var skipped := {NodeKind.CONVEX: 0, NodeKind.CONCAVE: 0, NodeKind.PINCH: 0}
    var seen_node := {}
    for e in edges:
        var ea: Array = e
        var axis := int(ea[0])
        var line := int(ea[1])
        var pos := int(ea[2])
        # ⚠ `outward_sign` and not `sign`: `sign()` is a global function and a
        # local of that name shadows it for the rest of the scope.
        var outward_sign := float(ea[3])
        for q in range(0, 5):
            # The declared quarter-grid point, keyed on integers in quarter-tile
            # units so two paths to one corner cannot differ in a float's last bit.
            var qa := 4 * line
            var qb := 4 * pos + q
            var key := Vector2i(qa, qb) if axis == 0 else Vector2i(qb, qa)
            var along := (float(pos) + float(q) / 4.0) * t
            var on := float(line) * t
            var px := origin_x + (on if axis == 0 else along)
            var py := origin_y + (along if axis == 0 else on)
            if not on_edge.has(key):
                on_edge[key] = [px, py]
            # Is this point a NODE? Only q = 0 and q = 4 land on lattice nodes.
            var is_node := (q == 0 or q == 4)
            if is_node:
                var bump := 1 if q == 4 else 0
                var nx: int = line if axis == 0 else pos + bump
                var ny: int = pos + bump if axis == 0 else line
                var nk := Vector2i(nx, ny)
                if seen_node.has(nk):
                    continue
                seen_node[nk] = true
                var cls := node_class(nx, ny, surface_idx)
                if cls != NodeKind.STRAIGHT:
                    # ⚠ WITHHELD AND COUNTED, NOT GUESSED. The normal is not one
                    # direction here and heading 2 does not say which to take.
                    if skipped.has(cls):
                        skipped[cls] = int(skipped[cls]) + 1
                    continue
                # A STRAIGHT node's two sides are collinear, so the side's own
                # outward normal is the node's, and the nearest break in the edge
                # is a whole tile away -- 100 m against a 10 m taper.
            # ⚠ EXPLICIT `: float` AND NOT `:=`. GDScript cannot infer a type
            # through a ternary whose branches it has not resolved, and the parse
            # error it raises -- "cannot infer the type" -- names the variable
            # rather than the ternary, so it reads as a problem with the
            # assignment instead of with the expression.
            for d in [taper_m * 0.5, taper_m]:
                var step := float(d)
                var ox2: float = px + (outward_sign * step if axis == 0 else 0.0)
                var oy2: float = py + (0.0 if axis == 0 else outward_sign * step)
                outward.append([ox2, oy2, step])
    return {"on_edge": on_edge, "outward": outward, "skipped": skipped}


## COMPONENTS AND HOLES OF THE DOMAIN, with the connectivities the geometry
## actually requires rather than the ones that feel natural.
##
## ⚠⚠ EIGHT-CONNECTED TILES, FOUR-CONNECTED HOLES, AND THIS WAS SETTLED BY
## MEASUREMENT BEFORE IT WAS BY ARGUMENT. Both pairings were computed over the
## eight (dressing, year) pairs and compared with the residual of
## `V = T + B/2 + (c - h)`: the 8/4 pairing matched all eight, the 4/8 pairing
## matched none. The reason it is the right pairing and not merely the fitting
## one: `V` counts shared lattice NODES, and two tiles touching at a corner share
## one, so they are one component as far as `V` is concerned. `V - E + F` is the
## union's Euler characteristic, `c - h`, and substituting `E = (4T + B)/2` gives
## the identity.
##
## ⚠ THE IDENTITY IS WHAT THE CALLER SHOULD ASSERT, not these counts against a
## pinned figure. `c` and `h` are this client's own measurements and not the
## reference's, so pinning them would dress a local read as an external fact. The
## identity ties `V`, `T`, `B`, `c` and `h` together, so a miscount in any one of
## the five breaks it.
##
## Returns `{components: int, holes: int}`.
static func components_and_holes(surface_idx: Dictionary) -> Dictionary:
    if surface_idx.is_empty():
        return {"components": 0, "holes": 0}
    # ---- components, EIGHT-connected ----
    var seen := {}
    var comps := 0
    for k in surface_idx:
        if seen.has(k):
            continue
        comps += 1
        var stack: Array = [k]
        seen[k] = true
        while not stack.is_empty():
            var cur: Vector2i = stack.pop_back()
            for dx in [-1, 0, 1]:
                for dy in [-1, 0, 1]:
                    if dx == 0 and dy == 0:
                        continue
                    var n := Vector2i(cur.x + int(dx), cur.y + int(dy))
                    if surface_idx.has(n) and not seen.has(n):
                        seen[n] = true
                        stack.push_back(n)
    # ---- holes: FOUR-connected components of the complement that cannot reach
    # the outside. Flooded from a frame one cell beyond the bounding box, so
    # "outside" is reachable by construction and needs no special case.
    var x0 := 0
    var x1 := 0
    var y0 := 0
    var y1 := 0
    var first := true
    for k in surface_idx:
        var gi: Vector2i = k
        if first:
            x0 = gi.x
            x1 = gi.x
            y0 = gi.y
            y1 = gi.y
            first = false
        else:
            x0 = mini(x0, gi.x)
            x1 = maxi(x1, gi.x)
            y0 = mini(y0, gi.y)
            y1 = maxi(y1, gi.y)
    x0 -= 1
    x1 += 1
    y0 -= 1
    y1 += 1
    var outside := {}
    var start := Vector2i(x0, y0)
    var st2: Array = [start]
    outside[start] = true
    while not st2.is_empty():
        var cur2: Vector2i = st2.pop_back()
        for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
            var n2: Vector2i = cur2 + (d as Vector2i)
            if n2.x < x0 or n2.x > x1 or n2.y < y0 or n2.y > y1:
                continue
            if surface_idx.has(n2) or outside.has(n2):
                continue
            outside[n2] = true
            st2.push_back(n2)
    var holes := 0
    var hseen := {}
    for gx in range(x0, x1 + 1):
        for gy in range(y0, y1 + 1):
            var c := Vector2i(gx, gy)
            if surface_idx.has(c) or outside.has(c) or hseen.has(c):
                continue
            holes += 1
            var st3: Array = [c]
            hseen[c] = true
            while not st3.is_empty():
                var cur3: Vector2i = st3.pop_back()
                for d2 in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
                    var n3: Vector2i = cur3 + (d2 as Vector2i)
                    if n3.x < x0 or n3.x > x1 or n3.y < y0 or n3.y > y1:
                        continue
                    if surface_idx.has(n3) or outside.has(n3) or hseen.has(n3):
                        continue
                    hseen[n3] = true
                    st3.push_back(n3)
    return {"components": comps, "holes": holes}


## The node census, by class, over every node the domain touches.
##
## ⚠ RETURNED AS A WHOLE RATHER THAN QUERIED PER NODE, so the caller can check it
## against the degree census computed from the boundary sides -- two routes to one
## classification, which is what makes the agreement worth asserting.
static func node_census(surface_idx: Dictionary) -> Dictionary:
    var out := {NodeKind.CONVEX: 0, NodeKind.STRAIGHT: 0, NodeKind.CONCAVE: 0,
            NodeKind.PINCH: 0, NodeKind.INTERIOR: 0}
    var nodes := {}
    for k in surface_idx:
        var gi: Vector2i = k
        nodes[gi] = true
        nodes[Vector2i(gi.x + 1, gi.y)] = true
        nodes[Vector2i(gi.x, gi.y + 1)] = true
        nodes[Vector2i(gi.x + 1, gi.y + 1)] = true
    for k in nodes:
        var n: Vector2i = k
        var cls := node_class(n.x, n.y, surface_idx)
        if out.has(cls):
            out[cls] = int(out[cls]) + 1
    return out


## THE CELLS THAT LIE IN A HOLE, so a caller can tell a hole's boundary from the
## outer one.
##
## ⚠ THIS EXISTS BECAUSE THE FIRST VERSION OF THE HOLE-COVERAGE CHECK WAS
## VACUOUS. It called `components_and_holes` twice and asserted the two agreed --
## which a deterministic function always does. A CONTROL THAT CANNOT DISCRIMINATE
## IS NOT A CONTROL, and I wrote that one while quoting the rule. What coverage
## actually needs is whether the seam's samples ever visit a HOLE's boundary, and
## that needs the hole cells, not a second opinion about how many there are.
static func hole_cells(surface_idx: Dictionary) -> Dictionary:
    var out := {}
    if surface_idx.is_empty():
        return out
    var x0 := 0
    var x1 := 0
    var y0 := 0
    var y1 := 0
    var first := true
    for k in surface_idx:
        var gi: Vector2i = k
        if first:
            x0 = gi.x
            x1 = gi.x
            y0 = gi.y
            y1 = gi.y
            first = false
        else:
            x0 = mini(x0, gi.x)
            x1 = maxi(x1, gi.x)
            y0 = mini(y0, gi.y)
            y1 = maxi(y1, gi.y)
    x0 -= 1
    x1 += 1
    y0 -= 1
    y1 += 1
    var outside := {}
    var start := Vector2i(x0, y0)
    var st: Array = [start]
    outside[start] = true
    while not st.is_empty():
        var cur: Vector2i = st.pop_back()
        for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
            var n: Vector2i = cur + (d as Vector2i)
            if n.x < x0 or n.x > x1 or n.y < y0 or n.y > y1:
                continue
            if surface_idx.has(n) or outside.has(n):
                continue
            outside[n] = true
            st.push_back(n)
    for gx in range(x0, x1 + 1):
        for gy in range(y0, y1 + 1):
            var c := Vector2i(gx, gy)
            if not surface_idx.has(c) and not outside.has(c):
                out[c] = true
    return out
