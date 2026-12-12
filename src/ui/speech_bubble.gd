class_name SpeechBubble
extends Node2D
## A short line in a bubble above a character's head; fades out by itself.
## Use `SpeechBubble.say(npc, "Hello.", Vector2(0, -50))`. A new line on the
## same character replaces the old bubble.

const MAX_WIDTH := 140.0
const PAD := Vector2(6, 4)
const TAIL := 5.0

var text := ""
var duration := 2.5
var fill := Color(0.96, 0.95, 0.9)
var ink := Color(0.12, 0.12, 0.16)

var _panel: PanelContainer


static func say(target: Node2D, line: String, offset := Vector2(0, -48), seconds := -1.0) -> SpeechBubble:
	var old := target.get_node_or_null("SpeechBubble")
	if old:
		old.name = "SpeechBubbleOld"
		old.queue_free()
	var b := SpeechBubble.new()
	b.name = "SpeechBubble"
	b.text = line
	b.position = offset
	b.duration = seconds if seconds > 0.0 else clampf(1.2 + line.length() * 0.06, 1.8, 6.0)
	target.add_child(b)
	return b


func _ready() -> void:
	z_index = 50
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = ink
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.content_margin_left = PAD.x
	box.content_margin_right = PAD.x
	box.content_margin_top = PAD.y
	box.content_margin_bottom = PAD.y
	_panel.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", ink)
	_panel.add_child(label)
	add_child(_panel)
	# One line if it fits, else wrap at MAX_WIDTH (a wrapping label needs a
	# fixed width up front or it measures itself one word per line).
	var w := label.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	if w > MAX_WIDTH:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = MAX_WIDTH
	_layout.call_deferred()

	var tail := Polygon2D.new()
	tail.color = fill
	tail.polygon = PackedVector2Array([Vector2(-TAIL, -1), Vector2(TAIL, -1), Vector2(0, TAIL)])
	add_child(tail)
	var edge := Line2D.new()
	edge.width = 1.0
	edge.default_color = ink
	edge.points = PackedVector2Array([Vector2(-TAIL, 0), Vector2(0, TAIL), Vector2(TAIL, 0)])
	add_child(edge)

	modulate.a = 0.0
	scale = Vector2(0.8, 0.8)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.12)
	t.parallel().tween_property(self, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(duration)
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)


func _layout() -> void:
	# Bubble sits above the node's origin with the tail pointing down at it.
	_panel.reset_size()
	_panel.position = Vector2(-_panel.size.x * 0.5, -_panel.size.y - 1.0)
