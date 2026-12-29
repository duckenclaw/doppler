extends SceneTree
## Renders the test zone and saves viewport screenshots (for docs / visual checks).
## Run: godot --path . --script tools/screenshot.gd -- <out_dir>

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var zone: Node = load("res://src/levels/test_zone.tscn").instantiate()
	root.add_child(zone)
	current_scene = zone
	var player = zone.get_node("Player")
	for i in 30:
		await process_frame
	await _snap(out + "/shot_start.png")
	player.learn_all()
	player.global_position = Vector2(1000, -2)
	var spawner = zone.get_node("EnemySpawner")
	for i in 3:
		spawner.spawn_next()
	for i in 20:
		await process_frame
	player.set("_switch_cd", 0.0)
	player.become(player.forms[&"golem"])
	Combat.debug_draw = true
	for i in 60:
		await process_frame
	player.press(&"primary")
	for i in 22:
		await process_frame
	await _snap(out + "/shot_arena.png")
	quit()


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
