extends Node

## Headless tests for the Doppler prototype: input provisioning, form switching,
## resize/blocked growth, combat (damage, knockback, terrain impact, parry,
## sticky), projectiles, and per-form movement rules.
## Loaded at runtime by tests/test_doppler.gd (the --script entry point) so
## autoload globals like Juice exist before these scripts compile.

const ZONE := "res://src/levels/test_zone.tscn"

var _failures := 0
var zone: Node2D
var player: DopplerPlayer
var juice: Node


func check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: " + msg)
	else:
		_failures += 1
		print("FAIL: " + msg)


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(int(s * Engine.physics_ticks_per_second))


func _run() -> void:
	juice = get_tree().root.get_node_or_null("Juice")
	check(juice != null, "Juice autoload present")
	if juice:
		juice.hitstop_enabled = false  # time_scale 0 would stall the test's physics frames
	zone = load(ZONE).instantiate()
	get_tree().root.add_child(zone)
	get_tree().current_scene = zone
	player = zone.get_node("Player")
	await _frames(10)

	_test_inputs()
	await _test_form_switching()
	await _test_blocked_growth()
	await _test_doppler_fixed_jump()
	await _test_froggy_cant_walk()
	await _test_strike_damage_knockback()
	await _test_terrain_impact()
	await _test_parry()
	await _test_sticky_spread()
	await _test_grenade_fuse()
	await _test_birdie_dash_refresh()
	await _test_golem_crush()
	await _test_mist_gate()
	await _test_npc_learning()
	await _test_disguise_colors_restore()
	_test_creature_data()
	await _test_disguise_person()
	await _test_disguise_enemy()
	await _test_disguise_cover()
	await _test_disguise_duration()
	await _test_disguise_jump_rules()
	await _test_disguise_spitter_and_brute()
	await _test_neutral()
	await _test_wolf_ai()
	await _test_wolf_copy()
	await _test_giant_fly()
	await _test_guard_shield()
	await _test_guard_copy()
	await _test_archer()
	await _test_nav_paths()
	await _test_nav_jump()
	await _test_path_chase()
	await _test_waypoints()
	await _test_waypoint_wait()
	await _test_attack_frequency()
	await _test_double_block()
	await _test_wolf_charge()
	await _test_wolf_retreat()
	await _test_archer_sight()
	await _test_four_way_aim()
	await _test_strike_up()
	await _test_grapple_pin_and_throw()
	await _test_froggy_ceiling_grab()
	await _test_trap_floats_at_froggy()
	await _test_grapple_throws_trap()
	await _test_birdie_dash_lifts()
	await _test_grenade_ignores_momentum()
	await _test_juggle()
	await _test_air_move_resets_fall()
	await _test_golem_throw()
	await _test_golem_slam_in_front()
	_test_story_flags()
	await _test_npc_bubble()
	await _test_npc_dialogue_and_choices()
	await _test_dialogue_zone()

	print("RESULT: %d failures" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# ---- helpers -----------------------------------------------------------------

func _place(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	player.cancel_ability()
	player.state_machine.transition_to("GroundState")


func _form(id: StringName) -> void:
	player.set("_switch_cd", 0.0)
	player.become(player.forms[id], true)


func _spawn(id: String, pos: Vector2) -> Enemy:
	var e := Enemy.create(load("res://src/enemies/%s.tres" % id))
	zone.add_child(e)
	e.global_position = pos
	return e


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e as Enemy).data.dummy:
			e.queue_free()


func _release_all() -> void:
	for a in ["left", "right", "up", "jump", "crouch", "primary", "secondary", "special", "evasion"]:
		Input.action_release(a)


# ---- tests -------------------------------------------------------------------

func _test_inputs() -> void:
	for a in ["left", "right", "jump", "crouch", "primary", "secondary", "special", "evasion", "form_1", "form_2", "form_3", "form_4", "revert"]:
		check(InputMap.has_action(a), "input action '%s' provisioned" % a)


func _test_form_switching() -> void:
	_place(Vector2(-600, -2))
	check(player.form.id == &"doppler", "starts as Doppler")
	player.switch_to_slot(1)
	check(player.form.id == &"doppler", "can't switch to an unknown form")
	player.learn_all()
	check(player.known_forms.size() == 4, "learn_all unlocks 4 forms")
	await _seconds(0.2)
	player.switch_to_slot(1)
	check(player.form.id == &"golem", "key 1 -> Golem")
	var shape := player.collision.shape as RectangleShape2D
	check(shape.size == Vector2(40, 44), "collider resized to Golem size")
	player.switch_to_slot(2)
	check(player.form.id == &"golem", "switch cooldown blocks instant re-switch")
	await _seconds(0.2)
	player.switch_to_slot(1)
	check(player.form.id == &"doppler", "pressing the active form's key returns to Doppler")
	await _seconds(0.2)
	player.velocity = Vector2(300, -200)
	player.switch_to_slot(3)
	check(player.form.id == &"x" and player.velocity == Vector2(300, -200), "switching keeps velocity")


func _test_blocked_growth() -> void:
	_form(&"doppler")
	_place(Vector2(-600, -2))
	var lid := Block.new()
	lid.size = Vector2(80, 10)
	zone.add_child(lid)
	lid.global_position = Vector2(-600, -32)
	await _frames(3)
	player.set("_switch_cd", 0.0)
	check(not player.become(player.forms[&"golem"]), "growing into Golem is blocked under a low ceiling")
	check(player.form.id == &"doppler", "form unchanged when blocked")
	player.set("_switch_cd", 0.0)
	check(player.become(player.forms[&"froggy"]), "shrinking into Froggy is allowed")
	lid.queue_free()
	await _frames(2)


func _test_doppler_fixed_jump() -> void:
	_form(&"doppler")
	_place(Vector2(-600, -2))
	await _frames(5)
	player.press(&"jump")
	await _frames(2)
	check(player.velocity.y < -300.0, "Doppler jumps")
	# Jump not held: a variable jump would be cut; Doppler's must not be.
	await _frames(3)
	check(player.velocity.y < -300.0, "Doppler's jump height is fixed (no jump cut)")
	await _seconds(0.9)
	check(player.form.move_speed >= 280.0 and player.forms.values().all(func(f): return f.move_speed <= player.forms[&"doppler"].move_speed), "Doppler has the fastest walk")


func _test_froggy_cant_walk() -> void:
	_form(&"froggy")
	_place(Vector2(-600, -2))
	await _frames(5)
	Input.action_press("right")
	await _seconds(0.3)
	check(absf(player.velocity.x) < 5.0, "Froggy can't walk on the ground")
	Input.action_press("jump")
	player.press(&"jump")
	await _frames(3)
	check(player.velocity.y < -500.0 and player.velocity.x > 100.0, "Froggy moves by jumping (high, with horizontal kick) v=%s state=%s" % [player.velocity, player.state_machine.get_current_state_name()])
	_release_all()
	await _seconds(1.5)


func _test_strike_damage_knockback() -> void:
	_clear_enemies()
	_form(&"x")
	_place(Vector2(1000, -2))
	player.facing = 1
	var e := _spawn("grunt", Vector2(1025, -2))
	await _frames(5)
	var hp := e.health.current_health
	player.press(&"primary")
	await _frames(20)
	check(e.health.current_health < hp, "X Strike damages a Grunt")
	check(e.velocity.x > 50.0 or e.global_position.x > 1030.0, "Strike knocks the enemy away")
	check(juice.combo >= 1, "hit registers on the combo counter")
	_clear_enemies()
	await _frames(2)


func _test_terrain_impact() -> void:
	_clear_enemies()
	_place(Vector2(-600, -2))
	var e := _spawn("grunt", Vector2(1540, -30))
	await _frames(3)
	var info := DamageInfo.make(5.0, Vector2(900, -100), player, 0.0, 0.0)
	info.terrain_bonus = 2.0
	Combat.deal(e, info)
	check(e.state == Enemy.S.LAUNCHED, "big knockback launches the enemy")
	await _seconds(0.4)
	check(not is_instance_valid(e) or e.health.current_health < 40.0 - 5.0 - 4.0, "launched into a wall -> terrain impact damage (with bonus)")
	var e2 := _spawn("grunt", Vector2(1400, -2))
	await _frames(3)
	Combat.deal(e2, DamageInfo.make(5.0, Vector2(100, 0), player, 0.0, 0.0))
	await _seconds(0.5)
	check(is_equal_approx(e2.health.current_health, 35.0), "small knockback: no terrain damage")
	_clear_enemies()
	await _frames(2)


func _test_parry() -> void:
	_clear_enemies()
	_form(&"golem")
	_place(Vector2(1000, -2))
	await _frames(5)
	var e := _spawn("grunt", Vector2(1040, -2))
	await _frames(3)
	player.press(&"evasion")
	await _frames(3)
	var hp := player.health.current_health
	var hit := DamageInfo.make(10.0, Vector2(-200, -100), e, 0.0, 0.0)
	hit.team = &"enemy"
	var r := Combat.deal(player, hit)
	check(r == Combat.Result.PARRIED, "Stoneskin parries a strike in its window")
	check(player.health.current_health == hp, "parried strike deals no damage")
	check(e.health.current_health < 40.0, "parry reflects damage to the attacker")
	_clear_enemies()
	await _seconds(0.6)


func _test_sticky_spread() -> void:
	_clear_enemies()
	_place(Vector2(-600, -2))
	var a := _spawn("grunt", Vector2(1200, -2))
	var b := _spawn("grunt", Vector2(1222, -2))
	a.set_physics_process(true)
	await _frames(3)
	a.apply_sticky(5.0)
	await _frames(6)
	check(b.is_sticky(), "Sticky spreads to touching enemies")
	check(a._links.has(b), "sticky enemies are linked together")
	_clear_enemies()
	await _frames(2)


func _test_grenade_fuse() -> void:
	var g := Grenade.new()
	g.source = player
	zone.add_child(g)
	g.global_position = Vector2(0, -40)
	await _seconds(2.6)
	check(is_instance_valid(g) and not g.is_queued_for_deletion(), "grenade still live before 3 s")
	await _seconds(0.6)
	check(not is_instance_valid(g), "grenade explodes at 3 s")


func _test_birdie_dash_refresh() -> void:
	_form(&"birdie")
	_place(Vector2(-600, -2))
	await _frames(5)
	player.velocity.y = -500.0
	player.global_position.y -= 6.0
	player.state_machine.transition_to("AirState")
	await _frames(4)
	player.press(&"evasion")
	await _frames(30)
	check(not player.dash_ready, "air dash spends the dash until landing")
	var dash := player.ability(&"evasion")
	dash.cd_left = 0.0
	check(not dash.can_start(), "dash unavailable mid-air even off cooldown")
	await _seconds(1.5)
	check(player.is_on_floor() and player.dash_ready, "dash refreshes after landing")


func _test_golem_crush() -> void:
	_clear_enemies()
	_form(&"golem")
	_place(Vector2(990, -260))
	player.state_machine.transition_to("AirState")
	var e := _spawn("grunt", Vector2(990, -2))
	await _seconds(1.0)
	check(not is_instance_valid(e) or e.health.current_health < 40.0, "Golem falling onto an enemy crushes it")
	_clear_enemies()
	await _frames(2)


func _test_mist_gate() -> void:
	_form(&"x")
	_place(Vector2(440, -2))
	player.facing = 1
	await _frames(5)
	Input.action_press("right")
	await _seconds(0.5)
	check(player.global_position.x < 470.0, "mist gate blocks the solid player")
	player.press(&"evasion")
	await _seconds(0.6)
	check(player.global_position.x > 490.0, "Mist Form passes through the mist gate")
	_release_all()
	await _seconds(2.5)
	check(not player.mist, "mist form ends")


func _test_npc_learning() -> void:
	player.known_forms.clear()
	_form(&"doppler")
	var npc: NPC = zone.get_node("NPCs/NPC_golem")
	_place(npc.global_position + Vector2(20, -2))
	await _frames(5)
	for i in npc.talks_needed:
		player.press(&"primary")
		await _seconds(0.35)
	check(player.known_forms.has(&"golem"), "talking to Golem %d times teaches the Golem form" % npc.talks_needed)


func _test_disguise_colors_restore() -> void:
	# Regression: after Disguise, every form rendered white (hit-flash never reset).
	player.learn_all()
	_form(&"doppler")
	var npc: NPC = zone.get_node("NPCs/NPC_froggy")
	_place(npc.global_position + Vector2(30, -2))
	await _seconds(0.2)
	player.press(&"special")
	await _seconds(0.3)
	check(player.form.id == &"froggy" and player.body_rect.color == npc.look_color, "Disguise copies the NPC's look")
	check(player.body_rect.self_modulate == Color.WHITE, "disguise flash clears")
	for id in [&"golem", &"birdie", &"x", &"froggy", &"doppler"]:
		player.set("_switch_cd", 0.0)
		player.become(player.forms[id])
		await _seconds(0.3)
		var fd: FormData = player.forms[id]
		check(player.body_rect.color == fd.color and player.body_rect.self_modulate == Color.WHITE,
				"after disguise, %s shows its own colour (not white)" % fd.display_name)
	# Rapid repeated flashes must still end un-flashed.
	for i in 5:
		Juice.flash(player.body_rect, 0.03)
		await _frames(1)
	await _seconds(0.2)
	check(player.body_rect.self_modulate == Color.WHITE, "overlapping flashes always reset")


## Doppler at `pos`, Disguise ready, nothing else around to copy.
func _ready_to_copy(pos: Vector2) -> void:
	_clear_enemies()
	_form(&"doppler")
	_place(pos)
	player.ability(&"special").cd_left = 0.0
	player.invuln = 0.0
	await _seconds(0.2)


func _copy_nearest() -> void:
	player.press(&"special")
	await _frames(3)


func _test_creature_data() -> void:
	for id in ["grunt", "spitter", "brute"]:
		var d: EnemyData = load("res://src/enemies/%s.tres" % id)
		check(d.has_moves() and d.disguise_group != &"", "%s has a move and a disguise group" % id)
		check(d.disguise_duration == 0.0 and d.disguise_cooldown == 30.0, "%s: no time limit, 30 s cooldown" % id)
	check(not (load("res://src/enemies/dummy.tres") as FormData).has_moves(), "the Training Dummy has nothing to copy")


func _test_disguise_person() -> void:
	player.known_forms.clear()
	var npc: NPC = zone.get_node("NPCs/NPC_golem")
	await _ready_to_copy(npc.global_position + Vector2(20, -2))
	var disguise := player.ability(&"special")
	await _copy_nearest()
	check(player.form == player.forms[&"golem"], "Disguise on Golem becomes Golem without knowing them")
	check(player.abilities[player.form].size() == 4 and player.ability(&"primary").display_name == "Slam", "the copy has all four Golem moves")
	check((player.collision.shape as RectangleShape2D).size == player.forms[&"golem"].size, "the copy has Golem's collision size")
	check(player.known_forms.is_empty(), "copying doesn't teach the form")
	await _seconds(0.2)
	player.switch_to_slot(1)
	check(player.form.id == &"doppler", "the active form's key leaves a copy, even of an unknown form")
	check(disguise.cd_left > 29.0, "leaving a copy starts its 30 s cooldown (%.1f)" % disguise.cd_left)
	await _copy_nearest()
	check(player.form.id == &"doppler", "Disguise can't be used during the cooldown")
	player.learn_all()
	player._buffer.clear()  # the refused press is still buffered
	disguise.cd_left = 0.0
	await _seconds(0.2)
	player.switch_to_slot(1)
	await _seconds(0.2)
	player.revert()
	check(player.form.id == &"doppler" and disguise.cd_left == 0.0, "known forms on number keys don't use Disguise's cooldown")


func _test_disguise_enemy() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var e := _spawn("grunt", Vector2(1034, -2))
	await _frames(3)
	player.facing = 1
	await _copy_nearest()
	check(player.form == e.data and player.body_rect.color == e.data.color, "Disguise becomes a Grunt")
	check(player.form.run_speed() == e.data.chase_speed, "a copied enemy runs at its chase speed")
	var hp := e.health.current_health
	player.press(&"primary")
	await _seconds(0.7)
	check(is_equal_approx(e.health.current_health, hp - e.data.attack_damage), "the copied Swing deals the Grunt's damage")
	check(player.form == e.data, "attacking doesn't end the copy")
	player.invuln = 0.0
	var hit := DamageInfo.make(1.0, Vector2(-50, 0), e, 0.0, 0.0)
	Combat.deal(player, hit)
	check(player.form == e.data, "being hit doesn't end the copy")
	await _seconds(0.5)
	player.revert()
	check(player.form.id == &"doppler", "revert goes back to Doppler")


func _test_disguise_cover() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var kin: EnemyData = load("res://src/enemies/spitter.tres").duplicate()
	kin.disguise_group = &"grunt"
	var a := _spawn("grunt", Vector2(1060, -2))
	var b := Enemy.create(kin)
	zone.add_child(b)
	b.global_position = Vector2(1120, -2)
	var c := _spawn("brute", Vector2(1180, -2))
	await _frames(2)
	player.become(a.data, true)
	check(player.ignored_by(a) and player.ignored_by(b), "everyone in the copied group ignores Doppler")
	check(not player.ignored_by(c), "other groups don't")
	player.blow_cover()
	check(not player.ignored_by(a) and player.form == a.data, "blown cover: noticed again, still a Grunt")


func _test_disguise_duration() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var boss: EnemyData = load("res://src/enemies/grunt.tres").duplicate()
	boss.disguise_duration = 0.6
	boss.disguise_cooldown = 45.0
	var e := Enemy.create(boss)
	zone.add_child(e)
	e.global_position = Vector2(1060, -2)
	await _frames(2)
	var disguise := player.ability(&"special")
	await _copy_nearest()
	check(player.form == boss and player.disguise_time > 0.0, "copying a boss starts its timer")
	await _seconds(0.3)
	check(player.form == boss, "the copy holds until its duration runs out")
	await _seconds(0.5)
	check(player.form.id == &"doppler" and disguise.cd_left > 44.0, "then Doppler returns, on the boss's own cooldown")


func _test_disguise_jump_rules() -> void:
	await _ready_to_copy(Vector2(-600, -2))
	var hopper: EnemyData = load("res://src/enemies/grunt.tres").duplicate()
	hopper.can_jump = true
	hopper.jump_velocity = -400.0
	for d: EnemyData in [load("res://src/enemies/grunt.tres"), hopper]:
		player._buffer.clear()  # a body that can't jump never uses the press
		player.become(d, true)
		await _seconds(0.2)
		player.press(&"jump")
		await _frames(2)
		check((player.velocity.y < -100.0) == d.can_jump, "a copied body jumps only if the creature can (can_jump=%s)" % d.can_jump)
	await _seconds(0.8)


func _test_disguise_spitter_and_brute() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var e := _spawn("grunt", Vector2(1150, -2))
	e.set_physics_process(false)
	player.become(load("res://src/enemies/spitter.tres"), true)
	player.facing = 1
	await _frames(3)
	player.press(&"primary")
	await _seconds(1.3)
	check(e.health.current_health == 32.0, "the copied Spit hits for the Spitter's damage (hp %.0f)" % e.health.current_health)
	_clear_enemies()
	var brute: EnemyData = load("res://src/enemies/brute.tres")
	player.become(brute, true)
	player.invuln = 0.0
	await _frames(3)
	player.press(&"primary")
	await _seconds(0.3)
	var hit := DamageInfo.make(1.0, Vector2(-250, 0), null, 0.0, 0.0)
	hit.team = &"enemy"
	Combat.deal(player, hit)
	check(player.current_ability != null, "a copied Brute keeps its super-armoured windup")
	player.cancel_ability()
	player.invuln = 0.0
	Combat.deal(player, hit)
	check(is_equal_approx(player.velocity.x, -250.0 / brute.poise), "a copied Brute takes knockback with its poise")
	await _seconds(0.5)
	player.health.revive(1.0)
	_form(&"doppler")


## Doppler wearing an enemy's body at `pos`, facing right.
func _wear(id: String, pos: Vector2) -> EnemyData:
	var d: EnemyData = load("res://src/enemies/%s.tres" % id)
	player.become(d, true)
	_place(pos)
	player.facing = 1
	player.invuln = 0.0
	player._buffer.clear()
	return d


func _anger(e: Enemy) -> void:
	Combat.deal(e, DamageInfo.make(1.0, Vector2.ZERO, player, 0.0, 0.0))


func _test_neutral() -> void:
	for id in ["wolf", "giant_fly", "guard", "archer"]:
		await _ready_to_copy(Vector2(1000, -2))
		var e := _spawn(id, Vector2(1080, -2))
		await _seconds(0.5)
		check(e.state == Enemy.S.PATROL, "%s leaves Doppler alone" % id)
		_anger(e)
		await _seconds(0.6)
		check(e.state != Enemy.S.PATROL, "%s reacts once hit" % id)
		check(e.data.has_moves() and e.data.disguise_group != &"", "%s can be copied" % id)
		player.global_position = Vector2(-600, -2)
		await _seconds(2.0)  # let an attack and a raised shield run out
		e._anger = 0.0
		await _seconds(0.2)
		player.global_position = Vector2(1000, -2)
		await _seconds(0.3)
		check(e.state == Enemy.S.PATROL, "%s calms down after losing Doppler" % id)
	_clear_enemies()
	await _frames(2)


func _test_wolf_ai() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var e := _spawn("wolf", Vector2(1140, -2))
	await _frames(5)
	_anger(e)
	var leapt := false
	var hp := player.health.current_health
	for i in 120:
		await _frames(1)
		leapt = leapt or (e.state == Enemy.S.LUNGE and e.velocity.x < -250.0)
		if player.health.current_health < hp:
			break
	check(leapt, "an angry Wolf lunges at Doppler")
	check(is_equal_approx(hp - player.health.current_health, 13.5), "its bite mid-lunge does 1.5x damage (%.1f)" % (hp - player.health.current_health))
	_clear_enemies()
	await _seconds(1.0)


func _test_wolf_copy() -> void:
	await _ready_to_copy(Vector2(900, -2))
	var d := _wear("wolf", Vector2(900, -2))
	await _frames(5)
	Input.action_press("right")
	await _seconds(0.25)
	var trot := player.velocity.x
	await _seconds(0.7)
	var run := player.velocity.x
	check(trot < 190.0 and run > 235.0, "a Wolf builds up from a trot to a run (%.0f, %.0f)" % [trot, run])
	player.press(&"jump")
	await _frames(2)
	check(run > 230.0 and player.velocity.x > run * 1.5, "a running Wolf jump turns the run-up into a lunge (%.0f -> %.0f)" % [run, player.velocity.x])
	player.press(&"primary")
	await _frames(8)
	check(player.velocity.x > run * 1.4, "Bite keeps the lunge's speed (%.0f)" % player.velocity.x)
	_release_all()
	await _seconds(1.0)
	var losses := {}
	for airborne in [false, true]:
		_wear("wolf", Vector2(1000, -40 if airborne else -2))
		var e := _spawn("wolf", Vector2(1034, -40 if airborne else -2))
		e.set_physics_process(false)
		player.state_machine.transition_to("AirState" if airborne else "GroundState")
		await _frames(1 if airborne else 4)
		player.ability(&"primary").cd_left = 0.0
		player.press(&"primary")
		await _seconds(0.35)
		losses[airborne] = e.data.max_health - e.health.current_health
		_clear_enemies()
		await _seconds(0.5)
	check(is_equal_approx(losses[false], 9.0) and is_equal_approx(losses[true], 13.5), "Bite is stronger in the air (%s)" % losses)
	var speeds := {}
	for airborne in [false, true]:
		_wear("wolf", Vector2(1000, -60 if airborne else -2))
		var e := _spawn("wolf", Vector2(1040, -60 if airborne else -2))
		await _frames(2)
		var tackle := player.ability(&"secondary")
		tackle.cd_left = 0.0
		check(tackle.can_start(), "Tackle finds a target in reach")
		Input.action_press("secondary")
		player.start_ability(tackle)
		player.state_machine.transition_to("AbilityState")
		await _frames(2)
		Input.action_release("secondary")
		await _frames(2)
		speeds[airborne] = e.velocity.length()
		_clear_enemies()
		await _seconds(0.6)
	check(speeds[false] > 300.0 and speeds[true] > speeds[false] * 1.3 and speeds[true] < 760.0, "Tackle throws harder in the air, always less than Golem (%s)" % speeds)
	check(d.can_jump, "the Wolf is the one new creature that jumps")


func _test_giant_fly() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var e := _spawn("giant_fly", Vector2(1050, -60))
	await _seconds(1.0)
	check(absf(e.global_position.y + 60.0) < 20.0, "a Giant Fly hovers without gravity")
	_anger(e)
	await _seconds(1.2)
	check(e.global_position.distance_to(player.global_position) > 150.0, "a hurt Giant Fly gets away")
	_clear_enemies()
	_wear("giant_fly", Vector2(1000, -60))
	await _seconds(0.5)
	check(absf(player.global_position.y + 60.0) < 1.0, "Doppler as a Giant Fly doesn't fall")
	Input.action_press("right")
	await _seconds(0.25)
	var slow := player.velocity.x
	await _seconds(0.75)
	check(slow > 20.0 and slow < 90.0 and player.velocity.x > 180.0, "it accelerates slowly (%.0f, then %.0f)" % [slow, player.velocity.x])
	_release_all()
	Input.action_press("up")
	await _seconds(0.4)
	_release_all()
	check(player.velocity.y < -40.0, "it flies up")
	_wear("giant_fly", Vector2(1000, -10))
	var g := _spawn("grunt", Vector2(1040, -2))
	g.set_physics_process(false)
	await _frames(3)
	player.press(&"primary")
	await _frames(4)
	check(player.velocity.x > 500.0, "Dash is as fast as Birdie's")
	await _seconds(0.3)
	check(player.global_position.x > 1060.0 and g.health.current_health == 40.0, "and passes through enemies without damage")
	_wear("giant_fly", Vector2(1000, 0))
	Input.action_press("up")
	await _seconds(0.5)
	_release_all()
	check(player.global_position.y < -10.0, "it takes off from the ground")
	_form(&"doppler")
	await _seconds(0.8)


func _test_guard_shield() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var e := _spawn("guard", Vector2(1040, -2))
	await _frames(5)
	e.data = e.data.duplicate()
	e.data.double_block_chance = 0.0
	_anger(e)
	for i in 180:
		await _frames(1)
		player.invuln = 1.0
		if e.state == Enemy.S.SHIELD:
			break
	check(e.state == Enemy.S.SHIELD, "a Guard raises its shield after a slash")
	_form(&"x")
	player.invuln = 0.0
	_place(e.global_position + Vector2(-34, 0))
	player.facing = 1
	var hp := e.health.current_health
	player.press(&"primary")
	await _frames(8)
	check(e.health.current_health == hp, "hitting the shield does no damage")
	check(player.state_machine.get_current_state_name() == "HurtState", "and stuns Doppler")
	check(e.state != Enemy.S.SHIELD and e._iframes > 0.0, "the shield breaks and leaves i-frames")
	check(Combat.deal(e, DamageInfo.make(5.0, Vector2.ZERO, player, 0.0, 0.0)) == Combat.Result.IGNORED, "hits during them are ignored")
	_clear_enemies()
	await _seconds(1.2)
	check(player.state_machine.get_current_state_name() != "HurtState", "the stun wears off")


func _test_guard_copy() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var d := _wear("guard", Vector2(1000, -2))
	var e := _spawn("grunt", Vector2(1200, -2))
	await _frames(5)
	check(player.ability(&"primary").display_name == "Slash", "the Guard's melee move is called Slash")
	player.press(&"secondary")
	await _frames(4)
	var hp := player.health.current_health
	var hit := DamageInfo.make(10.0, Vector2(-200, 0), e, 0.0, 0.0)
	check(Combat.deal(player, hit) == Combat.Result.BLOCKED and player.health.current_health == hp, "Doppler's Shield blocks a hit")
	check(e.state == Enemy.S.STUNNED and player.invuln > 0.4, "stuns the attacker and grants i-frames")
	await _frames(3)
	check(player.current_ability == null and player.form == d, "and the move ends")
	_clear_enemies()
	await _seconds(1.0)


func _test_archer() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var e := _spawn("archer", Vector2(1220, -2))
	await _frames(5)
	_anger(e)
	var hp := player.health.current_health
	await _seconds(2.0)
	check(player.health.current_health < hp, "an angry Archer shoots Doppler")
	_clear_enemies()
	var d := _wear("archer", Vector2(1000, -2))
	var g := _spawn("grunt", Vector2(1250, -2))
	g.set_physics_process(false)
	await _frames(3)
	player.press(&"primary")
	await _seconds(1.2)
	check(is_equal_approx(g.health.current_health, 40.0 - d.attack_damage), "the copied Shoot hits from far away")
	_clear_enemies()
	player.health.revive(1.0)
	_form(&"doppler")
	await _seconds(0.5)


func _block(center: Vector2, size: Vector2) -> Block:
	var b := Block.new()
	b.size = size
	zone.add_child(b)
	b.global_position = center
	return b


## A private copy of an enemy's data, to change numbers on.
func _spawn_copy(id: String, pos: Vector2, numbers: Dictionary) -> Enemy:
	var d: EnemyData = load("res://src/enemies/%s.tres" % id).duplicate()
	for k in numbers:
		d.set(k, numbers[k])
	var e := Enemy.create(d)
	zone.add_child(e)
	e.global_position = pos
	return e


func _test_nav_paths() -> void:
	_clear_enemies()
	_form(&"doppler")
	_place(Vector2(-600, -2))
	await _frames(3)
	var nav := NavGraph.of(player)
	var guard: EnemyData = load("res://src/enemies/guard.tres")
	var along := nav.path(guard, Vector2(900, 0), Vector2(1300, 0))
	check(along.size() > 10 and along[-1].pos.distance_to(Vector2(1300, 0)) < 24.0, "A* walks along the floor (%d steps)" % along.size())
	var down := nav.path(guard, Vector2(1150, -137), Vector2(1000, 0))
	check(not down.is_empty(), "A* finds the way down from a platform")
	check(nav.path(guard, Vector2(1000, 0), Vector2(1150, -137)).is_empty(), "but not up, for someone who can't jump")
	check(not nav.path(guard, Vector2(1000, 0), Vector2(1150, -137), true).is_empty(), "a partial path still gets close")
	check(nav.path(guard, Vector2(780, 0), Vector2(670, 0)).is_empty(), "a breakable wall blocks the way")
	var wall := _block(Vector2(1100, -100), Vector2(20, 200))
	await _frames(2)
	check(nav.path(guard, Vector2(1000, 0), Vector2(1200, 0)).is_empty(), "new terrain is picked up")
	wall.queue_free()
	await _frames(3)
	check(not nav.path(guard, Vector2(1000, 0), Vector2(1200, 0)).is_empty(), "and so is terrain that breaks")


func _test_nav_jump() -> void:
	_clear_enemies()
	_place(Vector2(-600, -2))
	var a := _block(Vector2(1000, -400), Vector2(160, 14))
	var b := _block(Vector2(1240, -400), Vector2(160, 14))
	await _frames(3)
	var wolf: EnemyData = load("res://src/enemies/wolf.tres")
	var steps := NavGraph.of(player).path(wolf, Vector2(960, -407), Vector2(1280, -407))
	check(steps.any(func(s): return s.jump != Vector2.ZERO), "a Wolf's path jumps over a gap")
	var e := _spawn("wolf", Vector2(960, -410))
	e.route = [{"pos": Vector2(1290, -410), "wait": 5.0}]
	var lowest := -1000.0
	for i in 420:
		await _frames(1)
		lowest = maxf(lowest, e.global_position.y)
		if e.global_position.x > 1275.0:
			break
	check(e.global_position.x > 1275.0 and lowest < -380.0, "and it makes the jump (at %s)" % e.global_position)
	a.queue_free()
	b.queue_free()
	_clear_enemies()
	await _frames(3)


func _test_path_chase() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var e := _spawn_copy("guard", Vector2(1100, -140), {"aggro_range": 500.0})
	await _frames(10)
	_anger(e)
	var hp := player.health.current_health
	for i in 420:
		await _frames(1)
		if player.health.current_health < hp:
			break
	check(e.global_position.y > -5.0, "a Guard comes down from its platform")
	check(player.health.current_health < hp, "and attacks")
	_clear_enemies()
	await _seconds(0.6)


func _test_waypoints() -> void:
	_clear_enemies()
	_form(&"doppler")
	_place(Vector2(-600, -2))
	var spot := PlacedEnemy.new()
	spot.data = load("res://src/enemies/guard.tres").duplicate()
	spot.data.move_speed = 150.0
	spot.route = PlacedEnemy.Route.PING_PONG
	spot.attack_frequency = 2.0
	spot.position = Vector2(1000, 0)
	for x in [0.0, 60.0, 120.0]:
		var w := Waypoint.new()
		w.position = Vector2(x, -20)
		spot.add_child(w)
	zone.add_child(spot)
	var e := spot.enemy
	var order: Array[int] = [e._route_i]
	for i in 240:
		await _frames(1)
		if e._route_i != order[-1]:
			order.append(e._route_i)
	check(order.slice(0, 5) == [0, 1, 2, 1, 0], "a placed Guard walks its waypoints back and forth (%s)" % [order])
	check(e.attack_rate == 2.0, "a placed enemy has its own attack frequency")
	spot.queue_free()
	await _frames(2)


func _test_waypoint_wait() -> void:
	_clear_enemies()
	_place(Vector2(-600, -2))
	var e := _spawn("archer", Vector2(1000, -2))
	e.route = [{"pos": Vector2(1000, -2), "wait": 1.0}, {"pos": Vector2(1100, -2), "wait": 0.0}]
	await _seconds(0.8)
	check(absf(e.global_position.x - 1000.0) < 10.0, "it stays at a waypoint for its wait time")
	await _seconds(1.0)
	check(e.global_position.x > 1015.0, "then moves on")
	_clear_enemies()
	await _frames(2)


func _test_attack_frequency() -> void:
	var counts := {}
	for rate in [1.0, 3.0]:
		await _ready_to_copy(Vector2(1000, -2))
		player.god_mode = true
		var e := _spawn_copy("guard", Vector2(1035, -2), {"shield_time": 0.0, "attack_frequency": rate, "attack_cooldown": 2.0, "attack_randomness": 0.0})
		await _frames(3)
		_anger(e)
		counts[rate] = 0
		var was := e.state
		for i in 720:
			await _frames(1)
			if e.state == Enemy.S.WINDUP and was != Enemy.S.WINDUP:
				counts[rate] += 1
			was = e.state
	player.god_mode = false
	check(counts[3.0] >= counts[1.0] * 2, "a higher attack_frequency attacks more often (%s)" % counts)
	_clear_enemies()
	await _frames(2)


func _test_double_block() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var e := _spawn_copy("guard", Vector2(1040, -2), {"double_block_chance": 1.0})
	await _frames(5)
	e._raise_shield()
	var hp := e.health.current_health
	var hit := DamageInfo.make(5.0, Vector2.ZERO, player, 0.0, 0.0)
	check(Combat.deal(e, hit) == Combat.Result.BLOCKED, "a double shield blocks the first hit")
	await _frames(3)
	check(e.state == Enemy.S.SHIELD and player.state_machine.get_current_state_name() != "HurtState", "stays up and doesn't stun")
	await _seconds(0.3)
	check(Combat.deal(e, hit) == Combat.Result.PARRIED and e.health.current_health == hp, "the second hit is deflected")
	await _frames(3)
	check(e.state != Enemy.S.SHIELD and player.state_machine.get_current_state_name() == "HurtState", "stuns the attacker and breaks the shield")
	await _seconds(1.2)
	e._iframes = 0.0
	e._raise_shield()
	var shot := Projectile.create(&"player", player, Vector2(600, 0), 4.0, Color.WHITE, Vector2(6, 6))
	Combat.deal(e, hit)
	await _seconds(0.3)
	zone.add_child(shot)
	shot.global_position = e.global_position + Vector2(-60, -17)
	var sent_back := false
	for i in 18:
		await _frames(1)
		sent_back = sent_back or (is_instance_valid(shot) and shot.team == &"enemy" and shot.velocity.x < 0.0)
	check(sent_back, "a projectile is sent back")
	if is_instance_valid(shot):
		shot.queue_free()
	_clear_enemies()
	await _seconds(1.2)


func _test_wolf_charge() -> void:
	await _ready_to_copy(Vector2(900, -2))
	var e := _spawn_copy("wolf", Vector2(1260, -2), {})
	await _frames(5)
	e._anger = 6.0
	var charged := false
	var hp := player.health.current_health
	for i in 240:
		await _frames(1)
		charged = charged or e.state == Enemy.S.CHARGE
		if player.health.current_health < hp:
			break
	var loss := hp - player.health.current_health
	check(charged, "a Wolf that is far away charges right away")
	check(loss > 19.0 and loss < 20.3, "a charge at full run does up to 2.25x damage (%.1f)" % loss)
	_clear_enemies()
	await _seconds(1.0)


func _test_wolf_retreat() -> void:
	await _ready_to_copy(Vector2(900, -2))
	player.god_mode = true
	var e := _spawn_copy("wolf", Vector2(935, -2), {"charge_chance": 1.0})
	await _frames(3)
	_anger(e)
	var seen: Array[int] = []
	var farthest := 0.0
	for i in 420:
		await _frames(1)
		if e.state in [Enemy.S.RETREAT, Enemy.S.CHARGE, Enemy.S.LUNGE] and (seen.is_empty() or seen[-1] != e.state):
			seen.append(e.state)
		farthest = maxf(farthest, absf(e.global_position.x - player.global_position.x))
		if seen.has(Enemy.S.CHARGE) and seen[-1] == Enemy.S.LUNGE:
			break
	player.god_mode = false
	check(seen.slice(-3) == [Enemy.S.RETREAT, Enemy.S.CHARGE, Enemy.S.LUNGE], "a Wolf runs off, charges and lunges (%s)" % [seen])
	check(farthest >= 290.0, "it gets enough distance first (%.0f)" % farthest)
	_clear_enemies()
	await _frames(2)


func _test_archer_sight() -> void:
	await _ready_to_copy(Vector2(1000, -2))
	var wall := _block(Vector2(1100, -100), Vector2(20, 200))
	var e := _spawn("archer", Vector2(1220, -2))
	await _frames(5)
	_anger(e)
	var shot := false
	for i in 90:
		await _frames(1)
		shot = shot or e.state == Enemy.S.WINDUP
	check(not shot, "an Archer doesn't shoot at a wall")
	wall.queue_free()
	for i in 120:
		await _frames(1)
		shot = shot or e.state == Enemy.S.WINDUP
	check(shot, "and shoots once it sees Doppler")
	_clear_enemies()
	player.health.revive(1.0)
	await _seconds(0.5)


func _test_four_way_aim() -> void:
	_form(&"froggy")
	_place(Vector2(-600, -2))
	player.facing = 1
	var g := player.ability(&"primary")
	Input.action_press("right")
	Input.action_press("up")
	check(g.aim() == Vector2.RIGHT, "Right+Up aims strictly right (got %s)" % g.aim())
	_release_all()
	Input.action_press("left")
	Input.action_press("crouch")
	check(g.aim() == Vector2.LEFT, "Left+Down aims strictly left")
	_release_all()
	Input.action_press("up")
	check(g.aim() == Vector2.UP, "Up alone aims up")
	_release_all()
	Input.action_press("crouch")
	check(g.aim() == Vector2.DOWN, "Down alone aims down")
	_release_all()
	check(g.aim() == Vector2(player.facing, 0), "no input aims where you face")
	_form(&"birdie")
	Input.action_press("right")
	Input.action_press("up")
	var f := player.ability(&"special")
	check(f.aim8().x > 0.1 and f.aim8().y < -0.1, "Flight still steers diagonally")
	_release_all()
	await _frames(2)


func _test_strike_up() -> void:
	_clear_enemies()
	_form(&"x")
	_place(Vector2(1000, -2))
	player.facing = 1
	var e := _spawn("grunt", Vector2(1000, -50))
	e.set_physics_process(false)  # hang in the air above X
	await _frames(3)
	var hp := e.health.current_health
	Input.action_press("up")
	player.press(&"primary")
	await _frames(14)
	_release_all()
	check(e.health.current_health < hp, "X Strike aimed up hits an enemy overhead")
	check(e.velocity.y < -100.0 and absf(e.velocity.x) < absf(e.velocity.y), "upward Strike knocks the enemy up (v=%s)" % e.velocity)
	_clear_enemies()
	await _frames(2)


func _test_grapple_pin_and_throw() -> void:
	_clear_enemies()
	_form(&"froggy")
	_place(Vector2(1000, -2))
	player.facing = 1
	var e := _spawn("grunt", Vector2(1110, -2))
	await _frames(5)
	var start_x := e.global_position.x
	Input.action_press("right")  # held while firing: must not count as a throw
	player.press(&"primary")
	await _seconds(0.5)
	check(player.state_machine.get_current_state_name() == "AbilityState", "Grapple is still holding its catch")
	check(absf(e.global_position.x - start_x) < 8.0, "caught enemy is pinned in place, not pulled (moved %.1f px)" % (e.global_position.x - start_x))
	_release_all()
	await _frames(2)
	Input.action_press("up")
	await _frames(2)
	check(e.velocity.y < -300.0 and absf(e.velocity.x) < 60.0, "pressing Up throws the enemy straight up (v=%s)" % e.velocity)
	_release_all()
	_clear_enemies()
	await _seconds(0.5)


func _test_froggy_ceiling_grab() -> void:
	_clear_enemies()
	_form(&"froggy")
	_place(Vector2(1000, -2))
	var lid := Block.new()
	lid.size = Vector2(120, 10)
	zone.add_child(lid)
	lid.global_position = Vector2(1000, -110)
	await _frames(5)
	Input.action_press("jump")
	player.press(&"jump")
	await _seconds(0.5)
	Input.action_release("jump")
	check(player.state_machine.get_current_state_name() == "WallGrabState" and player.is_on_ceiling(), "Froggy sticks to a ceiling (state=%s)" % player.state_machine.get_current_state_name())
	var y := player.global_position.y
	await _seconds(0.5)
	check(absf(player.global_position.y - y) < 1.0, "Froggy stays on the ceiling")
	player.press(&"jump")
	await _frames(4)
	check(player.state_machine.get_current_state_name() == "AirState" and player.velocity.y > 0.0, "jumping off the ceiling kicks down")
	lid.queue_free()
	await _seconds(1.0)


func _test_trap_floats_at_froggy() -> void:
	for tr in get_tree().get_nodes_in_group("traps"):
		tr.queue_free()
	_form(&"froggy")
	_place(Vector2(-600, -2))
	await _frames(5)
	var c := player.body_center()
	player.press(&"special")
	await _frames(3)
	var traps := get_tree().get_nodes_in_group("traps")
	check(traps.size() == 1, "Trap placed")
	if traps.is_empty():
		return
	var tr := traps[0] as Node2D
	await _seconds(0.6)
	check(tr.global_position.distance_to(c) < 5.0, "Trap floats where Froggy is, not on the floor (trap %s, froggy %s)" % [tr.global_position, c])
	tr.queue_free()
	await _frames(2)


func _test_grapple_throws_trap() -> void:
	_clear_enemies()
	_form(&"froggy")
	_place(Vector2(1000, -2))
	player.facing = 1
	await _frames(5)
	var tr := Trap.new()
	zone.add_child(tr)
	tr.global_position = player.body_center() + Vector2(90, 12)   # off the line: the catch radius still gets it
	await _frames(3)
	player.press(&"primary")
	await _seconds(0.3)
	check(tr.held, "Grapple catches a Trap (with its wider catch radius)")
	Input.action_press("up")
	await _frames(3)
	check(not tr.held and tr.velocity.y < -300.0, "pressing Up throws the Trap up (v=%s)" % tr.velocity)
	_release_all()
	var e := _spawn("grunt", Vector2(1150, -2))
	await _frames(3)
	var tr2 := Trap.new()
	zone.add_child(tr2)
	tr2.global_position = Vector2(1060, -10)
	await _frames(2)
	tr2.launch(Vector2(600, 0), player)
	await _seconds(0.4)
	check(not is_instance_valid(tr2) and e.health.current_health < 40.0, "a thrown Trap explodes on the enemy it reaches")
	if is_instance_valid(tr):
		tr.queue_free()
	_clear_enemies()
	await _seconds(0.5)


func _test_birdie_dash_lifts() -> void:
	_clear_enemies()
	_form(&"birdie")
	_place(Vector2(1000, -2))
	player.facing = 1
	var e := _spawn("grunt", Vector2(1040, -2))
	await _frames(5)
	Input.action_press("right")
	player.press(&"evasion")
	await _frames(8)
	_release_all()
	check(e.health.current_health < 40.0, "Birdie's Dash damages an enemy it passes through")
	check(e.velocity.y < -150.0, "Dash lifts the enemy into the air (v=%s)" % e.velocity)
	_clear_enemies()
	await _seconds(1.2)


func _test_grenade_ignores_momentum() -> void:
	_form(&"birdie")
	_place(Vector2(-600, -2))
	await _frames(5)
	player.velocity = Vector2(300, -200)
	Input.action_press("up")
	var before := get_tree().get_nodes_in_group("grenades").size()
	player.ability(&"secondary").cd_left = 0.0
	player.start_ability(player.ability(&"secondary"))
	_release_all()
	var g: RigidBody2D = null
	for n in zone.get_children():
		if n is Grenade:
			g = n
	check(g != null and absf(g.linear_velocity.x) < 0.01, "Grenade thrown up while moving goes straight up (v=%s)" % (g.linear_velocity if g else Vector2.ZERO))
	if g:
		g.queue_free()
	await _frames(2)


func _test_juggle() -> void:
	_clear_enemies()
	_place(Vector2(-600, -2))
	var e := _spawn("grunt", Vector2(1200, -2))
	await _frames(12)
	var info := DamageInfo.make(1.0, Vector2(400, 0), player, 0.0, 0.0)
	info.lift = 220.0
	Combat.deal(e, info)
	check(e.velocity.y > -40.0 and e.juggle_count == 0, "no juggle lift on a grounded enemy (v=%s)" % e.velocity)
	_clear_enemies()
	await _frames(2)
	e = _spawn("grunt", Vector2(1200, -80))
	await _frames(12)
	check(not e.is_on_floor() and e.velocity.y > 0.0, "the enemy is falling")
	Combat.deal(e, info.duplicate_info())
	var v1 := e.velocity
	check(v1.y < -200.0 and e.juggle_count == 1, "an airborne hit cancels the fall and re-lifts (v=%s)" % v1)
	check(absf(v1.x) < 400.0 * 0.5, "sideways push is damped mid-air so the enemy stays in reach")
	await _seconds(0.3)
	Combat.deal(e, info.duplicate_info())
	check(e.velocity.y < v1.y, "each juggle hit lifts higher (%.0f < %.0f)" % [e.velocity.y, v1.y])
	await _seconds(2.0)
	check(e.juggle_count == 0, "juggle count resets on landing")
	_clear_enemies()
	await _frames(2)


func _test_air_move_resets_fall() -> void:
	_clear_enemies()
	_form(&"x")
	_place(Vector2(-600, -200))
	player.state_machine.transition_to("AirState")
	player.velocity = Vector2(0, 450)
	await _frames(2)
	player.press(&"primary")
	await _frames(3)
	check(player.velocity.y < 100.0, "an air attack cancels the fall (vy=%.0f)" % player.velocity.y)
	await _seconds(0.4)
	Input.action_press("up")
	player.velocity.y = 300.0
	player.ability(&"primary").cd_left = 0.0
	player.press(&"primary")
	await _frames(3)
	_release_all()
	check(player.velocity.y < -150.0, "an up-aimed air attack pushes upward (vy=%.0f)" % player.velocity.y)
	await _seconds(1.5)


func _test_golem_throw() -> void:
	_clear_enemies()
	_form(&"golem")
	_place(Vector2(1000, -2))
	player.facing = 1
	var e := _spawn("grunt", Vector2(1050, -2))
	await _frames(5)
	check(player.ability(&"secondary").display_name == "Throw", "Golem's secondary is Throw")
	Input.action_press("secondary")
	player.press(&"secondary")
	await _frames(3)
	check(player.state_machine.get_current_state_name() == "AbilityState", "Throw is aiming (wheel open)")
	Input.action_press("up")
	Input.action_press("left")
	await _frames(3)
	Input.action_release("secondary")
	await _frames(4)
	_release_all()
	check(e.velocity.y < -300.0 and e.velocity.x < -200.0, "Throw sends the enemy along the 8-way aim (up-left) (v=%s)" % e.velocity)
	check(absf(player.velocity.x) < 50.0 and absf(player.velocity.y) < 50.0, "Golem stays put when throwing")
	_clear_enemies()
	await _seconds(1.0)


func _test_golem_slam_in_front() -> void:
	_clear_enemies()
	_form(&"golem")
	_place(Vector2(1000, -2))
	player.facing = 1
	var front := _spawn("grunt", Vector2(1045, -2))
	var above := _spawn("grunt", Vector2(1000, -80))
	above.set_physics_process(false)
	await _frames(5)
	Input.action_press("up")
	player.press(&"primary")
	var best := Vector2.ZERO
	for i in 60:
		await _frames(1)
		if front.velocity.y < best.y:
			best = front.velocity
	_release_all()
	check(front.health.current_health < 40.0, "Slam with Up still hits in front of Golem")
	check(above.health.current_health == 40.0, "Slam with Up doesn't hit above Golem")
	check(best.y < -400.0 and absf(best.x) < 100.0, "Up only sets the force: the enemy is launched straight up (v=%s)" % best)
	_clear_enemies()
	await _seconds(0.5)


# ---- Dialogue -------------------------------------------------------------------

func _story() -> Node:
	return get_tree().root.get_node("Story")


func _dialogic() -> Node:
	return get_tree().root.get_node("Dialogic")


func _runner() -> Node:
	return get_tree().root.get_node("DialogueRunner")


func _test_story_flags() -> void:
	var story := _story()
	story.reset()
	check(not story.has(&"spared_grunt"), "Story: unset flag is false")
	story.set_flag(&"spared_grunt")
	check(story.has_trait(&"spared_grunt"), "Story: a set flag counts as a trait")
	var data: Dictionary = story.save_data()
	story.reset()
	story.load_data(JSON.parse_string(JSON.stringify(data)))
	check(story.has(&"spared_grunt"), "Story: flags survive a save/load round-trip through JSON")
	check(story.has_trait(&"form:golem") == player.known_forms.has(&"golem"), "Story: form:<id> traits follow the player's known forms")
	check(not story.has_trait(&"form:froggy") or player.known_forms.has(&"froggy"), "Story: unknown form is not a trait")
	story.reset()


func _test_npc_bubble() -> void:
	var npc: NPC = zone.get_node("NPCs/NPC_froggy")
	npc.interact(player)
	await _frames(2)
	var bubble := npc.get_node_or_null("SpeechBubble")
	check(bubble != null, "an NPC with no timeline says its line in a speech bubble")
	check(not _runner().is_running(), "a bubble line doesn't open the dialogue UI")


## Presses the advance key until a question shows (or the timeline ends).
func _advance_to_choice(max_presses := 20) -> bool:
	var d := _dialogic()
	for i in max_presses:
		await _seconds(0.15)
		if d.current_state == d.States.AWAITING_CHOICE:
			return true
		if not _runner().is_running():
			return false
		d.Inputs.handle_input()
	return d.current_state == d.States.AWAITING_CHOICE


## Picks reply `index` (1-based) once the reply buttons are on screen.
func _pick(index: int) -> void:
	var d := _dialogic()
	for i in 20:
		var b = d.Choices.get_choice_button(index)
		if b and b.visible and d.Choices._choice_blocker.is_stopped():
			b.choice_selected.emit()
			return
		if not (b and b.visible):
			d.Inputs.handle_input()  # choices may wait for one more press to reveal
		await _seconds(0.15)
	check(false, "reply %d never became selectable" % index)


func _advance_to_end(max_presses := 30) -> void:
	for i in max_presses:
		if not _runner().is_running():
			return
		await _seconds(0.15)
		_dialogic().Inputs.handle_input()


func _test_npc_dialogue_and_choices() -> void:
	var story := _story()
	story.reset()
	player.known_forms.erase(&"golem")
	var npc: NPC = zone.get_node("NPCs/NPC_birdie")
	npc.talks = 0
	_place(npc.global_position + Vector2(20, -2))
	await _frames(5)
	npc.interact(player)
	await _frames(3)
	check(_runner().is_running(), "talking to an NPC with a timeline opens the dialogue UI")
	check(player.process_mode == Node.PROCESS_MODE_DISABLED, "the player is frozen during dialogue")
	var layout = get_tree().get_meta("dialogic_layout_node", null)
	check(layout != null and layout.find_child("VerticalLayer", true, false) != null, "the vertical dialogue window is the layout in use")
	var at_choice := await _advance_to_choice()
	check(at_choice, "the Birdie timeline reaches a choice")
	var info: Dictionary = _dialogic().Choices.get_current_question_info()
	var locked: Array = info.choices.filter(func(c): return c.disabled)
	check(locked.size() == 1, "the reply needing the Golem form is locked without it")
	var actor := DialogueActor.find(get_tree(), &"birdie")
	check(actor != null, "Birdie has a DialogueActor")
	await _pick(1)
	await _advance_to_end()
	check(story.has(&"birdie_mirror"), "picking a reply sets its story flag")
	check(not _runner().is_running() and player.process_mode != Node.PROCESS_MODE_DISABLED, "the player moves again when the dialogue ends")
	check(npc.talks == 1 and story.get_flag(&"talked:birdie") == 1, "a finished conversation counts as a talk")

	# Second talk: the reply gated on the earlier choice is now open.
	npc.interact(player)
	await _frames(3)
	at_choice = await _advance_to_choice()
	info = _dialogic().Choices.get_current_question_info()
	check(at_choice and info.choices.filter(func(c): return c.disabled).is_empty(), "an earlier choice unlocks a reply in a later conversation")
	await _pick(2)
	await _advance_to_end()
	story.reset()


func _test_dialogue_zone() -> void:
	var story := _story()
	story.reset()
	var dz: DialogueZone = zone.get_node("DialogueZones/XField")
	_place(dz.global_position + Vector2(60, 30))
	await _frames(5)
	_place(dz.global_position + Vector2(0, 30))
	await _frames(5)
	check(_runner().is_running(), "walking into a dialogue zone starts its timeline")
	check(story.has(dz.flag_id()), "a once-only zone records that it played")
	var at_choice := await _advance_to_choice()
	var x_actor := DialogueActor.find(get_tree(), &"x")
	check(at_choice and x_actor != null and not x_actor._loop_anim.is_empty(), "an Actor event loops an animation on a world character during a line")
	await _pick(1)
	await _advance_to_end()
	check(x_actor._loop_anim.is_empty(), "looping actor animations stop when the timeline ends")
	check(story.has(&"x_backed_off"), "the zone's choice set its flag")
	_place(dz.global_position + Vector2(60, 30))
	await _frames(5)
	_place(dz.global_position + Vector2(0, 30))
	await _frames(5)
	check(not _runner().is_running(), "a once-only zone doesn't fire again")
	_place(Vector2(-600, -2))
	await _frames(3)
	story.reset()
