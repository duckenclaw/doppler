class_name DopplerPlayer
extends CharacterBody2D
## Doppler: one CharacterBody2D that can be any creature.
##
## become() is the only way to change body, for number keys and Disguise alike.
## The active FormData supplies size, movement rules and one to four Abilities.
## Generic states (Ground/Air/WallGrab/Ability/Hurt/Dead) in the shared
## Components-Kit StateMachine ask the form how to move. Changing body keeps
## velocity, cancels the current move and resizes the collider (blocked if
## there's no room).

signal form_changed(form: FormData)
signal form_learned(form: FormData)

const SLOTS: Array[StringName] = [&"primary", &"secondary", &"special", &"evasion"]
## Number keys 1..4 map to these forms, in order.
const FORM_ORDER: Array[StringName] = [&"golem", &"birdie", &"x", &"froggy"]
const FORM_PATHS := {
	&"doppler": "res://src/forms/doppler.tres",
	&"golem": "res://src/forms/golem.tres",
	&"birdie": "res://src/forms/birdie.tres",
	&"x": "res://src/forms/x.tres",
	&"froggy": "res://src/forms/froggy.tres",
}
const GRAVITY := 1500.0
const INPUT_BUFFER := 0.12          ## real seconds a press is remembered
const SWITCH_COOLDOWN := 0.15
const HURT_IFRAMES := 0.8
const AIR_MOVES_MAX := 6             ## air moves per airtime that cancel the fall

@export var max_health := 100.0
@export var start_known: Array[StringName] = []

var team: StringName = &"player"
var form: FormData
var forms := {}                      ## id -> FormData
var abilities := {}                  ## FormData -> {slot -> Ability}, filled by become()
var known_forms: Array[StringName] = []
var current_ability: Ability = null

var facing := 1
var coyote := 0.0
var air_jumps_left := 0
var jump_cut_done := false
var dash_ready := true
var hurt_stun := 0.3
var invuln := 0.0
var god_mode := false
var mist := false
var rage_time := 0.0
var damage_mult := 1.0
var attack_speed_mult := 1.0
var speed_mult := 1.0
var cover: StringName = &""          ## creatures of this group ignore Doppler; "" = none
var disguise_time := 0.0             ## seconds left in a copy that has a duration
var pending_state := ""              ## an ability can request the next state
var spawn_point := Vector2.ZERO
var facing_locked := false
var grab_ceiling := false            ## next WallGrabState clings to the ceiling
var air_moves := 0                   ## damaging moves started since last touching ground/wall

var visual: Node2D                   ## feet pivot (squash/stretch)
var spin: Node2D                     ## body-center pivot (rotation)
var body_rect: ColorRect
var eye: ColorRect
var health: Health
var camera: GameCamera

@onready var state_machine: StateMachine = $StateMachine
@onready var collision: CollisionShape2D = $CollisionShape2D

var _disguise: Ability = null        ## the Disguise move that made the current body, if any
var _buffer := {}                    ## action -> real time pressed
var _switch_cd := 0.0
var _step_timer := 0.0


func _ready() -> void:
	add_to_group("player")
	_provision_inputs()
	collision_layer = Combat.L_PLAYER
	collision_mask = Combat.SOLID | Combat.L_MOVABLE
	floor_snap_length = 6.0
	spawn_point = global_position

	visual = Node2D.new()
	visual.name = "Visual"
	add_child(visual)
	spin = Node2D.new()
	visual.add_child(spin)
	body_rect = ColorRect.new()
	spin.add_child(body_rect)
	eye = ColorRect.new()
	eye.color = Color(0.1, 0.1, 0.15)
	eye.size = Vector2(4, 4)
	body_rect.add_child(eye)

	health = Health.new()
	health.max_health = max_health
	health.current_health = max_health
	health.difficulty_scaled = true
	add_child(health)
	health.died.connect(_on_died)

	camera = GameCamera.new()
	camera.zoom = Vector2(2, 2)
	add_child(camera)

	for id in FORM_PATHS:
		forms[id] = load(FORM_PATHS[id]) as FormData
	for id in start_known:
		if not known_forms.has(id):
			known_forms.append(id)
	become(forms[&"doppler"], true)


func _provision_inputs() -> void:
	var gs = load("res://src/globals/game_settings.gd")
	gs.provision_default_actions()


# ---- Per-frame ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_switch_cd -= delta
	invuln = maxf(invuln - delta, 0.0)
	for moves in abilities.values():
		for ab: Ability in moves.values():
			ab.tick(delta)
	_tick_disguise(delta)

	if rage_time > 0.0:
		rage_time -= delta
		damage_mult = 1.6
		attack_speed_mult = 1.4
		speed_mult = 1.3
		body_rect.self_modulate = Color(1.6, 0.7, 0.7).lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02))
		if rage_time <= 0.0:
			body_rect.self_modulate = Color.WHITE
	else:
		damage_mult = 1.0
		attack_speed_mult = 1.0
		speed_mult = 1.0

	if is_on_floor():
		dash_ready = true

	if not facing_locked and not is_dead():
		var h := Input.get_axis("left", "right")
		if h > 0.01:
			facing = 1
		elif h < -0.01:
			facing = -1
	eye.position.x = (body_rect.size.x - 7.0) if facing > 0 else 3.0


func _input(event: InputEvent) -> void:
	if is_dead():
		return
	for a in [&"jump", &"primary", &"secondary", &"special", &"evasion"]:
		if event.is_action_pressed(a):
			_buffer[a] = _now()
	for i in 4:
		if event.is_action_pressed("form_%d" % (i + 1)):
			switch_to_slot(i + 1)
	if event.is_action_pressed("revert"):
		revert()


func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


## True (once) if `action` was pressed within the input buffer window.
func consume(action: StringName) -> bool:
	if _buffer.has(action) and _now() - float(_buffer[action]) <= INPUT_BUFFER:
		_buffer.erase(action)
		return true
	return false


func buffered(action: StringName) -> bool:
	return _buffer.has(action) and _now() - float(_buffer[action]) <= INPUT_BUFFER


## Simulate a press (tests / AI).
func press(action: StringName) -> void:
	_buffer[action] = _now()


# ---- Movement helpers ----------------------------------------------------------

func apply_gravity(delta: float, scale: float = 1.0) -> void:
	velocity.y = minf(velocity.y + GRAVITY * form.gravity_scale * scale * delta, form.max_fall)


func body_center() -> Vector2:
	return global_position + Vector2(0, -form.size.y * 0.5)


func do_jump() -> void:
	velocity.y = form.jump_velocity
	var h := Input.get_axis("left", "right")
	if absf(h) > 0.01:
		var kick := form.jump_horizontal * speed_mult
		if velocity.x * h > 0.0:
			kick = maxf(kick, absf(velocity.x) * form.jump_momentum)
		if kick > 0.0:
			velocity.x = h * kick
	coyote = 0.0
	jump_cut_done = not form.variable_jump
	Juice.squash(visual, Vector2(0.7, 1.35), 0.2)
	Juice.burst(self, global_position, Color(0.8, 0.8, 0.8), 6, 90.0, 3.0, 0.3, 60.0, Vector2.UP)


## Running speed behind an attack; a lunge counts as the run it came from.
func run_up_speed() -> float:
	var speed := absf(velocity.x)
	return speed if is_on_floor() else speed / maxf(form.jump_momentum, 1.0)


func on_landed(fall_speed: float) -> void:
	var k := clampf(fall_speed / 900.0, 0.0, 1.0)
	Juice.squash(visual, Vector2(1.0 + 0.5 * k, 1.0 - 0.4 * k), 0.18)
	if fall_speed > 200.0:
		Juice.burst(self, global_position, Color(0.75, 0.75, 0.7), int(4 + 10 * k), 80.0 + 140.0 * k, 3.0, 0.35, 70.0, Vector2.UP)
	if form.heavy:
		Juice.shake(0.2 + 0.5 * k)
		if fall_speed >= form.crush_min_speed:
			crush_landing(fall_speed)
	dash_ready = true
	air_moves = 0


## A damaging move started in the air: cancel the fall (juggle-style hang) and,
## for up-aimed moves, push upward. Limited per airtime so it can't hover forever.
func air_move(up_speed: float = 0.0) -> void:
	if is_on_floor() or air_moves >= AIR_MOVES_MAX:
		return
	air_moves += 1
	velocity.y = minf(velocity.y, 0.0)
	if up_speed > 0.0:
		velocity.y = minf(velocity.y, -up_speed)


## Golem lands hard: AoE around the feet, damage scales with fall speed.
func crush_landing(fall_speed: float) -> void:
	var dmg := form.crush_damage * clampf(fall_speed / form.crush_min_speed, 1.0, 2.5)
	var w := form.size.x + 70.0
	var hits := 0
	for b in Combat.query_rect(self, global_position + Vector2(0, -12), Vector2(w, 30), Combat.L_ENEMY | Combat.L_MOVABLE):
		var s := Combat.side(self, b, facing)
		var info := DamageInfo.make(dmg * damage_mult, Vector2(s * 380, -340), self, 0.1, 0.0)
		info.launch = true
		info.terrain_bonus = 1.5
		if b is RigidBody2D:
			(b as RigidBody2D).apply_central_impulse(info.knockback * (b as RigidBody2D).mass)
		elif Combat.deal(b, info) == Combat.Result.HIT:
			hits += 1
	Juice.shake(0.6)
	Juice.hitstop(0.06 + 0.03 * hits)
	Juice.ring(self, global_position, w * 0.6, Color(0.85, 0.75, 0.6))
	Juice.burst(self, global_position, Color(0.7, 0.62, 0.5), 24, 280.0, 5.0, 0.5, 80.0, Vector2.UP)


## Heavy footstep tick (called by GroundState while walking).
func footstep(delta: float) -> void:
	if not form.heavy:
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = form.step_interval / speed_mult
		Juice.shake(0.22)
		Juice.squash(visual, Vector2(1.12, 0.9), 0.15)
		Juice.burst(self, global_position + Vector2(-form.size.x * 0.4 * facing, 0), Color(0.6, 0.55, 0.45), 6, 70.0, 3.0, 0.3, 50.0, Vector2.UP)


# ---- Abilities -------------------------------------------------------------------

func ability(slot: StringName) -> Ability:
	return abilities[form].get(slot)


## Check buffered ability presses for the current form. Returns true if a
## controlling ability is now running (caller should go to AbilityState).
func try_ability() -> bool:
	for s in SLOTS:
		if not buffered(s):
			continue
		var ab := ability(s)
		if ab == null:
			consume(s)
			continue
		if ab == current_ability:
			continue  # the running ability reads its own key (toggles)
		if ab.can_start():
			consume(s)
			start_ability(ab)
			if ab.takes_control:
				return true
	return current_ability != null and current_ability.takes_control


func start_ability(ab: Ability) -> void:
	if ab.takes_control:
		if current_ability and current_ability != ab:
			current_ability.cancel()
		current_ability = ab
		ab.start()
	else:
		ab.start()
		ab.finish()


func end_ability() -> void:
	if current_ability:
		current_ability.finish()
	current_ability = null


func cancel_ability() -> void:
	if current_ability:
		current_ability.cancel()
	current_ability = null


## Deal `base` to everything on enemy/movable/breakable layers in a world rect.
## `already` prevents hitting the same target twice in one swing.
func attack(center: Vector2, size: Vector2, base: DamageInfo, already: Array = []) -> int:
	blow_cover()
	var hits := 0
	for b in Combat.query_rect(self, center, size, Combat.L_ENEMY | Combat.L_MOVABLE | Combat.L_BREAKABLE):
		if already.has(b):
			continue
		already.append(b)
		var info := base.duplicate_info()
		info.amount *= damage_mult
		info.team = team
		if b is RigidBody2D:
			if b.has_method("receive_hit"):
				b.receive_hit(info)
			else:
				(b as RigidBody2D).apply_central_impulse(info.knockback * (b as RigidBody2D).mass)
			continue
		if Combat.deal(b, info) == Combat.Result.HIT:
			hits += 1
	return hits


# ---- Forms -----------------------------------------------------------------------

func switch_to_slot(n: int) -> void:
	if n < 1 or n > FORM_ORDER.size():
		return
	var id := FORM_ORDER[n - 1]
	if form.id == id:
		revert()
		return
	if not known_forms.has(id):
		Juice.popup_text(self, body_center() + Vector2(0, -16), "I don't know them yet", Color(0.7, 0.7, 0.8), 9)
		return
	become(forms[id])


## Back to Doppler's own body.
func revert() -> void:
	if form != forms[&"doppler"]:
		become(forms[&"doppler"])


## Turn into any creature: a form, a person or an enemy. Its FormData brings the
## body, movement, moves and the group it fools. Pass the Disguise move as
## `disguise` for a copy: that applies the creature's duration, and its cooldown
## once Doppler leaves the body.
func become(creature: FormData, force: bool = false, disguise: Ability = null) -> bool:
	if creature == null:
		return false
	if not force and (_switch_cd > 0.0 or is_dead()):
		return false
	if not force and not _has_room(creature.size):
		Juice.flash(body_rect, 0.15, Color(3, 0.4, 0.4))
		Juice.shake(0.12)
		Juice.popup_text(self, body_center() + Vector2(0, -16), "no room", Color(1, 0.5, 0.5), 9)
		return false
	cancel_ability()
	_set_mist(false)
	if _disguise:
		_disguise.cd_left = form.disguise_cooldown
	_disguise = disguise
	disguise_time = creature.disguise_duration if disguise else 0.0
	cover = creature.disguise_group
	form = creature
	if not abilities.has(creature):
		abilities[creature] = _make_abilities(creature)
	_switch_cd = SWITCH_COOLDOWN
	air_jumps_left = mini(air_jumps_left, creature.air_jumps) if is_on_floor() == false else creature.air_jumps
	_apply_look(creature.color, creature.size)
	(collision.shape as RectangleShape2D).size = creature.size
	collision.position = Vector2(0, -creature.size.y * 0.5)
	spin.rotation = 0.0
	if not force:
		Juice.flash(body_rect, 0.06)
		Juice.hitstop(0.04)
		Juice.burst(self, body_center(), creature.color, 14, 160.0, 4.0, 0.35)
		Juice.squash(visual, Vector2(1.3, 0.7), 0.2)
		if state_machine and state_machine.current_state and String(state_machine.current_state.name) in ["AbilityState", "WallGrabState"]:
			state_machine.transition_to("GroundState" if is_on_floor() else "AirState")
	form_changed.emit(creature)
	return true


func _make_abilities(creature: FormData) -> Dictionary:
	var moves := {}
	var scripts: Array[Script] = [creature.primary, creature.secondary, creature.special, creature.evasion]
	for i in SLOTS.size():
		if scripts[i]:
			var ab: Ability = scripts[i].new()
			ab.setup(self, SLOTS[i], creature)
			moves[SLOTS[i]] = ab
	return moves


## Copies with a duration (bosses) end by themselves, as soon as Doppler fits.
func _tick_disguise(delta: float) -> void:
	if _disguise == null or form.disguise_duration <= 0.0:
		return
	disguise_time = maxf(disguise_time - delta, 0.0)
	if disguise_time <= 0.0 and _has_room(forms[&"doppler"].size):
		revert()


## Is there space to grow into `size` with the feet anchored where they are?
func _has_room(size: Vector2) -> bool:
	if size.x <= form.size.x and size.y <= form.size.y:
		return true
	var probe := size - Vector2(2, 2)
	var center := global_position + Vector2(0, -size.y * 0.5 - 1.0)
	return Combat.query_rect(self, center, probe, Combat.SOLID).is_empty()


func _apply_look(color: Color, size: Vector2) -> void:
	body_rect.color = color
	body_rect.size = size
	body_rect.position = -size * 0.5
	spin.position = Vector2(0, -size.y * 0.5)
	eye.position.y = minf(4.0, size.y * 0.25)


func learn_form(id: StringName) -> void:
	if known_forms.has(id) or not forms.has(id):
		return
	known_forms.append(id)
	var fd: FormData = forms[id]
	Juice.hitstop(0.12)
	Juice.shake(0.35)
	Juice.ring(self, body_center(), 90.0, fd.color, 0.5)
	Juice.burst(self, body_center(), fd.color, 30, 260.0, 5.0, 0.7)
	Juice.popup_text(self, body_center() + Vector2(-30, -30), "Learned %s  [%d]" % [fd.display_name, FORM_ORDER.find(id) + 1], fd.color, 14)
	form_learned.emit(fd)


func learn_all() -> void:
	for id in FORM_ORDER:
		learn_form(id)


# ---- Cover / mist ----------------------------------------------------------------

## Attacking or being hit gives Doppler away. The body and its moves stay.
func blow_cover() -> void:
	if cover == &"":
		return
	cover = &""
	Juice.burst(self, body_center(), form.color, 10, 120.0, 3.0)


## Enemies call this to decide whether to ignore the player.
func ignored_by(enemy: Node) -> bool:
	if mist:
		return false
	return cover != &"" and enemy.creature().disguise_group == cover


func _set_mist(on: bool) -> void:
	mist = on
	if on:
		collision_mask = Combat.L_TERRAIN | Combat.L_BREAKABLE | Combat.L_MOVABLE
		visual.modulate = Color(0.8, 0.7, 1.0, 0.35)
	else:
		collision_mask = Combat.SOLID | Combat.L_MOVABLE
		visual.modulate = Color.WHITE


func set_mist(on: bool) -> void:
	_set_mist(on)


# ---- Damage ----------------------------------------------------------------------

func is_invulnerable() -> bool:
	return god_mode or mist or invuln > 0.0 or (current_ability != null and current_ability.grants_invulnerability())


func receive_hit(info: DamageInfo) -> int:
	if is_dead() or info.team == team:
		return Combat.Result.IGNORED
	if current_ability and current_ability.try_parry(info):
		return Combat.Result.PARRIED
	if is_invulnerable():
		return Combat.Result.IGNORED
	if current_ability and current_ability.try_block(info):
		return Combat.Result.BLOCKED
	blow_cover()
	health.take_damage(info.amount, info.source)
	if is_dead():
		return Combat.Result.HIT
	invuln = HURT_IFRAMES
	Juice.flash(body_rect, 0.1)
	Juice.blink(visual, HURT_IFRAMES)
	if current_ability and current_ability.has_super_armor() and not info.launch:
		return Combat.Result.HIT
	velocity = info.knockback / maxf(form.poise, 0.1)
	hurt_stun = maxf(info.stun, 0.25)
	Juice.squash(visual, Vector2(0.7, 1.3), 0.2)
	cancel_ability()
	state_machine.transition_to("HurtState")
	return Combat.Result.HIT


## Lose control without taking damage (hitting a raised shield). Goes through
## pending_state because it can happen in the middle of a move's update.
func stun(seconds: float) -> void:
	if god_mode or is_dead():
		return
	hurt_stun = seconds
	Juice.flash(body_rect, 0.1)
	pending_state = "HurtState"


## Self-inflicted damage (e.g. Birdie flying into a wall).
func self_damage(amount: float, stun: float) -> void:
	if god_mode or is_dead():
		return
	health.take_damage(amount, self)
	hurt_stun = stun
	invuln = maxf(invuln, 0.4)
	Juice.flash(body_rect, 0.1, Color(3, 0.5, 0.5))
	Juice.shake(0.4)
	Juice.hitstop(0.08)
	if not is_dead():
		pending_state = "HurtState"


func is_dead() -> bool:
	return health != null and health.is_dead()


func _on_died() -> void:
	cancel_ability()
	Juice.reset_combo()
	state_machine.transition_to("DeadState")


func respawn() -> void:
	global_position = spawn_point
	velocity = Vector2.ZERO
	health.revive(1.0)
	invuln = 1.0
	rage_time = 0.0
	body_rect.self_modulate = Color.WHITE
	visual.scale = Vector2.ONE
	visual.visible = true
	become(forms[&"doppler"], true)
	state_machine.transition_to("GroundState")
	Juice.blink(visual, 1.0)
