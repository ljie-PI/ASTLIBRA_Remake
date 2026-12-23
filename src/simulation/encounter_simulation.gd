class_name EncounterSimulation
extends RefCounted
## Top-level deterministic 45-degree 3D encounter coordinator with replay & event logging.

const DEFAULT_PLAYER_START := Vector3(0.6, 0.0, 1.8)
const DEFAULT_DUMMY_START := Vector3(0.0, 0.65, -5.0)
const DEFAULT_PLAYER_FACING := Vector2(0.0, -1.0)

var arena: PlayableArena3D
var player: PlayerController
var dummy: TrainingDummy
var resolver: CombatResolver
var projectiles: Array[CombatTypes.Projectile3D] = []
var event_log: Array[CombatTypes.CombatEvent] = []
var tick: int = 0
var next_projectile_id: int = 1
var camera_focus: Vector3 = Vector3.ZERO


func _init(p_arena: PlayableArena3D = null) -> void:
	arena = p_arena if p_arena != null else PlayableArena3D.create_cave_altar_greybox()
	player = PlayerController.new()
	dummy = TrainingDummy.new()
	resolver = CombatResolver.new()
	reset()


func reset(
	player_start: Vector3 = DEFAULT_PLAYER_START,
	dummy_start: Vector3 = DEFAULT_DUMMY_START,
	player_facing: Vector2 = DEFAULT_PLAYER_FACING
) -> void:
	tick = 0
	next_projectile_id = 1
	projectiles.clear()
	event_log.clear()
	player.reset(player_start, player_facing)
	dummy.reset(dummy_start)
	_update_camera_focus()


func step(input: CombatTypes.InputFrame) -> Array[CombatTypes.CombatEvent]:
	tick += 1
	var tick_events: Array[CombatTypes.CombatEvent] = []
	var dt: float = DebugTuning.FIXED_DT

	var spawn_cb := func(
		faction: int,
		skill_id: String,
		origin: Vector3,
		proj_vel: Vector3,
		radius: float,
		damage: int,
		ttl_ticks: int
	) -> void:
		var proj := CombatTypes.Projectile3D.new(
			next_projectile_id,
			faction,
			skill_id,
			origin,
			proj_vel,
			radius,
			damage,
			ttl_ticks
		)
		next_projectile_id += 1
		projectiles.append(proj)
		tick_events.append(CombatTypes.CombatEvent.new(
			tick,
			"projectile_spawned",
			PlayerController.ACTOR_ID if faction == CombatTypes.Faction.PLAYER else TrainingDummy.ACTOR_ID,
			"",
			{"projectile_id": proj.id, "skill_id": skill_id}
		))

	var threat_info: Dictionary = _find_nearest_threat()
	player.step(
		tick,
		dt,
		input,
		arena,
		dummy.foot_position,
		dummy.hp > 0,
		threat_info["pos"],
		threat_info["found"],
		tick_events,
		spawn_cb
	)
	dummy.step(tick, dt, arena, player.foot_position, tick_events, spawn_cb)
	resolver.resolve_melee(tick, player, dummy, tick_events)
	resolver.step_projectiles(tick, dt, arena, player, dummy, projectiles, tick_events)
	_update_camera_focus()

	for ev: CombatTypes.CombatEvent in tick_events:
		event_log.append(ev)
	return tick_events


func _find_nearest_threat() -> Dictionary:
	var best_pos: Vector3 = Vector3.ZERO
	var best_dist_sq: float = INF
	var found: bool = false

	for proj: CombatTypes.Projectile3D in projectiles:
		if not proj.active or proj.faction != CombatTypes.Faction.ENEMY:
			continue
		var d2: float = player.foot_position.distance_squared_to(proj.position)
		if d2 < best_dist_sq:
			best_dist_sq = d2
			best_pos = proj.position
			found = true

	if not found and dummy.hp > 0:
		best_pos = dummy.foot_position
		found = true

	return {"pos": best_pos, "found": found}


func _update_camera_focus() -> void:
	var desired := Vector3(player.foot_position.x, player.foot_position.y * 0.5 + 0.6, player.foot_position.z - 0.8)
	camera_focus = arena.clamp_camera_focus(desired)


func get_state_digest() -> Dictionary:
	var proj_snaps: Array = []
	for proj: CombatTypes.Projectile3D in projectiles:
		proj_snaps.append(proj.snapshot())
	return {
		"tick": tick,
		"player": player.snapshot(),
		"dummy": dummy.snapshot(),
		"projectiles": proj_snaps,
		"camera_x": snappedf(camera_focus.x, 0.01),
		"camera_y": snappedf(camera_focus.y, 0.01),
		"camera_z": snappedf(camera_focus.z, 0.01),
	}


func get_event_dicts() -> Array:
	var out: Array = []
	for ev: CombatTypes.CombatEvent in event_log:
		out.append(ev.to_dict())
	return out


static func build_reference_replay() -> Array[CombatTypes.InputFrame]:
	## Deterministic 290-tick M1 45-degree verification sequence:
	## 1) Move west (-X) & jump onto cave_step_west (y = 0.65m)
	## 2) Approach north altar along -Z / +X
	## 3) Hold 140-deg guard to block dummy orb fired at tick 140
	## 4) Step into melee arc with soft auto-aim -> melee_hit & ST gain
	## 5) Cast ranged debug skill -> ST deduction & 3D projectile hit
	## 6) Retreat south out of melee arc & swing -> melee_miss
	var frames: Array[CombatTypes.InputFrame] = []
	for t: int in range(1, 291):
		var mx: int = 0
		var my: int = 0
		var jump: bool = false
		var attack: bool = false
		var guard: bool = false
		var skill: bool = false

		if t <= 15:
			mx = -1
			my = -1
		elif t == 16:
			mx = -1
			my = -1
			jump = true
		elif t <= 48:
			mx = -1
			my = -1
		elif t <= 72:
			mx = 1
			my = 1
		elif t <= 122:
			mx = 1
			my = -1
		elif t >= 123 and t <= 178:
			guard = true
		elif t <= 198:
			mx = 1
			my = -1
		elif t == 199:
			attack = true
		elif t == 224:
			skill = true
		elif t >= 248 and t <= 270:
			mx = -1
			my = 1
		elif t == 271:
			attack = true

		frames.append(CombatTypes.InputFrame.new(mx, my, jump, attack, guard, skill))
	return frames


func run_replay(frames: Array[CombatTypes.InputFrame]) -> Dictionary:
	reset()
	var digests: Array = []
	for frame: CombatTypes.InputFrame in frames:
		step(frame)
		digests.append(get_state_digest())
	return {
		"final_state": get_state_digest(),
		"digests": digests,
		"events": get_event_dicts(),
	}
