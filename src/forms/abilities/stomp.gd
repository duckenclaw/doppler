extends Ability
## X · Secondary · Stomp: dive down; the impact damages everything below and around.

const DIVE_SPEED := 980.0

var _phase := 0  # 0 hop, 1 dive
var _crushed: Array = []


func _configure() -> void:
	air_hang = false
	display_name = "Stomp"
	cooldown = 0.35


func _start() -> void:
	_crushed.clear()
	if player.is_on_floor():
		_phase = 0
		player.velocity = Vector2(player.velocity.x * 0.3, -260.0)
	else:
		_phase = 1
	Juice.squash(player.visual, Vector2(0.8, 1.2), 0.15)


func _update(delta: float) -> bool:
	if _phase == 0:
		player.apply_gravity(delta)
		player.move_and_slide()
		if player.velocity.y >= -40.0 or t > 0.2:
			_phase = 1
		return false
	player.velocity = Vector2(player.velocity.x * 0.85, DIVE_SPEED)
	player.visual.scale = Vector2(0.8, 1.3)
	var v_before := player.velocity
	player.move_and_slide()
	# Anyone directly underneath on the way down gets hit too.
	var info := DamageInfo.make(6.0, Vector2(0, 300), player, 0.03, 0.1)
	hit(player.global_position + Vector2(0, 6), Vector2(player.form.size.x + 6, 14), info)
	if player.is_on_floor():
		_impact(v_before.y)
		return true
	return t > 1.5


func _impact(_speed: float) -> void:
	var c := player.global_position + Vector2(0, -14)
	var hits := 0
	for b in Combat.query_rect(player, c, Vector2(130, 44), Combat.L_ENEMY | Combat.L_BREAKABLE | Combat.L_MOVABLE):
		var s := Combat.side(player, b, player.facing)
		var info := DamageInfo.make(14.0 * player.damage_mult, Vector2(s * 360, -360), player, 0.0, 0.0)
		info.launch = true
		info.breaks_blocks = true
		if b is RigidBody2D:
			(b as RigidBody2D).apply_central_impulse(info.knockback * (b as RigidBody2D).mass)
		elif Combat.deal(b, info) == Combat.Result.HIT:
			hits += 1
	# Break blocks directly below the feet too.
	for b in Combat.query_rect(player, player.global_position + Vector2(0, 8), Vector2(player.form.size.x, 10), Combat.L_BREAKABLE):
		var bi := DamageInfo.make(30.0, Vector2.ZERO, player, 0.0, 0.0)
		bi.breaks_blocks = true
		b.receive_hit(bi)
	has_hit = hits > 0
	player.visual.scale = Vector2.ONE
	Juice.hitstop(0.08 + 0.02 * hits)
	Juice.shake(0.5)
	Juice.squash(player.visual, Vector2(1.5, 0.6), 0.22)
	Juice.ring(player, player.global_position, 70.0, Color(1, 0.5, 0.3))
	Juice.burst(player, player.global_position, Color(0.8, 0.7, 0.6), 22, 260.0, 4.0, 0.45, 80.0, Vector2.UP)


func _end() -> void:
	player.visual.scale = Vector2.ONE


func cancellable() -> bool:
	return false
