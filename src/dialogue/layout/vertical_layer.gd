@tool
extends DialogicLayoutLayer
## Doppler's dialogue window: a tall panel on the right edge of the screen.
## Top to bottom: speaker portrait, name, text, reply list. Built in code so
## sizes and colours stay in one place; tweak the exports in the style editor.

@export_group("Panel")
@export var panel_width := 420.0
@export var margin := 24.0
@export var panel_color := Color(0.07, 0.07, 0.1, 0.94)
@export var border_color := Color(0.85, 0.82, 0.72)
@export_group("Portrait")
@export var portrait_height := 260.0
@export var portrait_bg := Color(0.13, 0.13, 0.18)
@export_group("Text")
@export var name_size := 26
@export var text_size := 22
@export var text_color := Color(0.94, 0.92, 0.86)
@export_group("Replies")
@export var max_choices := 6
@export var choice_size := 20

var panel: PanelContainer
var portrait: DialogicNode_PortraitContainer
var name_label: DialogicNode_NameLabel
var dialog_text: DialogicNode_DialogText
var choices: VBoxContainer


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_build()
	super()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	panel = PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -panel_width - margin
	panel.offset_right = -margin
	panel.offset_top = margin
	panel.offset_bottom = -margin
	var box := StyleBoxFlat.new()
	box.bg_color = panel_color
	box.border_color = border_color
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", box)
	root.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	var frame := Panel.new()
	frame.custom_minimum_size.y = portrait_height
	frame.clip_contents = true
	var frame_box := StyleBoxFlat.new()
	frame_box.bg_color = portrait_bg
	frame_box.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", frame_box)
	col.add_child(frame)

	portrait = DialogicNode_PortraitContainer.new()
	portrait.mode = DialogicNode_PortraitContainer.PositionModes.SPEAKER
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.offset_top = 12
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(portrait)

	name_label = DialogicNode_NameLabel.new()
	name_label.add_theme_font_size_override("font_size", name_size)
	col.add_child(name_label)

	dialog_text = DialogicNode_DialogText.new()
	dialog_text.textbox_root = panel
	dialog_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialog_text.scroll_following = true
	dialog_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	dialog_text.add_theme_font_size_override("normal_font_size", text_size)
	dialog_text.add_theme_font_size_override("bold_font_size", text_size)
	dialog_text.add_theme_font_size_override("italics_font_size", text_size)
	dialog_text.add_theme_color_override("default_color", text_color)
	col.add_child(dialog_text)

	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 6)
	col.add_child(choices)
	for i in max_choices:
		var b := LockableChoiceButton.new()
		b.font_size = choice_size
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		choices.add_child(b)
