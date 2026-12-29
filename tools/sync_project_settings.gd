extends SceneTree
## One-shot editor helper: writes Doppler's dev settings into project.godot so they
## are visible in Project Settings (Input Map, Global Groups, Layer Names).
##
## Run:  godot --headless --path . --script tools/sync_project_settings.gd
## Safe to re-run; it only sets the keys below. Input actions are mirrored from
## GameSettings.DEFAULT_BINDINGS, which stays the single source of truth for keys.

const GameSettingsScript := preload("res://src/globals/game_settings.gd")

const GLOBAL_GROUPS := {
	"player": "The DopplerPlayer (one per level).",
	"enemies": "Every live Enemy; targets for Bash, Disguise, spawner counts.",
	"npcs": "The four people; Disguise can copy them.",
	"interactable": "Things Doppler's Interact move can talk to.",
	"bashable": "Non-enemy things Froggy's Bash can launch (crates, traps, grenades, projectiles).",
	"traps": "Froggy's live traps (max 3).",
	"projectiles": "Live projectiles (player and enemy).",
	"nav": "The level's NavGraph (A* for enemies); creates itself.",
	"spawner": "The test-zone EnemySpawner.",
}

const LAYER_NAMES := {
	1: "terrain", 2: "player", 3: "enemy", 6: "projectile",
	7: "movable", 8: "mist_gate", 9: "breakable",
}
const FREE_LAYERS := [4, 5, 10]



func _init() -> void:
	# Input map (keyboard; physical keycodes so layouts like AZERTY work).
	for action in GameSettingsScript.DEFAULT_BINDINGS:
		var events: Array = []
		for kc in GameSettingsScript.DEFAULT_BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.device = -1  # "All Devices", like the editor writes
			ev.physical_keycode = kc
			events.append(ev)
		ProjectSettings.set_setting("input/%s" % action, {"deadzone": 0.2, "events": events})

	for g in GLOBAL_GROUPS:
		ProjectSettings.set_setting("global_group/%s" % g, GLOBAL_GROUPS[g])

	for i in LAYER_NAMES:
		ProjectSettings.set_setting("layer_names/2d_physics/layer_%d" % i, LAYER_NAMES[i])
	for i in FREE_LAYERS:
		ProjectSettings.set_setting("layer_names/2d_physics/layer_%d" % i, "")

	var err := ProjectSettings.save()
	print("project.godot saved: %s" % error_string(err))
	quit(0 if err == OK else 1)
