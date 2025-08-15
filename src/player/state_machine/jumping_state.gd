extends State
class_name JumpingState

# Jumping state - character is moving upward

func enter(previous_state: State = null):
	if not player:
		return
	
	var character = player.get_current_character()
	if character:
		character.perform_jump()

func physics_update(delta: float):
	if not player:
		return
	
	var character = player.get_current_character()
	if not character:
		return
	
	# Apply gravity (may be modified by character-specific jump mechanics)
	character.apply_gravity(delta)
	
	# Handle horizontal movement
	var direction = Input.get_axis("left", "right")
	character.apply_movement(direction, delta)
	
	# Handle variable jump height and character-specific jump mechanics
	character.handle_jump_mechanics(delta)
	
	# Transition to falling when moving downward
	if player.velocity.y >= 0:
		transition_to("falling")
		return
	
	# Move the player
	player.move_and_slide()
