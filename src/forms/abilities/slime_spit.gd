extends Ability
## Froggy · Secondary · Slime Spit: makes enemies Sticky (spreads on contact,
## links them together, extra terrain damage).

func _configure() -> void:
	display_name = "Slime Spit"
	cooldown = 0.45
	takes_control = false
	up_boost = 160.0


func _start() -> void:
	var a := aim()
	var p := Projectile.create(&"player", player, a * 460.0, 2.0, Color(0.45, 1.0, 0.35), Vector2(8, 8))
	p.gravity_scale = 0.0   # flies straight along the aim
	p.sticky = 6.0
	p.knockback = 60.0
	p.global_position = center() + a * 10.0
	player.get_parent().add_child(p)
	Juice.squash(player.visual, Vector2(1.2, 0.85), 0.1)
