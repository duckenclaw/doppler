class_name NavGraph
extends Node2D
## A* pathfinding over the level's platforms, on Godot's AStar2D.
##
## Floors are sampled every CELL pixels with raycasts, so blocks and tile maps
## both work. Each kind of body gets its own graph, because size and jump decide
## where it fits: walk links along a floor, one-way drops off ledges, and jumps
## for creatures that can jump. Rebuilt when terrain appears or breaks.
## Use NavGraph.of(node).path(...); the graph creates itself on first use.

const CELL := 24.0
const DROP_CELLS := 3                ## how far past a ledge a drop may land
const ARC_STEPS := 8

var _floor: Array[Vector2] = []
var _column: Array[int] = []         ## column of each floor point
var _graphs := {}                    ## body key -> {astar, jumps}
var _dirty := true


static func of(node: Node) -> NavGraph:
	var tree := node.get_tree()
	var nav := tree.get_first_node_in_group("nav") as NavGraph
	if nav == null:
		nav = NavGraph.new()
		nav.name = "NavGraph"
		nav.add_to_group("nav")
		var home: Node = tree.current_scene if tree.current_scene else tree.root
		home.add_child(nav)
	return nav


func mark_dirty() -> void:
	_dirty = true


## Steps from `from` to `to` (both at the feet) as [{pos, jump}]. `jump` is the
## velocity to leave the previous step with, or zero to walk or drop. Empty if
## there is no way; with `partial`, leads as close as possible instead.
func path(body: EnemyData, from: Vector2, to: Vector2, partial := false) -> Array[Dictionary]:
	if _dirty:
		_sample_floors()
	var graph := _graph_for(body)
	var astar: AStar2D = graph.astar
	var out: Array[Dictionary] = []
	var a := _nearest(astar, from)
	var b := _nearest(astar, to)
	if a < 0 or b < 0:
		return out
	var last := -1
	for id in astar.get_id_path(a, b, partial):
		out.append({"pos": _floor[id], "jump": graph.jumps.get(Vector2i(last, id), Vector2.ZERO)})
		last = id
	return out


## Closest point at or below `pos`, so someone in the air counts as being where
## they will land.
func _nearest(astar: AStar2D, pos: Vector2) -> int:
	var best := -1
	var best_d := INF
	for id in astar.get_point_ids():
		var d := _floor[id] - pos
		if d.y < -12.0:
			continue
		var cost := absf(d.x) * 2.0 + absf(d.y)
		if cost < best_d:
			best_d = cost
			best = id
	return best


# ---- Building --------------------------------------------------------------------

func _sample_floors() -> void:
	_dirty = false
	_floor.clear()
	_column.clear()
	_graphs.clear()
	var area := _level_area()
	for c in int(area.size.x / CELL):
		var x := area.position.x + (c + 0.5) * CELL
		var y := area.position.y - 10.0
		while y < area.end.y:
			var hit := Combat.ray(self, Vector2(x, y), Vector2(x, area.end.y + 10.0), Combat.SOLID)
			if hit.is_empty():
				break
			var p: Vector2 = hit.position
			if hit.normal.y < -0.7 and _is_free(p + Vector2(0, -6), Vector2(4, 4)):
				_floor.append(p)
				_column.append(c)
			y = p.y + 1.0   # a ray starting inside a body ignores it and finds the next


func _level_area() -> Rect2:
	var area := Rect2()
	var root := get_parent()
	for n in root.find_children("*", "StaticBody2D", true, false):
		if n is Block:
			var r := Rect2(n.global_position - n.size * 0.5, n.size)
			area = area.merge(r) if area.has_area() else r
	for n in root.find_children("*", "TileMapLayer", true, false):
		var map := n as TileMapLayer
		if map.tile_set:
			var cells := map.get_used_rect()
			var tile := Vector2(map.tile_set.tile_size)
			var r := map.global_transform * Rect2(Vector2(cells.position) * tile, Vector2(cells.size) * tile)
			area = area.merge(r) if area.has_area() else r
	return area


func _graph_for(body: EnemyData) -> Dictionary:
	var key := str([body.size, body.can_jump, body.jump_velocity, body.chase_speed, body.jump_momentum, body.gravity_scale, body.max_drop])
	if _graphs.has(key):
		return _graphs[key]
	var astar := AStar2D.new()
	var jumps := {}
	var by_column := {}
	for i in _floor.size():
		if _is_free(_floor[i] + Vector2(0, -body.size.y * 0.5 - 1.0), body.size - Vector2(2, 2)):
			astar.add_point(i, _floor[i])
			by_column.get_or_add(_column[i], []).append(i)
	for i in astar.get_point_ids():
		for j in by_column.get(_column[i] + 1, []):
			if absf(_floor[i].y - _floor[j].y) < 4.0 and _is_clear(_floor[i], _floor[j]):
				astar.connect_points(i, j)
	for i in astar.get_point_ids():
		for side in [-1, 1]:
			_link_drop(astar, by_column, i, side, body)
	if body.can_jump:
		_link_jumps(astar, jumps, by_column, body)
	_graphs[key] = {"astar": astar, "jumps": jumps}
	return _graphs[key]


## Walking off a ledge: only where the whole body gets past the edge.
func _link_drop(astar: AStar2D, by_column: Dictionary, i: int, side: int, body: EnemyData) -> void:
	var from := _floor[i]
	for step in range(1, DROP_CELLS + 1):
		for j in by_column.get(_column[i] + side * step, []):
			var to := _floor[j]
			if to.y <= from.y + 4.0 or to.y - from.y > body.max_drop:
				continue
			var height := to.y - from.y + body.size.y
			if _is_clear(from, Vector2(to.x, from.y)) \
					and _is_free(Vector2(to.x, to.y - height * 0.5 - 1.0), Vector2(body.size.x, height - 2.0)):
				astar.connect_points(i, j, false)
				return


## Jumps to other floors, solved as a throw: fixed take-off speed upward, and
## whatever run-up lands on the target.
func _link_jumps(astar: AStar2D, jumps: Dictionary, by_column: Dictionary, body: EnemyData) -> void:
	var g := Enemy.GRAVITY * body.gravity_scale
	var vy := body.jump_velocity
	var max_vx := body.chase_speed * maxf(body.jump_momentum, 1.0)
	var longest := (-vy + sqrt(vy * vy + 2.0 * g * body.max_drop)) / g
	var reach := ceili(max_vx * longest / CELL)
	for i in astar.get_point_ids():
		var near := []
		for c in range(_column[i] - reach, _column[i] + reach + 1):
			near.append_array(by_column.get(c, []))
		for j: int in near:
			var d := _floor[j] - _floor[i]
			var root := vy * vy + 2.0 * g * d.y
			if i == j or root < 0.0 or d.y > body.max_drop:
				continue
			var time := (-vy + sqrt(root)) / g
			if absf(d.x) > max_vx * time or absf(d.x) <= CELL or _same_floor(i, j):
				continue
			var v := Vector2(d.x / time, vy)
			if _arc_is_clear(_floor[i] + Vector2(0, -body.size.y * 0.5), v, g, time):
				astar.connect_points(i, j, false)
				jumps[Vector2i(i, j)] = v


## Level with each other and floor all the way: walking gets there.
func _same_floor(i: int, j: int) -> bool:
	if absf(_floor[i].y - _floor[j].y) > 4.0:
		return false
	var step := signi(_column[j] - _column[i])
	for k in range(1, absi(_column[j] - _column[i])):
		var p := _floor[i] + Vector2(step * k * CELL, 0)
		if _is_free(p + Vector2(0, 4), Vector2(4, 4)):
			return false
	return true


func _arc_is_clear(start: Vector2, v: Vector2, g: float, time: float) -> bool:
	var last := start
	for k in range(1, ARC_STEPS + 1):
		var t := time * k / ARC_STEPS
		var p := start + v * t + Vector2(0, 0.5 * g * t * t)
		if not Combat.ray(self, last, p, Combat.SOLID).is_empty():
			return false
		last = p
	return true


func _is_clear(a: Vector2, b: Vector2) -> bool:
	return Combat.ray(self, a + Vector2(0, -8), b + Vector2(0, -8), Combat.SOLID).is_empty()


func _is_free(center: Vector2, size: Vector2) -> bool:
	return Combat.query_rect(self, center, size, Combat.SOLID).is_empty()
