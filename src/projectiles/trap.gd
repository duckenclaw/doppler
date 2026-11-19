class_name Trap
extends Node2D
## Froggy's Trap: a ball that floats in place where it was left, arms after a
## moment and explodes, throwing enemies away, when one comes close.
## Grapple can catch it (held traps don't go off) and throw it; Bash and
## Golem's Throw launch it too. A thrown trap flies straight, goes off on the
## first enemy or wall it reaches, and floats in place again if it reaches
## neither.

const ARM_TIME := 0.4
const TRIGGER_RADIUS := 52.0         ## enemy distance (plus half its width) that sets it off
const BLAST_RADIUS := 72.0
const SIZE := 10.0
const FLY_TIME := 0.9                ## a thrown trap stops and floats after this long

var source: Node
var lifetime := 12.0
var held := false                    ## pinned by Grapple: inert until thrown or let go
var velocity := Vector2.ZERO         ## non-zero while thrown
var _t := 0.0
var _fly_t := 0.0
var _rect: ColorRect
var _base := Vector2.ZERO            ## where it floats (bobs around this)
var _anchored := false


func _ready() -> void:
	add_to_group("traps")
	add_to_group("bashable")
	_rect = ColorRect.new()
	_rect.color = Color(0.5, 0.9, 0.4)
	_rect.size = Vector2(SIZE, SIZE)
	_rect.position = -Vector2(SIZE, SIZE) * 0.5
	add_child(_rect)
	Juice.squash(self, Vector2(0.3, 0.3), 0.25)


func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		_base = global_position   # wherever it was placed after entering the tree
	_t += delta
	lifetime -= delta
	if lifetime <= 0.0:
		detonate()
		return
	if held:
		return
	if velocity != Vector2.ZERO:
		_fly(delta)
		if is_queued_for_deletion():
			return
	else:
		global_position = _base + Vector2(0, sin(_t * 4.0) * 3.0)
	if _t < ARM_TIME and velocity == Vector2.ZERO:
		return
	_rect.color = Color(1, 0.4, 0.3) if fmod(_t, 0.5) < 0.1 else Color(0.5, 0.9, 0.4)
	if _enemy_near():
		detonate()


func _fly(delta: float) -> void:
	_fly_t += delta
	var to := global_position + velocity * delta
	if not Combat.ray(self, global_position, to, Combat.SOLID).is_empty():
		detonate()
		return
	global_position = to
	if _fly_t >= FLY_TIME:
		_settle()


func _enemy_near() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not (e as Enemy).is_dead():
			var en := e as Enemy
			var c := en.global_position + Vector2(0, -en.data.size.y * 0.5)
			if c.distance_to(global_position) < TRIGGER_RADIUS + en.data.size.x * 0.5:
				return true
	return false


## Stop and float right here.
func _settle() -> void:
	_anchored = true
	velocity = Vector2.ZERO
	_base = global_position
	_t = maxf(_t, ARM_TIME)


func detonate() -> void:
	if is_queued_for_deletion():
		return
	Combat.explode(self, global_position, BLAST_RADIUS, 12.0, 700.0, source, Combat.L_ENEMY)
	queue_free()


## Grapple: hold it at `pos` (inert while held).
func pin(pos: Vector2) -> void:
	held = true
	velocity = Vector2.ZERO
	global_position = pos


## Grapple let go without throwing: float where it is.
func release() -> void:
	held = false
	_settle()


## Fly in a straight line (Grapple throw, Bash, Golem's Throw).
func launch(vel: Vector2, by: Node = null) -> void:
	held = false
	if by:
		source = by
	velocity = vel
	_fly_t = 0.0
	_t = maxf(_t, ARM_TIME)
	Juice.squash(self, Vector2(1.4, 0.7), 0.12)


func bash_push(dir: Vector2, by: Node) -> void:
	launch(dir * 620.0, by)
