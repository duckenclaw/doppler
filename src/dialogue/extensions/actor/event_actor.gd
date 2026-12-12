@tool
class_name DialogicActorEvent
extends DialogicEvent
## Puppets a world character that has a DialogueActor child.
## Text syntax: [actor id="golem" action="play" animation="hop" loop="true"]
## See src/dialogue/dialogue_actor.gd for every action.

enum Actions {PLAY, MOVE, FACE, STOP}

## DialogueActor.actor_id of the character.
@export var actor_id := ""
@export var action := Actions.PLAY
## PLAY: animation name (AnimationPlayer, AnimatedSprite2D, or hop/shake/nod/sway).
@export var animation := ""
## PLAY: keep repeating until a STOP or the end of the timeline.
@export var loop := false
## MOVE: name of a node in the current scene to walk to (e.g. a Marker2D)...
@export var to := ""
## MOVE: ...or an offset from where the character stands now.
@export var by := Vector2.ZERO
## MOVE: seconds.
@export var duration := 0.8
## FACE: 1 = right, -1 = left.
@export var dir := 1
## Hold the timeline until the animation / move is done.
@export var wait := false


func _execute() -> void:
	var actor := DialogueActor.find(dialogic.get_tree(), StringName(actor_id))
	if actor == null:
		printerr("[Dialogic] Actor event: no DialogueActor with id '%s'" % actor_id)
		finish()
		return
	match action:
		Actions.PLAY:
			var length := actor.play(animation, loop)
			if wait and length > 0.0:
				await dialogic.get_tree().create_timer(length).timeout
		Actions.MOVE:
			var target := actor.body.global_position + by
			if not to.is_empty():
				var scene := dialogic.get_tree().current_scene
				var mark := scene.find_child(to, true, false) as Node2D if scene else null
				if mark:
					target = mark.global_position + by
				else:
					printerr("[Dialogic] Actor event: no node '%s' to move to" % to)
			var tween := actor.move_to(target, duration)
			if wait:
				await tween.finished
		Actions.FACE:
			actor.face(dir)
		Actions.STOP:
			actor.stop()
	finish()


func _init() -> void:
	event_name = "Actor"
	event_description = "Moves or animates a character in the world (needs a DialogueActor child)."
	set_default_color("Color7")
	event_category = "Other"
	event_sorting_index = 0


func get_shortcode() -> String:
	return "actor"


func get_shortcode_parameters() -> Dictionary:
	return {
		"id": {"property": "actor_id", "default": ""},
		"action": {"property": "action", "default": Actions.PLAY,
			"suggestions": func() -> Dictionary: return {
				"Play": {"value": Actions.PLAY, "text_alt": ["play"]},
				"Move": {"value": Actions.MOVE, "text_alt": ["move"]},
				"Face": {"value": Actions.FACE, "text_alt": ["face"]},
				"Stop": {"value": Actions.STOP, "text_alt": ["stop"]}}},
		"animation": {"property": "animation", "default": ""},
		"loop": {"property": "loop", "default": false},
		"to": {"property": "to", "default": ""},
		"by": {"property": "by", "default": Vector2.ZERO},
		"duration": {"property": "duration", "default": 0.8},
		"dir": {"property": "dir", "default": 1},
		"wait": {"property": "wait", "default": false},
	}


func build_event_editor() -> void:
	add_header_edit("actor_id", ValueType.SINGLELINE_TEXT, {"left_text": "Actor", "autofocus": true})
	add_header_edit("action", ValueType.FIXED_OPTIONS, {"options": [
		{"label": "Play", "value": Actions.PLAY},
		{"label": "Move", "value": Actions.MOVE},
		{"label": "Face", "value": Actions.FACE},
		{"label": "Stop", "value": Actions.STOP}]})
	add_body_edit("animation", ValueType.SINGLELINE_TEXT, {"left_text": "Animation:"}, "action == Actions.PLAY")
	add_body_edit("loop", ValueType.BOOL, {"left_text": "Loop:"}, "action == Actions.PLAY")
	add_body_edit("to", ValueType.SINGLELINE_TEXT, {"left_text": "To node:"}, "action == Actions.MOVE")
	add_body_edit("by", ValueType.VECTOR2, {"left_text": "Offset:"}, "action == Actions.MOVE")
	add_body_edit("duration", ValueType.NUMBER, {"left_text": "Seconds:", "min": 0.0}, "action == Actions.MOVE")
	add_body_edit("dir", ValueType.NUMBER, {"left_text": "Direction (1 / -1):", "min": -1, "max": 1, "mode": 1}, "action == Actions.FACE")
	add_body_edit("wait", ValueType.BOOL, {"left_text": "Wait until done:"}, "action == Actions.PLAY or action == Actions.MOVE")
