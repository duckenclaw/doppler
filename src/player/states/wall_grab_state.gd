extends State
## Froggy clings to walls; jump to leap off, push away / crouch to drop.

var _wall_dir := 1


func enter() -> void:
	var p: DopplerPlayer = player
	_wall_dir = -int(signf(p.get_wall_normal().x)) if p.is_on_wall() else p.facing
	if _wall_dir == 0:
		_wall_dir = p.facing
	p.velocity = Vector2.ZERO
	p.facing = -_wall_dir
	p.facing_locked = true
	p.air_jumps_left = p.form.air_jumps
	Juice.squash(p.visual, Vector2(0.75, 1.2), 0.15)
	Juice.burst(p, p.body_center() + Vector2(_wall_dir * p.form.size.x * 0.5, 0), Color(0.6, 0.9, 0.5), 6, 80.0, 3.0)


func exit() -> void:
	(player as DopplerPlayer).facing_locked = false


func update(_delta: float) -> String:
	var p: DopplerPlayer = player
	if p.pending_state != "":
		var s := p.pending_state
		p.pending_state = ""
		return s
	if p.try_ability():
		return "AbilityState"
	if p.consume(&"jump"):
		p.velocity = Vector2(-_wall_dir * 300.0, p.form.jump_velocity * 0.9)
		p.jump_cut_done = not p.form.variable_jump
		p.coyote = 0.0
		Juice.squash(p.visual, Vector2(0.7, 1.3), 0.2)
		p.move_and_slide()
		return "AirState"
	var h := Input.get_axis("left", "right")
	if Input.is_action_pressed("crouch") or (absf(h) > 0.01 and signf(h) == -_wall_dir):
		p.velocity = Vector2(-_wall_dir * 60.0, 0.0)
		p.move_and_slide()
		return "AirState"
	p.velocity = Vector2(_wall_dir * 20.0, 0.0)
	p.move_and_slide()
	if not p.is_on_wall():
		return "AirState"
	if p.is_on_floor():
		return "GroundState"
	return ""
