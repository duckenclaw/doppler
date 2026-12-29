extends SettingsManager
## Doppler settings autoload (registered as "GameSettings").
##
## Inherits persistence/apply logic from SettingsManager (addons/settings_kit) and
## provisions Doppler's default key bindings before the base _ready() loads any
## saved rebinds.

## Default key bindings: action -> physical keycodes.
const DEFAULT_BINDINGS := {
	"left": [KEY_A, KEY_LEFT],
	"right": [KEY_D, KEY_RIGHT],
	"up": [KEY_W, KEY_UP],
	"jump": [KEY_SPACE, KEY_W],
	"crouch": [KEY_S, KEY_DOWN],
	"primary": [KEY_J],
	"secondary": [KEY_I],
	"special": [KEY_K],
	"evasion": [KEY_L],
	"form_1": [KEY_1],
	"form_2": [KEY_2],
	"form_3": [KEY_3],
	"form_4": [KEY_4],
	"revert": [KEY_Q],
	"pause": [KEY_ESCAPE],
}

## Actions exposed in the rebind UI and persisted.
const REBINDABLE: Array[String] = [
	"left", "right", "up", "jump", "crouch", "primary", "secondary", "special", "evasion",
	"form_1", "form_2", "form_3", "form_4", "revert",
]


func _ready() -> void:
	provision_default_actions()
	rebindable_actions = REBINDABLE
	super()


## Create each action with its default binding if the project hasn't defined it.
## Static so headless tests (where autoloads may not run) can call it too.
static func provision_default_actions() -> void:
	for action in DEFAULT_BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for kc in DEFAULT_BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = kc
			InputMap.action_add_event(action, ev)
