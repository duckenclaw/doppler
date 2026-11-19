extends "res://src/forms/abilities/bash.gd"
## Golem · Secondary · Throw: near an enemy, object, trap or projectile, hold to
## slow time and pick a direction on the same 8-way wheel as Froggy's Bash;
## release to hurl the target that way. Golem himself stays put.

const THROW_SPEED := 760.0
const THROW_DAMAGE := 14.0


func _configure() -> void:
	display_name = "Throw"
	cooldown = 0.35
	damaging = true
	air_hang = false
	range_ = 90.0
	none_text = "nothing to throw"


func _initial_dir() -> Vector2:
	return Vector2(player.facing, 0)


func _launch() -> void:
	if _dir.x != 0.0:
		player.facing = int(signf(_dir.x))
	if _target is Enemy:
		var info := DamageInfo.make(THROW_DAMAGE * player.damage_mult, _dir * THROW_SPEED, player, 0.1, 0.45)
		info.launch = true
		info.terrain_bonus = 2.0
		info.stun = 0.5
		Combat.deal(_target, info)
		has_hit = true
	elif _target.has_method("bash_push"):
		_target.bash_push(_dir, player)
	elif _target is RigidBody2D:
		var rb := _target as RigidBody2D
		rb.freeze = false
		rb.linear_velocity = _dir * THROW_SPEED
		if rb.has_method("thrown"):
			rb.thrown(player)
	Juice.shake(0.35)
	Juice.hitstop(0.06)
	Juice.ring(player, center(), 46.0, Color(0.85, 0.75, 0.6), 0.25)
	Juice.squash(player.visual, Vector2(1.3, 0.75), 0.2)


func _update(delta: float) -> bool:
	if _released:
		player.velocity.x = move_toward(player.velocity.x, 0.0, 2400.0 * delta)
		player.apply_gravity(delta)
		player.move_and_slide()
		return t >= 0.2
	return super(delta)


## Golem has Stoneskin for defence; the throw wheel itself gives no i-frames.
func grants_invulnerability() -> bool:
	return false
