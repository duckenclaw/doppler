class_name EnemyData
extends FormData
## An enemy archetype (Grunt, Spitter, Brute, Dummy): a creature body plus the
## numbers its AI and attack use. `move_speed` is the patrol speed. The attack
## numbers also drive the move Doppler gets when copying it (swing.gd, spit.gd).

@export var max_health := 40.0
@export var chase_speed := 110.0
@export var aggro_range := 260.0
@export var contact_damage := 0.0

@export_group("Attack")
@export var attack_damage := 10.0
@export var attack_range := 34.0         ## distance at which it starts an attack
@export var attack_windup := 0.45        ## telegraph time
@export var attack_recovery := 0.5
@export var attack_cooldown := 1.0
@export var attack_knockback := Vector2(240, -160)
@export var attack_size := Vector2(30, 24)
@export var super_armor_windup := false  ## true = hits don't interrupt the windup
@export var ranged := false
@export var keep_distance := 0.0         ## ranged: preferred distance to the player
@export var projectile_speed := 320.0
@export_group("")

@export var dummy := false               ## infinite health, never moves or attacks


## Doppler moves at the speed this enemy chases with.
func run_speed() -> float:
	return chase_speed


## The melee hit, shared by the enemy's AI and Doppler's copy of the move.
func make_swing(source: Node, knockback: Vector2) -> DamageInfo:
	var info := DamageInfo.make(attack_damage, knockback, source, 0.06, 0.25)
	info.stun = 0.3
	return info


## The projectile, shared the same way. The caller places and adds it.
func make_spit(source: Node, dir: Vector2) -> Projectile:
	return Projectile.create(source.team, source, dir * projectile_speed, attack_damage,
			Color(1, 0.5, 0.2), Vector2(8, 8))
