class_name FormData
extends Resource
## One of Doppler's forms: look, collision size, movement rules and the four
## ability scripts (each extends Ability). Tune forms by editing their .tres.

@export var id: StringName = &"doppler"
@export var display_name := "Doppler"
@export var temperament := ""
@export var color := Color(0.92, 0.92, 0.95)
@export var size := Vector2(20, 20)

@export_group("Ground")
@export var can_walk := true
@export var move_speed := 200.0
@export var ground_accel := 2200.0
@export var ground_friction := 2400.0
@export var heavy := false               ## slow screen-shaking steps + crush landing
@export var step_interval := 0.45
@export var crush_min_speed := 380.0     ## fall speed needed for a crush landing
@export var crush_damage := 16.0

@export_group("Jump")
@export var can_jump := true
@export var jump_velocity := -460.0
@export var jump_horizontal := 0.0       ## horizontal kick added on jump (Froggy)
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
