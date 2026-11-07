extends MeleeAbility
## Golem · Primary · Slam: slow, throws enemies away; ×2 terrain damage after.

func _configure() -> void:
	display_name = "Slam"
	cooldown = 0.25
	windup = 0.3
	active = 0.07
	recovery = 0.3
	box_offset = Vector2(40, -2)
	box_size = Vector2(52, 46)
	windup_squash = Vector2(1.3, 0.75)
	hit_squash = Vector2(0.8, 1.2)
	lunge = 120.0


func make_info() -> DamageInfo:
	var info := DamageInfo.make(18.0, Vector2(660 * dir(), -200), player, 0.14, 0.55)
	info.launch = true
	info.terrain_bonus = 2.0
	info.breaks_blocks = true
	info.stun = 0.5
	return info


func _on_swing() -> void:
	Juice.shake(0.15)
	Juice.burst(player, front(Vector2(40, 18)), Color(0.7, 0.62, 0.5), 10, 160.0, 4.0, 0.3, 60.0, Vector2.UP)
