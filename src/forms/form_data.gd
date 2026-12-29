class_name FormData
extends Resource
## A body Doppler can be: look, collision size, movement rules, one to four moves
## (ability scripts, each extends Ability) and what Disguise needs to copy it.
## The five forms use this directly; enemies extend it (EnemyData), so
## DopplerPlayer.become() takes any creature. Tune by editing the .tres.

@export var id: StringName = &"doppler"
@export var display_name := "Doppler"
@export var temperament := ""
@export var color := Color(0.92, 0.92, 0.95)
@export var size := Vector2(20, 20)
@export var poise := 1.0                 ## knockback divisor (Brute > 1)

@export_group("Ground")
@export var can_walk := true
@export var move_speed := 200.0
@export var ground_accel := 2200.0
@export var ground_friction := 2400.0
@export var trot_speed := 0.0            ## speed where a run starts to build up; 0 = no run-up (Wolf)
@export var run_accel := 0.0             ## acceleration from trot to full speed
@export var heavy := false               ## slow screen-shaking steps + crush landing
@export var step_interval := 0.45
@export var crush_min_speed := 380.0     ## fall speed needed for a crush landing
@export var crush_damage := 16.0

@export_group("Jump")
@export var can_jump := true
@export var jump_velocity := -460.0
@export var jump_horizontal := 0.0       ## horizontal kick added on jump (Froggy)
@export var jump_momentum := 0.0         ## jump speed as a multiple of the run-up; 0 = off (Wolf's lunge)
@export var variable_jump := true
@export var jump_cut := 0.45
@export var air_jumps := 0
@export var coyote_time := 0.1

@export_group("Air")
@export var air_speed := 200.0
@export var air_accel := 1400.0
@export var air_drag := 300.0            ## horizontal decel in air with no input
@export var gravity_scale := 1.0
@export var apex_gravity_scale := 1.0    ## gravity multiplier near the jump apex
@export var apex_threshold := 90.0       ## |vy| below which apex gravity applies
@export var max_fall := 800.0
@export var can_fly := false             ## steers freely with air_speed / air_accel; pair with gravity_scale 0
@export var can_float := false           ## hold jump while falling to slow descent
@export var float_fall_speed := 70.0
@export var can_wall_grab := false
@export var headspike := false

@export_group("Abilities")
@export var primary: Script
@export var secondary: Script
@export var special: Script
@export var evasion: Script
@export var ability_names := PackedStringArray(["", "", "", ""])

@export_group("Disguise")
## Creatures of this group ignore Doppler in this body. Empty fools no one.
@export var disguise_group: StringName = &""
@export var disguise_duration := 0.0     ## seconds a copy lasts; 0 = no limit (only bosses set one)
@export var disguise_cooldown := 30.0    ## Disguise's cooldown after leaving a copy


## Ground speed when Doppler wears this body.
func run_speed() -> float:
	return move_speed


## Ground acceleration at `speed` toward where the body is heading.
func accel_at(speed: float) -> float:
	return run_accel if trot_speed > 0.0 and speed >= trot_speed else ground_accel


## Disguise can only copy creatures that have something to use.
func has_moves() -> bool:
	return primary != null or secondary != null or special != null or evasion != null
