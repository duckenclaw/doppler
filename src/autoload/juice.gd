extends Node
## Game-feel service (autoload "Juice").
##
## Hitstop / freeze frames, slow motion, trauma camera shake, hit flash, i-frame
## blink, squash & stretch, square particle bursts, floating damage numbers and the
## combo counter. All tweens/timers here ignore Engine.time_scale so effects keep
## playing during a freeze frame.

signal combo_changed(count: int)

@export var hitstop_enabled := true
@export var shake_enabled := true
@export var hitstop_scale := 1.0          ## global multiplier on every hitstop duration
@export var shake_scale := 1.0            ## global multiplier on every shake
@export var combo_timeout := 1.5          ## seconds without a hit before the combo drops

var camera: Camera2D                      ## set by GameCamera on _ready
var combo: int = 0

var _base_time_scale := 1.0               ## slow-mo layer (debug / bash)
var _hitstop_until := 0.0                 ## real-time seconds
var _slowmo_until := -1.0                 ## real-time seconds, <0 = indefinite
var _debug_slowmo := false
var _combo_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var now := _now()
	# Real-time delta so combo/slow-mo timers aren't frozen by hitstop.
	var real_delta := minf(get_process_delta_time() / maxf(Engine.time_scale, 0.0001), 0.1)
	if Engine.time_scale == 0.0:
		real_delta = 1.0 / maxf(Engine.get_frames_per_second(), 30.0)

	if _slowmo_until >= 0.0 and now >= _slowmo_until:
		end_slowmo()

	var target := _base_time_scale
	if _debug_slowmo:
		target *= 0.25
	if hitstop_enabled and now < _hitstop_until:
		target = 0.0
	Engine.time_scale = target

	if combo > 0:
		_combo_timer -= real_delta
		if _combo_timer <= 0.0:
			combo = 0
			combo_changed.emit(combo)


func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


# ---- Time --------------------------------------------------------------------

## Freeze the game for `duration` real seconds (extends, never shortens).
func hitstop(duration: float) -> void:
	if duration <= 0.0:
		return
	_hitstop_until = maxf(_hitstop_until, _now() + duration * hitstop_scale)
	if hitstop_enabled:
		Engine.time_scale = 0.0


func is_hitstopped() -> bool:
	return _now() < _hitstop_until


## Slow time to `scale`. duration < 0 holds until end_slowmo().
func slowmo(scale: float, duration: float = -1.0) -> void:
	_base_time_scale = clampf(scale, 0.01, 1.0)
	_slowmo_until = -1.0 if duration < 0.0 else _now() + duration


func end_slowmo() -> void:
	_base_time_scale = 1.0
	_slowmo_until = -1.0


func toggle_debug_slowmo() -> bool:
	_debug_slowmo = not _debug_slowmo
	return _debug_slowmo


# ---- Camera ------------------------------------------------------------------

## Add camera trauma (0..1). Shake is trauma², so small values stay subtle.
func shake(trauma: float) -> void:
	if shake_enabled and camera and camera.has_method("add_trauma"):
		camera.add_trauma(trauma * shake_scale)


# ---- Visuals -----------------------------------------------------------------

func _tween(node: Node) -> Tween:
	var t := node.create_tween()
	t.set_ignore_time_scale(true)
	return t


## Flash a CanvasItem to (near) white, then back. Works on flat-coloured rects
## because modulate > 1 saturates to white.
func flash(item: CanvasItem, duration: float = 0.08, color: Color = Color(6, 6, 6, 1)) -> void:
	if not is_instance_valid(item):
		return
	# Token, not a timestamp: tween intervals can finish a few ms early, so a
	# time comparison could skip the reset and leave the item stuck white.
	# Only the most recent flash on an item restores it.
	var token: int = int(item.get_meta("flash_token", 0)) + 1
	item.set_meta("flash_token", token)
	item.self_modulate = color
	var t := _tween(item)
	t.tween_interval(duration)
	t.tween_callback(func():
		if is_instance_valid(item) and int(item.get_meta("flash_token", 0)) == token:
			item.self_modulate = Color.WHITE)


## Blink visibility (i-frames). Restores visibility at the end.
func blink(item: CanvasItem, duration: float, interval: float = 0.06) -> void:
	if not is_instance_valid(item):
		return
	var token := randi()
	item.set_meta("blink_token", token)
	var t := _tween(item)
	var steps := maxi(1, int(duration / interval))
	for i in steps:
		t.tween_callback(func():
			if is_instance_valid(item) and item.get_meta("blink_token", 0) == token:
				item.visible = not item.visible)
		t.tween_interval(interval)
	t.tween_callback(func():
		if is_instance_valid(item) and item.get_meta("blink_token", 0) == token:
			item.visible = true)


## Squash/stretch a Node2D (pivot is its origin), easing back to 1.
func squash(node: Node2D, amount: Vector2, duration: float = 0.18) -> void:
	if not is_instance_valid(node):
		return
	node.scale = amount
	var t := _tween(node)
	t.tween_property(node, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## One-shot burst of square particles at a world position.
func burst(world: Node, pos: Vector2, color: Color, amount: int = 10, speed: float = 160.0,
		size: float = 4.0, lifetime: float = 0.4, spread: float = 180.0, direction: Vector2 = Vector2.UP) -> void:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(1, amount)
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 600)
	p.damping_min = 40.0
	p.damping_max = 120.0
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.z_index = 20
	p.global_position = pos
	_effects_parent(world).add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Expanding ring outline (shockwaves, shouts, explosions).
func ring(world: Node, pos: Vector2, radius: float, color: Color, duration: float = 0.25) -> void:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		return
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = color
	line.closed = true
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2.RIGHT.rotated(TAU * i / 20.0))
	line.points = pts
	line.global_position = pos
	line.scale = Vector2.ONE * radius * 0.2
	line.z_index = 20
	_effects_parent(world).add_child(line)
	var t := line.create_tween().set_parallel(true)
	t.tween_property(line, "scale", Vector2.ONE * radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(line, "modulate:a", 0.0, duration)
	t.chain().tween_callback(line.queue_free)


## Floating number / text label rising from a world position.
func popup_text(world: Node, pos: Vector2, text: String, color: Color = Color.WHITE, font_size: int = 12) -> void:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		return
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.z_index = 50
	label.global_position = pos + Vector2(randf_range(-6, 6) - 8, -10)
	_effects_parent(world).add_child(label)
	var t := _tween(label).set_parallel(true)
	t.tween_property(label, "global_position:y", label.global_position.y - 28, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.35)
	t.chain().tween_callback(label.queue_free)


func damage_number(world: Node, pos: Vector2, amount: float, color: Color = Color.WHITE) -> void:
	var size := int(clampf(10.0 + amount * 0.5, 10.0, 26.0))
	popup_text(world, pos, str(int(round(amount))), color, size)


# ---- Combo -------------------------------------------------------------------

func register_hit() -> void:
	combo += 1
	_combo_timer = combo_timeout
	combo_changed.emit(combo)


func reset_combo() -> void:
	combo = 0
	_combo_timer = 0.0
	combo_changed.emit(combo)


func _effects_parent(world: Node) -> Node:
	var scene := world.get_tree().current_scene
	return scene if scene else world.get_tree().root
