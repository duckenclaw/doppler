extends Ability
## Doppler · Special · Disguise: become the nearest enemy or person, with its
## body, movement and moves (see DopplerPlayer.become()). The copied creature
## sets how long the copy lasts and the cooldown once Doppler leaves it.

const RANGE := 320.0


func _configure() -> void:
	display_name = "Disguise"
	cooldown = 0.4             # only after a failed try; a copy sets its own
	takes_control = false
	damaging = false


func _start() -> void:
	var target := _nearest_creature()
	if target == null:
		Juice.popup_text(player, center() + Vector2(0, -16), "no one to copy", Color(0.7, 0.7, 0.8), 9)
		return
	player.become(target, false, self)


func _nearest_creature() -> FormData:
	var best: FormData = null
	var best_d := RANGE
	for n in player.get_tree().get_nodes_in_group("enemies") + player.get_tree().get_nodes_in_group("npcs"):
		if n.has_method("is_dead") and n.is_dead():
			continue
		var c: FormData = n.creature()
		var d := (n as Node2D).global_position.distance_to(player.global_position)
		if c and c.has_moves() and d < best_d:
			best_d = d
			best = c
	return best
