@tool
class_name BreakableBlock
extends Block
## Cracked block: broken instantly by heavy hits (Slam, Headspike, Stomp,
## Boulder, explosions); light hits chip away at it.

@export var hp := 20.0


func _init() -> void:
	color = Color(0.6, 0.45, 0.3)


func _configure_layers() -> void:
	collision_layer = Combat.L_BREAKABLE
	collision_mask = 0


func _rebuild() -> void:
	super()
	if _rect and _rect.get_node_or_null("Crack") == null:
		var c := ColorRect.new()
		c.name = "Crack"
		c.color = color.darkened(0.4)
		c.size = Vector2(2, size.y * 0.6)
		c.position = Vector2(size.x * 0.45, size.y * 0.2)
		c.rotation = 0.4
		_rect.add_child(c)


func receive_hit(info: DamageInfo) -> int:
	if Engine.is_editor_hint():
		return 0
	hp -= 999.0 if info.breaks_blocks else info.amount
	Juice.flash(_rect, 0.05)
	if hp <= 0.0:
		smash()
	return 0  # Combat.Result.IGNORED: blocks don't feed the combo counter


func smash() -> void:
	if is_queued_for_deletion():
		return
	Juice.burst(self, global_position, color, 20, 240.0, 5.0, 0.6)
	Juice.burst(self, global_position, color.darkened(0.3), 10, 160.0, 3.0, 0.5)
	Juice.shake(0.25)
	Juice.hitstop(0.03)
	queue_free()
