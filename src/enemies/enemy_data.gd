class_name EnemyData
extends Resource
## Tunables for an enemy archetype (Grunt, Spitter, Brute, Dummy).

@export var id: StringName = &"grunt"
@export var display_name := "Grunt"
@export var color := Color(0.85, 0.25, 0.25)
@export var size := Vector2(22, 22)
@export var max_health := 40.0
@export var move_speed := 70.0
@export var chase_speed := 110.0
@export var aggro_range := 260.0
@export var poise := 1.0                 ## knockback divisor (Brute > 1)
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
