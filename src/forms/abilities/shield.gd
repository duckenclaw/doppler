extends Ability
## Guard · Secondary · Shield: stand behind a raised shield. The first hit on it
## does nothing, stuns the attacker, breaks the shield and leaves Doppler
## invulnerable for a moment.

var _data: EnemyData
var _broken := false
var _shield: ColorRect


func _configure() -> void:
	_data = creature as EnemyData
	display_name = "Shield"
	cooldown = _data.shield_cooldown
	damaging = false


func _start() -> void:
	_broken = false
	_shield = _data.make_shield_rect()
	player.visual.add_child(_shield)
	_place_shield()


func _update(delta: float) -> bool:
	player.velocity.x = move_toward(player.velocity.x, 0.0, 3000.0 * delta)
	player.apply_gravity(delta)
	player.move_and_slide()
	_place_shield()
	return _broken or t >= _data.shield_time


func try_block(info: DamageInfo) -> bool:
	if _broken:
		return false
	_broken = true
	_data.break_shield(player, center(), info)
	player.invuln = _data.shield_iframes
	Juice.blink(player.visual, _data.shield_iframes)
	return true


func _place_shield() -> void:
	_shield.position = _data.shield_position(player.facing)


func _end() -> void:
	if is_instance_valid(_shield):
		_shield.queue_free()


func cancellable() -> bool:
	return _broken
