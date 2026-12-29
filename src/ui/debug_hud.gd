class_name DebugHUD
extends CanvasLayer
## Prototype HUD: health, known forms, cooldowns, combo, debug readout and
## debug hotkeys (F1-F10).

var player: DopplerPlayer
var spawner: EnemySpawner

var _root: Control
var _info: Label
var _help: Label
var _combo: Label
var _hp_bar: ColorRect
var _hp_text: Label
var _form_slots: Array = []
var _cd_labels: Array = []
var _toast: Label
var _combo_scale := 1.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Health bar (top-left)
	var hp_back := ColorRect.new()
	hp_back.color = Color(0, 0, 0, 0.6)
	hp_back.position = Vector2(16, 16)
	hp_back.size = Vector2(220, 14)
	_root.add_child(hp_back)
	_hp_bar = ColorRect.new()
	_hp_bar.color = Color(0.9, 0.3, 0.35)
	_hp_bar.size = hp_back.size
	hp_back.add_child(_hp_bar)
	_hp_text = _label(10)
	_hp_text.position = Vector2(4, -1)
	hp_back.add_child(_hp_text)

	# Form slots 0..4 (Doppler + 1-4)
	for i in 5:
		var box := ColorRect.new()
		box.size = Vector2(40, 40)
		box.position = Vector2(16 + i * 46, 38)
		_root.add_child(box)
		var l := _label(10)
		l.position = Vector2(3, 1)
		box.add_child(l)
		_form_slots.append(box)

	# Ability cooldowns (J/I/K/L)
	for i in 4:
		var l := _label(11)
		l.position = Vector2(16, 86 + i * 16)
		_root.add_child(l)
		_cd_labels.append(l)

	_info = _label(11)
	_info.position = Vector2(16, 160)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.set_content_margin_all(6)
	_info.add_theme_stylebox_override("normal", sb)
	_root.add_child(_info)

	_help = _label(10)
	_help.modulate = Color(1, 1, 1, 0.7)
	_help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_help.position = Vector2(16, -64)
	_help.text = "A/D move  W/Space jump  S crouch  J/I/K/L moves  1-4 forms (again = Doppler)  Q back to Doppler\nF1 HUD  F2 learn all  F4 spawn  F5 auto-spawn  F6 kill all  F7 god  F8 slow-mo  F9 hitboxes  F10 reset"
	_root.add_child(_help)

	_combo = _label(28)
	_combo.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_combo.position = Vector2(-200, 20)
	_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo.size = Vector2(180, 40)
	_combo.pivot_offset = Vector2(180, 20)
	_root.add_child(_combo)

	_toast = _label(14)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-150, 24)
	_toast.size = Vector2(300, 24)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_toast)

	Juice.combo_changed.connect(_on_combo)


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	var t := create_tween()
	t.set_ignore_time_scale(true)
	t.tween_interval(1.0)
	t.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _on_combo(count: int) -> void:
	if count >= 2:
		_combo.text = "%d HITS" % count
		_combo.modulate = Color(1, 1, 1, 1).lerp(Color(1, 0.4, 0.2), clampf(count / 20.0, 0.0, 1.0))
		_combo.scale = Vector2.ONE * 1.4
	else:
		_combo.text = ""


func _process(delta: float) -> void:
	_combo.scale = _combo.scale.lerp(Vector2.ONE, clampf(12.0 * get_process_delta_time() / maxf(Engine.time_scale, 0.01), 0.0, 1.0))
	if player == null or not is_instance_valid(player) or player.form == null:
		return
	var h := player.health
	_hp_bar.size.x = 220.0 * clampf(h.current_health / h.max_health, 0.0, 1.0)
	_hp_text.text = "%d / %d%s" % [h.current_health, h.max_health, "  GOD" if player.god_mode else ""]

	var ids: Array = [&"doppler"] + Array(DopplerPlayer.FORM_ORDER)
	for i in 5:
		var box: ColorRect = _form_slots[i]
		var id: StringName = ids[i]
		var fd: FormData = player.forms[id]
		var known := i == 0 or player.known_forms.has(id)
		box.color = fd.color if known else Color(0.2, 0.2, 0.25)
		box.modulate = Color(1, 1, 1, 1) if player.form.id == id else Color(1, 1, 1, 0.45)
		(box.get_child(0) as Label).text = ("D" if i == 0 else str(i)) + ("" if known else "?")

	var keys := ["J", "I", "K", "L"]
	for i in 4:
		var ab := player.ability(DopplerPlayer.SLOTS[i])
		var l: Label = _cd_labels[i]
		if ab == null:
			l.text = ""
			continue
		var status := "ready" if ab.can_start() or ab.cd_left <= 0.0 else "%.1fs" % ab.cd_left
		if player.current_ability == ab:
			status = "ACTIVE"
		l.text = "%s  %s  [%s]" % [keys[i], ab.display_name, status]
		l.modulate = Color(1, 1, 0.6) if status == "ACTIVE" else (Color.WHITE if status == "ready" else Color(0.6, 0.6, 0.6))

	var sm := player.state_machine
	_info.text = "\n".join([
		"form: %s (%s)" % [player.form.display_name, player.form.temperament],
		"state: %s" % (sm.get_current_state_name() if sm else "?"),
		"vel: (%.0f, %.0f)  speed %.0f" % [player.velocity.x, player.velocity.y, player.velocity.length()],
		"floor: %s  wall: %s  ceil: %s" % [player.is_on_floor(), player.is_on_wall(), player.is_on_ceiling()],
		"air jumps: %d  dash ready: %s" % [player.air_jumps_left, player.dash_ready],
		"cover: %s  copy left: %s  mist: %s  rage: %.1f" % [player.cover if player.cover != &"" else "-", "%.1fs" % player.disguise_time if player.disguise_time > 0.0 else "-", player.mist, maxf(player.rage_time, 0.0)],
		"combo: %d" % Juice.combo,
		"enemies: %d%s" % [spawner.alive() if spawner else 0, "  (auto)" if spawner and spawner.auto_spawn else ""],
		"fps: %d  time scale: %.2f" % [Engine.get_frames_per_second(), Engine.time_scale],
	])


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_F1:
			_root.visible = not _root.visible
		KEY_F2:
			if player:
				player.learn_all()
				toast("All forms learned")
		KEY_F4:
			if spawner:
				var e := spawner.spawn_next()
				toast("Spawned %s" % e.data.display_name)
		KEY_F5:
			if spawner:
				spawner.auto_spawn = not spawner.auto_spawn
				toast("Auto-spawn %s" % ("ON" if spawner.auto_spawn else "OFF"))
		KEY_F6:
			if spawner:
				spawner.kill_all()
				toast("Killed all enemies")
		KEY_F7:
			if player:
				player.god_mode = not player.god_mode
				toast("God mode %s" % ("ON" if player.god_mode else "OFF"))
		KEY_F8:
			toast("Slow-mo %s" % ("ON" if Juice.toggle_debug_slowmo() else "OFF"))
		KEY_F9:
			Combat.debug_draw = not Combat.debug_draw
			toast("Hitboxes %s" % ("ON" if Combat.debug_draw else "OFF"))
		KEY_F10:
			if player:
				player.respawn()
				toast("Player reset")
