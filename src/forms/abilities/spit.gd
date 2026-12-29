extends Ability
## Spitter (Spit), Archer (Shoot) · Primary: the enemy's own projectile, aimed 4-way, with the
## numbers of the EnemyData it was copied from.

var _data: EnemyData
var _dir := Vector2.RIGHT
var _fired := false


func _configure() -> void:
	_data = creature as EnemyData
	display_name = "Spit"
	cooldown = maxf(_data.attack_cooldown - _data.attack_recovery, 0.0)


func _start() -> void:
	_fired = false
	_dir = aim()
	Juice.squash(player.visual, Vector2(1.2, 0.8), _data.attack_windup)


func _update(delta: float) -> bool:
	player.velocity.x = move_toward(player.velocity.x, 0.0, 1200.0 * delta)
	player.apply_gravity(delta)
	player.move_and_slide()
	if not _fired and t >= _data.attack_windup:
		_fired = true
		var p := _data.make_spit(player, _dir)
		p.global_position = center() + _dir * _data.size.x * 0.5
		player.get_parent().add_child(p)
		Juice.squash(player.visual, Vector2(0.8, 1.2), 0.15)
	return t >= _data.attack_windup + _data.attack_recovery
