extends MeleeAbility
## Grunt, Brute · Primary · Swing: the enemy's own melee attack, with the
## timings, box and damage of the EnemyData it was copied from.

var _data: EnemyData


func _configure() -> void:
	_data = creature as EnemyData
	display_name = "Swing"
	windup = _data.attack_windup
	recovery = _data.attack_recovery
	# The enemy's cooldown runs from the hit, a move's from its end.
	cooldown = maxf(_data.attack_cooldown - _data.attack_recovery, 0.0)
	box_offset = Vector2((_data.size.x + _data.attack_size.x) * 0.5, 0)
	box_size = _data.attack_size


func make_info() -> DamageInfo:
	return _data.make_swing(player, push(_data.attack_knockback, aim_dir))


func has_super_armor() -> bool:
	return _data.super_armor_windup and t < windup
