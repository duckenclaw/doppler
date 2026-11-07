extends Node2D
## Preview of the Doppler head Spine rig: `idle` on track 0 with the
## hand-drawn `boil` layered on track 1. Space toggles boil, Up/Down scale.

@onready var sprite: Node2D = $SpineSprite

var _boil := true


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()
	var state = sprite.get_animation_state()
	state.set_animation("idle", true, 0)
	state.set_animation("boil", true, 1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_SPACE:
				_boil = not _boil
				var state = sprite.get_animation_state()
				if _boil:
					state.set_animation("boil", true, 1)
				else:
					state.clear_track(1)
			KEY_UP:
				sprite.scale *= 1.1
			KEY_DOWN:
				sprite.scale /= 1.1


## Keep the head centred and the backdrop full-screen at any window size.
func _layout() -> void:
	var size := get_viewport_rect().size
	$Backdrop.size = size
	sprite.position = Vector2(size.x * 0.5, size.y - 15.0)
	var fit := size.y / 1200.0
	sprite.scale = Vector2.ONE * fit
