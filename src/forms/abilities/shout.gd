extends Ability
## Doppler · Secondary · Shout: cone that pushes and stuns. No damage.

func _configure() -> void:
	display_name = "Shout"
	cooldown = 0.8
	takes_control = true


func _start() -> void:
	player.velocity.x = 0.0
	Juice.squash(player.visual, Vector2(1.3, 0.8), 0.25)
	Juice.shake(0.2)
	Juice.ring(player, front(Vector2(20, 0)), 60.0, Color(0.9, 0.9, 1.0), 0.25)
	var info := DamageInfo.make(0.0, Vector2(330 * dir(), -140), player, 0.03, 0.0)
	info.stun = 1.0
	hit(front(Vector2(55, 0)), Vector2(100, 60), info)


func _update(delta: float) -> bool:
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, 2000.0 * delta)
	player.move_and_slide()
	return t >= 0.25
