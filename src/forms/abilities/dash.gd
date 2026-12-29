extends Ability
## Birdie · Evasion · Dash: 1 s recharge, available again only after landing.
## Enemies dashed through take a little damage and get lifted into the air
## (a juggle starter).

const SPEED := 640.0
const DURATION := 0.15
const DAMAGE := 5.0
const LIFT := 320.0                ## juggle lift on enemies already in the air
const POP := Vector2(120.0, -300.0)  ## knockback that pops grounded enemies up

var _dir := Vector2.RIGHT


func _configure() -> void:
	display_name = "Dash"
	cooldown = 1.0
	damaging = false


func can_start() -> bool:
	return cd_left <= 0.0 and player.dash_ready


func _start() -> void:
	_dir = aim8()
	player.dash_ready = player.is_on_floor()
	Juice.squash(player.visual, Vector2(1.4, 0.7), 0.15)
	Juice.burst(player, center(), Color(0.6, 0.85, 1.0), 8, 120.0, 3.0, 0.3, 30.0, -_dir)


func _update(_delta: float) -> bool:
	player.velocity = _dir * SPEED
	player.move_and_slide()
	_hit_through()
	if fmod(t, 0.03) < 0.01:
		_afterimage()
	if t >= DURATION:
		player.velocity *= 0.45
		return true
	return false


func _hit_through() -> void:
	var info := DamageInfo.make(DAMAGE, Vector2(signf(_dir.x) * POP.x, POP.y), player, 0.05, 0.15)
	info.lift = LIFT
	info.stun = 0.4
	hit(center(), player.form.size + Vector2(16, 12), info)


func _afterimage() -> void:
	var r := ColorRect.new()
	r.color = Color(0.6, 0.85, 1.0, 0.5)
	r.size = player.form.size
	r.global_position = player.global_position - Vector2(player.form.size.x * 0.5, player.form.size.y)
	player.get_parent().add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "modulate:a", 0.0, 0.2)
	tw.tween_callback(r.queue_free)


func grants_invulnerability() -> bool:
	return true


func cancellable() -> bool:
	return t >= DURATION * 0.6
