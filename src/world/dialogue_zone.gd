class_name DialogueZone
extends Area2D
## Starts a dialogue timeline when the player walks in.
## Add a CollisionShape2D child for the area. With `once` on it plays a single
## time per save: it records the Story flag `zone:<zone_id>`.

@export var timeline := ""
@export var zone_id: StringName
@export var once := true
## Only fire if this Story trait/flag is set (empty: always).
@export var required_trait: StringName
## Never fire if this Story trait/flag is set.
@export var blocked_by_trait: StringName


func _ready() -> void:
	if zone_id == &"":
		zone_id = StringName(name.to_snake_case())
	collision_layer = 0
	collision_mask = Combat.L_PLAYER
	monitorable = false
	body_entered.connect(_on_body_entered)


func flag_id() -> StringName:
	return StringName("zone:%s" % zone_id)


func can_fire() -> bool:
	if timeline.is_empty() or DialogueRunner.is_running():
		return false
	if once and Story.has(flag_id()):
		return false
	if required_trait != &"" and not Story.has_trait(required_trait):
		return false
	if blocked_by_trait != &"" and Story.has_trait(blocked_by_trait):
		return false
	return true


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or not can_fire():
		return
	if DialogueRunner.start(timeline) and once:
		Story.set_flag(flag_id())
