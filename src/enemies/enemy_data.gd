class_name EnemyData
extends FormData
## An enemy archetype (Grunt, Spitter, Brute, Dummy): a creature body plus the
## numbers its AI and attack use. `move_speed` is the patrol speed. The attack
## numbers also drive the move Doppler gets when copying it (swing.gd, spit.gd).

@export var max_health := 40.0
@export var chase_speed := 110.0
@export var aggro_range := 260.0
@export var contact_damage := 0.0
@export var max_drop := 260.0            ## highest ledge it walks off when following a path

@export_group("Attack")
@export var attack_damage := 10.0
@export var attack_range := 34.0         ## distance at which it starts an attack
@export var attack_windup := 0.45        ## telegraph time
@export var attack_recovery := 0.5
@export var attack_cooldown := 1.0
@export_range(0.1, 5.0, 0.05, "or_greater") var attack_frequency := 1.0  ## 2 = attacks twice as often; Doppler's copy ignores it
@export_range(0.0, 0.9, 0.05) var attack_randomness := 0.0  ## 0.2 = each wait is up to 20% shorter or longer
@export var attack_knockback := Vector2(240, -160)
@export var attack_size := Vector2(30, 24)
@export var super_armor_windup := false  ## true = hits don't interrupt the windup
@export var ranged := false
@export var keep_distance := 0.0         ## ranged: preferred distance to the player
@export var projectile_speed := 320.0
@export var projectile_size := Vector2(8, 8)
@export var projectile_color := Color(1, 0.5, 0.2)
@export var air_attack_mult := 1.0       ## damage and knockback of attacks made in the air
@export var lunge_range := 0.0           ## leaps at the player from this far (needs can_jump); 0 = never

@export_group("Charge")
@export var run_damage_mult := 1.0       ## melee damage at full run, growing from trot_speed
@export var charge_range := 0.0          ## charges when the player is at least this far; 0 = never
@export_range(0.0, 1.0, 0.05) var charge_chance := 0.0  ## chance to run off for a charge after an attack

@export_group("Tackle")
@export var tackle_damage := 0.0         ## 0 = no tackle
@export var tackle_speed := 0.0

@export_group("Shield")
@export var shield_time := 0.0           ## seconds the shield stays up; 0 = no shield
@export var shield_stun := 1.0           ## how long it stuns whoever hits it
@export var shield_iframes := 0.6        ## invulnerability after it breaks
@export var shield_cooldown := 2.0
@export_range(0.0, 1.0, 0.05) var double_block_chance := 0.0  ## chance to raise the shield that only the second hit breaks
@export_group("")

@export var neutral := false             ## leaves the player alone until hit

@export var dummy := false               ## infinite health, never moves or attacks


## Doppler moves at the speed this enemy chases with.
func run_speed() -> float:
	return chase_speed


## The melee hit, shared by the enemy's AI and Doppler's copy of the move.
func make_swing(source: Node, knockback: Vector2, power := 1.0, run_power := 1.0) -> DamageInfo:
	var info := DamageInfo.make(attack_damage * power * run_power, knockback * power, source, 0.06, 0.25)
	info.stun = 0.3
	return info


## The projectile, shared the same way. The caller places and adds it.
func make_spit(source: Node, dir: Vector2) -> Projectile:
	return Projectile.create(source.team, source, dir * projectile_speed, attack_damage,
			projectile_color, projectile_size)


func attack_power(airborne: bool) -> float:
	return air_attack_mult if airborne else 1.0


## Damage bonus for attacking out of a run at `speed`.
func run_power(speed: float) -> float:
	if trot_speed <= 0.0:
		return 1.0
	return lerpf(1.0, run_damage_mult, clampf(inverse_lerp(trot_speed, chase_speed, speed), 0.0, 1.0))


## Time to wait before attacking again.
func next_cooldown(rate := 1.0) -> float:
	var wait := attack_cooldown * randf_range(1.0 - attack_randomness, 1.0 + attack_randomness)
	return wait / maxf(attack_frequency * rate, 0.05)


## Someone hit the raised shield: stun them and show it. Shared by the enemy and
## Doppler's copy; each grants its own i-frames.
func break_shield(holder: Node2D, center: Vector2, info: DamageInfo) -> void:
	# A body flung into the shield isn't an attack by whoever flung it.
	if is_instance_valid(info.source) and info.source.has_method("stun") and not info.tags.has("bowl"):
		info.source.stun(shield_stun)
	Juice.hitstop(0.08)
	Juice.shake(0.3)
	Juice.ring(holder, center, 40.0, Color(0.8, 0.9, 1.0), 0.25)
	Juice.burst(holder, center, Color(0.8, 0.9, 1.0), 14, 200.0, 4.0)


func make_shield_rect() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.8, 0.9, 1.0)
	r.size = Vector2(5, size.y + 4)
	return r


## Shield position relative to the feet.
func shield_position(facing: int) -> Vector2:
	return Vector2(facing * (size.x * 0.5 + 4.0) - 2.5, -size.y - 2.0)
