extends Node
class_name State

# Base class for all states in the state machine
# Each state should override the methods it needs

signal state_finished(next_state_name: String)

var state_machine: StateMachine
var player: CharacterBody2D

func _ready():
	# Connect to parent state machine
	state_machine = get_parent() as StateMachine
	if state_machine:
		player = state_machine.player

# Called when entering this state
func enter(_previous_state: State = null):
	pass

# Called when exiting this state
func exit():
	pass

# Called during _physics_process
func physics_update(delta: float):
	pass

# Called during _process
func update(delta: float):
	pass

# Called when input events occur
func handle_input(event: InputEvent):
	pass

# Helper function to transition to another state
func transition_to(state_name: String):
	state_finished.emit(state_name)
