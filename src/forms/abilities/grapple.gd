extends Ability
## Froggy · Primary · Grapple: fire a line, aimed 4-way. Catching an enemy or
## movable object pins it where it was caught (no pulling); press a direction
## (A/D/W/S) to throw it that way. Froggy's own Traps can be caught and thrown
## the same way. The hook has a generous catch radius (HOOK_RADIUS) so it
## doesn't need a pixel-perfect line. Hitting a surface pulls Froggy to it and
## clings (walls and ceilings).

const HOOK_SPEED := 1500.0
const RANGE := 300.0
const PULL_SPEED := 900.0
const HOLD_TIME := 2.5           ## let go (no throw) after this long
const LEASH := RANGE * 1.4       ## let go if Froggy ends up this far away
const THROW_SPEED := 760.0
const HOOK_RADIUS := 14.0        ## catch radius around the hook tip
const SWEEP_STEP := 8.0          ## spacing of catch checks along the hook's path

enum P { SHOOT, HOLD, PULL, RETRACT }

var _phase: P = P.SHOOT
var _dir := Vector2.RIGHT
var _hook := Vector2.ZERO
var _anchor_normal := Vector2.ZERO
var _target: Node2D = null
var _pin := Vector2.ZERO          ## where the caught target is held
var _phase_t := 0.0
var _line: Line2D


func _configure() -> void:
	display_name = "Grapple"
	cooldown = 0.3
	up_boost = 0.0


func _start() -> void:
	_dir = aim()
	_hook = center()
	_target = null
	_set_phase(P.SHOOT)
	_line = Line2D.new()
	_line.width = 2.0
	_line.default_color = Color(1.0, 0.5, 0.6)
	_line.z_index = 5
	player.get_parent().add_child(_line)
	Juice.squash(player.visual, Vector2(1.2, 0.85), 0.1)


func _set_phase(p: P) -> void:
	_phase = p
	_phase_t = 0.0


func _update(delta: float) -> bool:
	_phase_t += delta
	match _phase:
		P.SHOOT:
			player.velocity *= 0.9
			player.apply_gravity(delta, 0.3)
			player.move_and_slide()
			var from := _hook
			_hook += _dir * HOOK_SPEED * delta
			var wall := Combat.ray(player, from, _hook, Combat.SOLID, [player.get_rid()])
			var seg_end: Vector2 = wall.position if not wall.is_empty() else _hook
			var caught := _sweep_catch(from, seg_end)
			if caught:
				_target = caught
				_hook = _target_center()
				has_hit = true
				player.break_disguise()
				Juice.hitstop(0.05)
				Juice.burst(player, _hook, Color(1, 0.6, 0.7), 8, 120.0, 3.0)
				_pin = _target_center()
				_place_target(_pin)
				Juice.flash(_target_visual(), 0.08)
				_set_phase(P.HOLD)
			elif not wall.is_empty():
				_hook = wall.position
				_anchor_normal = wall.normal
				Juice.burst(player, _hook, Color(0.9, 0.9, 0.9), 6, 100.0, 3.0, 0.25, 60.0, _anchor_normal)
				_set_phase(P.PULL)
			elif _hook.distance_to(center()) > RANGE:
				_set_phase(P.RETRACT)
		P.HOLD:
			if not _target_valid():
				return true
			player.velocity = player.velocity.move_toward(Vector2.ZERO, 800.0 * delta)
			player.apply_gravity(delta, 0.25)
			player.move_and_slide()
			_place_target(_pin)
			_hook = _pin
			var throw_dir := _throw_input()
			if throw_dir != Vector2.ZERO:
				_throw(throw_dir)
				return true
			if _phase_t >= HOLD_TIME or center().distance_to(_pin) > LEASH:
				_let_go()
				return true
		P.PULL:
			var to := _hook - center()
			player.velocity = to.normalized() * PULL_SPEED
			player.move_and_slide()
			if to.length() < 14.0 or player.is_on_wall() or player.is_on_ceiling() or _phase_t > 0.6:
				if player.is_on_wall() or absf(_anchor_normal.x) > 0.7:
					player.pending_state = "WallGrabState"
				elif player.is_on_ceiling() or _anchor_normal.y > 0.7:
					player.grab_ceiling = true
					player.pending_state = "WallGrabState"
				else:
					player.velocity *= 0.4
				return true
		P.RETRACT:
			_hook = _hook.lerp(center(), 0.4)
			player.apply_gravity(delta)
			player.move_and_slide()
			if _phase_t > 0.12:
				return true
	if is_instance_valid(_line):
		_line.points = PackedVector2Array([center(), _hook])
	return false


## First enemy, movable object or trap within HOOK_RADIUS of the segment.
func _sweep_catch(from: Vector2, to: Vector2) -> Node2D:
	var steps := maxi(1, ceili(from.distance_to(to) / SWEEP_STEP))
	var traps := player.get_tree().get_nodes_in_group("traps")
	for i in steps + 1:
		var pt := from.lerp(to, float(i) / steps)
		for tr in traps:
			if is_instance_valid(tr) and not tr.is_queued_for_deletion() and (tr as Node2D).global_position.distance_to(pt) < HOOK_RADIUS + Trap.SIZE * 0.5:
				return tr as Node2D
		for b in Combat.query_circle(player, pt, HOOK_RADIUS, Combat.L_ENEMY | Combat.L_MOVABLE):
			if b is Enemy and not (b as Enemy).is_dead():
				return b as Node2D
			if b is RigidBody2D:
				return b as Node2D
	return null


## A fresh direction press this frame, strictly 4-way. Keys already held when
## the target was caught don't count, so firing while holding Right doesn't
## throw instantly.
func _throw_input() -> Vector2:
	if Input.is_action_just_pressed("left"):
		return Vector2.LEFT
	if Input.is_action_just_pressed("right"):
		return Vector2.RIGHT
	if Input.is_action_just_pressed("up"):
		return Vector2.UP
	if Input.is_action_just_pressed("crouch"):
		return Vector2.DOWN
	return Vector2.ZERO


func _throw(d: Vector2) -> void:
	if d.x != 0.0:
		player.facing = int(signf(d.x))
	if _target is Enemy:
		var info := DamageInfo.make(6.0, d * THROW_SPEED, player, 0.07, 0.3)
		info.launch = true
		info.terrain_bonus = 1.5
		info.amount *= player.damage_mult
		Combat.deal(_target, info)
	elif _target is Trap:
		(_target as Trap).launch(d * THROW_SPEED, player)
	elif _target is RigidBody2D:
		var rb := _target as RigidBody2D
		rb.freeze = false
		rb.linear_velocity = d * THROW_SPEED
		if rb.has_method("thrown"):
			rb.thrown(player)
	Juice.squash(player.visual, Vector2(1.3, 0.8), 0.15)
	Juice.shake(0.2)
	_target = null


## Drop the target where it hangs, unthrown.
func _let_go() -> void:
	if _target is Enemy:
		(_target as Enemy).stun(0.3)
	elif _target is Trap:
		(_target as Trap).release()
	elif _target is RigidBody2D:
		(_target as RigidBody2D).freeze = false
	_target = null


func _target_visual() -> CanvasItem:
	if _target is Enemy and (_target as Enemy).visual:
		return (_target as Enemy).visual
	return _target as CanvasItem


func _target_center() -> Vector2:
	if _target is Enemy:
		return _target.global_position + Vector2(0, -(_target as Enemy).data.size.y * 0.5)
	return _target.global_position


func _place_target(world_center: Vector2) -> void:
	if _target is Enemy:
		var e := _target as Enemy
		e.global_position = world_center + Vector2(0, e.data.size.y * 0.5)
		e.velocity = Vector2.ZERO
		e.stun(0.5)
	elif _target is Trap:
		(_target as Trap).pin(world_center)
	elif _target is RigidBody2D:
		var rb := _target as RigidBody2D
		rb.freeze = true
		rb.global_position = world_center


func _target_valid() -> bool:
	return _target != null and is_instance_valid(_target) and not _target.is_queued_for_deletion() \
			and not (_target.has_method("is_dead") and _target.is_dead())


func _end() -> void:
	if _target_valid() and _target is RigidBody2D:
		(_target as RigidBody2D).freeze = false
	elif _target_valid() and _target is Trap:
		(_target as Trap).release()
	_target = null
	if is_instance_valid(_line):
		_line.queue_free()


func cancellable() -> bool:
	return _phase == P.HOLD or _phase == P.RETRACT
