class_name TrainingDummy
extends RefCounted
## M1 45-degree greybox debug target for validating melee sweep, ranged projectiles,
## telegraphing, ground warning rings, and 140-degree guard blocking.
## Explicitly a debug test fixture, not an original ASTLIBRA enemy.

const ACTOR_ID: String = "debug_dummy"

var foot_position: Vector3 = Vector3.ZERO
var velocity: Vector3 = Vector3.ZERO
var facing_xz: Vector2 = Vector2(0.0, 1.0)
var hp: int = DebugTuning.DEBUG_DUMMY_MAX_HP
var max_hp: int = DebugTuning.DEBUG_DUMMY_MAX_HP
var break_gauge: int = DebugTuning.DEBUG_DUMMY_MAX_BREAK
var max_break_gauge: int = DebugTuning.DEBUG_DUMMY_MAX_BREAK
var is_broken: bool = false
var break_ticks_remaining: int = 0
var attack_timer: int = 0
var telegraphing: bool = false
var hit_flash_ticks: int = 0


func reset(start_foot_pos: Vector3) -> void:
	foot_position = start_foot_pos
	velocity = Vector3.ZERO
	facing_xz = Vector2(0.0, 1.0)
	max_hp = DebugTuning.DEBUG_DUMMY_MAX_HP
	hp = max_hp
	max_break_gauge = DebugTuning.DEBUG_DUMMY_MAX_BREAK
	break_gauge = max_break_gauge
	is_broken = false
	break_ticks_remaining = 0
	attack_timer = 0
	telegraphing = false
	hit_flash_ticks = 0


func step(
	tick: int,
	dt: float,
	arena: PlayableArena3D,
	player_foot_pos: Vector3,
	tick_events: Array[CombatTypes.CombatEvent],
	spawn_projectile_cb: Callable
) -> void:
	if hit_flash_ticks > 0:
		hit_flash_ticks -= 1

	velocity.y = maxf(velocity.y - DebugTuning.DEBUG_GRAVITY * dt, -DebugTuning.DEBUG_MAX_FALL_SPEED)
	var resolved: Dictionary = arena.resolve_cylinder_motion(
		foot_position,
		DebugTuning.DEBUG_DUMMY_RADIUS,
		DebugTuning.DEBUG_DUMMY_HEIGHT,
		velocity,
		true,
		dt
	)
	foot_position = resolved["position"]
	velocity = resolved["velocity"]

	if hp <= 0:
		telegraphing = false
		is_broken = false
		break_ticks_remaining = 0
		return

	if is_broken:
		telegraphing = false
		break_ticks_remaining -= 1
		if break_ticks_remaining <= 0:
			is_broken = false
			break_ticks_remaining = 0
			break_gauge = max_break_gauge
			attack_timer = 0
			tick_events.append(CombatTypes.CombatEvent.new(
				tick,
				"break_recovered",
				ACTOR_ID,
				"",
				{"break_gauge": break_gauge}
			))
		return

	var to_player_xz := Vector2(player_foot_pos.x - foot_position.x, player_foot_pos.z - foot_position.z)
	if to_player_xz.length_squared() > 0.0001:
		facing_xz = to_player_xz.normalized()

	attack_timer += 1
	var telegraph_start: int = DebugTuning.DEBUG_DUMMY_ATTACK_INTERVAL_TICKS - DebugTuning.DEBUG_DUMMY_TELEGRAPH_TICKS
	if attack_timer == telegraph_start:
		telegraphing = true
		tick_events.append(CombatTypes.CombatEvent.new(
			tick,
			"dummy_telegraph",
			ACTOR_ID,
			PlayerController.ACTOR_ID,
			{"fx": snappedf(facing_xz.x, 0.01), "fz": snappedf(facing_xz.y, 0.01)}
		))
	elif attack_timer >= DebugTuning.DEBUG_DUMMY_ATTACK_INTERVAL_TICKS:
		attack_timer = 0
		telegraphing = false
		var origin := Vector3(
			foot_position.x + facing_xz.x * (DebugTuning.DEBUG_DUMMY_RADIUS + 0.4),
			foot_position.y + DebugTuning.DEBUG_DUMMY_HEIGHT * 0.52,
			foot_position.z + facing_xz.y * (DebugTuning.DEBUG_DUMMY_RADIUS + 0.4)
		)
		var target_torso := Vector3(
			player_foot_pos.x,
			player_foot_pos.y + DebugTuning.DEBUG_PLAYER_HEIGHT * 0.52,
			player_foot_pos.z
		)
		var dir_3d: Vector3 = (target_torso - origin)
		if dir_3d.length_squared() < 0.0001:
			dir_3d = Vector3(facing_xz.x, 0.0, facing_xz.y)
		else:
			dir_3d = dir_3d.normalized()
		var proj_vel: Vector3 = dir_3d * DebugTuning.DEBUG_DUMMY_PROJECTILE_SPEED
		spawn_projectile_cb.call(
			CombatTypes.Faction.ENEMY,
			"debug_dummy_orb",
			origin,
			proj_vel,
			DebugTuning.DEBUG_DUMMY_PROJECTILE_RADIUS,
			DebugTuning.DEBUG_DUMMY_PROJECTILE_DAMAGE,
			DebugTuning.DEBUG_DUMMY_PROJECTILE_TTL_TICKS
		)


func apply_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)
	hit_flash_ticks = 8


func apply_hit(
	tick: int,
	base_damage: int,
	break_damage: int,
	attacker_id: String,
	tick_events: Array[CombatTypes.CombatEvent]
) -> Dictionary:
	var was_broken: bool = is_broken
	var final_damage: int = (
		int(round(float(base_damage) * DebugTuning.DEBUG_BREAK_DAMAGE_MULTIPLIER))
		if was_broken
		else base_damage
	)
	apply_damage(final_damage)

	var triggered_break: bool = false
	if not was_broken and hp > 0 and break_damage > 0:
		break_gauge = maxi(0, break_gauge - break_damage)
		if break_gauge == 0:
			is_broken = true
			triggered_break = true
			break_ticks_remaining = DebugTuning.DEBUG_BREAK_DURATION_TICKS
			telegraphing = false
			attack_timer = 0
			tick_events.append(CombatTypes.CombatEvent.new(
				tick,
				"break_triggered",
				attacker_id,
				ACTOR_ID,
				{
					"duration_ticks": break_ticks_remaining,
					"damage_multiplier": DebugTuning.DEBUG_BREAK_DAMAGE_MULTIPLIER,
				}
			))

	return {
		"damage": final_damage,
		"was_broken": was_broken,
		"triggered_break": triggered_break,
	}


func snapshot() -> Dictionary:
	return {
		"x": snappedf(foot_position.x, 0.01),
		"y": snappedf(foot_position.y, 0.01),
		"z": snappedf(foot_position.z, 0.01),
		"fx": snappedf(facing_xz.x, 0.01),
		"fz": snappedf(facing_xz.y, 0.01),
		"hp": hp,
		"break_gauge": break_gauge,
		"is_broken": is_broken,
		"break_ticks_remaining": break_ticks_remaining,
		"telegraphing": telegraphing,
		"attack_timer": attack_timer,
	}
