class_name GameCamera
extends Camera2D
## Follow camera with trauma-based shake and velocity look-ahead.
## Registers itself as Juice.camera so any system can call Juice.shake().

@export var max_offset := Vector2(14, 10)  ## pixels at trauma 1
@export var max_roll := 0.03               ## radians at trauma 1
@export var trauma_decay := 1.6            ## per real second
@export var look_ahead := 40.0
@export var look_ahead_speed := 3.0

var trauma := 0.0
var _noise := FastNoiseLite.new()
var _t := 0.0
var _look := Vector2.ZERO


func _ready() -> void:
	_noise.seed = randi()
	_noise.frequency = 2.0
	ignore_rotation = false
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	Juice.camera = self
	make_current()


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	# Shake must keep running during hitstop (time_scale = 0), so use real time.
	var real := 1.0 / maxf(Engine.get_frames_per_second(), 30.0)
	_t += real * 30.0
	trauma = maxf(trauma - trauma_decay * real, 0.0)
	var s := trauma * trauma
	var shake := Vector2(max_offset.x * s * _noise.get_noise_2d(_t, 0.0),
			max_offset.y * s * _noise.get_noise_2d(0.0, _t))
	rotation = max_roll * s * _noise.get_noise_2d(_t, _t)

	var body := get_parent() as CharacterBody2D
	if body and delta > 0.0:
		var want := Vector2(clampf(body.velocity.x / 300.0, -1.0, 1.0) * look_ahead, 0.0)
		_look = _look.lerp(want, clampf(look_ahead_speed * delta, 0.0, 1.0))
	offset = _look + shake
