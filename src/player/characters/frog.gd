extends Character
class_name Frog

# Frog - Can only move while jumping, can jump from walls, tongue grappling hook

var tongue_range: float = 200.0
var tongue_speed: float = 800.0
var is_tongue_extended: bool = false
var tongue_target: Vector2
var tongue_hook_point: Vector2
var is_grappling: bool = false
var grapple_strength: float = 1000.0

# Frog can only move while in air
var can_move_on_ground: bool = false

func _init():
	speed = 250.0
	acceleration = 1500.0
	friction = 2000.0
	jump_velocity = -750.0  # Higher jump to compensate for movement restrictions
	gravity_multiplier = 0.9
	
	can_double_jump = false
	can_wall_jump = true
	can_dash = false

func apply_movement(direction: float, delta: float):
	# Frog can only move while in air (jumping/falling)
	if player.is_on_floor() and not can_move_on_ground:
		# Apply friction on ground but no horizontal movement
		apply_friction(delta)
	else:
		# Normal air movement
		super.apply_movement(direction, delta)

func can_jump() -> bool:
	# Can jump from floor or walls
	return player.is_on_floor() or (can_wall_jump and is_on_wall())

func perform_jump():
	if player.is_on_floor():
		# Regular jump from ground
		player.velocity.y = jump_velocity
		# Create a timer to disable ground movement after a short time
	elif can_wall_jump and is_on_wall():
		# Wall jump
		perform_wall_jump()

func perform_wall_jump():
	player.velocity.y = jump_velocity * 0.9  # Slightly lower wall jump
	var wall_direction = get_wall_direction()
	player.velocity.x = -wall_direction * speed * 1.2  # Strong horizontal push from wall

func use_primary_ability():
	# Tongue grappling hook
	if not is_tongue_extended and not is_grappling:
		extend_tongue()

func extend_tongue():
	is_tongue_extended = true
	
	# Calculate tongue target based on input direction or mouse position
	var direction = Vector2.ZERO
	var input_dir = Input.get_axis("left", "right")
	
	if input_dir != 0:
		direction.x = input_dir
		direction.y = -0.5  # Slight upward angle
	else:
		direction = Vector2.UP  # Default to straight up
	
	direction = direction.normalized()
	tongue_target = player.global_position + direction * tongue_range
	
	# Check for grapple points (walls, ceilings, platforms)
	check_for_grapple_point()

func check_for_grapple_point():
	# Raycast to find grapple point
	var space_state = player.get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(
		player.global_position, 
		tongue_target
	)
	query.exclude = [player]
	
	var result = space_state.intersect_ray(query)
	
	if result:
		# Found a grapple point
		tongue_hook_point = result.position
		start_grappling()
	else:
		# No grapple point found, retract tongue
		retract_tongue()

func start_grappling():
	is_grappling = true
	is_tongue_extended = false

func handle_grappling(delta: float):
	if not is_grappling:
		return
	
	# Calculate direction to grapple point
	var to_hook = tongue_hook_point - player.global_position
	var distance = to_hook.length()
	
	if distance > 10.0:  # Minimum distance to maintain tension
		# Apply force toward grapple point
		var force_direction = to_hook.normalized()
		var force_strength = grapple_strength * delta
		
		# Apply grappling force
		player.velocity += force_direction * force_strength
		
		# Limit velocity to prevent excessive speed
		if player.velocity.length() > 600.0:
			player.velocity = player.velocity.normalized() * 600.0
	
	# Release grapple if jump is pressed again or if too far
	if Input.is_action_just_pressed("jump") or distance > tongue_range * 1.5:
		stop_grappling()

func stop_grappling():
	is_grappling = false
	retract_tongue()

func retract_tongue():
	is_tongue_extended = false
	is_grappling = false

func handle_falling_mechanics(delta: float):
	super.handle_falling_mechanics(delta)
	
	# Handle grappling mechanics
	if is_grappling:
		handle_grappling(delta)
	
	# Reset ground movement restriction when landing
	if player.is_on_floor():
		can_move_on_ground = false

func apply_gravity(delta: float):
	if is_grappling:
		# Reduced gravity while grappling
		player.velocity.y += gravity * gravity_multiplier * 0.3 * delta
	else:
		super.apply_gravity(delta)

func get_character_name() -> String:
	return "Frog"

func get_hitbox_size() -> Vector2:
	return Vector2(30, 40)  # Smaller, more compact hitbox

func update(delta: float):
	super.update(delta)
	
	# Handle tongue/grappling mechanics
	if is_grappling:
		handle_grappling(delta)
	
	# Auto-retract tongue if extended too long
	if is_tongue_extended:
		# Add timer logic here if needed
		pass
