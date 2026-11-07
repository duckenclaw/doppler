class_name Ability
extends RefCounted
## Base class for every form move. A form's four slots each hold one Ability.
##
## Lifecycle: can_start() -> start() -> update(delta) every physics frame until it
## returns true -> finish(). Instant abilities (takes_control = false) do all
## their work in _start() and never enter the player's AbilityState.

var player: DopplerPlayer
var slot: StringName = &""
var display_name := "Ability"
var cooldown := 0.3
var cd_left := 0.0
var takes_control := true      ## false = fire-and-forget (Shot, Grenade, Rage...)
var damaging := true           ## breaks disguise and scales with attack speed
var t := 0.0                   ## seconds since start (attack-speed scaled)
var has_hit := false
var hit_list: Array = []


func setup(p: DopplerPlayer, slot_: StringName) -> void:
	player = p
	slot = slot_
	_configure()


## Override: set display_name, cooldown, takes_control, damaging...
func _configure() -> void:
	pass


func can_start() -> bool:
	return cd_left <= 0.0


func start() -> void:
	t = 0.0
	has_hit = false
	hit_list.clear()
	if damaging:
		player.break_disguise()
	_start()


func update(delta: float) -> bool:
	var d := delta * (player.attack_speed_mult if damaging else 1.0)
	t += d
	return _update(d)


func finish() -> void:
	cd_left = cooldown / (player.attack_speed_mult if damaging else 1.0)
	_end()


func cancel() -> void:
	cd_left = maxf(cd_left, cooldown * 0.5)
	_end()


func tick(delta: float) -> void:
	cd_left = maxf(cd_left - delta, 0.0)


## True once this move can be cancelled into another move (on hit-confirm).
func cancellable() -> bool:
	return has_hit


## Return true to parry an incoming hit (Stoneskin).
func try_parry(_info: DamageInfo) -> bool:
	return false


## True while the player should ignore damage.
func grants_invulnerability() -> bool:
	return false


func _start() -> void:
	pass


func _update(_delta: float) -> bool:
	return true


func _end() -> void:
	pass


# ---- helpers ---------------------------------------------------------------

func dir() -> int:
	return player.facing


## 8-way aim from input; falls back to facing.
func aim(default_dir: Vector2 = Vector2.ZERO) -> Vector2:
	var v := Vector2(Input.get_axis("left", "right"), 0.0)
	if Input.is_action_pressed("up"):
		v.y = -1.0
	elif Input.is_action_pressed("crouch"):
		v.y = 1.0
	if v == Vector2.ZERO:
		v = default_dir if default_dir != Vector2.ZERO else Vector2(player.facing, 0)
	return v.normalized()


## Center of the player's body in world space.
func center() -> Vector2:
	return player.body_center()


## Melee rectangle in front of the player (offset relative to body center).
func front(offset: Vector2) -> Vector2:
	return center() + Vector2(offset.x * player.facing, offset.y)


func hit(center_: Vector2, size: Vector2, info: DamageInfo) -> int:
	var n := player.attack(center_, size, info, hit_list)
	if n > 0:
		has_hit = true
	return n
