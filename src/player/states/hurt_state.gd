extends State
## Knocked back and briefly out of control.

var _t := 0.0


func enter() -> void:
	_t = (player as DopplerPlayer).hurt_stun


func update(delta: float) -> String:
	var p: DopplerPlayer = player
	_t -= delta
	p.apply_gravity(delta)
	p.velocity.x = move_toward(p.velocity.x, 0.0, 600.0 * delta)
	p.move_and_slide()
	if _t <= 0.0:
		p.pending_state = ""
		return "GroundState" if p.is_on_floor() else "AirState"
	return ""
