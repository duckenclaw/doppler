extends CharacterBody2D

# Camera smoothing
const CAMERA_SMOOTHING = 5.0
const CAMERA_LOOK_AHEAD = 100.0

# References
@onready var camera: Camera2D = $Camera
@onready var state_machine: StateMachine = $StateMachine

# Character system
var characters: Array[Character] = []
var current_character_index: int = 0
var current_character: Character

# Character instances
var base_player: BasePlayer
var rock_golem: RockGolem  
var kenku: Kenku
var frog: Frog

func _ready():
	# Initialize characters
	base_player = BasePlayer.new()
	rock_golem = RockGolem.new()
	kenku = Kenku.new()
	frog = Frog.new()
	
	# Add characters to array
	characters = [base_player, rock_golem, kenku, frog]
	
	# Initialize all characters
	for character in characters:
		character.initialize(self)
	
	# Set initial character
	current_character = characters[current_character_index]

func _physics_process(delta):
	# Handle character switching
	handle_character_switching()
	
	# Update current character
	if current_character:
		current_character.update(delta)
	
	# Update camera
	update_camera_smoothly(delta)

func _process(delta):
	# Handle character abilities
	handle_character_abilities()

func handle_character_switching():
	# Handle character switching input
	if Input.is_action_just_pressed("equip_1"):
		switch_character(0)
	elif Input.is_action_just_pressed("equip_2"):
		switch_character(1)
	elif Input.is_action_just_pressed("equip_3"):
		switch_character(2)
	elif Input.is_action_just_pressed("equip_4"):
		switch_character(3)

func handle_character_abilities():
	if not current_character:
		return
	
	# Handle primary ability
	if Input.is_action_just_pressed("primary_ability"):
		current_character.use_primary_ability()
	
	# Handle secondary ability  
	if Input.is_action_just_pressed("secondary_ability"):
		current_character.use_secondary_ability()

func switch_character(index: int):
	if index < 0 or index >= characters.size():
		return
	
	if index == current_character_index:
		return
	
	current_character_index = index
	current_character = characters[current_character_index]
	
	# Update hitbox size based on new character
	update_hitbox()
	
	print("Switched to: ", current_character.get_character_name())

func update_hitbox():
	if not current_character:
		return
	
	# This would update the CollisionShape2D based on character hitbox size
	# For now, we'll just print the new size
	var new_size = current_character.get_hitbox_size()
	print("Updated hitbox size to: ", new_size)

func update_camera_smoothly(delta):
	if not camera:
		return
	
	# Calculate target position with look-ahead
	var target_offset = Vector2.ZERO
	var horizontal_input = Input.get_axis("left", "right")
	
	if abs(horizontal_input) > 0.1:
		target_offset.x = horizontal_input * CAMERA_LOOK_AHEAD
	
	# Smoothly move camera to target position
	camera.offset = camera.offset.lerp(target_offset, CAMERA_SMOOTHING * delta)

# Utility functions for external scripts and state machine
func get_current_character() -> Character:
	return current_character

func get_movement_direction() -> float:
	return Input.get_axis("left", "right")
