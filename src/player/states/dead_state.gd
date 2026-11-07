extends State
## Death pop, then respawn at the spawn point.

var _t := 0.0


func enter() -> void:
	var p: DopplerPlayer = player
	_t = 1.4
	p.velocity = Vector2.ZERO
	Juice.hitstop(0.2)
	Juice.shake(0.6)
	Juice.burst(p, p.body_center(), p.form.color, 30, 280.0, 6.0, 0.8)
	var tw := p.create_tween()
	tw.tween_property(p.visual, "scale", Vector2(1.5, 0.1), 0.1)
	tw.tween_property(p.visual, "scale", Vector2.ZERO, 0.15)


func update(delta: float) -> String:
	_t -= delta
	if _t <= 0.0:
		(player as DopplerPlayer).respawn()
	return ""
