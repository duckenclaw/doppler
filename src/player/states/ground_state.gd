extends State
## Grounded locomotion for every form (walk, heavy steps, jump, crouch).

func enter() -> void:
	var p: DopplerPlayer = player
	p.air_jumps_left = p.form.air_jumps
	p.coyote = p.form.coyote_time
	p.air_moves = 0


func update(delta: float) -> String:
	var p: DopplerPlayer = player
	if p.pending_state != "":
		var s := p.pending_state
		p.pending_state = ""
		return s
	if p.try_ability():
		return "AbilityState"
	var f := p.form   # after try_ability(): Disguise may have just changed it
	if f.can_fly:
		return "AirState"
	if f.can_jump and p.consume(&"jump"):
		p.do_jump()
		p.move_and_slide()
		return "AirState"

	var h := Input.get_axis("left", "right")
	var crouching := Input.is_action_pressed("crouch")
	if f.can_walk and absf(h) > 0.01:
		var speed := f.run_speed() * p.speed_mult * (0.4 if crouching else 1.0)
		p.velocity.x = move_toward(p.velocity.x, h * speed, f.accel_at(p.velocity.x * signf(h)) * delta)
		p.footstep(delta)
	else:
		p.velocity.x = move_toward(p.velocity.x, 0.0, f.ground_friction * delta)
	if crouching:
		p.visual.scale = Vector2(1.15, 0.75)
	elif p.visual.scale.is_equal_approx(Vector2(1.15, 0.75)):
		Juice.squash(p.visual, Vector2(0.9, 1.1), 0.12)

	p.apply_gravity(delta)
	p.move_and_slide()
	if not p.is_on_floor():
		p.coyote = f.coyote_time
		p.jump_cut_done = true
		return "AirState"
	return ""
