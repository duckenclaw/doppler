class_name LockableChoiceButton
extends DialogicNode_ChoiceButton
## A reply button. Replies whose condition fails (choice `[else="disable"]`,
## usually a missing trait) stay visible but dimmed with a lock mark, so the
## player sees what a different story would have let them say.

const LOCK := "[locked] "

var font_size := 20


func _ready() -> void:
	super()
	add_theme_font_size_override("font_size", font_size)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.16, 0.22)
	normal.set_corner_radius_all(4)
	normal.set_content_margin_all(8)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.3, 0.27, 0.2)
	hover.border_color = Color(0.85, 0.82, 0.72)
	hover.set_border_width_all(1)
	var locked := normal.duplicate() as StyleBoxFlat
	locked.bg_color = Color(0.1, 0.1, 0.13)
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("focus", hover)
	add_theme_stylebox_override("pressed", hover)
	add_theme_stylebox_override("disabled", locked)
	add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
	add_theme_color_override("font_disabled_color", Color(0.45, 0.44, 0.42))


func _load_info(choice_info: Dictionary) -> void:
	super(choice_info)
	if disabled:
		set_choice_text(LOCK + str(choice_info.text))
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
