extends Node2D
## Test zone bootstrap: HUD, debug draw, training dummy, neutral creatures.
## Each marker under NeutralSpawns is named after the enemy it places.

const DUMMY := preload("res://src/enemies/dummy.tres")

@onready var player: DopplerPlayer = $Player
@onready var spawner: EnemySpawner = $EnemySpawner


func _ready() -> void:
	var dd := Node2D.new()
	dd.set_script(preload("res://src/ui/debug_draw.gd"))
	add_child(dd)
	var hud := DebugHUD.new()
	hud.player = player
	hud.spawner = spawner
	add_child(hud)
	for m in $NeutralSpawns.get_children():
		var n := Enemy.create(EnemySpawner.TYPES[StringName(m.name)])
		add_child(n)
		n.global_position = (m as Node2D).global_position
	for m in $DummySpawns.get_children():
		var d := Enemy.create(DUMMY)
		add_child(d)
		d.global_position = (m as Node2D).global_position
