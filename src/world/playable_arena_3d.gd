class_name PlayableArena3D
extends RefCounted
## Pure deterministic 3D walkable arena (XZ ground plane + Y terraces/steps + wall pillars).
## Scenery meshes and visual details never alter collision or walkable boundaries.


class ArenaBlock3D:
	extends RefCounted
	var id: String
	var aabb: AABB
	var is_wall: bool
	var kind: String

	func _init(p_id: String, p_aabb: AABB, p_is_wall: bool = false, p_kind: String = "terrace") -> void:
		id = p_id
		aabb = p_aabb
		is_wall = p_is_wall
		kind = p_kind

	func top_y() -> float:
		return aabb.position.y + aabb.size.y


var arena_xz_bounds: Rect2 = Rect2(-9.0, -9.0, 18.0, 18.0)
var floor_y: float = 0.0
var blocks: Array[ArenaBlock3D] = []


static func create_cave_altar_greybox() -> PlayableArena3D:
	var arena := PlayableArena3D.new()
	# North-High / South-Open 45-degree cave altar greybox (south-east +X/+Z stays open to camera).
	arena.arena_xz_bounds = Rect2(-8.5, -8.5, 17.0, 17.0)
	arena.floor_y = 0.0

	# Low west stone step (0.65m high) for jump/elevation validation.
	arena.blocks.append(ArenaBlock3D.new(
		"cave_step_west",
		AABB(Vector3(-4.2, 0.0, 0.2), Vector3(3.0, 0.65, 3.2)),
		false,
		"step"
	))
	# Higher north-west lookout terrace (1.30m high), climbable from cave_step_west.
	arena.blocks.append(ArenaBlock3D.new(
		"cave_terrace_nw",
		AABB(Vector3(-8.0, 0.0, -3.4), Vector3(3.8, 1.30, 5.2)),
		false,
		"terrace"
	))
	# Raised northern ritual altar (0.65m high) hosting the debug encounter target.
	arena.blocks.append(ArenaBlock3D.new(
		"cave_altar_north",
		AABB(Vector3(-3.2, 0.0, -7.8), Vector3(6.4, 0.65, 4.4)),
		false,
		"altar"
	))
	# Broad step leading up onto the north altar (0.32m high, smooth step-up assist).
	arena.blocks.append(ArenaBlock3D.new(
		"cave_altar_step",
		AABB(Vector3(-1.8, 0.0, -3.4), Vector3(3.6, 0.32, 1.5)),
		false,
		"step"
	))
	# North-east & west carved stone pillars (blocking obstacles carrying cave torches).
	arena.blocks.append(ArenaBlock3D.new(
		"cave_pillar_ne",
		AABB(Vector3(4.6, 0.0, -5.8), Vector3(1.5, 4.4, 1.5)),
		true,
		"pillar"
	))
	arena.blocks.append(ArenaBlock3D.new(
		"cave_pillar_w",
		AABB(Vector3(-6.4, 0.0, 3.8), Vector3(1.5, 4.4, 1.5)),
		true,
		"pillar"
	))
	return arena


func sample_ground_y_below(x: float, z: float, current_y: float) -> float:
	var best_y: float = floor_y
	for block: ArenaBlock3D in blocks:
		if block.is_wall:
			continue
		var min_p: Vector3 = block.aabb.position
		var max_p: Vector3 = block.aabb.end
		if x >= min_p.x and x <= max_p.x and z >= min_p.z and z <= max_p.z:
			var top: float = block.top_y()
			if top <= current_y + 0.08 and top > best_y:
				best_y = top
	return best_y


func is_projectile_blocked(pos: Vector3, radius: float) -> bool:
	if pos.x - radius < arena_xz_bounds.position.x or pos.x + radius > arena_xz_bounds.end.x:
		return true
	if pos.z - radius < arena_xz_bounds.position.y or pos.z + radius > arena_xz_bounds.end.y:
		return true
	for block: ArenaBlock3D in blocks:
		if not block.is_wall:
			continue
		var min_p: Vector3 = block.aabb.position
		var max_p: Vector3 = block.aabb.end
		var cx: float = clampf(pos.x, min_p.x, max_p.x)
		var cz: float = clampf(pos.z, min_p.z, max_p.z)
		var dx: float = pos.x - cx
		var dz: float = pos.z - cz
		if dx * dx + dz * dz < radius * radius and pos.y >= min_p.y and pos.y <= max_p.y:
			return true
	return false


func resolve_cylinder_motion(
	foot_pos: Vector3,
	radius: float,
	height: float,
	velocity: Vector3,
	was_grounded: bool,
	dt: float
) -> Dictionary:
	var next_pos: Vector3 = foot_pos
	var next_vel: Vector3 = velocity
	var grounded: bool = false
	var floor_id: String = "cave_main_floor"

	# 1) Horizontal XZ integration.
	next_pos.x += next_vel.x * dt
	next_pos.z += next_vel.z * dt

	# Clamp to outer arena XZ boundaries.
	var min_x: float = arena_xz_bounds.position.x + radius
	var max_x: float = arena_xz_bounds.end.x - radius
	var min_z: float = arena_xz_bounds.position.y + radius
	var max_z: float = arena_xz_bounds.end.y - radius
	if next_pos.x < min_x:
		next_pos.x = min_x
		next_vel.x = 0.0
	elif next_pos.x > max_x:
		next_pos.x = max_x
		next_vel.x = 0.0
	if next_pos.z < min_z:
		next_pos.z = min_z
		next_vel.z = 0.0
	elif next_pos.z > max_z:
		next_pos.z = max_z
		next_vel.z = 0.0

	# Push out horizontally from walls & blocks taller than step-assist clearance.
	var step_up_target_y: float = next_pos.y
	for block: ArenaBlock3D in blocks:
		var top: float = block.top_y()
		var bottom: float = block.aabb.position.y
		if next_pos.y + height <= bottom or next_pos.y >= top - 0.02:
			continue
		var min_p: Vector3 = block.aabb.position
		var max_p: Vector3 = block.aabb.end
		var cx: float = clampf(next_pos.x, min_p.x, max_p.x)
		var cz: float = clampf(next_pos.z, min_p.z, max_p.z)
		var dx: float = next_pos.x - cx
		var dz: float = next_pos.z - cz
		var dist_sq: float = dx * dx + dz * dz
		if dist_sq >= radius * radius:
			continue

		# Smooth low-step climb when grounded (makes 45-deg stairs effortless).
		if not block.is_wall and was_grounded and (top - next_pos.y) <= DebugTuning.DEBUG_STEP_ASSIST_HEIGHT:
			step_up_target_y = maxf(step_up_target_y, top)
			continue

		if dist_sq > 0.000001:
			var dist: float = sqrt(dist_sq)
			var push: float = radius - dist
			next_pos.x += (dx / dist) * push
			next_pos.z += (dz / dist) * push
		else:
			# Inside block XZ rectangle; push out along shortest axis.
			var pen_left: float = absf(next_pos.x - min_p.x)
			var pen_right: float = absf(max_p.x - next_pos.x)
			var pen_north: float = absf(next_pos.z - min_p.z)
			var pen_south: float = absf(max_p.z - next_pos.z)
			var m: float = minf(minf(pen_left, pen_right), minf(pen_north, pen_south))
			if m == pen_left:
				next_pos.x = min_p.x - radius
			elif m == pen_right:
				next_pos.x = max_p.x + radius
			elif m == pen_north:
				next_pos.z = min_p.z - radius
			else:
				next_pos.z = max_p.z + radius

	if step_up_target_y > next_pos.y:
		next_pos.y = step_up_target_y

	# 2) Vertical Y integration & landing onto floor or walkable terraces.
	var prev_y: float = next_pos.y
	next_pos.y += next_vel.y * dt

	if next_vel.y <= 0.0:
		var best_y: float = -INF
		if prev_y >= floor_y - 0.05 and next_pos.y <= floor_y:
			best_y = floor_y
			floor_id = "cave_main_floor"
		for block: ArenaBlock3D in blocks:
			if block.is_wall:
				continue
			var min_p: Vector3 = block.aabb.position
			var max_p: Vector3 = block.aabb.end
			var cx: float = clampf(next_pos.x, min_p.x, max_p.x)
			var cz: float = clampf(next_pos.z, min_p.z, max_p.z)
			var dx: float = next_pos.x - cx
			var dz: float = next_pos.z - cz
			if dx * dx + dz * dz > radius * radius:
				continue
			var top: float = block.top_y()
			# Gentle ledge-landing assist (0.08m tolerance) when descending onto terraces.
			if prev_y >= top - 0.08 and next_pos.y <= top and top > best_y:
				best_y = top
				floor_id = block.id
		if best_y > -INF:
			next_pos.y = best_y
			next_vel.y = 0.0
			grounded = true

	if next_pos.y < floor_y:
		next_pos.y = floor_y
		next_vel.y = 0.0
		grounded = true
		floor_id = "cave_main_floor"

	return {
		"position": next_pos,
		"velocity": next_vel,
		"grounded": grounded,
		"floor_id": floor_id,
	}


func clamp_camera_focus(target: Vector3) -> Vector3:
	return Vector3(
		clampf(target.x, arena_xz_bounds.position.x + 2.5, arena_xz_bounds.end.x - 2.5),
		clampf(target.y, 0.0, 2.5),
		clampf(target.z, arena_xz_bounds.position.y + 2.5, arena_xz_bounds.end.y - 2.5)
	)
