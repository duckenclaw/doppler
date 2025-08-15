extends State
class_name FallingState

# Falling state - character is moving downward or in air

func physics_update(delta: float):
	if not player:
		return
	
	var character = player.get_current_character()
	if not character:
		return
	
	# Apply gravity
	character.apply_gravity(delta)
	
	# Handle horizontal movement
	var direction = Input.get_axis("left", "right")
	character.apply_movement(direction, delta)
	
	# Handle character-specific falling mechanics (like wall jumps for Frog)
	character.handle_falling_mechanics(delta)
	
	# Check for jump input (for double jumps, wall jumps, etc.)
	if Input.is_action_just_pressed("jump") and character.can_jump():
		transition_to("jumping")
		return
	
	# Move the player
	player.move_and_slide()
	
	# Transition to idle/moving when landing
	if player.is_on_floor():
		var horizontal_direction = Input.get_axis("left", "right")
		if abs(horizontal_direction) > 0.1:
			transition_to("moving")
		else:
			transition_to("idle")
		return
