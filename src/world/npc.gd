@tool
class_name NPC
extends Node2D
## One of the four people. Interacting builds "knowing"; at `talks_needed`
## Doppler learns their form. Copyable by Doppler's Disguise.

@export var form_id: StringName = &"golem"
@export var look_color := Color(0.55, 0.5, 0.42)
@export var look_size := Vector2(40, 44)
@export var talks_needed := 3
@export var lines: PackedStringArray = ["...", "...", "..."]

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


func interact(player: Node) -> void:
	if talks >= talks_needed:
		Juice.popup_text(self, global_position + Vector2(-30, -look_size.y - 20), lines[lines.size() - 1], look_color.lightened(0.4), 10)
		return
	var line := lines[mini(talks, lines.size() - 1)]
	talks += 1
	Juice.popup_text(self, global_position + Vector2(-40, -look_size.y - 20), line, look_color.lightened(0.4), 10)
	Juice.squash(self, Vector2(1.1, 0.9), 0.2)
	_update_hint()
	if talks >= talks_needed and player.has_method("learn_form"):
		player.learn_form(form_id)
