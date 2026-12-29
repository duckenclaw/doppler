class_name Enemy
extends CharacterBody2D
## Greybox enemy: coloured square with Health, a small enum-state AI
## (patrol/chase/attack, plus lunge, charge, shield and flight), A* pathfinding
## through NavGraph, knockback, Launched terrain-impact damage, Stun and Sticky
## statuses. Built entirely in code from an EnemyData resource so the
## spawner can create any archetype.

signal died(enemy: Enemy)

enum S { PATROL, CHASE, WINDUP, RECOVER, LUNGE, RETREAT, CHARGE, SHIELD, STUNNED, LAUNCHED, DEAD }

const GRAVITY := 1500.0
const LAUNCH_SPEED := 260.0          ## knockback above this enters Launched
const IMPACT_MIN := 320.0            ## normal impact speed for terrain damage
const IMPACT_FACTOR := 0.045         ## damage per px/s above IMPACT_MIN
const BOUNCE := 0.45
const STICKY_TERRAIN_MULT := 1.5
## Juggling: a hit carrying `lift` on an airborne enemy resets its fall and
## sends it up (grounded enemies just take the hit's normal knockback).
## Every further hit before it lands lifts it a bit higher, so long air combos
## keep working; sideways push is damped mid-air so it stays in reach.
const JUGGLE_STEP := 40.0            ## extra lift per airborne hit
const JUGGLE_MAX_STEPS := 8
const JUGGLE_H_DAMP := 0.35          ## sideways knockback kept on an airborne lift hit
const JUGGLE_GRAVITY := 0.5          ## gravity scale while being juggled (hang time)

const CALM_AFTER := 6.0              ## seconds without seeing the player until a neutral forgets
const REPATH := 0.3                  ## seconds between path updates
const MELEE_LEVEL := 60.0            ## height difference still worth a melee attack
const RETREAT_TIME := 2.5            ## longest run-off before a charge
const CHARGE_TIME := 4.0             ## gives up a charge that never gets close
const FIRST_BLOCK_IFRAMES := 0.25    ## one swing can't take both blocks of a double shield
const DEFLECT_PUSH := 260.0
const SHIELD_COLOR := Color(0.8, 0.9, 1.0)
const DOUBLE_SHIELD_COLOR := Color(1.0, 0.8, 0.3)
const FLY_DASH_SPEED := 640.0        ## same dash as Birdie's
const FLY_DASH_TIME := 0.15
const FLY_DASH_RANGE := 130.0
const FLY_ROAM := 100.0              ## how far a flier drifts from home
const FLY_BRAKE := 700.0             ## slows a flier that was hit, since nothing lands it

@export var data: EnemyData

var route: Array[Dictionary] = []    ## patrol stops, [{pos, wait}]; see PlacedEnemy
var ping_pong := false               ## walk the route back and forth instead of looping
var attack_rate := 1.0               ## this enemy's own attack frequency

var team: StringName = &"enemy"
var state: S = S.PATROL
var facing := -1
var visual: Node2D
var body_rect: ColorRect
var health: Health

var _state_time := 0.0
var _stun := 0.0
var _attack_cd := 0.0
var _anger := 0.0                    ## a neutral creature fights while this is above 0
var _lunging := false                ## the current windup ends in a leap
var _tackle_next := false            ## creatures with a tackle alternate it with the bite
var _shield_cd := 0.0
var _blocks_left := 1                ## hits the raised shield still takes
var _double_block := false
var _run_speed := 0.0                ## run-up behind the current attack
var _path: Array[Dictionary] = []    ## steps left, see NavGraph.path()
var _path_found := false
var _repath := 0.0
var _path_jump := false              ## in the air on a jump the path asked for
var _route_i := 0
var _route_dir := 1
var _route_snapped := false
var _wait_left := 0.0
var _iframes := 0.0
var _shield: ColorRect
var _home := Vector2.INF             ## where a flier hovers
var _dash_left := 0.0
var _terrain_bonus := 1.0
var _last_attacker: Node = null
var _bowled: Array = []              ## enemies already hit during this launch
var _sticky := 0.0
var _links: Array = []               ## sticky-linked enemies
var _sticky_overlay: ColorRect
var _hp_bar: ColorRect
var _hp_back: ColorRect
var _dps_label: Label
var _dps_log: Array = []             ## [time, amount] for the training dummy
var juggle_count := 0                ## airborne lift hits since last landing
var _juggled := false                ## lifted and not landed yet -> floatier fall


static func create(d: EnemyData) -> Enemy:
	var e := Enemy.new()
	e.data = d
	return e


func _ready() -> void:
	if data == null:
		data = load("res://src/enemies/grunt.tres")
	add_to_group("enemies")
	collision_layer = Combat.L_ENEMY
	collision_mask = Combat.SOLID
	floor_snap_length = 4.0

	var shape := RectangleShape2D.new()
	shape.size = data.size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2(0, -data.size.y * 0.5)
	add_child(cs)

	visual = Node2D.new()
	add_child(visual)
	body_rect = ColorRect.new()
	body_rect.color = data.color
	body_rect.size = data.size
	body_rect.position = Vector2(-data.size.x * 0.5, -data.size.y)
	visual.add_child(body_rect)
	var eye := ColorRect.new()
	eye.color = Color(1, 1, 1)
	eye.size = Vector2(4, 4)
	eye.position = Vector2(data.size.x * 0.5 - 7, 4)
	eye.name = "Eye"
	body_rect.add_child(eye)
	_sticky_overlay = ColorRect.new()
	_sticky_overlay.color = Color(0.4, 1.0, 0.3, 0.45)
	_sticky_overlay.size = data.size
	_sticky_overlay.visible = false
	body_rect.add_child(_sticky_overlay)

	_hp_back = ColorRect.new()
	_hp_back.color = Color(0, 0, 0, 0.6)
	_hp_back.size = Vector2(data.size.x + 4, 3)
	_hp_back.position = Vector2(-data.size.x * 0.5 - 2, -data.size.y - 8)
	add_child(_hp_back)
	_hp_bar = ColorRect.new()
	_hp_bar.color = Color(1, 0.3, 0.3)
	_hp_bar.size = _hp_back.size
	_hp_back.add_child(_hp_bar)
	_hp_back.visible = false

	health = Health.new()
	health.max_health = data.max_health
	health.current_health = data.max_health
	add_child(health)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)

	if data.shield_time > 0.0:
		_shield = data.make_shield_rect()
		_shield.visible = false
		visual.add_child(_shield)

	if data.dummy:
		_dps_label = Label.new()
		_dps_label.add_theme_font_size_override("font_size", 10)
		_dps_label.position = Vector2(-30, -data.size.y - 26)
		add_child(_dps_label)


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	_state_time += delta
	_attack_cd -= delta
	_shield_cd -= delta
	_iframes -= delta
	if state == S.PATROL:
		_anger -= delta
	if _shield:
		_shield.visible = state == S.SHIELD
		_shield.position = data.shield_position(facing)
	_tick_sticky(delta)

	match state:
		S.PATROL when data.can_fly: _hover(delta)
		S.CHASE when data.can_fly: _flee(delta)
		S.PATROL: _patrol(delta)
		S.CHASE: _chase(delta)
		S.LUNGE: _lunge()
		S.RETREAT: _retreat(delta)
		S.CHARGE: _charge(delta)
		S.SHIELD: _hold_shield(delta)
		S.WINDUP: _windup(delta)
		S.RECOVER: _recover(delta)
		S.STUNNED: _stunned(delta)
		S.LAUNCHED: pass
	if state == S.LAUNCHED:
		_launched(delta)
		return

	velocity.y = minf(velocity.y + GRAVITY * _gravity_scale() * delta, 900.0)
	move_and_slide()
	if is_on_floor() and velocity.y >= 0.0:
		_land_juggle()
	if data.contact_damage > 0.0 and state in [S.PATROL, S.CHASE]:
		_contact_damage()
	_update_facing_visual()
	if data.dummy and _dps_label:
		_update_dps()


## What Doppler becomes by copying this enemy.
func creature() -> FormData:
	return data


# ---- AI --------------------------------------------------------------------

func _player() -> Node2D:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null or (p.has_method("is_dead") and p.is_dead()):
		return null
	return p


func _player_visible() -> Node2D:
	if data.neutral and _anger <= 0.0:
		return null
	var p := _player()
	if p == null:
		return null
	if p.has_method("ignored_by") and p.ignored_by(self):
		return null
	if global_position.distance_to(p.global_position) > data.aggro_range:
		return null
	return p


func _set_state(s: S) -> void:
	state = s
	_state_time = 0.0
	_path.clear()
	_repath = 0.0
	_path_jump = false


func _patrol(delta: float) -> void:
	if data.dummy:
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
		return
	if _player_visible():
		_set_state(S.CHASE)
		return
	if not route.is_empty():
		_follow_route(delta)
		return
	if is_on_wall() or (is_on_floor() and not _ground_ahead()):
		facing = -facing
	velocity.x = move_toward(velocity.x, facing * data.move_speed, 600.0 * delta)


func _chase(delta: float) -> void:
	var p := _player_visible()
	if p == null:
		_set_state(S.PATROL)
		return
	var to := p.global_position - global_position
	var dist := absf(to.x)
	var level := absf(to.y) < (120.0 if data.ranged else MELEE_LEVEL)
	var clear := level and (not data.ranged or _sees(p))
	if is_on_floor() and _attack_cd <= 0.0:
		if clear and dist <= (data.keep_distance * 1.3 if data.ranged else data.attack_range):
			_face(to.x)
			_start_windup()
			return
		if level and data.charge_range > 0.0 and dist >= data.charge_range:
			_set_state(S.CHARGE)
			return
		if level and data.can_jump and dist > data.attack_range and dist <= data.lunge_range:
			_face(to.x)
			_start_windup(true)
			return
	if clear and dist < (data.keep_distance if data.ranged else data.attack_range * 0.8):
		_face(to.x)
		var back_off := data.ranged and dist < data.keep_distance * 0.7 and _ground_ahead(-facing)
		_run(-facing * data.chase_speed if back_off else 0.0, delta)
	else:
		_go_to(p.global_position, data.chase_speed, delta, true)


## Run off to get room for a charge.
func _retreat(delta: float) -> void:
	var p := _player_visible()
	if p == null:
		_set_state(S.PATROL)
		return
	var dx := p.global_position.x - global_position.x
	_face(-dx)
	_run(facing * data.chase_speed, delta)
	var cornered := is_on_wall() or not _ground_ahead()
	if absf(dx) >= data.charge_range or cornered or _state_time >= RETREAT_TIME:
		_set_state(S.CHARGE if absf(dx) > data.lunge_range else S.CHASE)


## Sprint at the player and end it in a lunging bite.
func _charge(delta: float) -> void:
	var p := _player_visible()
	if p == null:
		_set_state(S.PATROL)
		return
	var to := p.global_position - global_position
	if is_on_floor() and absf(to.x) <= data.lunge_range and absf(to.y) < MELEE_LEVEL:
		_face(to.x)
		_tackle_next = false
		_start_windup(true)
	elif _state_time >= CHARGE_TIME:
		_set_state(S.CHASE)
	else:
		_go_to(p.global_position, data.chase_speed, delta, true)


func _sees(p: Node2D) -> bool:
	return Combat.ray(self, global_position + Vector2(0, -data.size.y * 0.5), p.global_position + Vector2(0, -10), Combat.SOLID).is_empty()


func _face(dx: float) -> void:
	if absf(dx) > 2.0:
		facing = 1 if dx > 0.0 else -1


## Change speed on the ground. Creatures with a run-up build it slowly past a
## trot; braking and turning are quick for everyone.
func _run(want: float, delta: float) -> void:
	var accel := 900.0
	if data.trot_speed > 0.0 and velocity.x * want >= 0.0 and absf(want) > absf(velocity.x):
		accel = data.accel_at(absf(velocity.x))
	velocity.x = move_toward(velocity.x, want, accel * delta)


# ---- Pathfinding -----------------------------------------------------------

## Follow an A* path to `goal`. Returns false if there is no way there; with
## `partial` it gets as close as it can instead.
func _go_to(goal: Vector2, speed: float, delta: float, partial := false) -> bool:
	if not is_on_floor():
		if not _path_jump and not _path.is_empty():   # dropping off a ledge
			_run(_direction_to(_path[0].pos.x) * speed, delta)
		return true
	_path_jump = false
	_repath -= delta
	if _repath <= 0.0:
		_repath = REPATH
		_path = NavGraph.of(self).path(data, global_position, goal, partial)
		_path_found = not _path.is_empty()
		# Don't walk back to the first point when already between it and the next,
		# or at the very edge of a drop.
		if _path.size() > 1 and _path[1].jump == Vector2.ZERO:
			var ahead: float = _path[1].pos.x - _path[0].pos.x
			if (global_position.x - _path[0].pos.x) * ahead > 0.0:
				_path.pop_front()
	while not _path.is_empty() and absf(_path[0].pos.x - global_position.x) < 8.0 and absf(_path[0].pos.y - global_position.y) < 12.0:
		_path.pop_front()
		if not _path.is_empty() and _path[0].jump != Vector2.ZERO:
			velocity = _path[0].jump
			_face(velocity.x)
			_path_jump = true
			Juice.squash(visual, Vector2(0.8, 1.25), 0.15)
			return true
	var x := goal.x
	var dropping := false
	if not _path.is_empty():
		x = _path[0].pos.x
		dropping = _path[0].pos.y > global_position.y + 12.0
	elif absf(goal.y - global_position.y) > MELEE_LEVEL:
		x = global_position.x   # as close as the path gets
	var dir := _direction_to(x)
	_face(dir * 10.0)
	if dir != 0 and not dropping and not _ground_ahead(dir):
		dir = 0
	_run(dir * speed, delta)
	return _path_found


func _direction_to(x: float) -> int:
	var dx := x - global_position.x
	return 0 if absf(dx) < 4.0 else (1 if dx > 0.0 else -1)


func _follow_route(delta: float) -> void:
	_snap_route()
	if _wait_left > 0.0:
		_wait_left -= delta
		_run(0.0, delta)
		if _wait_left <= 0.0:
			_next_waypoint()
		return
	var stop: Dictionary = route[_route_i]
	var to: Vector2 = stop.pos - global_position
	if is_on_floor() and absf(to.x) < 10.0 and absf(to.y) < 30.0:
		_run(0.0, delta)
		_wait_left = stop.wait
		if _wait_left <= 0.0:
			_next_waypoint()
	elif not _go_to(stop.pos, data.move_speed, delta):
		_wait_left = 0.5   # can't get there: skip it


func _next_waypoint() -> void:
	_repath = 0.0
	if route.size() < 2:
		return
	if ping_pong and (_route_i + _route_dir < 0 or _route_i + _route_dir >= route.size()):
		_route_dir = -_route_dir
	_route_i = posmod(_route_i + _route_dir, route.size())


## Markers don't have to sit exactly on the floor.
func _snap_route() -> void:
	if _route_snapped:
		return
	_route_snapped = true
	for stop in route:
		var pos: Vector2 = stop.pos + Vector2(0, -4)
		var hit := Combat.ray(self, pos, pos + Vector2(0, 2000), Combat.SOLID)
		if not hit.is_empty():
			stop.pos = hit.position


# ---- Attacks ---------------------------------------------------------------

func _start_windup(lunge := false) -> void:
	_set_state(S.WINDUP)
	_lunging = lunge
	_run_speed = absf(velocity.x)
	if not _running_start():
		velocity.x = 0.0
	# Telegraph: orange tint + anticipation squash.
	body_rect.self_modulate = Color(1.8, 1.1, 0.4)
	Juice.squash(visual, Vector2(1.2, 0.8), data.attack_windup)


## A lunge out of a run doesn't stop to wind up.
func _running_start() -> bool:
	return _lunging and data.trot_speed > 0.0 and _run_speed > data.trot_speed


func _windup(delta: float) -> void:
	if _running_start():
		_run(facing * data.chase_speed, delta)
		_run_speed = absf(velocity.x)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if _state_time >= data.attack_windup:
		body_rect.self_modulate = Color.WHITE
		if _lunging:
			# Aim the leap to come down on the player, up to a full-speed lunge.
			var p := _player_visible()
			var air_time := 2.0 * absf(data.jump_velocity) / (GRAVITY * data.gravity_scale)
			var speed := data.chase_speed * data.jump_momentum
			if p:
				speed = minf(speed, absf(p.global_position.x - global_position.x) / air_time)
			velocity = Vector2(facing * speed, data.jump_velocity)
			Juice.squash(visual, Vector2(1.35, 0.7), 0.2)
			_set_state(S.LUNGE)
			return
		_do_attack()
		_attack_cd = data.next_cooldown(attack_rate)
		_set_state(S.RECOVER)


## Mid-leap: attack as soon as the player is in reach.
func _lunge() -> void:
	var landed := is_on_floor() and _state_time > 0.1
	if landed or not Combat.query_rect(self, _attack_center(), data.attack_size, Combat.L_PLAYER).is_empty():
		if not landed:
			_do_attack()
		_attack_cd = data.next_cooldown(attack_rate)
		_set_state(S.RECOVER)


## Sometimes a double shield, shown in gold: the first hit only turns it into a
## normal one, the second is deflected and stuns.
func _raise_shield() -> void:
	_double_block = randf() < data.double_block_chance
	_blocks_left = 2 if _double_block else 1
	_shield.color = DOUBLE_SHIELD_COLOR if _double_block else SHIELD_COLOR
	_set_state(S.SHIELD)


func _take_shield_hit(info: DamageInfo) -> int:
	var center := global_position + Vector2(0, -data.size.y * 0.5)
	_blocks_left -= 1
	if _blocks_left > 0:
		_iframes = FIRST_BLOCK_IFRAMES
		_state_time = 0.0   # stays up for the second hit
		_shield.color = SHIELD_COLOR
		Juice.shake(0.15)
		Juice.burst(self, center, DOUBLE_SHIELD_COLOR, 8, 140.0, 3.0)
		return Combat.Result.BLOCKED
	data.break_shield(self, center, info)
	_iframes = data.shield_iframes
	_shield_cd = data.shield_cooldown
	Juice.blink(visual, data.shield_iframes)
	_set_state(S.CHASE)
	if not _double_block:
		return Combat.Result.BLOCKED
	if info.source is CharacterBody2D and not info.tags.has("bowl"):
		info.source.velocity = Vector2(Combat.side(self, info.source, facing) * DEFLECT_PUSH, -120.0)
	return Combat.Result.PARRIED   # projectiles fly back


func _hold_shield(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if _state_time >= data.shield_time:
		_shield_cd = data.shield_cooldown
		_set_state(S.CHASE)


# Fliers have no attack: they hover, and dash away from whoever hurt them.

func _hover(delta: float) -> void:
	if _home == Vector2.INF:
		_home = global_position
	if _player_visible():
		_set_state(S.CHASE)
		return
	if not route.is_empty():
		_fly_route(delta)
		return
	var from_home := global_position - _home
	if is_on_wall() or absf(from_home.x) > FLY_ROAM:
		facing = -signi(int(from_home.x)) if absf(from_home.x) > 1.0 else -facing
	var want := Vector2(facing * data.move_speed, clampf(-from_home.y, -40.0, 40.0) + sin(_state_time * 2.0) * 15.0)
	velocity = velocity.move_toward(want, data.air_accel * delta)


## Fliers go straight from stop to stop.
func _fly_route(delta: float) -> void:
	var to: Vector2 = route[_route_i].pos - global_position
	if _wait_left > 0.0:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_next_waypoint()
	elif to.length() < 10.0:
		_wait_left = maxf(route[_route_i].wait, 0.01)
	_face(to.x)
	velocity = velocity.move_toward(to.limit_length(data.move_speed), data.air_accel * delta)


func _flee(delta: float) -> void:
	if _dash_left > 0.0:
		_dash_left -= delta
		if _dash_left <= 0.0:
			velocity *= 0.45
		return
	var p := _player_visible()
	if p == null:
		_home = global_position
		_set_state(S.PATROL)
		return
	var away := (global_position - p.global_position).normalized()
	away.y = -absf(away.y)   # never into the ground
	facing = 1 if away.x >= 0.0 else -1
	if _attack_cd <= 0.0 and global_position.distance_to(p.global_position) < FLY_DASH_RANGE:
		_attack_cd = data.next_cooldown(attack_rate)
		_dash_left = FLY_DASH_TIME
		velocity = away * FLY_DASH_SPEED
		Juice.squash(visual, Vector2(1.4, 0.7), 0.15)
		return
	velocity = velocity.move_toward(away * data.chase_speed, data.air_accel * delta)


func _attack_center() -> Vector2:
	return global_position + Vector2(facing * (data.size.x * 0.5 + data.attack_size.x * 0.5), -data.size.y * 0.5)


func _do_attack() -> void:
	if data.ranged:
		var p := _player()
		var dir := Vector2(facing, 0)
		if p:
			dir = (p.global_position + Vector2(0, -10) - (global_position + Vector2(0, -data.size.y * 0.5))).normalized()
		var proj := data.make_spit(self, dir)
		proj.global_position = global_position + Vector2(facing * data.size.x * 0.5, -data.size.y * 0.5)
		get_parent().add_child(proj)
		Juice.squash(visual, Vector2(0.8, 1.2), 0.15)
		return
	var power := data.attack_power(not is_on_floor())
	var tackle := data.tackle_damage > 0.0 and _tackle_next
	_tackle_next = not _tackle_next
	Juice.squash(visual, Vector2(1.3, 0.85), 0.15)
	for body in Combat.query_rect(self, _attack_center(), data.attack_size, Combat.L_PLAYER):
		if tackle:
			Combat.deal(body, DamageInfo.make(data.tackle_damage * power, Vector2(facing, -0.4) * data.tackle_speed * power, self, 0.08, 0.3))
			continue
		Combat.deal(body, data.make_swing(self, Vector2(data.attack_knockback.x * facing, data.attack_knockback.y), power, data.run_power(_run_speed)))


func _recover(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if _state_time >= data.attack_recovery:
		if data.shield_time > 0.0 and _shield_cd <= 0.0:
			_raise_shield()
		elif data.charge_range > 0.0 and randf() < data.charge_chance:
			_set_state(S.RETREAT)
		else:
			_set_state(S.CHASE)


func _stunned(delta: float) -> void:
	_stun -= delta
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	if data.can_fly:
		velocity.y = move_toward(velocity.y, 0.0, FLY_BRAKE * delta)
	if _stun <= 0.0 and (is_on_floor() or data.can_fly):
		_set_state(S.CHASE if not data.dummy else S.PATROL)


func _contact_damage() -> void:
	for body in Combat.query_rect(self, global_position + Vector2(0, -data.size.y * 0.5), data.size, Combat.L_PLAYER):
		var info := DamageInfo.make(data.contact_damage, Vector2(Combat.side(self, body) * 200, -150), self, 0.04, 0.15)
		info.team = team
		Combat.deal(body, info)


func _ground_ahead(dir: int = 0) -> bool:
	if dir == 0:
		dir = facing
	var from := global_position + Vector2(dir * (data.size.x * 0.5 + 4), -4)
	return not Combat.ray(self, from, from + Vector2(0, 24), Combat.SOLID).is_empty()


# ---- Launched / terrain impact ---------------------------------------------

func _gravity_scale() -> float:
	return data.gravity_scale * (JUGGLE_GRAVITY if _juggled else 1.0)


func _land_juggle() -> void:
	juggle_count = 0
	_juggled = false


func _launched(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * _gravity_scale() * delta, 1100.0)
	var v_before := velocity
	move_and_slide()

	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var n := col.get_normal()
		var impact := -v_before.dot(n)
		if impact > IMPACT_MIN:
			_terrain_impact(impact, col.get_position(), n)
			velocity = v_before.bounce(n) * BOUNCE
			v_before = velocity
			if col.get_collider() and col.get_collider().has_method("receive_hit") and impact > 500.0:
				var bi := DamageInfo.make(10.0, -n * 100.0, _last_attacker, 0.0, 0.0)
				bi.breaks_blocks = true
				col.get_collider().receive_hit(bi)

	_bowl()

	# Settle: on the floor and slow -> short stun. Fliers brake in the air.
	if data.can_fly:
		velocity = velocity.move_toward(Vector2.ZERO, FLY_BRAKE * delta)
	if data.can_fly and velocity.length() < 60.0:
		_land_juggle()
		_terrain_bonus = 1.0
		_bowled.clear()
		_set_state(S.STUNNED)
	elif is_on_floor() and absf(velocity.x) < 140.0 and velocity.y >= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
		_land_juggle()
		if absf(velocity.x) < 20.0:
			_terrain_bonus = 1.0
			_bowled.clear()
			_stun = maxf(_stun, 0.25)
			_set_state(S.STUNNED)
	elif is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	visual.rotation = lerp_angle(visual.rotation, clampf(velocity.x * 0.002, -0.6, 0.6), 0.3)
	if state != S.LAUNCHED:
		visual.rotation = 0.0


func _terrain_impact(impact: float, pos: Vector2, normal: Vector2) -> void:
	var mult := _terrain_bonus * (STICKY_TERRAIN_MULT if _sticky > 0.0 else 1.0)
	var dmg := (4.0 + (impact - IMPACT_MIN) * IMPACT_FACTOR) * mult
	var info := DamageInfo.make(dmg, Vector2.ZERO, _last_attacker, clampf(dmg * 0.006, 0.03, 0.14), clampf(dmg * 0.02, 0.1, 0.6))
	info.team = &"player"
	info.tags = ["terrain"]
	Combat.deal(self, info)
	Juice.burst(self, pos, Color(0.75, 0.7, 0.6), 12, 200.0, 4.0, 0.4, 70.0, normal)
	Juice.squash(visual, Vector2(1.0 + absf(normal.y) * 0.4, 1.0 + absf(normal.x) * 0.4), 0.2)
	if mult > 1.01:
		Juice.popup_text(self, global_position + Vector2(0, -34), "x%.1f" % mult, Color(1, 0.6, 0.2), 10)


## A launched enemy flying into others damages both and passes momentum on.
func _bowl() -> void:
	if velocity.length() < 280.0:
		return
	for other in Combat.query_rect(self, global_position + Vector2(0, -data.size.y * 0.5), data.size + Vector2(6, 6), Combat.L_ENEMY):
		if not (other is Enemy) or other == self or _bowled.has(other) or (other as Enemy).state == S.DEAD:
			continue
		_bowled.append(other)
		var e := other as Enemy
		var dmg := velocity.length() * 0.02
		var info := DamageInfo.make(dmg, velocity * 0.75, _last_attacker, 0.05, 0.25)
		info.team = &"player"
		info.terrain_bonus = _terrain_bonus
		info.launch = true
		info.tags = ["bowl"]
		Combat.deal(e, info)
		var self_info := DamageInfo.make(dmg * 0.5, Vector2.ZERO, _last_attacker, 0.0, 0.0)
		self_info.team = &"player"
		Combat.deal(self, self_info)
		velocity *= 0.5


# ---- Sticky ------------------------------------------------------------------

func apply_sticky(seconds: float) -> void:
	if state == S.DEAD:
		return
	_sticky = maxf(_sticky, seconds)
	_sticky_overlay.visible = true


func is_sticky() -> bool:
	return _sticky > 0.0


func _tick_sticky(delta: float) -> void:
	if _sticky <= 0.0:
		return
	_sticky -= delta
	if _sticky <= 0.0:
		_sticky_overlay.visible = false
		for l in _links:
			if is_instance_valid(l):
				(l as Enemy)._links.erase(self)
		_links.clear()
		return
	# Spread on contact + link.
	for other in Combat.query_rect(self, global_position + Vector2(0, -data.size.y * 0.5), data.size + Vector2(8, 8), Combat.L_ENEMY):
		if other is Enemy and other != self and (other as Enemy).state != S.DEAD:
			var e := other as Enemy
			if not e.is_sticky():
				e.apply_sticky(_sticky)
				Juice.burst(self, (global_position + e.global_position) * 0.5 + Vector2(0, -10), Color(0.4, 1, 0.3), 8, 120.0, 3.0)
			if not _links.has(e):
				_links.append(e)
				e._links.append(self)
	# Spring links pull stuck enemies together.
	for l in _links.duplicate():
		if not is_instance_valid(l) or (l as Enemy).state == S.DEAD:
			_links.erase(l)
			continue
		var e := l as Enemy
		var d := e.global_position - global_position
		var rest := (data.size.x + e.data.size.x) * 0.5
		if d.length() > rest:
			velocity += d.normalized() * (d.length() - rest) * 40.0 * delta
			if state == S.LAUNCHED and e.state != S.LAUNCHED and velocity.length() > 300.0:
				# Drag linked enemies along when flung.
				e._last_attacker = _last_attacker
				e._terrain_bonus = maxf(e._terrain_bonus, _terrain_bonus)
				e.velocity = velocity * 0.8
				e._set_state(S.LAUNCHED)


# ---- Damage ------------------------------------------------------------------

## Combat entry point. Returns a Combat.Result.
func receive_hit(info: DamageInfo) -> int:
	if state == S.DEAD or info.team == team:
		return Combat.Result.IGNORED
	if _iframes > 0.0:
		return Combat.Result.IGNORED
	_last_attacker = info.source if info.source else _last_attacker
	_anger = CALM_AFTER
	if state == S.SHIELD:
		return _take_shield_hit(info)
	if info.amount > 0.0:
		health.take_damage(info.amount, info.source)
		if data.dummy:
			_dps_log.append([Time.get_ticks_msec(), info.amount])
	if info.sticky > 0.0:
		apply_sticky(info.sticky)
	if state == S.DEAD:
		return Combat.Result.HIT

	Juice.flash(body_rect, 0.07)
	var kb := info.knockback / maxf(data.poise, 0.1)
	if data.dummy:
		kb *= 0.25
	var interrupt := not (state == S.WINDUP and data.super_armor_windup and not info.launch)
	# Juggle lift only applies to enemies already in the air; on the ground a
	# hit just uses its normal knockback.
	var lifted := info.lift > 0.0 and interrupt and not is_on_floor()
	if lifted and not info.launch:
		kb.x *= JUGGLE_H_DAMP
	if kb.length() > 1.0 and interrupt:
		velocity = kb
	if lifted:
		# Juggle: cancel the fall and lift, a bit more for every airborne hit.
		var lift := (info.lift + JUGGLE_STEP * mini(juggle_count, JUGGLE_MAX_STEPS)) / sqrt(maxf(data.poise, 0.1))
		juggle_count += 1
		if juggle_count >= 2:
			Juice.popup_text(self, global_position + Vector2(-8, -data.size.y - 14), "juggle %d" % juggle_count, Color(0.6, 0.9, 1.0), 9)
		velocity.y = minf(velocity.y if kb.length() > 1.0 else 0.0, -lift)
		_juggled = true
	if interrupt and velocity.y < -40.0 and is_on_floor():
		global_position.y -= 2.0  # unstick from floor so the launch takes
	if interrupt:
		body_rect.self_modulate = Color.WHITE
	_terrain_bonus = maxf(info.terrain_bonus, _terrain_bonus if state == S.LAUNCHED else 1.0)
	_stun = maxf(_stun, info.stun + 0.15)
	if (info.launch or lifted or kb.length() > LAUNCH_SPEED) and interrupt and not data.dummy:
		_set_state(S.LAUNCHED)
		_bowled.clear()
	elif interrupt and state != S.LAUNCHED:
		_set_state(S.STUNNED)
	Juice.squash(visual, Vector2(0.75, 1.25), 0.15)
	return Combat.Result.HIT


## Parry reflection / stun from Stoneskin.
func stun(seconds: float) -> void:
	_stun = maxf(_stun, seconds)
	body_rect.self_modulate = Color.WHITE
	if state != S.LAUNCHED and state != S.DEAD:
		_set_state(S.STUNNED)


func _on_health_changed(current: float, maximum: float) -> void:
	if _hp_bar:
		_hp_back.visible = current < maximum
		_hp_bar.size.x = _hp_back.size.x * clampf(current / maxf(maximum, 1.0), 0.0, 1.0)


func _on_died() -> void:
	if data.dummy:
		health.revive(1.0)
		return
	_set_state(S.DEAD)
	collision_layer = 0
	collision_mask = 0
	for l in _links:
		if is_instance_valid(l):
			(l as Enemy)._links.erase(self)
	_links.clear()
	died.emit(self)
	# Death pop: freeze frame, flash, burst, shrink.
	Juice.hitstop(0.08)
	Juice.shake(0.3)
	Juice.flash(body_rect, 0.12)
	Juice.burst(self, global_position + Vector2(0, -data.size.y * 0.5), data.color, 22, 260.0, 6.0, 0.6)
	Juice.burst(self, global_position + Vector2(0, -data.size.y * 0.5), Color.WHITE, 8, 160.0, 4.0, 0.3)
	var t := create_tween()
	t.tween_property(visual, "scale", Vector2(1.4, 0.2), 0.08)
	t.tween_property(visual, "scale", Vector2.ZERO, 0.12)
	t.tween_callback(queue_free)


func is_dead() -> bool:
	return state == S.DEAD


func kill() -> void:
	if state != S.DEAD:
		health.take_damage(health.current_health + 1.0, null)


func _update_facing_visual() -> void:
	var eye := body_rect.get_node_or_null("Eye") as ColorRect
	if eye:
		eye.position.x = (data.size.x - 7.0) if facing > 0 else 3.0


func _update_dps() -> void:
	var now := Time.get_ticks_msec()
	var total := 0.0
	var last := 0.0
	for e in _dps_log.duplicate():
		if now - int(e[0]) > 3000:
			_dps_log.erase(e)
		else:
			total += float(e[1])
			last = float(e[1])
	_dps_label.text = "DPS %.0f\nlast %.0f" % [total / 3.0, last]
