extends Node
class_name StateMachine

# Node-based State Machine for the player character

@export var initial_state: State
var current_state: State
var states: Dictionary = {}
var player: CharacterBody2D

func _ready():
	# Get reference to the player
	player = get_parent() as CharacterBody2D
	
	# Initialize all child states
	for child in get_children():
		if child is State:
			states[child.name.to_lower()] = child
			child.state_finished.connect(_on_state_transition)
			child.state_machine = self
			child.player = player
	
	# Start with initial state
	if initial_state:
		current_state = initial_state
		current_state.enter()
	elif states.size() > 0:
		# Default to first state if no initial state is set
		current_state = states.values()[0]
		current_state.enter()

func _process(delta):
	if current_state:
		current_state.update(delta)

func _physics_process(delta):
	if current_state:
		current_state.physics_update(delta)

func _unhandled_input(event):
	if current_state:
		current_state.handle_input(event)

func transition_to(state_name: String):
	var new_state = states.get(state_name.to_lower())
	if new_state == null:
		print("Warning: State '" + state_name + "' does not exist!")
		return
	
	if current_state:
		current_state.exit()
	
	var previous_state = current_state
	current_state = new_state
	current_state.enter(previous_state)

func _on_state_transition(state_name: String):
	transition_to(state_name)

# Utility functions
func get_current_state_name() -> String:
	if current_state:
		return current_state.name
	return ""

func is_current_state(state_name: String) -> bool:
	return current_state != null and current_state.name.to_lower() == state_name.to_lower()
