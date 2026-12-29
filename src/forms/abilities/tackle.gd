extends "res://src/forms/abilities/throw.gd"
## Wolf · Secondary · Tackle: Golem's Throw with less reach and power, stronger
## when started in the air.

func _configure() -> void:
	super()
	range_ = 64.0
	none_text = "nothing to tackle"


func _start() -> void:
	var data := creature as EnemyData
	var power := data.attack_power(not player.is_on_floor())
	throw_damage = data.tackle_damage * power
	throw_speed = data.tackle_speed * power
	super()
