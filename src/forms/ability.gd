class_name Ability
extends RefCounted
## Base class for every form move. A form's four slots each hold one Ability.
##
## Lifecycle: can_start() -> start() -> update(delta) every physics frame until it
## returns true -> finish(). Instant abilities (takes_control = false) do all
## their work in _start() and never enter the player's AbilityState.

var player: DopplerPlayer
var creature: FormData         ## the body this move belongs to
var slot: StringName = &""
var display_name := "Ability"
var cooldown := 0.3
var cd_left := 0.0
var takes_control := true      ## false = fire-and-forget (Shot, Grenade, Rage...)
var damaging := true           ## blows cover and scales with attack speed
var t := 0.0                   ## seconds since start (attack-speed scaled)
var has_hit := false
var hit_list: Array = []
## Air combat: starting a damaging move in the air cancels the fall, and one
## aimed up also pushes the player upward (see DopplerPlayer.air_move()).
var air_hang := true
var up_boost := 300.0          ## upward speed an up-aimed move gives in the air
var last_aim := Vector2.ZERO   ## the aim this move used (set by aim())


func setup(p: DopplerPlayer, slot_: StringName, creature_: FormData) -> void:
	player = p
	creature = creature_
	slot = slot_
	_configure()
	var given := creature.ability_names[DopplerPlayer.SLOTS.find(slot)]
	if given != "":
		display_name = given   # shared moves are named by the creature


## Override: set display_name, cooldown, takes_control, damaging...
func _configure() -> void:
	pass


func can_start() -> bool:
	return cd_left <= 0.0


func start() -> void:
	t = 0.0
	has_hit = false
	hit_list.clear()
	last_aim = Vector2.ZERO
	if damaging:
		player.blow_cover()
	var airborne := not player.is_on_floor()
	_start()
	if damaging and air_hang and airborne:
		player.air_move(up_boost if last_aim.y < 0.0 else 0.0)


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


## Return true to block an incoming hit outright (Guard's Shield).
func try_block(_info: DamageInfo) -> bool:
	return false


## True while the player should ignore damage.
func grants_invulnerability() -> bool:
	return false


## True while hits hurt but don't interrupt (Brute's windup).
func has_super_armor() -> bool:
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


## 4-way attack aim: strictly right, left, up or down, never diagonal.
## Horizontal input wins (the way you're moving), so Right+Up attacks right;
## Up or Down alone attacks vertically; no input attacks the way you face.
## Aiming sideways also turns the player that way.
func aim() -> Vector2:
	var h := Input.get_axis("left", "right")
	if absf(h) > 0.01:
		player.facing = 1 if h > 0.0 else -1
		last_aim = Vector2(player.facing, 0)
	elif Input.is_action_pressed("up"):
		last_aim = Vector2.UP
	elif Input.is_action_pressed("crouch"):
		last_aim = Vector2.DOWN
	else:
		last_aim = Vector2(player.facing, 0)
	return last_aim


## Free 8-way aim from input, for movement moves (Flight, Dash); falls back to
## `default_dir`, then to facing.
func aim8(default_dir: Vector2 = Vector2.ZERO) -> Vector2:
	var v := Vector2(Input.get_axis("left", "right"), 0.0)
	if Input.is_action_pressed("up"):
		v.y = -1.0
	elif Input.is_action_pressed("crouch"):
		v.y = 1.0
	if v == Vector2.ZERO:
		v = default_dir if default_dir != Vector2.ZERO else Vector2(player.facing, 0)
	last_aim = v.normalized()
	return last_aim


## Places a forward offset (x = forward, y = down) along a 4-way aim: mirrored
## by side for a sideways aim; for up/down only the forward part is kept.
static func orient(v: Vector2, a: Vector2) -> Vector2:
	if a.y == 0.0:
		return Vector2(v.x * signf(a.x), v.y)
	return Vector2(0.0, v.x * signf(a.y))


## A box authored for a sideways attack, turned to fit a 4-way aim.
static func orient_size(s: Vector2, a: Vector2) -> Vector2:
	return s if a.y == 0.0 else Vector2(s.y, s.x)


## Knockback authored for a sideways hit (x = away, y = lift, usually < 0),
## turned toward a 4-way aim. Up sends the target straight up; down spikes it.
func push(kb: Vector2, a: Vector2) -> Vector2:
	if a.y == 0.0:
		return Vector2(kb.x * signf(a.x), kb.y)
	var power := maxf(absf(kb.x), absf(kb.y))
	return Vector2(player.facing * power * 0.12, power * signf(a.y))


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
