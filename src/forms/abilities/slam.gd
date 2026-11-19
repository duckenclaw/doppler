extends MeleeAbility
## Golem · Primary · Slam: slow, throws enemies away; ×2 terrain damage after.
## The hit always lands in front of Golem. The held direction (8-way) only
## decides which way the struck target is sent: Up launches it, Down spikes it
## into the ground, diagonals send it at an angle.

const POWER := 660.0
const LIFT := 200.0              ## upward part of a sideways slam

var _force_dir := Vector2.RIGHT


func _configure() -> void:
	display_name = "Slam"
	cooldown = 0.25
	windup = 0.3
	active = 0.07
	recovery = 0.3
	box_offset = Vector2(40, -2)
	box_size = Vector2(52, 46)
	windup_squash = Vector2(1.3, 0.75)
	hit_squash = Vector2(0.8, 1.2)
	lunge = 120.0


func _start() -> void:
	super()
	aim_dir = Vector2(player.facing, 0)   # the box is always in front
	_force_dir = aim8()


func make_info() -> DamageInfo:
	var kb: Vector2
	if _force_dir.y == 0.0:
		kb = Vector2(POWER * signf(_force_dir.x), -LIFT)
	else:
		kb = _force_dir * POWER * 1.1
	var info := DamageInfo.make(18.0, kb, player, 0.14, 0.55)
	info.launch = true
	info.terrain_bonus = 2.0
	info.breaks_blocks = true
	info.stun = 0.5
	if _force_dir.y <= 0.0:
		info.lift = 240.0
	return info


func _on_swing() -> void:
	Juice.shake(0.15)
	Juice.burst(player, swing_point(Vector2(40, 18)), Color(0.7, 0.62, 0.5), 10, 160.0, 4.0, 0.3, 60.0, -_force_dir if _force_dir.y > 0.0 else Vector2.UP)
