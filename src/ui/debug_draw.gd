extends Node2D
## World-space debug overlay (F9): attack hitboxes (red), body outlines, and
## the path each enemy is following (green).

func _ready() -> void:
	z_index = 100


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not Combat.debug_draw:
		return
	var now := Time.get_ticks_msec()
	Combat.debug_shapes = Combat.debug_shapes.filter(func(s): return int(s.until) > now)
	for s in Combat.debug_shapes:
		draw_rect(s.rect, Color(1, 0.2, 0.2, 0.25), true)
		draw_rect(s.rect, Color(1, 0.2, 0.2, 0.9), false, 1.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not (e as Enemy).is_dead():
			var en := e as Enemy
			draw_rect(Rect2(en.global_position - Vector2(en.data.size.x * 0.5, en.data.size.y), en.data.size), Color(1, 1, 0, 0.8), false, 1.0)
			var from := en.global_position
			for step in en._path:
				draw_line(from, step.pos, Color(0.3, 1, 0.4, 0.8), 1.0)
				from = step.pos
	var p := get_tree().get_first_node_in_group("player") as DopplerPlayer
	if p:
		draw_rect(Rect2(p.global_position - Vector2(p.form.size.x * 0.5, p.form.size.y), p.form.size), Color(0, 1, 1, 0.9), false, 1.0)
