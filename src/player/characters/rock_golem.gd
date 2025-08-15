extends Character
class_name RockGolem

# Rock Golem - Slow, no jump, but can roll into boulder dealing damage

var is_rolling: bool = false
var roll_speed: float = 1000.0
var roll_duration: float = 0.0
var max_roll_duration: float = 3.0

func _init():
	speed = 150.0
	acceleration = 1000.0
	friction = 800.0
	jump_velocity = 0.0  # Cannot jump
	gravity_multiplier = 1.5  # Heavier
	
	can_double_jump = false
	can_wall_jump = false
	can_dash = false

func can_jump() -> bool:
	# Rock Golem cannot jump
	return false

func perform_jump():
	# Cannot jump - do nothing
	pass

func apply_movement(direction: float, delta: float):
	if is_rolling:
		# Continue rolling in the same direction
		var roll_direction = sign(player.velocity.x)
		if roll_direction == 0:
			roll_direction = direction
		player.velocity.x = roll_direction * roll_speed
		
		# Reduce roll duration
		roll_duration -= delta
		if roll_duration <= 0:
			stop_rolling()
	else:
		# Normal movement when not rolling
		super.apply_movement(direction, delta)

func use_primary_ability():
	# Boulder roll ability
	if not is_rolling and player.is_on_floor():
		start_rolling()

func start_rolling():
	is_rolling = true
	gravity_multiplier = 3.0
	roll_duration = max_roll_duration
	
	# Set initial roll direction based on input or facing direction
	var direction = Input.get_axis("left", "right")
	if direction == 0:
		direction = 1.0  # Default to right
	
	player.velocity.x = direction * roll_speed

func stop_rolling():
	is_rolling = false
	roll_duration = 0.0
	gravity_multiplier = 1.5

func handle_jump_mechanics(delta: float):
	# Rock Golem has no jump mechanics
	pass

func apply_friction(delta: float):
	if is_rolling:
		# Less friction while rolling
		player.velocity.x = move_toward(player.velocity.x, 0, friction * 0.3 * delta)
	else:
		super.apply_friction(delta)

func get_character_name() -> String:
	return "Rock Golem"

func get_hitbox_size() -> Vector2:
	if is_rolling:
		return Vector2(48, 48)  # Smaller, rounder hitbox while rolling
	return Vector2(48, 80)  # Larger, taller hitbox normally

func update(delta: float):
	super.update(delta)
	
	# Handle rolling mechanics
	if is_rolling:
		# Add screen shake or particle effects here
		pass
