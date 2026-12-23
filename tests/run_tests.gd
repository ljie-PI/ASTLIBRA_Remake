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


func _test_glb_import_rig_and_animations() -> bool:
	_assert_true(ResourceLoader.exists(Presentation3D.DEBUG_HERO_GLB_PATH), "debug_hero.glb must exist in res://assets/models/debug_hero/")
	var packed := ResourceLoader.load(Presentation3D.DEBUG_HERO_GLB_PATH) as PackedScene
	_assert_true(packed != null, "debug_hero.glb must load as PackedScene")
	if packed == null:
		return true

	var inst := packed.instantiate() as Node3D
	_assert_true(inst != null, "debug_hero.glb must instantiate as Node3D")
	if inst == null:
		return true

	var skel := _find_node_by_type(inst, "Skeleton3D") as Skeleton3D
	_assert_true(skel != null, "imported glb must contain Skeleton3D")
	if skel != null:
		for bone_name: String in ["Root", "Pelvis", "Spine", "Head", "Ribbon_L", "Ribbon_R", "WeaponSocket", "ShieldSocket", "Leg_L", "Leg_R"]:
			_assert_true(skel.find_bone(bone_name) != -1, "glb skeleton missing required bone '%s'" % bone_name)

		# Verify true right-handed 3D anatomy in Godot coordinates (+X forward, +Y up, +Z right, -Z left).
		var root_pose: Transform3D = skel.get_bone_global_rest(skel.find_bone("Root"))
		var weapon_pose: Transform3D = skel.get_bone_global_rest(skel.find_bone("WeaponSocket"))
		var shield_pose: Transform3D = skel.get_bone_global_rest(skel.find_bone("ShieldSocket"))
		_assert_approx(root_pose.origin.length(), 0.0, 0.001, "Root bone rest origin must sit strictly at foot baseline (0,0,0)")
		_assert_true(weapon_pose.origin.z > 0.1, "WeaponSocket must sit on anatomical right side (+Z in Godot)")
		_assert_true(shield_pose.origin.z < -0.1, "ShieldSocket must sit on anatomical left side (-Z in Godot)")

	var anim_player := _find_node_by_type(inst, "AnimationPlayer") as AnimationPlayer
	_assert_true(anim_player != null, "imported glb must contain AnimationPlayer")
	if anim_player != null:
		for clip_name: String in ["idle", "run", "jump", "attack", "guard"]:
			_assert_true(anim_player.has_animation(clip_name), "glb AnimationPlayer missing animation '%s' (has: %s)" % [clip_name, str(anim_player.get_animation_list())])
			var anim: Animation = anim_player.get_animation(clip_name)
			if anim != null:
				# Verify Root bone has no position drift tracks (all locomotion belongs to simulation).
				for tr_idx: int in range(anim.get_track_count()):
					if anim.track_get_type(tr_idx) == Animation.TYPE_POSITION_3D:
						var tr_path: String = str(anim.track_get_path(tr_idx))
						_assert_true(not tr_path.ends_with(":Root"), "clip '%s' must not translate Root bone (%s)" % [clip_name, tr_path])

	inst.free()
	return true


func _test_hero_assembly_npr_loops_and_equip_swap() -> bool:
	_assert_true(ResourceLoader.exists(Presentation3D.HERO_ASSEMBLY_SCENE_PATH), "hero_assembly_3d.tscn must exist")
	var packed := ResourceLoader.load(Presentation3D.HERO_ASSEMBLY_SCENE_PATH) as PackedScene
	_assert_true(packed != null, "hero_assembly_3d.tscn must load cleanly")
	if packed == null:
		return true

	var asm := packed.instantiate() as HeroAssembly3D
	root.add_child(asm)
	_assert_true(asm.setup(), "HeroAssembly3D.setup() must load debug_hero.glb and equipment")
	_assert_eq(asm.get_equipped_weapon_id(), "debug_sword_v1", "default equipped weapon must be debug_sword_v1")
	_assert_eq(asm.get_equipped_shield_id(), "debug_shield_v1", "default equipped shield must be debug_shield_v1")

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

	_assert_eq(run_box_ortho["sha256"], run_box_novfx["sha256"], "VFX ON vs OFF must produce identical replay SHA-256")
	_assert_eq(run_box_ortho["sha256"], run_glb_ortho["sha256"], "Greybox vs GLB model must produce identical replay SHA-256")
	_assert_eq(run_box_ortho["sha256"], run_glb_persp["sha256"], "45-deg Ortho vs 45-deg Persp camera must produce identical replay SHA-256")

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
