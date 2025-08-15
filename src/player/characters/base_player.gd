extends Character
class_name BasePlayer

# Base Player - medium speed, jump, no special abilities

func _init():
	speed = 300.0
	acceleration = 2000.0
	friction = 1500.0
	jump_velocity = -400.0
	gravity_multiplier = 1.0
	
	can_double_jump = false
	can_wall_jump = false
	can_dash = false

func get_character_name() -> String:
	return "Base Player"

func get_hitbox_size() -> Vector2:
	return Vector2(32, 64)
