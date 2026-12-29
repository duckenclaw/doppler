extends MeleeAbility
## Grunt, Brute (Swing), Guard (Slash) · Primary: the enemy's own melee attack,
## with the timings, box and damage of the EnemyData it was copied from.

var _data: EnemyData
var _power := 1.0
var _run_power := 1.0


func _configure() -> void:
	_data = creature as EnemyData
	display_name = "Swing"
	windup = _data.attack_windup
	recovery = _data.attack_recovery
	# The enemy's cooldown runs from the hit, a move's from its end.
	cooldown = maxf(_data.attack_cooldown - _data.attack_recovery, 0.0)
	box_offset = Vector2((_data.size.x + _data.attack_size.x) * 0.5, 0)
	box_size = _data.attack_size


func _start() -> void:
	_power = _data.attack_power(not player.is_on_floor())
	_run_power = _data.run_power(player.run_up_speed())
	super()


func make_info() -> DamageInfo:
	return _data.make_swing(player, push(_data.attack_knockback, aim_dir), _power, _run_power)


func has_super_armor() -> bool:
	return _data.super_armor_windup and t < windup
