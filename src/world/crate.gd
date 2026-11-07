@tool
class_name Crate
extends RigidBody2D
## Movable object: grapple/bash/explosion target. Thrown fast, it damages enemies.

@export var size := Vector2(20, 20)
@export var color := Color(0.65, 0.5, 0.3)

var _rect: ColorRect
var _hit: Array = []
var _thrower: Node = null


func _ready() -> void:
	add_to_group("bashable")
	collision_layer = Combat.L_MOVABLE
	collision_mask = Combat.SOLID | Combat.L_MOVABLE | Combat.L_PLAYER
	mass = 2.0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	add_child(cs)
	_rect = ColorRect.new()
	_rect.color = color
	_rect.size = size
	_rect.position = -size * 0.5
	add_child(_rect)
	var x := ColorRect.new()
	x.color = color.darkened(0.3)
	x.size = Vector2(size.x, 2)
	x.position = Vector2(0, size.y * 0.5 - 1)
	_rect.add_child(x)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or freeze:
		return
	var speed := linear_velocity.length()
	if speed < 200.0:
		_hit.clear()
		return
	if speed > 320.0:
		for b in Combat.query_rect(self, global_position, size + Vector2(6, 6), Combat.L_ENEMY):
			if _hit.has(b):
				continue
			_hit.append(b)
			var info := DamageInfo.make(speed * 0.025, linear_velocity * 0.6, _thrower, 0.06, 0.25)
			info.launch = true
			Combat.deal(b, info)
			linear_velocity *= 0.6


func receive_hit(info: DamageInfo) -> int:
	_thrower = info.source
	apply_central_impulse(info.knockback * mass * 0.9)
	Juice.flash(_rect, 0.05)
	return 0


func thrown(by: Node) -> void:
	_thrower = by
	_hit.clear()


func bash_push(dir: Vector2, by: Node) -> void:
	thrown(by)
	linear_velocity = dir * 600.0
