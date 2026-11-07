extends Ability
## Doppler · Special · Turn into the nearest NPC or enemy. Visual only: copies
## colour + size. Enemies of the copied type ignore Doppler until it attacks.

func _configure() -> void:
	display_name = "Disguise"
	cooldown = 0.4
	takes_control = false
	damaging = false


func _start() -> void:
	if player.disguise_id != &"":
		player.break_disguise()
		return
	var best: Node2D = null
	var best_d := 320.0
	for n in player.get_tree().get_nodes_in_group("enemies") + player.get_tree().get_nodes_in_group("npcs"):
		if n.has_method("is_dead") and n.is_dead():
			continue
		var d := (n as Node2D).global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = n
	if best == null:
		Juice.popup_text(player, center() + Vector2(0, -16), "no one to copy", Color(0.7, 0.7, 0.8), 9)
		return
	if best is Enemy:
		var e := best as Enemy
		player.set_disguise(e.data.id, e.data.color, e.data.size)
	else:
		player.set_disguise(&"npc", best.get("look_color"), best.get("look_size"))
