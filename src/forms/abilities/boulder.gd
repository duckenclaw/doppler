extends Ability
## Golem · Special · Rolling Boulder: steer left/right with very high top speed.
## Always damages what it rolls over; above FAST_SPEED it hits anything it touches.

const ACCEL := 1300.0
const MAX_SPEED := 980.0
const FRICTION := 160.0
const FAST_SPEED := 460.0
const REHIT := 0.35

var _rehit := {}


func _configure() -> void:
	air_hang = false
	display_name = "Rolling Boulder"
	cooldown = 0.5


func _start() -> void:
	_rehit.clear()
	Juice.squash(player.visual, Vector2(1.2, 0.8), 0.2)
	Juice.burst(player, center(), Color(0.6, 0.55, 0.45), 12, 140.0, 4.0)


func _update(delta: float) -> bool:
	if player.consume(slot):
		return true
	var h := Input.get_axis("left", "right")
	if absf(h) > 0.01:
		player.velocity.x = move_toward(player.velocity.x, h * MAX_SPEED, ACCEL * delta)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, FRICTION * delta)
	player.apply_gravity(delta)
	var v_before := player.velocity
	player.move_and_slide()

	# Bounce off walls when fast.
	if player.is_on_wall() and absf(v_before.x) > 300.0:
		player.velocity.x = -v_before.x * 0.45
		Juice.shake(clampf(absf(v_before.x) / 1500.0, 0.2, 0.6))
		Juice.hitstop(0.05)
		Juice.burst(player, center() + Vector2(signf(v_before.x) * player.form.size.x * 0.5, 0), Color(0.7, 0.65, 0.55), 14, 220.0, 4.0)
		player.attack(center() + Vector2(signf(v_before.x) * (player.form.size.x * 0.5 + 8), 0), Vector2(16, player.form.size.y), _block_info())
	if player.is_on_floor() and v_before.y > 300.0:
		player.on_landed(v_before.y)

	var speed := absf(player.velocity.x)
	player.spin.rotation += player.velocity.x * delta / (player.form.size.x * 0.5)
	for k in _rehit.keys():
		_rehit[k] -= delta
		if _rehit[k] <= 0.0:
			_rehit.erase(k)

	# Rolling over things.
	if speed > 40.0 or v_before.y > 150.0:
		_hit_area(player.global_position + Vector2(0, -4), Vector2(player.form.size.x, 14),
				10.0 + speed * 0.012, Vector2(signf(player.velocity.x) * 220, -380), false)
	if speed > FAST_SPEED:
		_hit_area(center(), player.form.size + Vector2(14, 10),
				speed * 0.028, Vector2(player.velocity.x * 0.75, -260), true)
		if fmod(t, 0.05) < delta:
			Juice.burst(player, player.global_position, Color(0.65, 0.6, 0.5), 3, 80.0, 3.0, 0.25, 40.0, Vector2(-signf(player.velocity.x), -1))
	return false


func _hit_area(c: Vector2, size: Vector2, dmg: float, kb: Vector2, fast: bool) -> void:
	var tmp: Array = []
	for k in _rehit:
		tmp.append(k)
	var info := DamageInfo.make(dmg, kb, player, 0.06 if not fast else 0.1, 0.3 if fast else 0.15)
	info.launch = true
	info.terrain_bonus = 1.5
	info.breaks_blocks = fast
	var before := tmp.size()
	player.attack(c, size, info, tmp)
	for i in range(before, tmp.size()):
		_rehit[tmp[i]] = REHIT
		has_hit = true


func _block_info() -> DamageInfo:
	var info := DamageInfo.make(12.0, Vector2.ZERO, player, 0.0, 0.0)
	info.breaks_blocks = true
	return info


func _end() -> void:
	player.spin.rotation = 0.0


func cancellable() -> bool:
	return false
