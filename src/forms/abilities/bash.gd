extends Ability
## Froggy · Evasion · Bash: near an enemy/projectile/object, hold to slow time
## and aim (8-way wheel); release to launch Froggy one way and the target the
## other. Golem's Throw (throw.gd) reuses the wheel and only throws the target.

const RANGE := 72.0
const MAX_HOLD := 1.5            ## real seconds
const PLAYER_SPEED := 680.0
const TARGET_SPEED := 640.0
const TIME_SCALE := 0.06

var _target: Node2D = null
var _start_real := 0.0
var _released := false
var _arrow: Line2D
var _dir := Vector2.UP
var range_ := RANGE
var none_text := "nothing to bash"


func _configure() -> void:
	display_name = "Bash"
	cooldown = 0.25
	damaging = false


func can_start() -> bool:
	if cd_left > 0.0:
		return false
	_target = _find_target()
	if _target == null:
		Juice.popup_text(player, center() + Vector2(0, -16), none_text, Color(0.7, 0.7, 0.8), 9)
		return false
	return true


func _find_target() -> Node2D:
	var best: Node2D = null
	var best_d := range_
	var pool: Array = player.get_tree().get_nodes_in_group("enemies") + player.get_tree().get_nodes_in_group("bashable")
	for n in pool:
		if not is_instance_valid(n) or (n.has_method("is_dead") and n.is_dead()):
			continue
		var d := (n as Node2D).global_position.distance_to(center())
		if d < best_d:
			best_d = d
			best = n
	return best


func _start() -> void:
	_released = false
	_start_real = Time.get_ticks_msec() / 1000.0
	_dir = _initial_dir()
	Juice.slowmo(TIME_SCALE)
	_arrow = Line2D.new()
	_arrow.width = 3.0
	_arrow.default_color = Color(1, 1, 0.5)
	_arrow.z_index = 30
	player.get_parent().add_child(_arrow)
	Juice.ring(player, center(), 40.0, Color(1, 1, 0.6), 0.15)


func _update(delta: float) -> bool:
	if _released:
		player.apply_gravity(delta, 0.3)
		player.move_and_slide()
		return t >= 0.15
	if not _target_valid():
		Juice.end_slowmo()
		return true
	player.velocity = Vector2.ZERO
	if _target is Enemy:
		(_target as Enemy).velocity = Vector2.ZERO
	var input := Vector2(Input.get_axis("left", "right"), 0.0)
	if Input.is_action_pressed("up"):
		input.y = -1.0
	elif Input.is_action_pressed("crouch"):
		input.y = 1.0
	if input != Vector2.ZERO:
		_dir = input.normalized()
	if is_instance_valid(_arrow):
		var c := center()
		var tip := c + _dir * 40.0
		_arrow.points = PackedVector2Array([c, tip, tip - _dir.rotated(0.5) * 8.0, tip, tip - _dir.rotated(-0.5) * 8.0])
	var held := Time.get_ticks_msec() / 1000.0 - _start_real
	if not Input.is_action_pressed(slot) or held >= MAX_HOLD:
		_release()
	return false


func _initial_dir() -> Vector2:
	return Vector2.UP


func _release() -> void:
	_released = true
	t = 0.0
	Juice.end_slowmo()
	_launch()
	if is_instance_valid(_arrow):
		_arrow.queue_free()


## Froggy flies along the aim, the target the opposite way.
func _launch() -> void:
	player.velocity = _dir * PLAYER_SPEED
	player.dash_ready = true
	player.air_jumps_left = player.form.air_jumps
	var away := -_dir
	if _target is Enemy:
		var info := DamageInfo.make(5.0, away * TARGET_SPEED, player, 0.08, 0.35)
		info.launch = true
		info.terrain_bonus = 1.5
		player.break_disguise()
		Combat.deal(_target, info)
		has_hit = true
	elif _target is RigidBody2D and not _target.has_method("bash_push"):
		(_target as RigidBody2D).linear_velocity = away * TARGET_SPEED
	elif _target.has_method("bash_push"):
		_target.bash_push(away, player)
	Juice.shake(0.3)
	Juice.ring(player, center(), 50.0, Color(1, 1, 0.6), 0.25)
	Juice.squash(player.visual, Vector2(0.7, 1.35), 0.2)


func _target_valid() -> bool:
	return _target != null and is_instance_valid(_target) and not (_target.has_method("is_dead") and _target.is_dead())


func grants_invulnerability() -> bool:
	return not _released


func _end() -> void:
	Juice.end_slowmo()
	if is_instance_valid(_arrow):
		_arrow.queue_free()


func cancellable() -> bool:
	return _released
