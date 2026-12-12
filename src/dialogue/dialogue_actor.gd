class_name DialogueActor
extends Node
## Lets dialogue timelines puppet a character in the world. Add as a child of
## the character; the timeline addresses it by `actor_id` with the Actor event:
##
##   [actor id="golem" action="play" animation="wave" loop="true"]
##   [actor id="golem" action="move" to="GolemSpot" duration="1.2" wait="true"]
##   [actor id="golem" action="move" by="Vector2(-40, 0)"]
##   [actor id="golem" action="face" dir="-1"]
##   [actor id="golem" action="stop"]
##
## `animation` plays on `animation_player` or `sprite` (AnimatedSprite2D). The
## built-in names "hop", "shake", "nod" and "sway" work on any character with
## no animation set up (they tween the character itself).
## Loops started by a timeline stop when it ends unless `keep_loops` is on.

const GROUP := "dialogue_actors"
## Built-in tween animations and how long one play lasts.
const BUILT_IN := {"hop": 0.3, "shake": 0.2, "nod": 0.27, "sway": 1.6}

@export var actor_id: StringName
## Defaults to the parent.
@export var body: Node2D
@export var animation_player: AnimationPlayer
@export var sprite: AnimatedSprite2D
@export var keep_loops := false

var _loop_anim := ""
var _built_in_anim := ""
var _tween: Tween
var _move: Tween
var _rest_pos := Vector2.ZERO
var _rest_scale := Vector2.ONE
var _rest_rot := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	if body == null:
		body = get_parent() as Node2D
	if actor_id == &"" and body:
		actor_id = StringName(body.name.to_snake_case())
	if animation_player:
		animation_player.animation_finished.connect(_on_finished)
	if sprite:
		sprite.animation_finished.connect(_on_finished.bind(&""))
	var runner := get_node_or_null("/root/DialogueRunner")
	if runner:
		runner.finished.connect(func(_t: String) -> void:
			if not keep_loops and not _loop_anim.is_empty():
				stop())


static func find(tree: SceneTree, id: StringName) -> DialogueActor:
	for a in tree.get_nodes_in_group(GROUP):
		if (a as DialogueActor).actor_id == id:
			return a
	return null


## Returns how long one play lasts (0 if unknown / looping), for `wait`.
func play(anim: String, loop := false) -> float:
	stop()
	_loop_anim = anim if loop else ""
	if animation_player and animation_player.has_animation(anim):
		animation_player.play(anim)
		return 0.0 if loop else animation_player.get_animation(anim).length
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
		var frames := sprite.sprite_frames
		var fps := frames.get_animation_speed(anim)
		return 0.0 if loop or fps <= 0.0 else frames.get_frame_count(anim) / fps
	if anim in BUILT_IN and body:
		return _built_in(anim, loop)
	push_warning("DialogueActor %s: no animation '%s'" % [actor_id, anim])
	return 0.0


func stop() -> void:
	_loop_anim = ""
	if _tween and _tween.is_valid():
		_tween.kill()
		_restore()
	if animation_player and animation_player.is_playing():
		animation_player.stop()
	if sprite and sprite.is_playing():
		sprite.stop()


## Moves the body to a global position. Returns the tween (await `.finished`).
func move_to(target: Vector2, duration := 0.8) -> Tween:
	if _move and _move.is_valid():
		_move.kill()
	if target.x != body.global_position.x:
		face(signi(int(target.x - body.global_position.x)))
	_move = body.create_tween()
	_move.tween_property(body, "global_position", target, maxf(duration, 0.01)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _move


## 1 = right, -1 = left. Flips `sprite` if there is one, otherwise the body.
func face(dir: int) -> void:
	if dir == 0:
		return
	if sprite:
		sprite.flip_h = dir < 0
	elif "facing" in body:
		body.facing = dir
	elif body:
		body.scale.x = absf(body.scale.x) * dir


func _on_finished(_anim: StringName) -> void:
	if _loop_anim.is_empty():
		return
	if animation_player and animation_player.has_animation(_loop_anim):
		animation_player.play(_loop_anim)
	elif sprite:
		sprite.play(_loop_anim)


func _built_in(anim: String, loop: bool) -> float:
	_built_in_anim = anim
	_rest_pos = body.position
	_rest_scale = body.scale
	_rest_rot = body.rotation
	_tween = body.create_tween()
	if loop:
		_tween.set_loops()
	match anim:
		"hop":
			_tween.tween_property(body, "position:y", _rest_pos.y - 10.0, 0.15).set_ease(Tween.EASE_OUT)
			_tween.tween_property(body, "position:y", _rest_pos.y, 0.15).set_ease(Tween.EASE_IN)
		"shake":
			for i in 4:
				_tween.tween_property(body, "position:x", _rest_pos.x + (3.0 if i % 2 == 0 else -3.0), 0.04)
			_tween.tween_property(body, "position:x", _rest_pos.x, 0.04)
		"nod":
			_tween.tween_property(body, "scale", Vector2(_rest_scale.x * 1.08, _rest_scale.y * 0.88), 0.12)
			_tween.tween_property(body, "scale", _rest_scale, 0.15)
		"sway":
			_tween.tween_property(body, "rotation", _rest_rot + 0.08, 0.4).set_trans(Tween.TRANS_SINE)
			_tween.tween_property(body, "rotation", _rest_rot - 0.08, 0.8).set_trans(Tween.TRANS_SINE)
			_tween.tween_property(body, "rotation", _rest_rot, 0.4).set_trans(Tween.TRANS_SINE)
	return 0.0 if loop else float(BUILT_IN[anim])


func _restore() -> void:
	match _built_in_anim:
		"hop":
			body.position.y = _rest_pos.y
		"shake":
			body.position.x = _rest_pos.x
		"nod":
			body.scale = _rest_scale
		"sway":
			body.rotation = _rest_rot
	_built_in_anim = ""
