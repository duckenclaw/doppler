extends Ability
## X · Evasion · Mist Form: invincible mist that can't attack and passes
## through mist gates. Stays mist while still inside a gate.

const SPEED := 210.0
const MAX_TIME := 2.0


func _configure() -> void:
	display_name = "Mist Form"
	cooldown = 1.2
	damaging = false


func _start() -> void:
	player.set_mist(true)
	player.velocity *= 0.4
	Juice.burst(player, center(), Color(0.75, 0.65, 1.0), 16, 120.0, 4.0, 0.5)


func _update(delta: float) -> bool:
	var want_end := player.consume(slot) or t >= MAX_TIME
	var input := Vector2(Input.get_axis("left", "right"), 0.0)
	if Input.is_action_pressed("up"):
		input.y = -1.0
	elif Input.is_action_pressed("crouch"):
		input.y = 1.0
	player.velocity = player.velocity.move_toward(input.normalized() * SPEED + Vector2(0, 40), 1400.0 * delta)
	player.move_and_slide()
	if fmod(t, 0.05) < delta:
		Juice.burst(player, center(), Color(0.75, 0.65, 1.0, 0.6), 2, 30.0, 4.0, 0.4, 180.0)
	if want_end:
		if _inside_gate():
			return t > MAX_TIME + 1.5  # can't solidify inside a gate
		return true
	return false


func _inside_gate() -> bool:
	return not Combat.query_rect(player, center(), player.form.size, Combat.L_MIST).is_empty()


func _end() -> void:
	player.set_mist(false)
	if _inside_gate():
		player.global_position.y -= player.form.size.y + 8.0
	Juice.burst(player, center(), Color(0.75, 0.65, 1.0), 10, 100.0, 3.0)


func cancellable() -> bool:
	return false
