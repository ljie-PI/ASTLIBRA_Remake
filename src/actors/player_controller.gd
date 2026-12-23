class_name PlayerController
extends RefCounted
## Pure deterministic 45-degree ARPG player state machine (XZ 8-way ground movement + Y jump).
## Driven strictly by InputFrame and PlayableArena3D; never reads 3D node transforms.

const ACTOR_ID: String = "hero"

var foot_position: Vector3 = Vector3.ZERO
var velocity: Vector3 = Vector3.ZERO
var facing_xz: Vector2 = Vector2(0.0, -1.0)
var grounded: bool = true
var floor_id: String = "cave_main_floor"

var action_state: int = CombatTypes.ActionState.IDLE
var action_tick: int = 0
var attack_hit_confirmed: bool = false
var skill_spawned: bool = false

var hp: int = DebugTuning.DEBUG_PLAYER_MAX_HP
var max_hp: int = DebugTuning.DEBUG_PLAYER_MAX_HP
var st: int = DebugTuning.DEBUG_PLAYER_INITIAL_ST
var max_st: int = DebugTuning.DEBUG_PLAYER_MAX_ST
var shield: int = DebugTuning.DEBUG_PLAYER_MAX_SHIELD
var max_shield: int = DebugTuning.DEBUG_PLAYER_MAX_SHIELD

var weapon_id: String = "debug_sword_v1"
var shield_id: String = "debug_shield_v1"
var combo_count: int = 0
var combo_timer: int = 0


func reset(start_foot_pos: Vector3, start_facing_xz: Vector2 = Vector2(0.0, -1.0)) -> void:
	foot_position = start_foot_pos
	velocity = Vector3.ZERO
	facing_xz = start_facing_xz.normalized() if start_facing_xz.length_squared() > 0.0001 else Vector2(0.0, -1.0)
	grounded = true
	floor_id = "cave_main_floor"
	action_state = CombatTypes.ActionState.IDLE
	action_tick = 0
	attack_hit_confirmed = false
	skill_spawned = false
	max_hp = DebugTuning.DEBUG_PLAYER_MAX_HP
	hp = max_hp
	max_st = DebugTuning.DEBUG_PLAYER_MAX_ST
	st = DebugTuning.DEBUG_PLAYER_INITIAL_ST
	max_shield = DebugTuning.DEBUG_PLAYER_MAX_SHIELD
	shield = max_shield
	weapon_id = "debug_sword_v1"
	shield_id = "debug_shield_v1"
	combo_count = 0
	combo_timer = 0


func equip(slot: String, item_id: String, tick: int, tick_events: Array[CombatTypes.CombatEvent]) -> void:
	match slot:
		"weapon":
			weapon_id = item_id
		"shield":
			shield_id = item_id
		_:
			return
	tick_events.append(CombatTypes.CombatEvent.new(
		tick,
		"equipment_changed",
		ACTOR_ID,
		"",
		{"slot": slot, "item_id": item_id}
	))


func toggle_debug_loadout(tick: int, tick_events: Array[CombatTypes.CombatEvent]) -> void:
	var next_weapon: String = "debug_sword_v2" if weapon_id == "debug_sword_v1" else "debug_sword_v1"
	var next_shield: String = "debug_shield_v2" if shield_id == "debug_shield_v1" else "debug_shield_v1"
	equip("weapon", next_weapon, tick, tick_events)
	equip("shield", next_shield, tick, tick_events)


func register_combo_hit() -> int:
	combo_count += 1
	combo_timer = DebugTuning.DEBUG_COMBO_TIMEOUT_TICKS
	return combo_count


func step(
	tick: int,
	dt: float,
	input: CombatTypes.InputFrame,
	arena: PlayableArena3D,
	target_pos: Vector3,
	target_alive: bool,
	nearest_threat_pos: Vector3,
	has_threat: bool,
	tick_events: Array[CombatTypes.CombatEvent],
	spawn_projectile_cb: Callable
) -> void:
	if combo_timer > 0:
		combo_timer -= 1
		if combo_timer == 0:
			combo_count = 0

	match action_state:
		CombatTypes.ActionState.HITSTUN:
			action_tick += 1
			velocity.x = 0.0
			velocity.z = 0.0
			if action_tick >= DebugTuning.DEBUG_HITSTUN_TICKS:
				_enter_locomotion_state()
		CombatTypes.ActionState.ATTACK:
			action_tick += 1
			if grounded:
				velocity.x = 0.0
				velocity.z = 0.0
			var active_end: int = DebugTuning.DEBUG_ATTACK_STARTUP_TICKS + DebugTuning.DEBUG_ATTACK_ACTIVE_TICKS
			if action_tick == active_end and not attack_hit_confirmed:
				tick_events.append(CombatTypes.CombatEvent.new(
					tick,
					"melee_miss",
					ACTOR_ID,
					"",
					{"facing_x": snappedf(facing_xz.x, 0.01), "facing_z": snappedf(facing_xz.y, 0.01)}
				))
			var total_ticks: int = active_end + DebugTuning.DEBUG_ATTACK_RECOVERY_TICKS
			if action_tick >= total_ticks:
				_enter_locomotion_state()
		CombatTypes.ActionState.SKILL:
			action_tick += 1
			velocity.x = 0.0
			velocity.z = 0.0
			if action_tick == DebugTuning.DEBUG_SKILL_STARTUP_TICKS and not skill_spawned:
				skill_spawned = true
				var origin := Vector3(
					foot_position.x + facing_xz.x * (DebugTuning.DEBUG_PLAYER_RADIUS + 0.45),
					foot_position.y + DebugTuning.DEBUG_PLAYER_HEIGHT * 0.58,
					foot_position.z + facing_xz.y * (DebugTuning.DEBUG_PLAYER_RADIUS + 0.45)
				)
				var proj_vel := Vector3(
					facing_xz.x * DebugTuning.DEBUG_SKILL_PROJECTILE_SPEED,
					0.0,
					facing_xz.y * DebugTuning.DEBUG_SKILL_PROJECTILE_SPEED
				)
				spawn_projectile_cb.call(
					CombatTypes.Faction.PLAYER,
					DebugTuning.DEBUG_SKILL_ID,
					origin,
					proj_vel,
					DebugTuning.DEBUG_SKILL_PROJECTILE_RADIUS,
					DebugTuning.DEBUG_SKILL_DAMAGE,
					DebugTuning.DEBUG_SKILL_PROJECTILE_TTL_TICKS
				)
			var skill_total: int = DebugTuning.DEBUG_SKILL_STARTUP_TICKS + DebugTuning.DEBUG_SKILL_RECOVERY_TICKS
			if action_tick >= skill_total:
				_enter_locomotion_state()
		_:
			_handle_free_state_input(tick, input, target_pos, target_alive, nearest_threat_pos, has_threat, tick_events)

	# Gravity & 3D arena collision integration.
	velocity.y = maxf(velocity.y - DebugTuning.DEBUG_GRAVITY * dt, -DebugTuning.DEBUG_MAX_FALL_SPEED)
	var prev_grounded: bool = grounded
	var resolved: Dictionary = arena.resolve_cylinder_motion(
		foot_position,
		DebugTuning.DEBUG_PLAYER_RADIUS,
		DebugTuning.DEBUG_PLAYER_HEIGHT,
		velocity,
		prev_grounded,
		dt
	)
	foot_position = resolved["position"]
	velocity = resolved["velocity"]
	grounded = resolved["grounded"]
	floor_id = resolved["floor_id"]

	if not prev_grounded and grounded:
		tick_events.append(CombatTypes.CombatEvent.new(
			tick,
			"landed",
			ACTOR_ID,
			"",
			{"floor_id": floor_id, "y": snappedf(foot_position.y, 0.01)}
		))
		if action_state == CombatTypes.ActionState.JUMP:
			_enter_locomotion_state()
	elif not grounded and action_state in [CombatTypes.ActionState.IDLE, CombatTypes.ActionState.RUN, CombatTypes.ActionState.GUARD]:
		action_state = CombatTypes.ActionState.JUMP
		action_tick = 0


func _handle_free_state_input(
	tick: int,
	input: CombatTypes.InputFrame,
	target_pos: Vector3,
	target_alive: bool,
	nearest_threat_pos: Vector3,
	has_threat: bool,
	tick_events: Array[CombatTypes.CombatEvent]
) -> void:
	var move_xz: Vector2 = CoordinateSpace.screen_move_to_world_xz(input.move_screen_x, input.move_screen_y)
	if move_xz != Vector2.ZERO and not input.guard_held:
		facing_xz = move_xz

	if input.swap_equip_pressed:
		toggle_debug_loadout(tick, tick_events)

	if input.skill_pressed and grounded:
		if st >= DebugTuning.DEBUG_SKILL_ST_COST:
			if target_alive:
				_apply_soft_auto_aim(target_pos, DebugTuning.DEBUG_AUTO_AIM_SKILL_RANGE)
			st -= DebugTuning.DEBUG_SKILL_ST_COST
			action_state = CombatTypes.ActionState.SKILL
			action_tick = 0
			skill_spawned = false
			velocity.x = 0.0
			velocity.z = 0.0
			tick_events.append(CombatTypes.CombatEvent.new(
				tick,
				"skill_cast",
				ACTOR_ID,
				"",
				{"skill_id": DebugTuning.DEBUG_SKILL_ID, "st_cost": DebugTuning.DEBUG_SKILL_ST_COST, "st_after": st}
			))
			return
		else:
			tick_events.append(CombatTypes.CombatEvent.new(
				tick,
				"skill_denied_st",
				ACTOR_ID,
				"",
				{"skill_id": DebugTuning.DEBUG_SKILL_ID, "st": st, "required": DebugTuning.DEBUG_SKILL_ST_COST}
			))

	if input.attack_pressed:
		if target_alive:
			_apply_soft_auto_aim(target_pos, DebugTuning.DEBUG_AUTO_AIM_MELEE_RANGE)
		action_state = CombatTypes.ActionState.ATTACK
		action_tick = 0
		attack_hit_confirmed = false
		if grounded:
			velocity.x = 0.0
			velocity.z = 0.0
		tick_events.append(CombatTypes.CombatEvent.new(
			tick,
			"melee_start",
			ACTOR_ID,
			"",
			{"weapon_id": weapon_id}
		))
		return

	if input.guard_held and grounded and shield > 0:
		var entered_guard: bool = action_state != CombatTypes.ActionState.GUARD
		if entered_guard and has_threat:
			var to_threat := Vector2(nearest_threat_pos.x - foot_position.x, nearest_threat_pos.z - foot_position.z)
			if to_threat.length() <= DebugTuning.DEBUG_GUARD_AUTO_FACE_RANGE and to_threat.length_squared() > 0.0001:
				facing_xz = to_threat.normalized()
		action_state = CombatTypes.ActionState.GUARD
		action_tick = 0 if entered_guard else action_tick + 1
		velocity.x = 0.0
		velocity.z = 0.0
		if entered_guard:
			tick_events.append(CombatTypes.CombatEvent.new(
				tick,
				"guard_start",
				ACTOR_ID,
				"",
				{"shield": shield, "shield_id": shield_id}
			))
		return

	if input.jump_pressed and grounded:
		velocity.y = DebugTuning.DEBUG_JUMP_VELOCITY
		grounded = false
		action_state = CombatTypes.ActionState.JUMP
		action_tick = 0
		tick_events.append(CombatTypes.CombatEvent.new(
			tick,
			"jump",
			ACTOR_ID,
			"",
			{"x": snappedf(foot_position.x, 0.01), "y": snappedf(foot_position.y, 0.01), "z": snappedf(foot_position.z, 0.01)}
		))

	velocity.x = move_xz.x * DebugTuning.DEBUG_MOVE_SPEED
	velocity.z = move_xz.y * DebugTuning.DEBUG_MOVE_SPEED
	if not grounded:
		action_state = CombatTypes.ActionState.JUMP
		action_tick += 1
	elif move_xz != Vector2.ZERO:
		if action_state != CombatTypes.ActionState.RUN:
			action_state = CombatTypes.ActionState.RUN
			action_tick = 0
		else:
			action_tick += 1
	else:
		if action_state != CombatTypes.ActionState.IDLE:
			action_state = CombatTypes.ActionState.IDLE
			action_tick = 0
		else:
			action_tick += 1


func _apply_soft_auto_aim(target_pos: Vector3, max_range: float) -> void:
	var to_target := Vector2(target_pos.x - foot_position.x, target_pos.z - foot_position.z)
	var dist: float = to_target.length()
	if dist < 0.001 or dist > max_range:
		return
	var dir_to_target: Vector2 = to_target / dist
	if CoordinateSpace.angle_between_xz_deg(facing_xz, dir_to_target) <= DebugTuning.DEBUG_AUTO_AIM_HALF_ANGLE_DEG:
		facing_xz = dir_to_target


func _enter_locomotion_state() -> void:
	action_state = CombatTypes.ActionState.IDLE if grounded else CombatTypes.ActionState.JUMP
	action_tick = 0


func is_attack_active() -> bool:
	if action_state != CombatTypes.ActionState.ATTACK:
		return false
	var start_t: int = DebugTuning.DEBUG_ATTACK_STARTUP_TICKS
	var end_t: int = start_t + DebugTuning.DEBUG_ATTACK_ACTIVE_TICKS
	return action_tick >= start_t and action_tick < end_t


func is_target_in_melee_arc(target_foot_pos: Vector3, target_radius: float, target_height: float) -> bool:
	if not is_attack_active():
		return false
	# High-tolerance vertical check solves 45-degree height alignment friction.
	var p_center_y: float = foot_position.y + DebugTuning.DEBUG_PLAYER_HEIGHT * 0.5
	var t_center_y: float = target_foot_pos.y + target_height * 0.5
	if absf(t_center_y - p_center_y) > DebugTuning.DEBUG_ATTACK_VERTICAL_TOLERANCE:
		return false

	var delta_xz := Vector2(target_foot_pos.x - foot_position.x, target_foot_pos.z - foot_position.z)
	var dist: float = delta_xz.length()
	if dist > DebugTuning.DEBUG_ATTACK_RANGE + target_radius:
		return false
	if dist <= DebugTuning.DEBUG_PLAYER_RADIUS + target_radius:
		return true
	return CoordinateSpace.angle_between_xz_deg(facing_xz, delta_xz) <= DebugTuning.DEBUG_ATTACK_HALF_ANGLE_DEG


func is_guarding() -> bool:
	return action_state == CombatTypes.ActionState.GUARD and shield > 0


func can_block_incoming_from(source_pos: Vector3) -> bool:
	if not is_guarding():
		return false
	var to_source := Vector2(source_pos.x - foot_position.x, source_pos.z - foot_position.z)
	if to_source.length() <= DebugTuning.DEBUG_PLAYER_RADIUS:
		return true
	return CoordinateSpace.angle_between_xz_deg(facing_xz, to_source) <= DebugTuning.DEBUG_GUARD_HALF_ANGLE_DEG


func gain_st(amount: int) -> int:
	var prev: int = st
	st = clampi(st + amount, 0, max_st)
	return st - prev


func apply_guard_block(tick: int, source_id: String, tick_events: Array[CombatTypes.CombatEvent]) -> void:
	shield = maxi(0, shield - DebugTuning.DEBUG_GUARD_SHIELD_COST)
	tick_events.append(CombatTypes.CombatEvent.new(
		tick,
		"guard_block",
		ACTOR_ID,
		source_id,
		{"shield_after": shield}
	))
	if shield == 0:
		_enter_locomotion_state()


func apply_damage(tick: int, amount: int, source_id: String, tick_events: Array[CombatTypes.CombatEvent]) -> void:
	hp = maxi(0, hp - amount)
	action_state = CombatTypes.ActionState.HITSTUN
	action_tick = 0
	velocity.x = 0.0
	velocity.z = 0.0
	combo_count = 0
	combo_timer = 0
	tick_events.append(CombatTypes.CombatEvent.new(
		tick,
		"player_hit",
		source_id,
		ACTOR_ID,
		{"damage": amount, "hp_after": hp}
	))


func snapshot() -> Dictionary:
	return {
		"x": snappedf(foot_position.x, 0.01),
		"y": snappedf(foot_position.y, 0.01),
		"z": snappedf(foot_position.z, 0.01),
		"vx": snappedf(velocity.x, 0.01),
		"vy": snappedf(velocity.y, 0.01),
		"vz": snappedf(velocity.z, 0.01),
		"fx": snappedf(facing_xz.x, 0.01),
		"fz": snappedf(facing_xz.y, 0.01),
		"grounded": grounded,
		"floor_id": floor_id,
		"state": CombatTypes.action_state_name(action_state),
		"action_tick": action_tick,
		"hp": hp,
		"st": st,
		"shield": shield,
		"combo": combo_count,
		"weapon_id": weapon_id,
		"shield_id": shield_id,
	}
