class_name EnemySpawner
extends Node2D
## Spawns enemies at its Marker2D children. Manual (spawn_next) or automatic.

const TYPES := {
	&"grunt": preload("res://src/enemies/grunt.tres"),
	&"spitter": preload("res://src/enemies/spitter.tres"),
	&"brute": preload("res://src/enemies/brute.tres"),
	&"wolf": preload("res://src/enemies/wolf.tres"),
	&"giant_fly": preload("res://src/enemies/giant_fly.tres"),
	&"guard": preload("res://src/enemies/guard.tres"),
	&"archer": preload("res://src/enemies/archer.tres"),
}

@export var auto_spawn := false
@export var interval := 3.0
@export var max_alive := 6

var _timer := 0.0
var _cycle := 0
var _point := 0


func _ready() -> void:
	add_to_group("spawner")


func _process(delta: float) -> void:
	if not auto_spawn:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = interval
		if alive() < max_alive:
			spawn_next(false)


## Living enemies that count toward max_alive: not the dummy, not neutrals.
func alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not (e as Enemy).is_dead() and not (e as Enemy).data.dummy and not (e as Enemy).data.neutral:
			n += 1
	return n


## Cycles through the types; the auto-spawner leaves neutral creatures out.
func spawn_next(neutrals := true) -> Enemy:
	var keys := TYPES.keys().filter(func(k): return neutrals or not TYPES[k].neutral)
	var id: StringName = keys[_cycle % keys.size()]
	_cycle += 1
	return spawn(id)


func spawn(id: StringName) -> Enemy:
	var points := get_children().filter(func(c): return c is Marker2D)
	var pos := global_position
	if not points.is_empty():
		pos = (points[_point % points.size()] as Marker2D).global_position
		_point += 1
	var e := Enemy.create(TYPES[id])
	get_parent().add_child(e)
	e.global_position = pos
	Juice.ring(e, pos + Vector2(0, -12), 30.0, e.data.color, 0.3)
	Juice.burst(e, pos + Vector2(0, -12), e.data.color, 12, 140.0, 4.0)
	Juice.squash(e.visual, Vector2(0.2, 1.8), 0.3)
	return e


func kill_all() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not (e as Enemy).data.dummy:
			(e as Enemy).kill()
