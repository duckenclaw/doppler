extends Ability
## X · Special · Rage: more damage, attack speed and move speed for a short time.

const DURATION := 4.0


func _configure() -> void:
	display_name = "Rage"
	cooldown = 9.0
	takes_control = false
	damaging = false


func _start() -> void:
	player.rage_time = DURATION
	Juice.hitstop(0.06)
	Juice.shake(0.35)
	Juice.ring(player, center(), 60.0, Color(1, 0.3, 0.3), 0.35)
	Juice.burst(player, center(), Color(1, 0.3, 0.2), 24, 240.0, 4.0, 0.5)
	Juice.popup_text(player, center() + Vector2(-16, -26), "RAGE", Color(1, 0.35, 0.3), 14)
