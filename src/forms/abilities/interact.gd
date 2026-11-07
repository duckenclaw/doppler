extends Ability
## Doppler · Primary · Interact: talk to the nearest NPC / use an object.

func _configure() -> void:
	display_name = "Interact"
	cooldown = 0.25
	takes_control = false
	damaging = false


func _start() -> void:
	var best: Node2D = null
	var best_d := 48.0
	for n in player.get_tree().get_nodes_in_group("interactable"):
		var d := (n as Node2D).global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = n
	if best and best.has_method("interact"):
		best.interact(player)
	else:
		Juice.popup_text(player, center() + Vector2(0, -16), "...", Color(0.7, 0.7, 0.8), 10)
