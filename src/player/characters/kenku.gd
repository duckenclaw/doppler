extends Character
class_name Kenku

# Kenku - Fast, double jump, jumping deals damage, can dash forward

var dash_speed: float = 1250.0
var dash_duration: float = 0.3
var dash_cooldown_time: float = 0.7
var is_dashing: bool = false
var dash_timer: float = 0.0

func _init():
	speed = 400.0
	acceleration = 2500.0
	friction = 1800.0
	jump_velocity = -450.0
	gravity_multiplier = 0.8  # Lighter, more agile
	
	can_double_jump = true
	can_wall_jump = false
	can_dash = true

func handle_jump_mechanics(delta: float):
	# Enhanced jump mechanics for Kenku
	if Input.is_action_pressed("jump") and player.velocity.y < 0:
		# Less gravity while holding jump for higher jumps
		player.velocity.y += gravity * gravity_multiplier * 0.3 * delta

func perform_jump():
	super.perform_jump()
	
	# Jumping deals damage - add damage area here
	create_jump_damage_area()

func create_jump_damage_area():
	# Create a temporary damage area around the Kenku when jumping
	# This would typically create an Area2D with a CollisionShape2D
	# For now, we'll just print to indicate the damage area is created
	print("Kenku jump damage activated!")

func use_primary_ability():
	# Dash ability
	if can_dash_now():
		start_dash()

func can_dash_now() -> bool:
	return dash_cooldown <= 0 and not is_dashing

func start_dash():
	is_dashing = true
	dash_timer = dash_duration
	dash_cooldown = dash_cooldown_time
	
	# Get dash direction
	var direction = Input.get_axis("left", "right")
	if direction == 0:
		direction = 1.0  # Default to right if no input
	
	# Set dash velocity
	player.velocity.x = direction * dash_speed
	player.velocity.y = 0  # Reset vertical velocity during dash
	
	# Create dash damage area
	create_dash_damage_area()

func create_dash_damage_area():
	# Create damage area during dash
	print("Kenku dash damage activated!")

func apply_movement(direction: float, delta: float):
	if is_dashing:
		# Don't apply normal movement during dash
		dash_timer -= delta
		if dash_timer <= 0:
			stop_dash()
	else:
		super.apply_movement(direction, delta)

func stop_dash():
	is_dashing = false
	dash_timer = 0.0

func apply_gravity(delta: float):
	if is_dashing:
		# No gravity during dash
		return
	super.apply_gravity(delta)

func apply_friction(delta: float):
	if is_dashing:
		# No friction during dash
		return
	super.apply_friction(delta)

func get_character_name() -> String:
	return "Kenku"

func get_hitbox_size() -> Vector2:
	return Vector2(28, 56)  # Smaller, more agile hitbox

func update(delta: float):
	super.update(delta)
	
	# Handle dash mechanics
	if is_dashing:
		dash_timer -= delta
		if dash_timer <= 0:
			stop_dash()
