extends State
class_name IdleState

# Idle state - character is on ground and not moving

func enter(previous_state: State = null):
	# Reset horizontal velocity when entering idle
	if player:
		player.velocity.x = 0

func physics_update(delta: float):
	if not player:
		return
	
	var character = player.get_current_character()
	if not character:
		return
	
	# Apply gravity
	character.apply_gravity(delta)
	
	# Check for state transitions
	var direction = Input.get_axis("left", "right")
	
	# Transition to moving if there's input
	if abs(direction) > 0.1:
		transition_to("moving")
		return
	
	# Transition to falling if not on floor
	if not player.is_on_floor():
		transition_to("falling")
		return
	
	# Check for jump input
	if Input.is_action_just_pressed("jump") and character.can_jump():
		transition_to("jumping")
		return
	
	# Apply friction
	character.apply_friction(delta)
	
	# Move the player
	player.move_and_slide()
