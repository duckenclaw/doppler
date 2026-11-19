extends State
## Froggy clings to walls and ceilings.
## Wall: jump to leap off, push away / crouch to drop.
## Ceiling: hangs upside down; jump kicks off downward (toward a held
## left/right), crouch drops.

const CEILING_PUSH := 40.0           ## keeps her pressed against the ceiling
const CEILING_KICK := Vector2(280.0, 220.0)

var _wall_dir := 1
var _ceiling := false
var _reach := 0.0                    ## time allowed to close a small gap to the ceiling


func enter() -> void:
	var p: DopplerPlayer = player
	_ceiling = p.grab_ceiling or (p.is_on_ceiling() and not p.is_on_wall())
	p.grab_ceiling = false
	p.velocity = Vector2.ZERO
	p.air_jumps_left = p.form.air_jumps
	p.air_moves = 0
	_reach = 0.2
	if _ceiling:
		Juice.squash(p.visual, Vector2(1.25, 0.75), 0.15)
		Juice.burst(p, p.global_position + Vector2(0, -p.form.size.y), Color(0.6, 0.9, 0.5), 6, 80.0, 3.0, 0.3, 60.0, Vector2.DOWN)
		return
	_wall_dir = -int(signf(p.get_wall_normal().x)) if p.is_on_wall() else p.facing
	if _wall_dir == 0:
		_wall_dir = p.facing
	p.facing = -_wall_dir
	p.facing_locked = true
	Juice.squash(p.visual, Vector2(0.75, 1.2), 0.15)
	Juice.burst(p, p.body_center() + Vector2(_wall_dir * p.form.size.x * 0.5, 0), Color(0.6, 0.9, 0.5), 6, 80.0, 3.0)


func exit() -> void:
	var p: DopplerPlayer = player
	p.facing_locked = false
	p.spin.rotation = 0.0


func update(delta: float) -> String:
	var p: DopplerPlayer = player
	if p.pending_state != "":
		var s := p.pending_state
		p.pending_state = ""
		return s
	if p.try_ability():
		return "AbilityState"
	return _ceiling_update(p, delta) if _ceiling else _wall_update(p)


func _wall_update(p: DopplerPlayer) -> String:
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


func _ceiling_update(p: DopplerPlayer, delta: float) -> String:
	p.spin.rotation = PI   # hang upside down
	var h := Input.get_axis("left", "right")
	if p.consume(&"jump"):
		p.velocity = Vector2(signf(h) * CEILING_KICK.x, CEILING_KICK.y)
		p.jump_cut_done = true
		p.coyote = 0.0
		Juice.squash(p.visual, Vector2(0.7, 1.3), 0.2)
		p.move_and_slide()
		return "AirState"
	if Input.is_action_pressed("crouch"):
		p.velocity = Vector2(0.0, 60.0)
		p.move_and_slide()
		return "AirState"
	_reach -= delta
	# Close a small gap first (e.g. a Grapple pull that stopped just short).
	p.velocity = Vector2(0.0, -CEILING_PUSH if p.is_on_ceiling() else -300.0)
	p.move_and_slide()
	if not p.is_on_ceiling() and _reach <= 0.0:
		return "AirState"
	return ""
