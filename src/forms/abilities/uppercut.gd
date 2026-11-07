extends MeleeAbility
## Golem · Secondary · Uppercut: slow upward slam that launches enemies.

func _configure() -> void:
	display_name = "Uppercut"
	cooldown = 0.25
	windup = 0.26
	active = 0.09
	recovery = 0.34
	box_offset = Vector2(30, -18)
	box_size = Vector2(46, 64)
	windup_squash = Vector2(1.25, 0.7)
	hit_squash = Vector2(0.75, 1.35)


func make_info() -> DamageInfo:
	var info := DamageInfo.make(14.0, Vector2(90 * dir(), -780), player, 0.11, 0.4)
	info.launch = true
	info.terrain_bonus = 1.5
	info.breaks_blocks = true
	info.stun = 0.6
	return info
