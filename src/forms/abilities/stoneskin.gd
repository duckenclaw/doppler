extends Ability
## Golem · Evasion · Stoneskin: parry window. A strike that lands in it is
## reflected back at the attacker (projectiles are sent back).

const WINDOW := 0.32
const DURATION := 0.55

var _parried := false


func _configure() -> void:
	display_name = "Stoneskin"
	cooldown = 0.6
	damaging = false


func _start() -> void:
	_parried = false
	player.velocity.x = 0.0
	player.body_rect.self_modulate = Color(1.8, 1.8, 2.0)
	Juice.squash(player.visual, Vector2(1.15, 0.9), 0.12)


func _update(delta: float) -> bool:
	if t >= WINDOW and not _parried:
		player.body_rect.self_modulate = Color(0.7, 0.7, 0.75)
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, 3000.0 * delta)
	player.move_and_slide()
	return t >= DURATION


func try_parry(info: DamageInfo) -> bool:
	if t >= WINDOW:
		return false
	_parried = true
	has_hit = true
	Juice.hitstop(0.18)
	Juice.shake(0.6)
	Juice.slowmo(0.3, 0.3)
	Juice.flash(player.body_rect, 0.15)
	Juice.ring(player, center(), 70.0, Color(1, 1, 1), 0.3)
	Juice.burst(player, center(), Color(1, 1, 0.9), 20, 260.0, 4.0)
	Juice.popup_text(player, center() + Vector2(-16, -24), "PARRY", Color(1, 1, 0.6), 14)
	var src := info.source
	if src is Enemy and not (src as Enemy).is_dead():
		var s := Combat.side(player, src, player.facing)
		var back := DamageInfo.make(info.amount * 1.5 + 6.0, Vector2(s * 520, -220), player, 0.0, 0.0)
		back.launch = true
		back.terrain_bonus = 1.5
		Combat.deal(src, back)
		(src as Enemy).stun(1.2)
	return true


func _end() -> void:
	player.body_rect.self_modulate = Color.WHITE


func cancellable() -> bool:
	return _parried
