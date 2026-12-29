class_name Projectile
extends Area2D
## Straight/arcing projectile used by Birdie's Shot, Froggy's Slime Spit and the
## Spitter. Bashable (Froggy) and reflectable (Golem's Stoneskin): both just flip
## `team` and `velocity`.

var team: StringName = &"player"
var source: Node
var velocity := Vector2.ZERO
var damage := 4.0
var gravity_scale := 0.0
var lifetime := 2.0
var knockback := 120.0
var sticky := 0.0
var lift := 0.0                ## juggle lift given on hit
var color := Color.WHITE
var size := Vector2(6, 6)
var hitstop := 0.02
var bashable := true

var _rect: ColorRect


static func create(team_: StringName, source_: Node, velocity_: Vector2, damage_: float,
		color_: Color, size_: Vector2) -> Projectile:
	var p := Projectile.new()
	p.team = team_
	p.source = source_
	p.velocity = velocity_
	p.damage = damage_
	p.color = color_
	p.size = size_
	return p


func _ready() -> void:
	add_to_group("projectiles")
	add_to_group("bashable")
	collision_layer = Combat.L_PROJECTILE
	_update_mask()
	monitorable = true
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	add_child(cs)
	_rect = ColorRect.new()
	_rect.color = color
	_rect.size = size
	_rect.position = -size * 0.5
	add_child(_rect)
	body_entered.connect(_on_body_entered)


func _update_mask() -> void:
	var target := Combat.L_ENEMY if team == &"player" else Combat.L_PLAYER
	collision_mask = Combat.SOLID | target


func _physics_process(delta: float) -> void:
	velocity.y += 1500.0 * gravity_scale * delta
	global_position += velocity * delta
	rotation = velocity.angle()
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.has_method("receive_hit") and ("team" in body) and body.team != team:
		var info := DamageInfo.make(damage, velocity.normalized() * knockback, source, hitstop, 0.05)
		info.team = team
		info.sticky = sticky
		info.lift = lift
		info.stun = 0.1
		var r := Combat.deal(body, info)
		if r == Combat.Result.PARRIED:
			reflect(body)
			return
		if r == Combat.Result.IGNORED:
			return
		_pop()   # hit, or stopped by a shield
		return
	if body is StaticBody2D or body is TileMapLayer:
		if body.has_method("receive_hit") and team == &"player":
			var bi := DamageInfo.make(damage, Vector2.ZERO, source, 0.0, 0.0)
			body.receive_hit(bi)
		_pop()


## Send it back the other way for the other team.
func reflect(new_source: Node, new_velocity: Vector2 = Vector2.ZERO) -> void:
	team = &"player" if team == &"enemy" else &"enemy"
	source = new_source
	velocity = new_velocity if new_velocity != Vector2.ZERO else -velocity * 1.4
	damage *= 1.5
	lifetime = 2.0
	_rect.color = Color(0.6, 1.0, 1.0) if team == &"player" else color
	_update_mask()
	Juice.burst(self, global_position, Color.WHITE, 8, 160.0, 3.0)


## Bash interface: pushed in `dir`.
func bash_push(dir: Vector2, by: Node) -> void:
	reflect(by, dir * maxf(velocity.length(), 420.0))


func _pop() -> void:
	Juice.burst(self, global_position, color, 6, 120.0, 3.0, 0.25)
	queue_free()
