extends Node
## Story state: flags for decisions, milestones and traits. Autoloaded as "Story".
##
## A flag is any id -> value (usually `true`). Dialogue choices set them
## (`do Story.set_flag("spared_grunt")`) and check them
## (`- Let it go | [if Story.has_trait("spared_grunt")] [else="disable"]`).
##
## A "trait" is just a flag checked by a choice, plus two built-in kinds:
##   `form:<id>`  true when Doppler knows that form (golem, birdie, x, froggy)
##   `zone:<id>`  set by a DialogueZone once it has played
##
## Saved with the game through SaveManager (group "saveable").

signal flag_changed(id: StringName, value: Variant)

const FORM_PREFIX := "form:"

var save_id := "story"
var flags: Dictionary = {}


func _ready() -> void:
	add_to_group("saveable")


func set_flag(id: StringName, value: Variant = true) -> void:
	if flags.get(id) == value:
		return
	flags[id] = value
	flag_changed.emit(id, value)


func clear_flag(id: StringName) -> void:
	if flags.erase(id):
		flag_changed.emit(id, null)


func get_flag(id: StringName, default: Variant = null) -> Variant:
	return flags.get(id, default)


## True if the flag is set to anything truthy.
func has(id: StringName) -> bool:
	return flags.has(id) and bool(flags[id])


## Flags plus learned forms (`form:golem`).
func has_trait(id: StringName) -> bool:
	var s := String(id)
	if s.begins_with(FORM_PREFIX):
		var player := get_tree().get_first_node_in_group("player")
		if player and "known_forms" in player:
			return player.known_forms.has(StringName(s.trim_prefix(FORM_PREFIX)))
		return false
	return has(id)


func reset() -> void:
	flags.clear()


func save_data() -> Dictionary:
	var out := {}
	for k in flags:
		out[String(k)] = flags[k]
	return {"flags": out}


func load_data(data: Dictionary) -> void:
	flags.clear()
	var saved: Dictionary = data.get("flags", {})
	for k in saved:
		flags[StringName(k)] = saved[k]
