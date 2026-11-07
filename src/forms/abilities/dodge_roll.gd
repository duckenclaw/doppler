extends Ability
## Doppler · Evasion · Slow dodge roll with i-frames.

const DURATION := 0.5
const SPEED := 210.0

var _dir := 1


func _configure() -> void:
	display_name = "Dodge Roll"
	cooldown = 0.35
	damaging = false


func _start() -> void:
	var h := Input.get_axis("left", "right")
	_dir = int(signf(h)) if absf(h) > 0.01 else player.facing
	player.facing = _dir
	player.facing_locked = true
	Juice.blink(player.body_rect, DURATION, 0.05)
	Juice.squash(player.visual, Vector2(1.2, 0.7), 0.15)


func _update(delta: float) -> bool:
	player.velocity.x = _dir * SPEED
	player.apply_gravity(delta)
	player.move_and_slide()
	player.spin.rotation = _dir * TAU * (t / DURATION)
	return t >= DURATION


func grants_invulnerability() -> bool:
	return t < DURATION * 0.85


func _end() -> void:
	player.spin.rotation = 0.0
	player.facing_locked = false
	player.body_rect.visible = true
