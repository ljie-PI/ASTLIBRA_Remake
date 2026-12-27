extends SceneTree
## Headless Godot 4.8 verification suite for M1 Option A (45-deg isometric ARPG):
## coordinate/yaw math, 3D arena terraces/pillars, 140-deg guard arc, soft auto-aim,
## replay determinism, Blender .glb import, and presentation/camera invariance.
##
## Run from repository root:
##   Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd

var _failures: Array[String] = []
var _passed: int = 0
var _assertions_in_current_test: int = 0


func _initialize() -> void:
	print("=== ASTLIBRA Remake M1/M2 Option A (45-deg ARPG) Automated Tests ===")
	_run_test("coordinate_space_45deg_mapping", _test_coordinate_space_45deg_mapping)
	_run_test("arena_movement_step_assist_and_terrace_jump", _test_arena_movement_step_assist_and_terrace_jump)
	_run_test("combat_reference_replay_events", _test_combat_reference_replay_events)
	_run_test("guard_140_arc_and_st_denial", _test_guard_140_arc_and_st_denial)
	_run_test("break_punish_combo_and_equip_swap", _test_break_punish_combo_and_equip_swap)
	_run_test("break_natural_recovery_and_ai_resume", _test_break_natural_recovery_and_ai_resume)
	_run_test("deterministic_replay_json_and_reset", _test_deterministic_replay_and_reset)
	_run_test("glb_import_rig_handedness_ribbons_and_animations", _test_glb_import_rig_and_animations)
	_run_test("hero_assembly_npr_loops_and_equip_swap", _test_hero_assembly_npr_loops_and_equip_swap)
	_run_test("presentation_camera_and_hud_invariance", _test_presentation_and_camera_invariance)
	await _run_test_async("game_ui_navigation_and_isolation", _test_game_ui_navigation_and_isolation)

	print("\nSummary: %d passed, %d failed" % [_passed, _failures.size()])
	if _failures.is_empty():
		print("ALL TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			push_error("FAIL: " + f)
		quit(1)


func _run_test(test_name: String, fn: Callable) -> void:
	var before_failures: int = _failures.size()
	_assertions_in_current_test = 0
	var completed: Variant = fn.call()
	_record_test(test_name, before_failures, completed)


## Runs a test that needs real frames (input dispatch, redraws) and therefore has to be awaited.
func _run_test_async(test_name: String, fn: Callable) -> void:
	var before_failures: int = _failures.size()
	_assertions_in_current_test = 0
	var completed: Variant = await fn.call()
	_record_test(test_name, before_failures, completed)


func _record_test(test_name: String, before_failures: int, completed: Variant) -> void:
	if completed != true:
		_failures.append("%s did not complete cleanly (aborted or runtime error)" % test_name)
	elif _assertions_in_current_test == 0:
		_failures.append("%s executed zero assertions" % test_name)

	if _failures.size() == before_failures:
		_passed += 1
		print("[PASS] %s (%d assertions)" % [test_name, _assertions_in_current_test])
	else:
		print("[FAIL] %s" % test_name)


func _assert_true(cond: bool, msg: String) -> void:
	_assertions_in_current_test += 1
	if not cond:
		_failures.append(msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	_assertions_in_current_test += 1
	if actual != expected:
		_failures.append("%s (actual=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _assert_approx(actual: float, expected: float, eps: float, msg: String) -> void:
	_assertions_in_current_test += 1
	if absf(actual - expected) > eps:
		_failures.append("%s (actual=%.4f, expected=%.4f)" % [msg, actual, expected])


func _test_coordinate_space_45deg_mapping() -> bool:
	# Verify camera look direction at pitch=-45, yaw=+45 points directly from camera_offset to origin.
	var offset: Vector3 = CoordinateSpace.camera_offset_vector(24.0)
	var cam_basis := Basis.from_euler(Vector3(
		deg_to_rad(CoordinateSpace.CAMERA_PITCH_DEG),
		deg_to_rad(CoordinateSpace.CAMERA_YAW_DEG),
		0.0
	))
	var cam_forward: Vector3 = -cam_basis.z
	var to_origin: Vector3 = (-offset).normalized()
	_assert_approx(cam_forward.dot(to_origin), 1.0, 0.0001, "45-deg camera forward ray must aim straight at focus origin")

	# Verify screen right (+1, 0) matches camera +X on XZ plane.
	var screen_right: Vector2 = CoordinateSpace.screen_move_to_world_xz(1, 0)
	var cam_right_xz := Vector2(cam_basis.x.x, cam_basis.x.z).normalized()
	_assert_approx(screen_right.dot(cam_right_xz), 1.0, 0.0001, "screen right input must align with camera right XZ")

	# Verify screen up (0, -1) matches camera forward projected onto XZ plane.
	var screen_up: Vector2 = CoordinateSpace.screen_move_to_world_xz(0, -1)
	var cam_fwd_xz := Vector2(cam_forward.x, cam_forward.z).normalized()
	_assert_approx(screen_up.dot(cam_fwd_xz), 1.0, 0.0001, "screen up input must align with camera forward XZ")

	# Verify yaw mapping rotates +X model forward to exact facing_xz across 8 directions.
	for dir: Vector2 in [
		Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1),
		Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1),
	]:
		var n: Vector2 = dir.normalized()
		var yaw: float = CoordinateSpace.facing_xz_to_yaw_rad(n)
		var rotated: Vector3 = Basis(Vector3.UP, yaw) * Vector3.RIGHT
		_assert_approx(rotated.x, n.x, 0.0001, "yaw rotation X mismatch for dir %s" % str(dir))
		_assert_approx(rotated.z, n.y, 0.0001, "yaw rotation Z mismatch for dir %s" % str(dir))
	return true


func _test_arena_movement_step_assist_and_terrace_jump() -> bool:
	var sim := EncounterSimulation.new()
	sim.reset(Vector3(0.6, 0.0, 1.8), Vector3(0.0, 0.65, -5.0), Vector2(-1.0, 0.0))

	# Move west (-X -> screen_x=-1, screen_y=-1) and jump onto cave_step_west (y = 0.65m).
	var landed_on_west_step: bool = false
	for t: int in range(1, 60):
		sim.step(CombatTypes.InputFrame.new(-1, -1, t == 16, false, false, false))
		if sim.player.grounded and sim.player.floor_id == "cave_step_west":
			landed_on_west_step = true
			_assert_approx(sim.player.foot_position.y, 0.65, 0.01, "player foot Y must rest flush on cave_step_west top")
			break
	_assert_true(landed_on_west_step, "player must jump onto cave_step_west terrace")

	# Verify smooth two-stage automatic step-up: 0.0m -> 0.32m cave_altar_step -> 0.65m cave_altar_north.
	sim.reset(Vector3(0.0, 0.0, -1.2), Vector3(0.0, 0.65, -5.0), Vector2(0.0, -1.0))
	for _t: int in range(15):
		sim.step(CombatTypes.InputFrame.new(1, -1, false, false, false, false))
	_assert_approx(sim.player.foot_position.y, 0.32, 0.02, "grounded walk should step smoothly onto 0.32m cave_altar_step")
	for _t: int in range(15):
		sim.step(CombatTypes.InputFrame.new(1, -1, false, false, false, false))
	_assert_approx(sim.player.foot_position.y, 0.65, 0.02, "continued grounded walk should climb from step onto 0.65m cave_altar_north")

	# Verify sample_ground_y_below tracks terrace elevation accurately.
	_assert_approx(sim.arena.sample_ground_y_below(-2.5, 1.5, 2.0), 0.65, 0.001, "ground shadow query over cave_step_west must return 0.65m")
	_assert_approx(sim.arena.sample_ground_y_below(2.0, 2.0, 2.0), 0.0, 0.001, "ground shadow query over open floor must return 0.0m")

	# Verify arena boundary clamp keeps player inside playable XZ rectangle.
	sim.reset(Vector3(7.8, 0.0, 7.8), Vector3(0.0, 0.65, -5.0), Vector2(1.0, 1.0))
	for _i: int in range(35):
		sim.step(CombatTypes.InputFrame.new(0, 1, false, false, false, false))
	_assert_true(sim.player.foot_position.x <= sim.arena.arena_xz_bounds.end.x - DebugTuning.DEBUG_PLAYER_RADIUS + 0.01, "X must stay inside arena bounds")
	_assert_true(sim.player.foot_position.z <= sim.arena.arena_xz_bounds.end.y - DebugTuning.DEBUG_PLAYER_RADIUS + 0.01, "Z must stay inside arena bounds")
	return true


func _test_combat_reference_replay_events() -> bool:
	var sim := EncounterSimulation.new()
	var frames := EncounterSimulation.build_reference_replay()
	var result := sim.run_replay(frames)
	var events: Array = result["events"]
	var event_types: Array[String] = []
	for ev: Dictionary in events:
		event_types.append(str(ev["type"]))

	for required: String in [
		"jump",
		"landed",
		"dummy_telegraph",
		"projectile_spawned",
		"guard_start",
		"guard_block",
		"melee_start",
		"melee_hit",
		"skill_cast",
		"skill_hit",
		"melee_miss",
	]:
		_assert_true(event_types.has(required), "45-deg reference replay must produce event '%s' (got: %s)" % [required, str(event_types)])

	var final_player: Dictionary = result["final_state"]["player"]
	var final_dummy: Dictionary = result["final_state"]["dummy"]
	_assert_eq(final_player["hp"], DebugTuning.DEBUG_PLAYER_MAX_HP, "140-deg guarded orb must leave player HP untouched")
	_assert_eq(final_player["shield"], DebugTuning.DEBUG_PLAYER_MAX_SHIELD - DebugTuning.DEBUG_GUARD_SHIELD_COST, "guard block must consume shield durability")
	_assert_eq(final_player["st"], DebugTuning.DEBUG_PLAYER_INITIAL_ST + DebugTuning.DEBUG_ATTACK_ST_GAIN - DebugTuning.DEBUG_SKILL_ST_COST, "melee ST gain and skill ST cost must balance")
	_assert_eq(final_dummy["hp"], DebugTuning.DEBUG_DUMMY_MAX_HP - DebugTuning.DEBUG_ATTACK_DAMAGE - DebugTuning.DEBUG_SKILL_DAMAGE, "dummy HP must reflect melee + skill damage")
	return true


func _test_guard_140_arc_and_st_denial() -> bool:
	var sim := EncounterSimulation.new()
	sim.reset(Vector3(0.0, 0.0, -1.5), Vector3(0.0, 0.65, -5.0), Vector2(0.0, -1.0))

	# Verify skill denial when ST < cost.
	var evs := sim.step(CombatTypes.InputFrame.new(0, 0, false, false, false, true))
	_assert_true(evs.size() == 1 and evs[0].type == "skill_denied_st", "skill with ST < cost must emit skill_denied_st")
	_assert_eq(sim.player.st, DebugTuning.DEBUG_PLAYER_INITIAL_ST, "denied skill must not spend ST")

	# Verify 140-deg guard sector math directly: +/-60 deg blocks, 120 deg from behind does not.
	sim.player.action_state = CombatTypes.ActionState.GUARD
	sim.player.facing_xz = Vector2(0.0, -1.0)
	_assert_true(sim.player.can_block_incoming_from(sim.player.foot_position + Vector3(1.5, 0.0, -1.5)), "45-deg front-right threat must be blocked by 140-deg shield arc")
	_assert_true(not sim.player.can_block_incoming_from(sim.player.foot_position + Vector3(0.0, 0.0, 2.0)), "rear threat must bypass front guard arc")

	# Stand unguarded until dummy orb hits player.
	sim.reset(Vector3(0.0, 0.0, -1.5), Vector3(0.0, 0.65, -5.0), Vector2(0.0, -1.0))
	var hit_seen: bool = false
	for _t: int in range(220):
		var step_evs := sim.step(CombatTypes.InputFrame.new())
		for ev: CombatTypes.CombatEvent in step_evs:
			if ev.type == "player_hit":
				hit_seen = true
				break
		if hit_seen:
			break
	_assert_true(hit_seen, "unguarded player must take hit from dummy orb")
	_assert_eq(sim.player.hp, DebugTuning.DEBUG_PLAYER_MAX_HP - DebugTuning.DEBUG_DUMMY_PROJECTILE_DAMAGE, "unguarded hit must deduct player HP")
	_assert_eq(sim.player.action_state, CombatTypes.ActionState.HITSTUN, "unguarded hit must enter hitstun")
	return true


func _test_break_punish_combo_and_equip_swap() -> bool:
	var sim := EncounterSimulation.new()
	var frames := EncounterSimulation.build_break_punish_replay()
	var result := sim.run_replay(frames)
	var events: Array = result["events"]

	var saw_break: bool = false
	var saw_break_skill_bonus: bool = false
	var saw_weapon_swap: bool = false
	var saw_shield_swap: bool = false
	var dummy_orb_fired: bool = false

	for ev: Dictionary in events:
		var t: String = str(ev["type"])
		var detail: Dictionary = ev["detail"]
		if t == "break_triggered":
			saw_break = true
		elif t == "skill_hit" and bool(detail.get("break_bonus", false)):
			saw_break_skill_bonus = true
			var expected_skill_dmg: int = int(round(float(DebugTuning.DEBUG_SKILL_DAMAGE) * DebugTuning.DEBUG_BREAK_DAMAGE_MULTIPLIER))
			_assert_eq(int(detail.get("damage", 0)), expected_skill_dmg, "skill hit during BREAK must apply break damage multiplier")
		elif t == "equipment_changed":
			if str(detail.get("slot", "")) == "weapon" and str(detail.get("item_id", "")) == "debug_sword_v2":
				saw_weapon_swap = true
			elif str(detail.get("slot", "")) == "shield" and str(detail.get("item_id", "")) == "debug_shield_v2":
				saw_shield_swap = true
		elif t == "projectile_spawned" and str(ev["actor"]) == TrainingDummy.ACTOR_ID:
			dummy_orb_fired = true

	_assert_true(saw_break, "3 melee hits must trigger break_triggered")
	_assert_true(saw_break_skill_bonus, "skill cast during BREAK must hit with break_bonus=true")
	_assert_true(saw_weapon_swap, "equipment swap must emit weapon equipment_changed")
	_assert_true(saw_shield_swap, "equipment swap must emit shield equipment_changed")
	_assert_true(not dummy_orb_fired, "triggering BREAK must interrupt dummy telegraph before orb fires")

	var final_player: Dictionary = result["final_state"]["player"]
	var final_dummy: Dictionary = result["final_state"]["dummy"]
	var expected_hp: int = (
		DebugTuning.DEBUG_DUMMY_MAX_HP
		- 3 * DebugTuning.DEBUG_ATTACK_DAMAGE
		- int(round(float(DebugTuning.DEBUG_SKILL_DAMAGE) * DebugTuning.DEBUG_BREAK_DAMAGE_MULTIPLIER))
	)
	_assert_eq(final_dummy["hp"], expected_hp, "dummy HP must reflect 3 melee hits + 1.5x break skill hit")
	_assert_eq(final_player["combo"], 4, "3 melee hits + 1 skill hit must reach 4-hit combo")
	_assert_eq(final_player["weapon_id"], "debug_sword_v2", "player weapon_id must update to debug_sword_v2")
	_assert_eq(final_player["shield_id"], "debug_shield_v2", "player shield_id must update to debug_shield_v2")
	return true


func _test_break_natural_recovery_and_ai_resume() -> bool:
	var sim := EncounterSimulation.new()
	var frames := EncounterSimulation.build_break_recovery_replay()
	var result := sim.run_replay(frames)
	var events: Array = result["events"]

	var break_tick: int = -1
	var recover_tick: int = -1
	var post_recover_orb_tick: int = -1
	var orb_during_break: bool = false

	for ev: Dictionary in events:
		var ev_tick: int = int(ev["tick"])
		var t: String = str(ev["type"])
		if t == "break_triggered" and break_tick == -1:
			break_tick = ev_tick
		elif t == "break_recovered" and recover_tick == -1:
			recover_tick = ev_tick
		elif t == "projectile_spawned" and str(ev["actor"]) == TrainingDummy.ACTOR_ID:
			if break_tick != -1 and (recover_tick == -1 or ev_tick < recover_tick):
				orb_during_break = true
			elif recover_tick != -1 and ev_tick > recover_tick:
				post_recover_orb_tick = ev_tick

	_assert_true(break_tick > 0, "break recovery replay must trigger BREAK")
	_assert_eq(recover_tick - break_tick, DebugTuning.DEBUG_BREAK_DURATION_TICKS, "natural break recovery must happen after exact DEBUG_BREAK_DURATION_TICKS")
	_assert_true(not orb_during_break, "dummy must not fire projectiles while broken")
	_assert_true(post_recover_orb_tick > recover_tick, "dummy must resume firing projectiles after natural break recovery")
	_assert_eq(result["final_state"]["dummy"]["is_broken"], false, "dummy must no longer be broken after recovery")
	_assert_eq(result["final_state"]["dummy"]["break_gauge"], DebugTuning.DEBUG_DUMMY_MAX_BREAK, "dummy break gauge must refill upon natural recovery")
	return true


func _test_deterministic_replay_and_reset() -> bool:
	var sim := EncounterSimulation.new()
	var frames := EncounterSimulation.build_reference_replay()
	var run_a := sim.run_replay(frames)
	var run_b := sim.run_replay(frames)

	_assert_eq(run_a["sha256"], run_b["sha256"], "repeated replay SHA-256 must match exactly")
	_assert_eq(JSON.stringify(run_a["digests"]), JSON.stringify(run_b["digests"]), "repeated replay digests must match byte-for-byte")
	_assert_eq(JSON.stringify(run_a["events"]), JSON.stringify(run_b["events"]), "repeated replay events must match byte-for-byte")

	# Verify JSON serialization round-trip preserves exact replay SHA-256.
	var json_text: String = EncounterSimulation.serialize_replay_frames(frames)
	var loaded_frames := EncounterSimulation.deserialize_replay_frames(json_text)
	_assert_eq(loaded_frames.size(), frames.size(), "deserialized replay frame count must match")
	var run_json := sim.run_replay(loaded_frames)
	_assert_eq(run_json["sha256"], run_a["sha256"], "JSON round-trip replay must produce identical SHA-256")

	sim.reset()
	_assert_eq(sim.tick, 0, "reset must zero tick")
	_assert_eq(sim.projectiles.size(), 0, "reset must clear projectiles")
	_assert_eq(sim.event_log.size(), 0, "reset must clear event log")
	_assert_eq(sim.player.hp, DebugTuning.DEBUG_PLAYER_MAX_HP, "reset must restore player HP")
	_assert_eq(sim.dummy.break_gauge, DebugTuning.DEBUG_DUMMY_MAX_BREAK, "reset must restore dummy break gauge")
	return true


func _verify_glb_common(
	path: String,
	required_bones: Array[String],
	required_clips: Array[String],
	expected_mat_prefix: String
) -> Dictionary:
	_assert_true(ResourceLoader.exists(path), "%s must exist" % path)
	var packed := ResourceLoader.load(path) as PackedScene
	_assert_true(packed != null, "%s must load as PackedScene" % path)
	if packed == null:
		return {}
	var inst := packed.instantiate() as Node3D
	_assert_true(inst != null, "%s must instantiate as Node3D" % path)
	if inst == null:
		return {}

	var skel := _find_node_by_type(inst, "Skeleton3D") as Skeleton3D
	_assert_true(skel != null, "%s must contain Skeleton3D" % path)
	if skel != null:
		for bone_name: String in required_bones:
			_assert_true(skel.find_bone(bone_name) != -1, "%s missing required bone '%s'" % [path, bone_name])
		var root_idx: int = skel.find_bone("Root")
		if root_idx != -1:
			var root_pose: Transform3D = skel.get_bone_global_rest(root_idx)
			_assert_approx(root_pose.origin.length(), 0.0, 0.001, "%s Root bone must sit at (0,0,0)" % path)

	var ap := _find_node_by_type(inst, "AnimationPlayer") as AnimationPlayer
	_assert_true(ap != null, "%s must contain AnimationPlayer" % path)
	if ap != null:
		for clip_name: String in required_clips:
			_assert_true(ap.has_animation(clip_name), "%s missing animation '%s' (has: %s)" % [path, clip_name, str(ap.get_animation_list())])
			var anim: Animation = ap.get_animation(clip_name)
			if anim != null:
				for tr_idx: int in range(anim.get_track_count()):
					if anim.track_get_type(tr_idx) == Animation.TYPE_POSITION_3D:
						var tr_path: String = str(anim.track_get_path(tr_idx))
						_assert_true(not tr_path.ends_with(":Root"), "%s clip '%s' must not translate Root (%s)" % [path, clip_name, tr_path])

	# Verify material prefixes and local AABB.
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(inst, meshes)
	_assert_true(not meshes.is_empty(), "%s must contain at least one MeshInstance3D" % path)
	var combined := AABB()
	var has_box := false
	for mi: MeshInstance3D in meshes:
		var box: AABB = mi.transform * mi.get_aabb()
		if not has_box:
			combined = box
			has_box = true
		else:
			combined = combined.merge(box)
		if mi.mesh != null and not expected_mat_prefix.is_empty():
			for s: int in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.mesh.surface_get_material(s)
				var mname: String = mat.resource_name if mat != null else ""
				_assert_true(mname.begins_with(expected_mat_prefix), "%s mesh %s surface %d material '%s' must start with '%s'" % [path, mi.name, s, mname, expected_mat_prefix])

	return {"inst": inst, "skel": skel, "aabb": combined}


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes(child, out)


func _test_glb_import_rig_and_animations() -> bool:
	# 1. Legacy debug_hero.glb (retained for Blender->Godot reimport probe).
	var dbg: Dictionary = _verify_glb_common(
		Presentation3D.DEBUG_HERO_GLB_PATH,
		["Root", "Pelvis", "Spine", "Head", "Ribbon_L", "Ribbon_R", "WeaponSocket", "ShieldSocket", "Leg_L", "Leg_R"],
		["idle", "run", "jump", "attack", "guard"],
		""
	)
	if dbg.has("skel") and dbg["skel"] != null:
		var dskel: Skeleton3D = dbg["skel"]
		_assert_true(dskel.get_bone_global_rest(dskel.find_bone("WeaponSocket")).origin.z > 0.1, "debug_hero WeaponSocket must sit on +Z")
		_assert_true(dskel.get_bone_global_rest(dskel.find_bone("ShieldSocket")).origin.z < -0.1, "debug_hero ShieldSocket must sit on -Z")
	if dbg.has("inst"):
		(dbg["inst"] as Node).free()

	# 2. hero_basic.glb: 14 bones, +X facing, 1.62 m height, HeroBasic_ prefix, socket basis identity.
	var hero: Dictionary = _verify_glb_common(
		Presentation3D.HERO_BASIC_GLB_PATH,
		["Root", "Pelvis", "Spine", "Head", "Ribbon_L", "Ribbon_R", "Arm_R", "Hand_R", "WeaponSocket", "Arm_L", "Hand_L", "ShieldSocket", "Leg_L", "Leg_R"],
		["idle", "run", "jump", "attack", "guard"],
		"HeroBasic_"
	)
	var hero_height: float = 0.0
	if hero.has("skel") and hero["skel"] != null:
		var hskel: Skeleton3D = hero["skel"]
		var wp: Transform3D = hskel.get_bone_global_rest(hskel.find_bone("WeaponSocket"))
		var sp: Transform3D = hskel.get_bone_global_rest(hskel.find_bone("ShieldSocket"))
		var rl: Transform3D = hskel.get_bone_global_rest(hskel.find_bone("Ribbon_L"))
		var rr: Transform3D = hskel.get_bone_global_rest(hskel.find_bone("Ribbon_R"))
		_assert_true(wp.origin.z > 0.1 and wp.basis.x.dot(Vector3.RIGHT) > 0.99 and wp.basis.y.dot(Vector3.UP) > 0.99, "hero_basic WeaponSocket must be on +Z with upright +X basis")
		_assert_true(sp.origin.z < -0.1 and sp.basis.x.dot(Vector3.RIGHT) > 0.99 and sp.basis.y.dot(Vector3.UP) > 0.99, "hero_basic ShieldSocket must be on -Z with upright +X basis")
		_assert_true(rl.origin.x < -0.05 and rl.origin.z < 0.0 and rr.origin.z > 0.0, "hero_basic ribbons must sit behind head (-X) with L=-Z / R=+Z")
		var haabb: AABB = hero["aabb"]
		hero_height = haabb.size.y
		_assert_approx(haabb.position.y, 0.0, 0.01, "hero_basic soles must rest on Y = 0")
		_assert_approx(hero_height, 1.62, 0.03, "hero_basic height must be ~1.62 m")
	if hero.has("inst"):
		(hero["inst"] as Node).free()

	# 3. karon.glb: 12 bones, 2 loops (idle, fly), Karon_ prefix, ~0.44 m (27% of hero).
	var karon: Dictionary = _verify_glb_common(
		Presentation3D.KARON_GLB_PATH,
		["Root", "Body", "Head", "Tail", "Wing_L", "Wing_L_Mid", "Wing_L_Tip", "Wing_R", "Wing_R_Mid", "Wing_R_Tip", "Leg_L", "Leg_R"],
		["idle", "fly"],
		"Karon_"
	)
	if karon.has("skel") and karon["skel"] != null:
		var kskel: Skeleton3D = karon["skel"]
		_assert_true(kskel.get_bone_global_rest(kskel.find_bone("Head")).origin.x > 0.0, "karon Head must face +X")
		_assert_true(kskel.get_bone_global_rest(kskel.find_bone("Tail")).origin.x < 0.0, "karon Tail must sit on -X")
		_assert_true(kskel.get_bone_global_rest(kskel.find_bone("Wing_L_Tip")).origin.z < -0.03, "karon left wing must sit on -Z")
		_assert_true(kskel.get_bone_global_rest(kskel.find_bone("Wing_R_Tip")).origin.z > 0.03, "karon right wing must sit on +Z")
		var kaabb: AABB = karon["aabb"]
		_assert_approx(kaabb.position.y, 0.0, 0.01, "karon claws must rest on Y = 0")
		_assert_approx(kaabb.size.y, 0.44, 0.03, "karon standing height must be ~0.44 m")
		if hero_height > 0.1:
			var ratio: float = kaabb.size.y / hero_height
			_assert_true(ratio >= 0.24 and ratio <= 0.30, "karon-to-hero height ratio must stay ~27%% (actual=%.3f)" % ratio)
	if karon.has("inst"):
		(karon["inst"] as Node).free()

	# 4. enemy_skeleton_swordsman.glb: 17 bones, WeaponSocket child of Hand_R, 4 clips, Skeleton_ prefix.
	var skel_res: Dictionary = _verify_glb_common(
		Presentation3D.SKELETON_GLB_PATH,
		["Root", "Pelvis", "Spine", "Head", "Arm_R", "Forearm_R", "Hand_R", "WeaponSocket", "Arm_L", "Leg_L", "Leg_R"],
		["idle", "walk", "attack", "hit"],
		"Skeleton_"
	)
	if skel_res.has("skel") and skel_res["skel"] != null:
		var eskel: Skeleton3D = skel_res["skel"]
		var ws_idx: int = eskel.find_bone("WeaponSocket")
		var hr_idx: int = eskel.find_bone("Hand_R")
		_assert_eq(eskel.get_bone_parent(ws_idx), hr_idx, "skeleton WeaponSocket must be child of Hand_R")
		var swp: Transform3D = eskel.get_bone_global_rest(ws_idx)
		_assert_true(swp.origin.z > 0.1 and swp.basis.y.dot(Vector3.UP) > 0.99, "skeleton WeaponSocket must sit on +Z with upright tail")
		var saabb: AABB = skel_res["aabb"]
		_assert_approx(saabb.position.y, 0.0, 0.01, "skeleton feet must rest on Y = 0")
		_assert_approx(saabb.size.y, 1.62, 0.04, "skeleton height must be ~1.62 m")
	if skel_res.has("inst"):
		(skel_res["inst"] as Node).free()

	# 5. enemy_flier.glb: 10 bones, 2 clips (idle, attack), Flier_ prefix, belly bottom at Y = 0.
	var flier_res: Dictionary = _verify_glb_common(
		Presentation3D.FLIER_GLB_PATH,
		["Root", "Body", "Head", "Tail", "Wing_L_1", "Wing_L_2", "Wing_L_3", "Wing_R_1", "Wing_R_2", "Wing_R_3"],
		["idle", "attack"],
		"Flier_"
	)
	if flier_res.has("skel") and flier_res["skel"] != null:
		var fskel: Skeleton3D = flier_res["skel"]
		_assert_true(fskel.get_bone_global_rest(fskel.find_bone("Head")).origin.x > 0.05, "flier Head must face +X")
		_assert_true(fskel.get_bone_global_rest(fskel.find_bone("Tail")).origin.x < -0.05, "flier Tail must sit on -X")
		_assert_true(fskel.get_bone_global_rest(fskel.find_bone("Wing_L_3")).origin.z < -0.15, "flier left wing must extend to -Z")
		_assert_true(fskel.get_bone_global_rest(fskel.find_bone("Wing_R_3")).origin.z > 0.15, "flier right wing must extend to +Z")
		var faabb: AABB = flier_res["aabb"]
		_assert_approx(faabb.position.y, 0.0, 0.01, "flier belly bottom must sit at Y = 0")
	if flier_res.has("inst"):
		(flier_res["inst"] as Node).free()
	return true


func _test_hero_assembly_npr_loops_and_equip_swap() -> bool:
	_assert_true(ResourceLoader.exists(Presentation3D.HERO_ASSEMBLY_SCENE_PATH), "hero_assembly_3d.tscn must exist")
	var packed := ResourceLoader.load(Presentation3D.HERO_ASSEMBLY_SCENE_PATH) as PackedScene
	_assert_true(packed != null, "hero_assembly_3d.tscn must load cleanly")
	if packed == null:
		return true

	var asm := packed.instantiate() as HeroAssembly3D
	root.add_child(asm)
	_assert_true(asm.setup(), "HeroAssembly3D.setup() must load hero_basic.glb and equipment")
	_assert_eq(asm.get_loaded_glb_path(), HeroAssembly3D.HERO_GLB_PATH, "HeroAssembly3D must default to hero_basic.glb")
	_assert_eq(asm.get_prefix_mismatches().size(), 0, "hero_basic surfaces must all match HeroBasic_ material prefix")
	_assert_true(asm.has_all_npr_overrides(), "hero_basic surfaces must all use NPR ShaderMaterial")
	_assert_eq(asm.get_equipped_weapon_id(), "debug_sword_v1", "default equipped weapon must be debug_sword_v1")
	_assert_eq(asm.get_equipped_shield_id(), "debug_shield_v1", "default equipped shield must be debug_shield_v1")
	_assert_true(asm.get_weapon_attachment() != null and asm.get_weapon_attachment().bone_name == "WeaponSocket", "WeaponSocket attachment must bind to WeaponSocket")
	_assert_true(asm.get_shield_attachment() != null and asm.get_shield_attachment().bone_name == "ShieldSocket", "ShieldSocket attachment must bind to ShieldSocket")

	# Verify recessed facial feature disables inverted-hull outline while body keeps outline pass.
	var head_mesh: MeshInstance3D = asm._find_mesh_named(asm, "HeroBasic_Head")
	_assert_true(head_mesh != null, "HeroBasic_Head mesh must exist")
	if head_mesh != null and head_mesh.mesh.get_surface_count() >= 2:
		var skin_mat := head_mesh.get_surface_override_material(0) as ShaderMaterial
		var feat_mat := head_mesh.get_surface_override_material(1) as ShaderMaterial
		_assert_true(skin_mat != null and skin_mat.next_pass is ShaderMaterial, "HeroBasic_Skin must keep NPR outline pass")
		_assert_true(feat_mat != null and feat_mat.next_pass == null, "HeroBasic_Feature must omit outline pass so eyes stay crisp")

	# Verify animation loop policy configured by engine assembly.
	var ap := asm.get_animation_player()
	_assert_true(ap != null, "HeroAssembly3D must expose AnimationPlayer")
	if ap != null:
		for loop_clip: String in ["idle", "run", "guard"]:
			_assert_eq(ap.get_animation(loop_clip).loop_mode, Animation.LOOP_LINEAR, "clip '%s' must loop linearly" % loop_clip)
		for oneshot_clip: String in ["jump", "attack"]:
			_assert_eq(ap.get_animation(oneshot_clip).loop_mode, Animation.LOOP_NONE, "clip '%s' must not loop" % oneshot_clip)

	# Verify hot-swapping Blender equipment GLBs onto WeaponSocket & ShieldSocket.
	_assert_true(asm.equip_weapon("debug_sword_v2"), "must swap to debug_sword_v2.glb")
	_assert_true(asm.equip_shield("debug_shield_v2"), "must swap to debug_shield_v2.glb")
	_assert_eq(asm.get_equipped_weapon_id(), "debug_sword_v2", "weapon_id must reflect swap")
	_assert_eq(asm.get_equipped_shield_id(), "debug_shield_v2", "shield_id must reflect swap")

	# Verify missing equipment asset records ID gracefully without crashing.
	_assert_true(not asm.equip_weapon("missing_test_blade"), "missing weapon asset must return false")
	_assert_true(asm.get_missing_asset_ids().has("missing_test_blade"), "missing asset ID must be recorded")

	# Verify RiggedActorAssembly3D for karon, skeleton, and flier (NPR prefixes, loops, dark-scene rim, visual states).
	var karon_asm := RiggedActorAssembly3D.new()
	root.add_child(karon_asm)
	_assert_true(karon_asm.setup(Presentation3D.KARON_GLB_PATH, "Karon_", ["idle", "fly"], []), "Karon assembly must load")
	_assert_eq(karon_asm.get_prefix_mismatches().size(), 0, "Karon materials must all start with Karon_")
	_assert_true(karon_asm.has_all_npr_overrides(), "Karon surfaces must all use NPR ShaderMaterial")
	_assert_eq(karon_asm.get_animation_player().get_animation("idle").loop_mode, Animation.LOOP_LINEAR, "karon idle must loop")
	_assert_eq(karon_asm.get_animation_player().get_animation("fly").loop_mode, Animation.LOOP_LINEAR, "karon fly must loop")
	var karon_profile: Dictionary = NprMaterialLibrary.resolve_profile("Karon_Body", Color(0.13, 0.13, 0.16, 1.0))
	_assert_true(float(karon_profile["rim_strength"]) >= 0.80 and float(karon_profile["outline_width"]) <= 0.006, "Karon dark feathers must get strong rim and thin outline for cave readability")
	_assert_true(not bool(NprMaterialLibrary.resolve_profile("Karon_Eye", Color(0.04, 0.04, 0.05, 1.0))["with_outline"]), "Karon_Eye must disable outline")
	root.remove_child(karon_asm)
	karon_asm.free()

	var skel_asm := RiggedActorAssembly3D.new()
	root.add_child(skel_asm)
	_assert_true(skel_asm.setup(Presentation3D.SKELETON_GLB_PATH, "Skeleton_", ["idle", "walk"], ["attack", "hit"]), "Skeleton assembly must load")
	_assert_eq(skel_asm.get_prefix_mismatches().size(), 0, "Skeleton materials must all start with Skeleton_")
	_assert_true(skel_asm.has_all_npr_overrides(), "Skeleton surfaces must all use NPR ShaderMaterial")
	_assert_true(skel_asm.get_weapon_attachment() != null and skel_asm.get_weapon_attachment().bone_name == "WeaponSocket", "Skeleton assembly must expose WeaponSocket attachment")
	_assert_eq(skel_asm.get_animation_player().get_animation("walk").loop_mode, Animation.LOOP_LINEAR, "skeleton walk must loop")
	_assert_eq(skel_asm.get_animation_player().get_animation("attack").loop_mode, Animation.LOOP_NONE, "skeleton attack must be one-shot")
	skel_asm.set_visual_state("hit")
	skel_asm.set_visual_state("broken")
	skel_asm.set_visual_state("normal")
	_assert_true(skel_asm.has_all_npr_overrides(), "Skeleton must restore NPR ShaderMaterial after feedback state cycle")
	root.remove_child(skel_asm)
	skel_asm.free()

	var flier_asm := RiggedActorAssembly3D.new()
	root.add_child(flier_asm)
	_assert_true(flier_asm.setup(Presentation3D.FLIER_GLB_PATH, "Flier_", ["idle"], ["attack"]), "Flier assembly must load")
	_assert_eq(flier_asm.get_prefix_mismatches().size(), 0, "Flier materials must all start with Flier_")
	_assert_true(flier_asm.has_all_npr_overrides(), "Flier surfaces must all use NPR ShaderMaterial")
	_assert_eq(flier_asm.get_animation_player().get_animation("idle").loop_mode, Animation.LOOP_LINEAR, "flier idle must loop")
	_assert_eq(flier_asm.get_animation_player().get_animation("attack").loop_mode, Animation.LOOP_NONE, "flier attack must be one-shot")
	root.remove_child(flier_asm)
	flier_asm.free()

	root.remove_child(asm)
	asm.free()
	return true


func _test_presentation_and_camera_invariance() -> bool:
	var packed_scene := ResourceLoader.load("res://src/scenes/cave_greybox.tscn") as PackedScene
	_assert_true(packed_scene != null, "cave_greybox.tscn must load cleanly")
	if packed_scene == null:
		return true

	var scene := packed_scene.instantiate() as CaveGreyboxScene
	root.add_child(scene)

	var frames := EncounterSimulation.build_reference_replay()
	var run_box_ortho := scene.run_scripted_replay(frames, Presentation3D.ModelMode.GREYBOX_BOX, true, CameraRig.CameraMode.ISO_ORTHO_45)
	var run_box_novfx := scene.run_scripted_replay(frames, Presentation3D.ModelMode.GREYBOX_BOX, false, CameraRig.CameraMode.ISO_ORTHO_45)
	var run_glb_ortho := scene.run_scripted_replay(frames, Presentation3D.ModelMode.RIGGED_GLB, true, CameraRig.CameraMode.ISO_ORTHO_45)
	var run_glb_persp := scene.run_scripted_replay(frames, Presentation3D.ModelMode.RIGGED_GLB, true, CameraRig.CameraMode.ISO_PERSP_45)

	_assert_true(bool(run_glb_ortho["glb_loaded"]), "Presentation3D must load HeroAssembly3D in RIGGED_GLB mode")
	_assert_true(scene.presentation.has_all_models_loaded(), "Presentation3D must load all four GLB actors (hero_basic, karon, skeleton, flier)")
	_assert_true(scene.presentation.get_karon_assembly() != null and scene.presentation.get_karon_assembly().is_loaded(), "Karon must be mounted in cave greybox")
	_assert_true(scene.presentation.get_skeleton_assembly() != null and scene.presentation.get_skeleton_assembly().is_loaded(), "Skeleton swordsman must replace greybox target in RIGGED_GLB mode")
	_assert_true(scene.presentation.get_flier_assembly() != null and scene.presentation.get_flier_assembly().is_loaded(), "Flier must be mounted in cave greybox")

	_assert_eq(run_box_ortho["sha256"], run_box_novfx["sha256"], "VFX ON vs OFF must produce identical replay SHA-256")
	_assert_eq(run_box_ortho["sha256"], run_glb_ortho["sha256"], "Greybox vs 4-model RIGGED_GLB must produce identical replay SHA-256")
	_assert_eq(run_box_ortho["sha256"], run_glb_persp["sha256"], "45-deg Ortho vs 45-deg Persp camera must produce identical replay SHA-256")

	# Verify model mode visibility toggling hides/shows all four GLB assemblies cleanly.
	scene.presentation.set_model_mode(Presentation3D.ModelMode.GREYBOX_BOX)
	_assert_true(not scene.presentation.get_skeleton_assembly().visible, "GREYBOX_BOX mode must hide skeleton GLB")
	_assert_true(not scene.presentation._karon_root.visible, "GREYBOX_BOX mode must hide karon GLB")
	_assert_true(not scene.presentation._flier_root.visible, "GREYBOX_BOX mode must hide flier GLB")

	# Verify break + equipment swap replay produces identical SHA-256 across Greybox and GLB, and updates assembly gear.
	var brk_frames := EncounterSimulation.build_break_punish_replay()
	var brk_box := scene.run_scripted_replay(brk_frames, Presentation3D.ModelMode.GREYBOX_BOX, true, CameraRig.CameraMode.ISO_ORTHO_45)
	var brk_glb := scene.run_scripted_replay(brk_frames, Presentation3D.ModelMode.RIGGED_GLB, true, CameraRig.CameraMode.ISO_ORTHO_45)
	_assert_eq(brk_box["sha256"], brk_glb["sha256"], "break+equip replay must match across Greybox and GLB")
	var asm := scene.presentation.get_hero_assembly()
	_assert_true(asm != null, "scene presentation must expose HeroAssembly3D")
	if asm != null:
		_assert_eq(asm.get_equipped_weapon_id(), "debug_sword_v2", "HeroAssembly3D must mirror swapped weapon_id")
		_assert_eq(asm.get_equipped_shield_id(), "debug_shield_v2", "HeroAssembly3D must mirror swapped shield_id")

	scene.reset_encounter()
	_assert_eq(scene.presentation._vfx_bursts.size(), 0, "reset_encounter must clear active VFX bursts")
	_assert_eq(scene.presentation._projectile_nodes.size(), 0, "reset_encounter must clear projectile nodes")
	_assert_eq(scene.hud.get_active_callout_count(), 0, "reset_encounter must clear projected HUD callouts")
	if asm != null:
		_assert_eq(asm.get_equipped_weapon_id(), "debug_sword_v1", "reset_encounter must restore default weapon visual")
	_assert_eq(scene.presentation.get_karon_assembly().get_current_anim(), "idle", "reset_encounter must perch karon in idle pose")

	root.remove_child(scene)
	scene.free()
	return true


## Injects a key press + release through the real input pipeline.
## parse_input_event only buffers while accumulated input is on, so the buffer is flushed explicitly;
## real window events are dispatched by the display server and need no flush.
func _send_key(keycode: Key) -> void:
	var press := InputEventKey.new()
	press.keycode = keycode
	press.physical_keycode = keycode
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	var release := InputEventKey.new()
	release.keycode = keycode
	release.physical_keycode = keycode
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _test_game_ui_navigation_and_isolation() -> bool:
	var packed_scene := ResourceLoader.load("res://src/scenes/cave_greybox.tscn") as PackedScene
	_assert_true(packed_scene != null, "cave_greybox.tscn must load cleanly")
	if packed_scene == null:
		return true

	var scene := packed_scene.instantiate() as CaveGreyboxScene
	root.add_child(scene)
	await process_frame

	# HUD mirrors simulation values and never changes them.
	var frames := EncounterSimulation.build_reference_replay()
	var run_ui := scene.run_scripted_replay(frames, Presentation3D.ModelMode.GREYBOX_BOX, true, CameraRig.CameraMode.ISO_ORTHO_45)
	var player: PlayerController = scene.simulation.player
	_assert_eq(scene.game_hud.state.hp, player.hp, "HUD HP must mirror the simulation player HP")
	_assert_eq(scene.game_hud.state.max_hp, player.max_hp, "HUD max HP must mirror the simulation player max HP")
	_assert_eq(scene.game_hud.state.st, player.st, "HUD ST must mirror the simulation player ST")
	_assert_eq(scene.game_hud.state.combo, player.combo_count, "HUD combo must mirror the simulation combo counter")
	_assert_eq(scene.game_hud.state.level, 1, "live HUD must use the neutral greybox profile (level 1), not trial values")

	# Combo damage and the skill-name box are driven by tick events.
	scene.game_hud.reset_state()
	var synthetic: Array[CombatTypes.CombatEvent] = [
		CombatTypes.CombatEvent.new(1, "melee_hit", "player", "dummy", {"damage": 24}),
		CombatTypes.CombatEvent.new(1, "skill_hit", "player", "dummy", {"damage": 55}),
		CombatTypes.CombatEvent.new(1, "skill_cast", "player", "", {"skill_id": DebugTuning.DEBUG_SKILL_ID}),
	]
	scene.game_hud.sync(scene.simulation, synthetic, scene.camera_rig.get_camera(), scene._ui_profile)
	_assert_eq(scene.game_hud.get_enemy_combo_damage(), 79, "HUD must accumulate melee + skill damage of the current combo")
	_assert_eq(scene.game_hud.state.skill_name, "冷弹", "skill_cast must show the skill name from the UI profile")
	_assert_true(scene.game_hud.state.skill_name_ticks > 0, "skill-name box must stay visible for DEBUG_SKILL_NAME_TICKS")

	# UI attachment must not change simulation results.
	var pure := EncounterSimulation.new()
	var run_pure := pure.run_replay(frames)
	_assert_eq(run_ui["sha256"], run_pure["sha256"], "replay SHA-256 with the UI attached must equal the pure simulation replay")

	# Menu: Tab opens it and the simulation stays frozen.
	scene.reset_encounter()
	var tick_before: int = scene.simulation.tick
	_send_key(KEY_TAB)
	_assert_true(scene.menu.is_open, "Tab must open the menu")
	for _i: int in range(3):
		await physics_frame
	_assert_eq(scene.simulation.tick, tick_before, "simulation must not advance while the menu is open")

	# Menu navigation (remake key mapping).
	_assert_eq(scene.menu.tab_index, 0, "menu must open on the items tab")
	_send_key(KEY_E)
	_assert_eq(scene.menu.tab_index, 1, "E must switch to the next tab")
	_send_key(KEY_Q)
	_assert_eq(scene.menu.tab_index, 0, "Q must switch back to the previous tab")
	_send_key(KEY_D)
	_assert_eq(scene.menu.get_cursor(), 1, "D must move right in the 7-column item grid")
	_send_key(KEY_S)
	_assert_eq(scene.menu.get_cursor(), 8, "S must move down one item-grid row")
	_send_key(KEY_ENTER)
	_assert_true(scene.menu.status_text.begins_with("「"), "Enter must show the placeholder notice")
	_send_key(KEY_ESCAPE)
	_assert_true(not scene.menu.is_open, "Esc must close the menu")
	for _i: int in range(3):
		await physics_frame
	_assert_true(scene.simulation.tick > tick_before, "simulation must resume after the menu closes")

	# Equipment: D moves entries, S switches category.
	scene.open_menu()
	scene.menu.set_tab(1)
	_send_key(KEY_S)
	_assert_eq(scene.menu.get_sub_area(), 1, "S on the equipment page must switch to the shield category")
	_send_key(KEY_W)
	_assert_eq(scene.menu.get_sub_area(), 0, "W must return to the weapon category")

	# Skill: D moves the focus to the right-hand panel, A brings it back to the list.
	scene.menu.set_tab(2)
	_assert_eq(scene.menu.get_sub_area(), 0, "skill page must start with the focus on the list")
	_send_key(KEY_D)
	_assert_eq(scene.menu.get_sub_area(), 1, "D on the skill page must move the focus to the right-hand panel")
	_send_key(KEY_A)
	_assert_eq(scene.menu.get_sub_area(), 0, "A must return the focus to the skill list")

	# Growth: the page opens on the 体力 node (A @ 4:36).
	scene.menu.set_tab(3)
	_assert_eq(str(UiCatalog.growth_nodes()[scene.menu.get_cursor()].get("name", "")), "体力", "growth page must open on the 体力 node")

	# Karon: form tabs, left column, right column.
	scene.menu.set_tab(4)
	var form_before: int = scene.menu.get_form_index()
	_send_key(KEY_D)
	_assert_eq(scene.menu.get_form_index(), posmod(form_before + 1, UiCatalog.karon_forms().size()), "D on the Karon tab row must flip to the next form")
	_send_key(KEY_S)
	_assert_eq(scene.menu.get_sub_area(), 1, "S must move from the form tabs into the left column")
	_send_key(KEY_D)
	_assert_eq(scene.menu.get_sub_area(), 2, "D must move from the left column to the right column")
	_send_key(KEY_ESCAPE)
	_assert_true(not scene.menu.is_open, "Esc must close the menu from the Karon page")

	# Dialogue box: advances line by line and pauses the simulation.
	scene.dialogue.open_dialogue(["第一句", "第二句"])
	await process_frame
	await process_frame
	var tick_dialogue: int = scene.simulation.tick
	_assert_true(scene.dialogue.is_open, "dialogue box must be open")
	_assert_true(scene.dialogue.draw_count > 0, "dialogue box must draw")
	_send_key(KEY_ENTER)
	_assert_eq(scene.dialogue.line_index, 1, "Enter must advance to the next dialogue line")
	for _i: int in range(2):
		await physics_frame
	_assert_eq(scene.simulation.tick, tick_dialogue, "simulation must not advance while the dialogue box is open")
	_send_key(KEY_ENTER)
	_assert_true(not scene.dialogue.is_open, "Enter on the last line must close the dialogue box")

	# Every menu page and both HUD modes must redraw.
	scene.open_menu()
	var menu_before: int = scene.menu.draw_count
	for i: int in range(UiCatalog.TABS.size()):
		scene.menu.set_tab(i)
		await process_frame
		await process_frame
	_assert_true(scene.menu.draw_count >= menu_before + UiCatalog.TABS.size(), "each of the 7 menu pages must trigger a redraw")
	scene.close_menu()

	var hud_before: int = scene.game_hud.draw_count
	scene.game_hud.set_reference_snapshot(true)
	await process_frame
	await process_frame
	_assert_true(scene.game_hud.is_reference_mode(), "reference snapshot must be active")
	_assert_eq(scene.game_hud.state.level, 31, "reference sheet must show the recorded 31-level trial preset")
	_assert_true(scene.game_hud.draw_count > hud_before, "reference HUD must redraw")
	scene.game_hud.set_reference_snapshot(false)
	_assert_eq(scene.game_hud.state.level, 1, "leaving reference mode must restore the live profile")

	root.remove_child(scene)
	scene.free()
	return true


func _find_node_by_type(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name:
		return node
	for child: Node in node.get_children():
		var found := _find_node_by_type(child, type_name)
		if found != null:
			return found
	return null
