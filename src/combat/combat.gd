class_name Combat
extends RefCounted
## Stateless combat helpers: physics layers, shape queries for attacks, dealing
## damage with all the game-feel side effects, and radial explosions.

# Physics layer bits (see project.godot [layer_names] and docs/gdd/tech/physics-layers.md).
# Layers 4, 5 and 10 are free: attacks are shape queries (query_rect) rather than
# hitbox Areas, and NPCs are plain Node2Ds found through the "npcs" group.
const L_TERRAIN := 1
const L_PLAYER := 1 << 1
const L_ENEMY := 1 << 2
const L_PROJECTILE := 1 << 5
const L_MOVABLE := 1 << 6
const L_MIST := 1 << 7
const L_BREAKABLE := 1 << 8
const L_NPC := 1 << 9

const SOLID := L_TERRAIN | L_MIST | L_BREAKABLE

enum Result { IGNORED, HIT, PARRIED, BLOCKED }

## Recent attack shapes for the debug hitbox overlay: [{rect, color, until}]
static var debug_shapes: Array = []
static var debug_draw := false


## All bodies/areas overlapping a world-space rectangle on `mask`.
static func query_rect(ctx: Node2D, center: Vector2, size: Vector2, mask: int,
		bodies: bool = true, areas: bool = false) -> Array:
	var shape := RectangleShape2D.new()
	shape.size = size
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, center)
	params.collision_mask = mask
	params.collide_with_bodies = bodies
	params.collide_with_areas = areas
	if ctx is CollisionObject2D:
		params.exclude = [(ctx as CollisionObject2D).get_rid()]
	if debug_draw:
		debug_shapes.append({"rect": Rect2(center - size * 0.5, size), "until": Time.get_ticks_msec() + 120})
	var out: Array = []
	for hit in ctx.get_world_2d().direct_space_state.intersect_shape(params, 32):
		var c = hit.get("collider")
		if c and not out.has(c):
			out.append(c)
	return out


## Bodies overlapping a circle.
static func query_circle(ctx: Node2D, center: Vector2, radius: float, mask: int,
		bodies: bool = true, areas: bool = false) -> Array:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, center)
	params.collision_mask = mask
	params.collide_with_bodies = bodies
	params.collide_with_areas = areas
	if ctx is CollisionObject2D:
		params.exclude = [(ctx as CollisionObject2D).get_rid()]
	if debug_draw:
		debug_shapes.append({"rect": Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), "until": Time.get_ticks_msec() + 120})
	var out: Array = []
	for hit in ctx.get_world_2d().direct_space_state.intersect_shape(params, 32):
		var c = hit.get("collider")
		if c and not out.has(c):
			out.append(c)
	return out


## Raycast; returns the intersect_ray dictionary (empty if nothing).
static func ray(ctx: Node2D, from: Vector2, to: Vector2, mask: int, exclude: Array = []) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(from, to, mask)
	q.exclude = exclude
	q.collide_with_areas = false
	return ctx.get_world_2d().direct_space_state.intersect_ray(q)


## Deal a hit to `target`. Returns a Combat.Result. Handles hitstop, shake,
## damage numbers, sparks and the combo counter so every attack feels the same.
static func deal(target: Object, info: DamageInfo) -> int:
	if target == null or not is_instance_valid(target) or not target.has_method("receive_hit"):
		return Result.IGNORED
	var result: int = target.receive_hit(info)
	if result == Result.HIT and target is Node2D:
		var t := target as Node2D
		var juice := t.get_node_or_null("/root/Juice")
		if juice:
			juice.hitstop(info.hitstop)
			juice.shake(info.shake)
			if info.amount > 0.0:
				var col := Color(1, 0.95, 0.6) if info.team == &"player" else Color(1, 0.35, 0.35)
				juice.damage_number(t, t.global_position + Vector2(0, -20), info.amount, col)
				juice.burst(t, t.global_position + Vector2(0, -8), Color(1, 1, 0.85), 6 + int(info.amount * 0.4),
						140.0 + info.knockback.length() * 0.2, 3.0, 0.3, 50.0, info.knockback.normalized() if info.knockback != Vector2.ZERO else Vector2.UP)
			if info.team == &"player" and info.amount > 0.0:
				juice.register_hit()
	return result


## Radial explosion: damages + knocks back everything on `mask` within radius,
## pushes rigid bodies, breaks breakables.
static func explode(ctx: Node2D, center: Vector2, radius: float, damage: float, force: float,
		source: Node, mask: int, team: StringName = &"player") -> int:
	var hits := 0
	for body in query_circle(ctx, center, radius, mask | L_MOVABLE | L_BREAKABLE):
		if not (body is Node2D):
			continue
		var b := body as Node2D
		var dir := (b.global_position - center)
		dir = dir.normalized() if dir.length() > 1.0 else Vector2.UP
		dir = (dir + Vector2(0, -0.6)).normalized()
		var falloff := clampf(1.0 - (b.global_position - center).length() / (radius * 1.4), 0.35, 1.0)
		if body is RigidBody2D:
			(body as RigidBody2D).apply_central_impulse(dir * force * falloff * (body as RigidBody2D).mass * 0.8)
			continue
		var info := DamageInfo.make(damage * falloff, dir * force * falloff, source, 0.06, 0.0)
		info.team = team
		info.launch = true
		info.stun = 0.4
		info.breaks_blocks = true
		if deal(body, info) == Result.HIT:
			hits += 1
	var juice := ctx.get_node_or_null("/root/Juice")
	if juice:
		juice.shake(0.45)
		juice.hitstop(0.05)
		juice.ring(ctx, center, radius, Color(1, 0.8, 0.3))
		juice.burst(ctx, center, Color(1, 0.6, 0.2), 26, 320.0, 6.0, 0.5)
		juice.burst(ctx, center, Color(1, 1, 0.7), 10, 200.0, 4.0, 0.3)
	return hits


## Direction (sign) from a to b on the x axis, never 0.
static func side(a: Node2D, b: Node2D, fallback: int = 1) -> int:
	var d := signi(int(b.global_position.x - a.global_position.x))
	return d if d != 0 else fallback
