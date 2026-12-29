@tool
class_name PlacedEnemy
extends Node2D
## Puts an enemy in a level. Pick its data, then add Waypoint children for it to
## patrol; without any it wanders. The editor shows the body and the route.

enum Route { LOOP, PING_PONG }

@export var data: EnemyData
@export var route := Route.LOOP      ## LOOP goes from the last waypoint to the first
## Attack frequency of this one enemy, on top of its data's attack_frequency.
@export_range(0.1, 5.0, 0.05, "or_greater") var attack_frequency := 1.0

var enemy: Enemy


func _ready() -> void:
	if Engine.is_editor_hint() or data == null:
		return
	enemy = Enemy.create(data)
	enemy.attack_rate = attack_frequency
	enemy.ping_pong = route == Route.PING_PONG
	for w in get_children():
		if w is Waypoint:
			enemy.route.append({"pos": w.global_position, "wait": w.wait})
	add_child(enemy)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint() or data == null:
		return
	# get(): the editor only holds a placeholder of the non-tool EnemyData.
	var size: Vector2 = data.get("size")
	var color: Color = data.get("color")
	draw_rect(Rect2(Vector2(-size.x * 0.5, -size.y), size), color)
	var points := PackedVector2Array()
	for w in get_children():
		if w is Waypoint:
			points.append((w as Waypoint).position)
	if points.size() > 2 and route == Route.LOOP:
		points.append(points[0])
	if points.size() > 1:
		draw_polyline(points, color, 1.0)
