extends SceneTree
## Render the Spine head preview at a few points in time.
## Run: godot --path . --script tools/spine_preview_shots.gd -- <out_dir>

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var scene: Node = load("res://src/ui/doppler_head_preview.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for t in [0.0, 0.6, 1.2, 1.8]:
		var target := Time.get_ticks_msec() + int(t * 1000.0) if t > 0.0 else Time.get_ticks_msec() + 300
		while Time.get_ticks_msec() < target:
			await process_frame
		await RenderingServer.frame_post_draw
		var path := "%s/spine_head_%d.png" % [out, int(t * 10)]
		root.get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
	quit()
