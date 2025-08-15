extends State
class_name MovingState

# Moving state - character is on ground and moving horizontally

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
	
	# Transition to idle if no input
	if abs(direction) < 0.1:
		transition_to("idle")
		return
	
	# Transition to falling if not on floor
	if not player.is_on_floor():
		transition_to("falling")
		return
	
	# Check for jump input
	if Input.is_action_just_pressed("jump") and character.can_jump():
		transition_to("jumping")
		return
	
	# Apply movement
	character.apply_movement(direction, delta)
	
	# Move the player
	player.move_and_slide()
