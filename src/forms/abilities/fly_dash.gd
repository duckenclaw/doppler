extends "res://src/forms/abilities/dash.gd"
## Giant Fly · Primary · Dash: Birdie's Dash without the damage. A flier never
## lands, so only the cooldown limits it.

func can_start() -> bool:
	return cd_left <= 0.0


func _hit_through() -> void:
	pass
