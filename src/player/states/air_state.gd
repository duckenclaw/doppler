extends State
## Airborne movement for every form: variable/fixed jump, air jumps, apex
## gravity, float, wall/ceiling grab, headspike, Golem crush, landing.

var _spiked: Array = []
var _crushed: Array = []


func enter() -> void:
	_spiked.clear()
	_crushed.clear()


func update(delta: float) -> String:
	var p: DopplerPlayer = player
	if p.pending_state != "":
		var s := p.pending_state
		p.pending_state = ""
		return s
	p.coyote -= delta

	if p.try_ability():
		return "AbilityState"
	var f := p.form   # after try_ability(): Disguise may have just changed it

	if f.can_fly:
		_fly(p, f, delta)
		return ""

	if p.buffered(&"jump"):
		if f.can_jump and p.coyote > 0.0:
			p.consume(&"jump")
			p.do_jump()
		elif f.can_jump and p.air_jumps_left > 0:
			p.consume(&"jump")
			p.air_jumps_left -= 1
			p.do_jump()
			p.velocity.y = f.jump_velocity * 0.9
			Juice.ring(p, p.global_position, 18.0, Color(1, 1, 1, 0.8), 0.2)

	# Variable jump height (Doppler's jump is fixed).
	if f.variable_jump and not p.jump_cut_done and p.velocity.y < 0.0 and not Input.is_action_pressed("jump"):
		p.velocity.y *= f.jump_cut
		p.jump_cut_done = true

	# Gravity with apex hang and float.
	var g := Combat_gravity(p, f)
	var max_fall := f.max_fall
	var floating := f.can_float and p.velocity.y > 0.0 and Input.is_action_pressed("jump")
	if floating:
		max_fall = f.float_fall_speed
		p.visual.scale = p.visual.scale.lerp(Vector2(1.25, 0.85), 0.2)
	p.velocity.y = minf(p.velocity.y + g * delta, max_fall) if p.velocity.y < max_fall else move_toward(p.velocity.y, max_fall, 2400.0 * delta)

	# Air control.
	var h := Input.get_axis("left", "right")
	var air_speed := f.air_speed * p.speed_mult
	if absf(h) > 0.01:
		p.velocity.x = move_toward(p.velocity.x, h * air_speed, f.air_accel * delta)
	else:
		p.velocity.x = move_toward(p.velocity.x, 0.0, f.air_drag * delta)

	var v_before := p.velocity
	p.move_and_slide()

	if f.headspike and v_before.y < -40.0:
		_headspike(p, v_before)
	if f.heavy and v_before.y > 200.0:
		_crush_fall(p, v_before)

	if p.is_on_floor():
		p.on_landed(v_before.y)
		return "GroundState"
	if f.can_wall_grab and p.is_on_wall() and v_before.y > -500.0:
		return "WallGrabState"
	if f.can_wall_grab and p.is_on_ceiling() and v_before.y < 0.0:
		p.grab_ceiling = true
		return "WallGrabState"
	return ""


## Giant Fly: no gravity, slow to pick up speed and slow to lose it.
func _fly(p: DopplerPlayer, f: FormData, delta: float) -> void:
	var want := Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "crouch")).limit_length()
	if want == Vector2.ZERO:
		p.velocity = p.velocity.move_toward(Vector2.ZERO, f.air_drag * delta)
	else:
		p.velocity = p.velocity.move_toward(want * f.air_speed * p.speed_mult, f.air_accel * delta)
	p.move_and_slide()


func Combat_gravity(p: DopplerPlayer, f: FormData) -> float:
	var g := DopplerPlayer.GRAVITY * f.gravity_scale
	if absf(p.velocity.y) < f.apex_threshold:
		g *= f.apex_gravity_scale
	return g


## X: rising into enemies or blocks overhead damages / breaks them.
func _headspike(p: DopplerPlayer, v_before: Vector2) -> void:
	var top := p.global_position + Vector2(0, -p.form.size.y - 6)
	var size := Vector2(p.form.size.x + 4, 14)
	for b in Combat.query_rect(p, top, size, Combat.L_ENEMY | Combat.L_BREAKABLE):
		if _spiked.has(b):
			continue
		_spiked.append(b)
		var info := DamageInfo.make(10.0 * p.damage_mult, Vector2(0, -520), p, 0.08, 0.3)
		info.launch = true
		info.breaks_blocks = true
		info.tags = ["headspike"]
		Combat.deal(b, info)
		Juice.burst(p, top, Color(1, 0.6, 0.3), 10, 200.0, 3.0, 0.3, 50.0, Vector2.UP)
		p.velocity.y = maxf(p.velocity.y, -120.0)
	if p.is_on_ceiling() and v_before.y < -200.0:
		Juice.shake(0.15)
		Juice.squash(p.visual, Vector2(1.3, 0.75), 0.15)


## Golem: falling onto anyone damages them and throws them away.
func _crush_fall(p: DopplerPlayer, v_before: Vector2) -> void:
	var feet := p.global_position + Vector2(0, 4)
	for b in Combat.query_rect(p, feet, Vector2(p.form.size.x, 12), Combat.L_ENEMY):
		if _crushed.has(b):
			continue
		_crushed.append(b)
		var s := Combat.side(p, b, p.facing)
		var info := DamageInfo.make(p.form.crush_damage * clampf(v_before.y / 400.0, 0.6, 2.5) * p.damage_mult,
				Vector2(s * 420, -260), p, 0.12, 0.5)
		info.launch = true
		info.terrain_bonus = 1.5
		Combat.deal(b, info)
		p.velocity.y = -220.0
		Juice.squash(p.visual, Vector2(1.4, 0.7), 0.2)
