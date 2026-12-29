@tool
class_name NPC
extends Node2D
## One of the four people. Interacting builds "knowing"; at `talks_needed`
## Doppler learns their form. Disguise can copy them before that.
##
## With a `timeline` set, Interact opens that Dialogic timeline; a finished
## conversation counts as one talk. Without one, the next of `lines` pops up in
## a speech bubble. Each talk also bumps the Story flag `talked:<form_id>` so
## timelines can branch on how well Doppler knows this person.

@export var form_id: StringName = &"golem"
@export var look_color := Color(0.55, 0.5, 0.42)
@export var look_size := Vector2(40, 44)
@export var talks_needed := 3
@export var lines: PackedStringArray = ["...", "...", "..."]
## Dialogic timeline (path, or name in dialogue/timelines/). Empty: bubble lines.
@export var timeline := ""

var talks := 0
var _rect: ColorRect
var _hint: Label


func _ready() -> void:
	add_to_group("npcs")
	add_to_group("interactable")
	_rect = ColorRect.new()
	_rect.color = look_color
	_rect.size = look_size
	_rect.position = Vector2(-look_size.x * 0.5, -look_size.y)
	add_child(_rect)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.position = Vector2(-20, -look_size.y - 16)
	add_child(_hint)
	_update_hint()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _rect == null:
		return
	_rect.position.y = -look_size.y + sin(Time.get_ticks_msec() * 0.003 + position.x) * 1.5


func _update_hint() -> void:
	if _hint:
		_hint.text = "known" if talks >= talks_needed else "J: talk %d/%d" % [talks, talks_needed]


## What Doppler becomes by copying this person.
func creature() -> FormData:
	return load(DopplerPlayer.FORM_PATHS[form_id])


func interact(player: Node) -> void:
	if not timeline.is_empty():
		if DialogueRunner.start(timeline):
			DialogueRunner.finished.connect(_on_dialogue_finished.bind(player), CONNECT_ONE_SHOT)
		return
	if talks >= talks_needed:
		_say(lines[lines.size() - 1])
		return
	_say(lines[mini(talks, lines.size() - 1)])
	_count_talk(player)


func _on_dialogue_finished(_timeline: String, player: Node) -> void:
	if talks < talks_needed:
		_count_talk(player)


func _count_talk(player: Node) -> void:
	talks += 1
	Story.set_flag(StringName("talked:%s" % form_id), talks)
	Juice.squash(self, Vector2(1.1, 0.9), 0.2)
	_update_hint()
	if talks >= talks_needed and player.has_method("learn_form"):
		player.learn_form(form_id)


func _say(line: String) -> void:
	SpeechBubble.say(self, line, Vector2(0, -look_size.y - 20))  # above the hint label
