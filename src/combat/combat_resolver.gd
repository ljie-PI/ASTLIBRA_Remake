class_name CombatResolver
extends RefCounted
## Pure deterministic 3D combat resolution: vertical-tolerant melee sweep arcs,
## independent 3D projectiles, 140-degree front guard blocking, and resource gains.


func resolve_melee(
	tick: int,
	player: PlayerController,
	dummy: TrainingDummy,
	tick_events: Array[CombatTypes.CombatEvent]
) -> void:
	if dummy.hp <= 0 or player.attack_hit_confirmed:
		return
	if player.is_target_in_melee_arc(dummy.foot_position, DebugTuning.DEBUG_DUMMY_RADIUS, DebugTuning.DEBUG_DUMMY_HEIGHT):
		player.attack_hit_confirmed = true
		dummy.apply_damage(DebugTuning.DEBUG_ATTACK_DAMAGE)
		var st_gained: int = player.gain_st(DebugTuning.DEBUG_ATTACK_ST_GAIN)
		tick_events.append(CombatTypes.CombatEvent.new(
			tick,
			"melee_hit",
			PlayerController.ACTOR_ID,
			TrainingDummy.ACTOR_ID,
			{
				"damage": DebugTuning.DEBUG_ATTACK_DAMAGE,
				"dummy_hp_after": dummy.hp,
				"st_gained": st_gained,
				"st_after": player.st,
			}
		))


func step_projectiles(
	tick: int,
	dt: float,
	arena: PlayableArena3D,
	player: PlayerController,
	dummy: TrainingDummy,
	projectiles: Array[CombatTypes.Projectile3D],
	tick_events: Array[CombatTypes.CombatEvent]
) -> void:
	for proj: CombatTypes.Projectile3D in projectiles:
		if not proj.active:
			continue
		proj.position += proj.velocity * dt
		proj.ttl_ticks -= 1

		if proj.faction == CombatTypes.Faction.PLAYER:
			if dummy.hp > 0 and _sphere_hits_cylinder(
				proj.position, proj.radius,
				dummy.foot_position, DebugTuning.DEBUG_DUMMY_RADIUS, DebugTuning.DEBUG_DUMMY_HEIGHT
			):
				proj.active = false
				dummy.apply_damage(proj.damage)
				tick_events.append(CombatTypes.CombatEvent.new(
					tick,
					"skill_hit",
					PlayerController.ACTOR_ID,
					TrainingDummy.ACTOR_ID,
					{
						"projectile_id": proj.id,
						"skill_id": proj.skill_id,
						"damage": proj.damage,
						"dummy_hp_after": dummy.hp,
					}
				))
				continue
		else:
			if player.hp > 0 and _sphere_hits_cylinder(
				proj.position, proj.radius,
				player.foot_position, DebugTuning.DEBUG_PLAYER_RADIUS, DebugTuning.DEBUG_PLAYER_HEIGHT
			):
				proj.active = false
				if player.can_block_incoming_from(proj.position):
					player.apply_guard_block(tick, TrainingDummy.ACTOR_ID, tick_events)
				else:
					player.apply_damage(tick, proj.damage, TrainingDummy.ACTOR_ID, tick_events)
				continue

		if proj.ttl_ticks <= 0 or arena.is_projectile_blocked(proj.position, proj.radius):
			proj.active = false
			tick_events.append(CombatTypes.CombatEvent.new(
				tick,
				"projectile_expired",
				PlayerController.ACTOR_ID if proj.faction == CombatTypes.Faction.PLAYER else TrainingDummy.ACTOR_ID,
				"",
				{"projectile_id": proj.id, "skill_id": proj.skill_id}
			))

	var write_idx: int = 0
	for read_idx: int in range(projectiles.size()):
		if projectiles[read_idx].active:
			projectiles[write_idx] = projectiles[read_idx]
			write_idx += 1
	projectiles.resize(write_idx)


func _sphere_hits_cylinder(
	sphere_pos: Vector3,
	sphere_r: float,
	cyl_foot: Vector3,
	cyl_r: float,
	cyl_h: float
) -> bool:
	var clamped_y: float = clampf(sphere_pos.y, cyl_foot.y, cyl_foot.y + cyl_h)
	var dy: float = sphere_pos.y - clamped_y
	if absf(dy) > sphere_r + 0.65:
		return false
	var dx: float = sphere_pos.x - cyl_foot.x
	var dz: float = sphere_pos.z - cyl_foot.z
	var combined_r: float = sphere_r + cyl_r
	return (dx * dx + dz * dz) <= (combined_r * combined_r)
