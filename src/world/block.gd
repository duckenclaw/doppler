@tool
class_name Block
extends StaticBody2D
## Greybox terrain: a coloured rectangle with matching collision, sized in the
## Inspector. Origin is the rectangle's centre.

@export var size := Vector2(64, 16):
	set(v):
		size = v
		_rebuild()
@export var color := Color(0.32, 0.34, 0.42):
	set(v):
		color = v
		_rebuild()

var _rect: ColorRect
var _shape: CollisionShape2D


func _ready() -> void:
	_configure_layers()
	_rebuild()
	_terrain_changed()


func _exit_tree() -> void:
	_terrain_changed()


## Enemies' paths have to be worked out again.
func _terrain_changed() -> void:
	if not Engine.is_editor_hint():
		get_tree().call_group("nav", "mark_dirty")


func _configure_layers() -> void:
	collision_layer = Combat.L_TERRAIN
	collision_mask = 0


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _rect == null:
		_rect = ColorRect.new()
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_rect)
		var top := ColorRect.new()
		top.name = "Top"
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rect.add_child(top)
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.shape = RectangleShape2D.new()
		add_child(_shape)
	_rect.color = color
	_rect.size = size
	_rect.position = -size * 0.5
	var top_strip := _rect.get_node("Top") as ColorRect
	top_strip.color = color.lightened(0.25)
	top_strip.size = Vector2(size.x, minf(3.0, size.y))
	(_shape.shape as RectangleShape2D).size = size
