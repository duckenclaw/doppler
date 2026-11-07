extends Ability
## Birdie · Secondary · Grenade: bouncy ball, explodes after 3 s.

func _configure() -> void:
	display_name = "Grenade"
	cooldown = 0.9
	takes_control = false


func _start() -> void:
	var g := Grenade.new()
	g.source = player
	g.global_position = center() + Vector2(dir() * 10, -6)
	player.get_parent().add_child(g)
	g.linear_velocity = Vector2(dir() * 280, -260) + player.velocity * 0.5
	g.angular_velocity = dir() * 12.0
	Juice.squash(player.visual, Vector2(1.15, 0.9), 0.1)
