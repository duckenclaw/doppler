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
	await _test_four_way_aim()
	await _test_strike_up()
	await _test_grapple_pin_and_throw()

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
	player.set_form(id, true)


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
	for a in ["left", "right", "jump", "crouch", "primary", "secondary", "special", "evasion", "form_1", "form_2", "form_3", "form_4"]:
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
	check(not player.set_form(&"golem"), "growing into Golem is blocked under a low ceiling")
	check(player.form.id == &"doppler", "form unchanged when blocked")
	player.set("_switch_cd", 0.0)
	check(player.set_form(&"froggy"), "shrinking into Froggy is allowed")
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
	check(player.disguise_id == &"npc" and player.body_rect.color == npc.look_color, "Disguise copies the NPC's look")
	check(player.body_rect.self_modulate == Color.WHITE, "disguise flash clears")
	for id in [&"golem", &"birdie", &"x", &"froggy", &"doppler"]:
		player.set("_switch_cd", 0.0)
		player.set_form(id)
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
