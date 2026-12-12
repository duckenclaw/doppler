@tool
extends DialogicPortrait
## Placeholder portrait in the prototype's look: the character's coloured block
## with an eye, drawn big. Colour comes from the character (.dch `color`); the
## block's proportions from the portrait's `body_size` override. Portrait names
## change the eye: "happy", "sad", "angry". Swap for real art later by giving
## the character image portraits instead.

@export var body_size := Vector2(40, 44)
@export var zoom := 4.0
@export var eye_color := Color(0.1, 0.1, 0.15)

var _body: ColorRect
var _eye: ColorRect


func _update_portrait(passed_character: DialogicCharacter, passed_portrait: String) -> void:
	if _body == null:
		_body = ColorRect.new()
		_eye = ColorRect.new()
		_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_body)
		_body.add_child(_eye)
	var s := body_size * zoom
	_body.size = s
	_body.position = Vector2(-s.x * 0.5, -s.y)
	if passed_character:
		_body.color = passed_character.color
	var e := Vector2(4, 4) * zoom
	_eye.color = eye_color
	_eye.position = Vector2(s.x - e.x - 3.0 * zoom, minf(4.0 * zoom, s.y * 0.25))
	_eye.size = e
	match passed_portrait:
		"happy":
			_eye.position.y += e.y * 0.5
			_eye.size.y = e.y * 0.4
		"sad":
			_eye.position.y += e.y * 0.3
			_eye.size.y = e.y * 0.7
		"angry":
			_eye.color = Color(0.75, 0.1, 0.1)


func _get_covered_rect() -> Rect2:
	var s := body_size * zoom
	return Rect2(Vector2(-s.x * 0.5, -s.y), s)
