class_name Trap
extends Node2D
## Froggy's Trap: a floating ball that arms after a moment and explodes, throwing
## enemies away, when one comes close.

const ARM_TIME := 0.4
const TRIGGER_RADIUS := 34.0

var source: Node
var lifetime := 12.0
var _t := 0.0
var _rect: ColorRect
var _base_y := 0.0


func _ready() -> void:
	add_to_group("traps")
	add_to_group("bashable")
	_base_y = global_position.y
	_rect = ColorRect.new()
	_rect.color = Color(0.5, 0.9, 0.4)
	_rect.size = Vector2(10, 10)
	_rect.position = Vector2(-5, -5)
	add_child(_rect)
	Juice.squash(self, Vector2(0.3, 0.3), 0.25)


func _physics_process(delta: float) -> void:
	_t += delta
	global_position.y = _base_y + sin(_t * 4.0) * 3.0
	lifetime -= delta
	if lifetime <= 0.0:
		detonate()
		return
	if _t < ARM_TIME:
		return
	_rect.color = Color(1, 0.4, 0.3) if fmod(_t, 0.5) < 0.1 else Color(0.5, 0.9, 0.4)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not (e as Enemy).is_dead() and (e as Node2D).global_position.distance_to(global_position) < TRIGGER_RADIUS + (e as Enemy).data.size.x * 0.5:
			detonate()
			return


func detonate() -> void:
	if is_queued_for_deletion():
		return
	Combat.explode(self, global_position, 56.0, 12.0, 700.0, source, Combat.L_ENEMY)
	queue_free()


func bash_push(dir: Vector2, _by: Node) -> void:
	_base_y += dir.y * 40.0
	global_position.x += dir.x * 40.0
