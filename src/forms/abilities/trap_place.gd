extends Ability
## Froggy · Special · Trap: leave a ball floating in place at Froggy's position
## that explodes near enemies. Grapple can catch and throw it.

const MAX_TRAPS := 3


func _configure() -> void:
	display_name = "Trap"
	cooldown = 0.5
	takes_control = false
	damaging = false


func _start() -> void:
	var traps := player.get_tree().get_nodes_in_group("traps")
	if traps.size() >= MAX_TRAPS:
		traps[0].detonate()
	var tr := Trap.new()
	tr.source = player
	player.get_parent().add_child(tr)
	tr.global_position = center()   # floats right where Froggy is
	Juice.burst(player, center(), Color(0.5, 0.9, 0.4), 6, 80.0, 3.0)
