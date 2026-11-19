class_name DamageInfo
extends RefCounted
## Everything a single hit carries. Built by attacks, consumed by receive_hit().

var amount: float = 0.0
var knockback: Vector2 = Vector2.ZERO
var source: Node = null
var hitstop: float = 0.0          ## freeze-frame seconds applied on hit
var shake: float = 0.0            ## camera trauma on hit
var stun: float = 0.0             ## seconds the target loses control
var launch: bool = false          ## force the Launched state regardless of knockback
var terrain_bonus: float = 1.0    ## multiplier on terrain impact damage while launched
var team: StringName = &"player"
var tags: PackedStringArray = []
var sticky: float = 0.0           ## seconds of Sticky to apply
var breaks_blocks: bool = false
var lift: float = 0.0              ## juggle: upward speed given to the target (grows per airborne hit)


static func make(amount_: float, knockback_: Vector2, source_: Node, hitstop_: float = 0.04,
		shake_: float = 0.1) -> DamageInfo:
	var d := DamageInfo.new()
	d.amount = amount_
	d.knockback = knockback_
	d.source = source_
	d.hitstop = hitstop_
	d.shake = shake_
	if source_ and "team" in source_:
		d.team = source_.team
	return d


func duplicate_info() -> DamageInfo:
	var d := DamageInfo.new()
	for p in ["amount", "knockback", "source", "hitstop", "shake", "stun", "launch", "terrain_bonus", "team", "tags", "sticky", "breaks_blocks", "lift"]:
		d.set(p, get(p))
	return d
