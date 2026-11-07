extends SceneTree

## Headless test entry point.
## Run: godot --headless --path . --script tests/test_doppler.gd
##
## Kept free of project class references: in --script mode this file compiles
## before autoload globals (Juice, GameSettings...) are registered, so the actual
## tests live in doppler_tests.gd and are loaded at runtime.

func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var runner: Node = load("res://tests/doppler_tests.gd").new()
	root.add_child(runner)
