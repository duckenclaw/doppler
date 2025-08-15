extends Resource
class_name Character

# Base class for all playable characters
# Each character defines their own movement, abilities, and mechanics

# Movement properties
@export var speed: float = 300.0
@export var acceleration: float = 2000.0
@export var friction: float = 1500.0
@export var jump_velocity: float = -400.0
@export var gravity_multiplier: float = 1.0

# Abilities
@export var can_double_jump: bool = false
@export var can_wall_jump: bool = false
@export var can_dash: bool = false

# Character state
var player: CharacterBody2D
var gravity: float
var jumps_remaining: int = 1
var was_on_floor: bool = false

# Timers and cooldowns
var dash_cooldown: float = 0.0
var coyote_time: float = 0.0
const COYOTE_TIME_DURATION = 0.1

func initialize(player_node: CharacterBody2D):
	player = player_node
	gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
	reset_jumps()

# Core movement functions that can be overridden by specific characters
func apply_gravity(delta: float):
	if not player.is_on_floor():
		player.velocity.y += gravity * gravity_multiplier * delta

func apply_movement(direction: float, delta: float):
	if direction != 0:
		player.velocity.x = move_toward(player.velocity.x, direction * speed, acceleration * delta)
	else:
		apply_friction(delta)

func apply_friction(delta: float):
	player.velocity.x = move_toward(player.velocity.x, 0, friction * delta)

func can_jump() -> bool:
	# Check for regular jump
	if player.is_on_floor() or coyote_time > 0:
		return true
	
	# Check for double jump
	if can_double_jump and jumps_remaining > 0:
		return true
	
	# Check for wall jump
	if can_wall_jump and is_on_wall():
		return true
	
	return false

func perform_jump():
	if player.is_on_floor() or coyote_time > 0:
		# Regular jump
		player.velocity.y = jump_velocity
		reset_jumps()
		coyote_time = 0
	elif can_double_jump and jumps_remaining > 0:
		# Double jump
		player.velocity.y = jump_velocity
		jumps_remaining -= 1
	elif can_wall_jump and is_on_wall():
		# Wall jump
		perform_wall_jump()

func perform_wall_jump():
	# Default wall jump implementation
	player.velocity.y = jump_velocity
	var wall_direction = get_wall_direction()
	player.velocity.x = -wall_direction * speed * 0.8

func handle_jump_mechanics(delta: float):
	# Variable jump height - can be overridden by characters
	if Input.is_action_pressed("jump") and player.velocity.y < 0:
		player.velocity.y += gravity * gravity_multiplier * 0.5 * delta

func handle_falling_mechanics(delta: float):
	# Update coyote time
	update_coyote_time(delta)
	
	# Reset jumps when landing
	if player.is_on_floor() and not was_on_floor:
		reset_jumps()
	
	was_on_floor = player.is_on_floor()

func update_coyote_time(delta: float):
	if was_on_floor and not player.is_on_floor() and player.velocity.y > 0:
		coyote_time = COYOTE_TIME_DURATION
	elif coyote_time > 0:
		coyote_time -= delta
		if coyote_time < 0:
			coyote_time = 0

func reset_jumps():
	jumps_remaining = 1 if can_double_jump else 0

func is_on_wall() -> bool:
	return player.is_on_wall()

func get_wall_direction() -> float:
	if player.is_on_wall_only():
		return 1.0 if player.get_wall_normal().x < 0 else -1.0
	return 0.0

# Character-specific abilities - to be overridden
func use_primary_ability():
	pass

func use_secondary_ability():
	pass

# Update function called every frame
func update(delta: float):
	# Update cooldowns
	if dash_cooldown > 0:
		dash_cooldown -= delta

# Get character name for UI/debugging
func get_character_name() -> String:
	return "Base Character"

# Get character hitbox size (can be overridden for different character sizes)
func get_hitbox_size() -> Vector2:
	return Vector2(32, 64)  # Default size
