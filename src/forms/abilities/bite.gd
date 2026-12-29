extends "res://src/forms/abilities/swing.gd"
## Wolf · Primary · Bite: a quick 4-way hit that keeps the speed of a lunge and
## is stronger in the air (EnemyData.air_attack_mult).

func _configure() -> void:
	super()
	keep_momentum = true
	air_hang = false
