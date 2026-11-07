extends State
## Runs the player's current controlling Ability until it finishes. Moves that
## have hit-confirmed can be cancelled into another move.

func update(delta: float) -> String:
	var p: DopplerPlayer = player
	var ab := p.current_ability
	if ab == null:
		return _exit_state(p)
	var done := ab.update(delta)
	if p.current_ability != ab:
		# The ability ended itself or got replaced.
		return _exit_state(p) if p.current_ability == null else ""
	if done:
		p.end_ability()
		return _exit_state(p)
	if p.pending_state != "":
		p.cancel_ability()
		return _exit_state(p)
	if ab.cancellable():
		p.try_ability()
	return ""


func _exit_state(p: DopplerPlayer) -> String:
	if p.pending_state != "":
		var s := p.pending_state
		p.pending_state = ""
		return s
	return "GroundState" if p.is_on_floor() else "AirState"


func exit() -> void:
	var p: DopplerPlayer = player
	if p.current_ability:
		p.cancel_ability()
