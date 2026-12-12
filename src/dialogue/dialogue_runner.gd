extends Node
## Starts and ends Dialogic timelines for the world. Autoloaded as "DialogueRunner".
##
## While a timeline runs the player is frozen (its process mode is disabled), so
## the keys that advance text don't also move, jump or attack. The rest of the
## world keeps running, which lets DialogueActors animate during a conversation.

signal started(timeline: String)
signal finished(timeline: String)

const TIMELINE_DIR := "res://dialogue/timelines/"

var current := ""
var _player: Node
var _player_mode := Node.PROCESS_MODE_INHERIT


func _ready() -> void:
	# The editor keeps Dialogic's name -> file index in project settings; refresh
	# it at runtime too so timelines/characters added outside the editor resolve.
	DialogicResourceUtil.update_directory(".dch")
	DialogicResourceUtil.update_directory(".dtl")


func is_running() -> bool:
	return not current.is_empty()


## `timeline` is a path or a bare name in dialogue/timelines/ ("golem_intro").
## Returns false if a dialogue is already running or the timeline doesn't exist.
func start(timeline: String) -> bool:
	if is_running():
		return false
	var path := resolve(timeline)
	if not ResourceLoader.exists(path):
		push_warning("DialogueRunner: no timeline at %s" % path)
		return false
	current = path
	_freeze_player(true)
	var dialogic := _dialogic()
	if not dialogic.timeline_ended.is_connected(_on_timeline_ended):
		dialogic.timeline_ended.connect(_on_timeline_ended)
	dialogic.start(path)
	started.emit(path)
	return true


## Ends the running timeline early (e.g. the player got hit by a cutscene event).
func stop() -> void:
	if is_running():
		_dialogic().end_timeline()


static func resolve(timeline: String) -> String:
	if timeline.begins_with("res://"):
		return timeline
	return TIMELINE_DIR + timeline + ".dtl"


func _on_timeline_ended() -> void:
	var path := current
	current = ""
	_freeze_player(false)
	finished.emit(path)


func _freeze_player(on: bool) -> void:
	if on:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
		_player_mode = _player.process_mode
		if "velocity" in _player:
			_player.velocity.x = 0.0
		_player.process_mode = Node.PROCESS_MODE_DISABLED
	elif is_instance_valid(_player):
		_player.process_mode = _player_mode
		if "_buffer" in _player:
			_player._buffer.clear()  # drop the key that closed the last line
		_player = null


func _dialogic() -> Node:
	return get_node("/root/Dialogic")
