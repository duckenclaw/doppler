class_name Grenade
extends RigidBody2D
## Birdie's grenade: bouncy ball that rolls, blinks faster as the fuse runs out,
## and explodes after `fuse` seconds.

const FUSE := 3.0

var source: Node
var fuse := FUSE
var radius := 6.0
var _rect: ColorRect
var _blink := 0.0


func _ready() -> void:
	add_to_group("bashable")
	collision_layer = Combat.L_MOVABLE
	collision_mask = Combat.SOLID | Combat.L_MOVABLE
	mass = 0.4
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.55
	mat.friction = 0.6
	physics_material_override = mat
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	cs.shape = shape
	add_child(cs)
	_rect = ColorRect.new()
	_rect.color = Color(0.3, 0.35, 0.3)
	_rect.size = Vector2.ONE * radius * 2.0
	_rect.position = -Vector2.ONE * radius
	add_child(_rect)


func _physics_process(delta: float) -> void:
	fuse -= delta
	_blink -= delta
	if _blink <= 0.0:
		_blink = clampf(fuse * 0.12, 0.04, 0.3)
		_rect.color = Color(1, 0.3, 0.2) if _rect.color != Color(1, 0.3, 0.2) else Color(0.3, 0.35, 0.3)
	if fuse <= 0.0:
		detonate()


func detonate() -> void:
	if is_queued_for_deletion():
		return
	Combat.explode(self, global_position, 64.0, 22.0, 520.0, source, Combat.L_ENEMY)
	# Rocket-jump: pushes (but never damages) the player.
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p and p.global_position.distance_to(global_position) < 64.0 and "velocity" in p:
		p.velocity += (p.global_position - global_position + Vector2(0, -10)).normalized() * 420.0
	queue_free()


func bash_push(dir: Vector2, _by: Node) -> void:
	linear_velocity = dir * 520.0
