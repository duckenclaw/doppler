extends Ability
## Birdie · Secondary · Grenade: bouncy ball, explodes after 3 s. Sideways is a
## lob; W tosses it straight up, S drops it straight down.

func _configure() -> void:
	display_name = "Grenade"
	cooldown = 0.9
	takes_control = false
	up_boost = 160.0


func _start() -> void:
	var g := Grenade.new()
	g.source = player
	var a := aim()
	var v := Vector2(a.x * 280, -260)
	if a.y < 0.0:
		v = Vector2(0, -480)
	elif a.y > 0.0:
		v = Vector2(0, 160)
	g.global_position = center() + Vector2(a.x * 10, a.y * 10 - 6)
	player.get_parent().add_child(g)
	g.linear_velocity = v   # aim only: the thrower's momentum is not added
	g.angular_velocity = dir() * 12.0
	Juice.squash(player.visual, Vector2(1.15, 0.9), 0.1)
