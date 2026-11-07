extends Ability
## Birdie · Primary · Shot: fast projectile (hold W to aim up, S in air to aim down).

func _configure() -> void:
	display_name = "Shot"
	cooldown = 0.16
	takes_control = false


func _start() -> void:
	var d := Vector2(dir(), 0)
	if Input.is_action_pressed("up"):
		d = Vector2(0, -1) if absf(Input.get_axis("left", "right")) < 0.01 else Vector2(dir(), -1).normalized()
	elif Input.is_action_pressed("crouch") and not player.is_on_floor():
		d = Vector2(0, 1)
	var p := Projectile.create(&"player", player, d * 900.0, 4.0, Color(0.6, 0.85, 1.0), Vector2(8, 4))
	p.knockback = 140.0
	p.global_position = center() + d * 10.0
	player.get_parent().add_child(p)
	if not player.is_on_floor():
		player.velocity -= d * 25.0
	Juice.burst(player, center() + d * 12.0, Color(0.8, 0.95, 1.0), 4, 120.0, 2.0, 0.15, 30.0, d)
	Juice.squash(player.visual, Vector2(0.9, 1.1), 0.08)
