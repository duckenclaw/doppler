@tool
class_name MistGate
extends Block
## Solid to everything except Doppler in X's Mist Form.


func _init() -> void:
	color = Color(0.55, 0.45, 0.9, 0.55)


func _configure_layers() -> void:
	collision_layer = Combat.L_MIST
	collision_mask = 0


func _process(_delta: float) -> void:
	if _rect and not Engine.is_editor_hint():
		_rect.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.004)
