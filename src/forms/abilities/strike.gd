extends MeleeAbility
## X · Primary · Strike: quick hit that pushes X and the enemy apart.

var _recoiled := false


func _configure() -> void:
	display_name = "Strike"
	cooldown = 0.05
	windup = 0.05
	active = 0.05
	recovery = 0.14
	box_offset = Vector2(24, 0)
	box_size = Vector2(32, 28)
	windup_squash = Vector2(1.1, 0.9)
	hit_squash = Vector2(1.25, 0.85)
	lunge = 60.0


func _start() -> void:
	_recoiled = false
	super()


func make_info() -> DamageInfo:
	var info := DamageInfo.make(9.0, Vector2(440 * dir(), -120), player, 0.06, 0.15)
	info.stun = 0.35
	return info


func _after_hit_check() -> void:
	if has_hit and not _recoiled:
		_recoiled = true
		player.velocity.x = -dir() * 260.0
