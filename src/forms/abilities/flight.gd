extends Ability
## Birdie · Special · Flight: fast free movement in any direction, damaging
## enemies on contact. Crashing into terrain hurts and stuns Birdie.

const SPEED := 560.0
const STEER := 2600.0
const MAX_TIME := 3.0
const CRASH_SPEED := 240.0

var _rehit := {}


func _configure() -> void:
	display_name = "Flight"
	cooldown = 1.0
	air_hang = false   # sets its own velocity


func _start() -> void:
	_rehit.clear()
	var a := aim8(Vector2(player.facing, -0.3))
	player.velocity = a * SPEED * 0.8
	Juice.ring(player, center(), 24.0, Color(0.6, 0.85, 1.0), 0.2)


func _update(delta: float) -> bool:
	if player.consume(slot) or t >= MAX_TIME:
		player.velocity *= 0.5
		return true
	var input := Vector2(Input.get_axis("left", "right"), 0.0)
	if Input.is_action_pressed("up"):
		input.y = -1.0
	elif Input.is_action_pressed("crouch"):
		input.y = 1.0
	var want := input.normalized() * SPEED * player.speed_mult if input != Vector2.ZERO else player.velocity.normalized() * SPEED * player.speed_mult
	player.velocity = player.velocity.move_toward(want, STEER * delta)
	var v_before := player.velocity
	player.move_and_slide()
	player.spin.rotation = player.velocity.angle() if player.velocity.x >= 0.0 else player.velocity.angle() + PI
	player.visual.scale = Vector2(1.3, 0.75)

	for k in _rehit.keys():
		_rehit[k] -= delta
		if _rehit[k] <= 0.0:
			_rehit.erase(k)
	var tmp: Array = _rehit.keys()
	var before := tmp.size()
	var info := DamageInfo.make(6.0, v_before.normalized() * 460.0, player, 0.05, 0.2)
	info.launch = true
	info.lift = 200.0
	player.attack(center(), player.form.size + Vector2(12, 12), info, tmp)
	for i in range(before, tmp.size()):
		_rehit[tmp[i]] = 0.3
		has_hit = true

	if fmod(t, 0.04) < delta:
		Juice.burst(player, center(), Color(0.6, 0.85, 1.0, 0.7), 2, 30.0, 3.0, 0.25, 20.0, -v_before.normalized())

	if player.get_slide_collision_count() > 0 and v_before.length() > CRASH_SPEED:
		var n := player.get_slide_collision(0).get_normal()
		if -v_before.dot(n) > CRASH_SPEED:
			player.velocity = n * 220.0
			Juice.burst(player, center() - n * 8.0, Color(0.8, 0.8, 0.8), 16, 220.0, 4.0, 0.4, 70.0, n)
			player.self_damage(8.0, 0.6)
			return true
	return false


func _end() -> void:
	player.spin.rotation = 0.0
	player.visual.scale = Vector2.ONE


func cancellable() -> bool:
	return true
