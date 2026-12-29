class_name MeleeAbility
extends Ability
## Windup -> active -> recovery melee move. Subclasses set the timings/box in
## _configure() and build the hit in make_info(). The swing is aimed once at
## the start (4-way, see Ability.aim()); box and knockback are authored for a
## sideways swing and turned to fit the aim.

var windup := 0.1
var active := 0.06
var recovery := 0.2
var box_offset := Vector2(26, 0)
var box_size := Vector2(30, 24)
var windup_squash := Vector2(1.15, 0.85)
var hit_squash := Vector2(0.85, 1.15)
var lunge := 0.0               ## forward velocity during the active frames
var keep_momentum := false     ## in the air, don't brake for the swing
var aim_dir := Vector2.RIGHT   ## this swing's 4-way direction
var _swung := false

const AIR_SWING_GRAVITY := 0.3


func _start() -> void:
	_swung = false
	aim_dir = aim()
	if not _gliding():
		player.velocity.x *= 0.3
	Juice.squash(player.visual, windup_squash, windup + 0.05)


func _update(delta: float) -> bool:
	if not _gliding():
		player.velocity.x = move_toward(player.velocity.x, 0.0, 2400.0 * delta)
	# Mid-air swings hang until the hit comes out (air combos).
	player.apply_gravity(delta, AIR_SWING_GRAVITY if t < windup + active and not player.is_on_floor() else 1.0)
	if t >= windup and t < windup + active:
		if not _swung:
			_swung = true
			if aim_dir.y == 0.0:
				player.velocity.x += lunge * aim_dir.x
			Juice.squash(player.visual, hit_squash, 0.12)
			_on_swing()
		hit(center() + orient(box_offset, aim_dir), orient_size(box_size, aim_dir), make_info())
		_after_hit_check()
	player.move_and_slide()
	return t >= windup + active + recovery


func _gliding() -> bool:
	return keep_momentum and not player.is_on_floor()


func make_info() -> DamageInfo:
	return DamageInfo.make(5.0, push(Vector2(200, -100), aim_dir), player)


## Where the swing lands, for effects.
func swing_point(offset: Vector2) -> Vector2:
	return center() + orient(offset, aim_dir)


func _on_swing() -> void:
	pass


func _after_hit_check() -> void:
	pass


## Recovery is cancellable on hit, never during the windup.
func cancellable() -> bool:
	return has_hit and t >= windup + active
