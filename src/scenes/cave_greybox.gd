class_name CaveGreyboxScene
extends Node3D
## M1/M2 Option A 45-degree Cave Altar Greybox scene entry point.
## Connects live 8-way input or deterministic replay to EncounterSimulation
## and projects state onto CameraRig, Presentation3D, and DebugHud.
##
## Supported CLI user args (passed after '--'):
##   --replay-verify=<json_path>   Run full parity & break verification, log stats + SHA-256 JSON, quit(0/1).
##   --capture-dir=<dir_path>      Capture 6 key 1920x1080 rendered PNG screenshots on GPU, quit(0).
##   --ui-capture=<dir_path>       Capture 10 UI screenshots (live HUD, reference HUD, dialogue, 7 menu pages), quit(0).

var simulation: EncounterSimulation
var camera_rig: CameraRig
var presentation: Presentation3D
var hud: DebugHud
var game_hud: GameHud
var menu: MenuOverlay
var dialogue: DialogueBox

var _replay_frames: Array[CombatTypes.InputFrame] = []
var _replay_index: int = 0
var _replay_active: bool = false
var _cli_mode: bool = false
## Display-only UI profile (level, gold, items ...). It is never written into the simulation.
var _ui_profile: Dictionary = {}
## DebugHud is hidden by default so only the remake HUD is on screen (F1 toggles it).
var _debug_hud_enabled: bool = false


func _ready() -> void:
	_ensure_components()
	reset_encounter()
	_maybe_run_cli_automation()


func _ensure_components() -> void:
	if simulation == null:
		simulation = EncounterSimulation.new()
	if camera_rig == null:
		camera_rig = get_node_or_null("CameraRig") as CameraRig
		if camera_rig == null:
			camera_rig = CameraRig.new()
			camera_rig.name = "CameraRig"
			add_child(camera_rig)
	if presentation == null:
		presentation = get_node_or_null("Presentation3D") as Presentation3D
		if presentation == null:
			presentation = Presentation3D.new()
			presentation.name = "Presentation3D"
			add_child(presentation)
		presentation.setup(simulation.arena)
	if hud == null:
		hud = get_node_or_null("DebugHud") as DebugHud
		if hud == null:
			hud = DebugHud.new()
			hud.name = "DebugHud"
			add_child(hud)
	if game_hud == null:
		game_hud = get_node_or_null("GameHud") as GameHud
		if game_hud == null:
			game_hud = GameHud.new()
			game_hud.name = "GameHud"
			add_child(game_hud)
	if menu == null:
		menu = get_node_or_null("MenuOverlay") as MenuOverlay
		if menu == null:
			menu = MenuOverlay.new()
			menu.name = "MenuOverlay"
			add_child(menu)
	if dialogue == null:
		dialogue = get_node_or_null("DialogueBox") as DialogueBox
		if dialogue == null:
			dialogue = DialogueBox.new()
			dialogue.name = "DialogueBox"
			add_child(dialogue)
	if _ui_profile.is_empty():
		_ui_profile = UiCatalog.profile_greybox()
	hud.layer = 30
	hud.visible = _debug_hud_enabled


func reset_encounter() -> void:
	_ensure_components()
	_replay_active = false
	_replay_frames.clear()
	_replay_index = 0
	simulation.reset()
	presentation.reset_visuals(simulation)
	camera_rig.sync_from_logic(simulation.camera_focus)
	hud.reset_hud()
	game_hud.reset_state()
	_sync_all([], _replay_active)


## Pushes the current simulation state to both HUDs. The remake HUD only mirrors values.
func _sync_all(tick_events: Array[CombatTypes.CombatEvent], replay_active: bool) -> void:
	var camera: Camera3D = camera_rig.get_camera()
	hud.sync(
		simulation,
		tick_events,
		presentation.model_mode,
		camera_rig.camera_mode,
		presentation.vfx_enabled,
		presentation.debug_overlay_enabled,
		replay_active,
		camera
	)
	game_hud.sync(simulation, tick_events, camera, _ui_profile)


func open_menu() -> void:
	_ensure_components()
	menu.open_menu()


func close_menu() -> void:
	menu.close_menu()


func start_reference_replay() -> void:
	reset_encounter()
	_replay_frames = EncounterSimulation.build_reference_replay()
	_replay_index = 0
	_replay_active = true


func start_break_punish_replay() -> void:
	reset_encounter()
	_replay_frames = EncounterSimulation.build_break_punish_replay()
	_replay_index = 0
	_replay_active = true


func run_scripted_replay(
	frames: Array[CombatTypes.InputFrame],
	model_mode: int,
	vfx_enabled: bool,
	camera_mode: int = CameraRig.CameraMode.ISO_ORTHO_45
) -> Dictionary:
	_ensure_components()
	camera_rig.set_camera_mode(camera_mode)
	presentation.set_model_mode(model_mode)
	presentation.set_vfx_enabled(vfx_enabled)
	reset_encounter()
	var digests: Array = []
	var t_start_us: int = Time.get_ticks_usec()
	for frame: CombatTypes.InputFrame in frames:
		var tick_events: Array[CombatTypes.CombatEvent] = simulation.step(frame)
		presentation.sync_from_simulation(simulation, tick_events)
		camera_rig.sync_from_logic(simulation.camera_focus)
		_sync_all(tick_events, true)
		digests.append(simulation.get_state_digest())
	var elapsed_ms: float = float(Time.get_ticks_usec() - t_start_us) / 1000.0
	var events: Array = simulation.get_event_dicts()
	return {
		"final_state": simulation.get_state_digest(),
		"digests": digests,
		"events": events,
		"sha256": EncounterSimulation.compute_sha256_digest(digests, events),
		"glb_loaded": presentation.has_loaded_glb(),
		"elapsed_ms": snappedf(elapsed_ms, 0.01),
		"avg_step_ms": snappedf(elapsed_ms / maxf(1.0, float(frames.size())), 0.001),
	}


func _unhandled_input(event: InputEvent) -> void:
	if _cli_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		var keycode: int = key_event.keycode
		# While the menu or the dialogue box is open the simulation is paused and every key
		# belongs to the overlay.
		if menu.is_open:
			menu.handle_key(keycode)
			return
		if dialogue.is_open:
			dialogue.handle_key(keycode)
			return
		if key_event.is_action_pressed("toggle_menu"):
			open_menu()
			return
		if key_event.is_action_pressed("toggle_debug_hud"):
			_debug_hud_enabled = not _debug_hud_enabled
			hud.visible = _debug_hud_enabled
			return
		if key_event.is_action_pressed("toggle_ui_reference"):
			game_hud.set_reference_snapshot(not game_hud.is_reference_mode())
			return
	if event.is_action_pressed("reset_encounter"):
		reset_encounter()
	elif event.is_action_pressed("toggle_replay"):
		start_reference_replay()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F8:
		start_break_punish_replay()
	elif event.is_action_pressed("toggle_debug_overlay"):
		presentation.set_debug_overlay_enabled(not presentation.debug_overlay_enabled)
	elif event.is_action_pressed("toggle_vfx"):
		presentation.set_vfx_enabled(not presentation.vfx_enabled)
	elif event.is_action_pressed("toggle_model_mode"):
		var next_mode: int = (
			Presentation3D.ModelMode.RIGGED_GLB
			if presentation.model_mode == Presentation3D.ModelMode.GREYBOX_BOX
			else Presentation3D.ModelMode.GREYBOX_BOX
		)
		presentation.set_model_mode(next_mode)
	elif event.is_action_pressed("toggle_camera_mode"):
		camera_rig.toggle_camera_mode()


func _physics_process(_delta: float) -> void:
	if _cli_mode:
		return
	if menu.is_open or dialogue.is_open:
		# Overlays pause the simulation; the HUD keeps mirroring the frozen state.
		_sync_all([], _replay_active)
		return
	var frame: CombatTypes.InputFrame
	if _replay_active:
		if _replay_index < _replay_frames.size():
			frame = _replay_frames[_replay_index]
			_replay_index += 1
		else:
			_replay_active = false
			frame = CombatTypes.InputFrame.new()
	else:
		frame = _sample_live_input()

	var tick_events: Array[CombatTypes.CombatEvent] = simulation.step(frame)
	presentation.sync_from_simulation(simulation, tick_events)
	camera_rig.sync_from_logic(simulation.camera_focus)
	_sync_all(tick_events, _replay_active)


func _sample_live_input() -> CombatTypes.InputFrame:
	var move_x: int = 0
	var move_y: int = 0
	if Input.is_action_pressed("move_left"):
		move_x -= 1
	if Input.is_action_pressed("move_right"):
		move_x += 1
	if Input.is_action_pressed("move_up"):
		move_y -= 1
	if Input.is_action_pressed("move_down"):
		move_y += 1
	return CombatTypes.InputFrame.new(
		move_x,
		move_y,
		Input.is_action_just_pressed("jump"),
		Input.is_action_just_pressed("attack"),
		Input.is_action_pressed("guard"),
		Input.is_action_just_pressed("skill"),
		Input.is_action_just_pressed("swap_equip")
	)


func _maybe_run_cli_automation() -> void:
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	var verify_out: String = ""
	var capture_dir: String = ""
	var ui_capture_dir: String = ""
	for arg: String in user_args:
		if arg.begins_with("--replay-verify="):
			verify_out = arg.substr("--replay-verify=".length())
		elif arg == "--replay-verify":
			verify_out = "user://replay_verify_report.json"
		elif arg.begins_with("--capture-dir="):
			capture_dir = arg.substr("--capture-dir=".length())
		elif arg.begins_with("--ui-capture="):
			ui_capture_dir = arg.substr("--ui-capture=".length())

	if verify_out.is_empty() and capture_dir.is_empty() and ui_capture_dir.is_empty():
		return

	_cli_mode = true
	set_physics_process(false)
	call_deferred("_execute_cli_tasks", verify_out, capture_dir, ui_capture_dir)


func _execute_cli_tasks(verify_out: String, capture_dir: String, ui_capture_dir: String) -> void:
	var exit_code: int = 0
	if not verify_out.is_empty():
		var ok: bool = _run_cli_replay_verify(verify_out)
		if not ok:
			exit_code = 1
	if not capture_dir.is_empty():
		await _run_cli_screenshot_capture(capture_dir)
	if not ui_capture_dir.is_empty():
		await _run_cli_ui_capture(ui_capture_dir)
	get_tree().quit(exit_code)


func _run_cli_replay_verify(output_path: String) -> bool:
	var ref_frames: Array[CombatTypes.InputFrame] = EncounterSimulation.build_reference_replay()
	var brk_frames: Array[CombatTypes.InputFrame] = EncounterSimulation.build_break_punish_replay()
	var rec_frames: Array[CombatTypes.InputFrame] = EncounterSimulation.build_break_recovery_replay()

	var run_box_ortho := run_scripted_replay(ref_frames, Presentation3D.ModelMode.GREYBOX_BOX, true, CameraRig.CameraMode.ISO_ORTHO_45)
	var run_box_novfx := run_scripted_replay(ref_frames, Presentation3D.ModelMode.GREYBOX_BOX, false, CameraRig.CameraMode.ISO_ORTHO_45)
	var run_glb_ortho := run_scripted_replay(ref_frames, Presentation3D.ModelMode.RIGGED_GLB, true, CameraRig.CameraMode.ISO_ORTHO_45)
	var run_glb_persp := run_scripted_replay(ref_frames, Presentation3D.ModelMode.RIGGED_GLB, true, CameraRig.CameraMode.ISO_PERSP_45)
	var run_break_punish := run_scripted_replay(brk_frames, Presentation3D.ModelMode.RIGGED_GLB, true, CameraRig.CameraMode.ISO_ORTHO_45)
	var run_break_recover := run_scripted_replay(rec_frames, Presentation3D.ModelMode.RIGGED_GLB, true, CameraRig.CameraMode.ISO_ORTHO_45)

	var parity_ok: bool = (
		str(run_box_ortho["sha256"]) == str(run_box_novfx["sha256"])
		and str(run_box_ortho["sha256"]) == str(run_glb_ortho["sha256"])
		and str(run_box_ortho["sha256"]) == str(run_glb_persp["sha256"])
		and bool(run_glb_ortho["glb_loaded"])
	)

	var break_types: Array[String] = []
	for ev: Dictionary in run_break_punish["events"]:
		break_types.append(str(ev["type"]))
	var rec_types: Array[String] = []
	for ev: Dictionary in run_break_recover["events"]:
		rec_types.append(str(ev["type"]))

	var break_ok: bool = (
		break_types.has("break_triggered")
		and break_types.has("equipment_changed")
		and break_types.has("skill_hit")
		and rec_types.has("break_recovered")
	)

	var all_ok: bool = parity_ok and break_ok
	var report: Dictionary = {
		"status": "PASS" if all_ok else "FAIL",
		"os_name": OS.get_name(),
		"processor_count": OS.get_processor_count(),
		"engine_version": Engine.get_version_info().get("string", "unknown"),
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"video_vendor": RenderingServer.get_video_adapter_vendor(),
		"viewport_size": [int(get_viewport().get_visible_rect().size.x), int(get_viewport().get_visible_rect().size.y)],
		"parity_ok": parity_ok,
		"break_ok": break_ok,
		"glb_loaded": bool(run_glb_ortho["glb_loaded"]),
		"reference_replay": {
			"ticks": ref_frames.size(),
			"sha256": run_box_ortho["sha256"],
			"event_count": (run_box_ortho["events"] as Array).size(),
			"elapsed_ms_box_ortho": run_box_ortho["elapsed_ms"],
			"elapsed_ms_glb_ortho": run_glb_ortho["elapsed_ms"],
			"elapsed_ms_glb_persp": run_glb_persp["elapsed_ms"],
		},
		"break_punish_replay": {
			"ticks": brk_frames.size(),
			"sha256": run_break_punish["sha256"],
			"final_dummy_hp": run_break_punish["final_state"]["dummy"]["hp"],
			"final_weapon": run_break_punish["final_state"]["player"]["weapon_id"],
			"final_shield": run_break_punish["final_state"]["player"]["shield_id"],
			"elapsed_ms": run_break_punish["elapsed_ms"],
		},
		"break_recovery_replay": {
			"ticks": rec_frames.size(),
			"sha256": run_break_recover["sha256"],
			"final_dummy_broken": run_break_recover["final_state"]["dummy"]["is_broken"],
			"elapsed_ms": run_break_recover["elapsed_ms"],
		},
	}

	var resolved_path: String = ProjectSettings.globalize_path(output_path) if output_path.begins_with("user://") or output_path.begins_with("res://") else output_path
	var parent_dir: String = resolved_path.get_base_dir()
	if not parent_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(parent_dir)
	var f := FileAccess.open(resolved_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "\t"))
		f.close()

	print("[REPLAY-VERIFY] status=%s os=%s ref_sha256=%s break_sha256=%s recover_sha256=%s out=%s" % [
		report["status"],
		report["os_name"],
		report["reference_replay"]["sha256"],
		report["break_punish_replay"]["sha256"],
		report["break_recovery_replay"]["sha256"],
		resolved_path,
	])
	return all_ok


func _run_cli_screenshot_capture(dir_path: String) -> void:
	var abs_dir: String = ProjectSettings.globalize_path(dir_path) if dir_path.begins_with("user://") or dir_path.begins_with("res://") else dir_path
	DirAccess.make_dir_recursive_absolute(abs_dir)

	var ref_frames: Array[CombatTypes.InputFrame] = EncounterSimulation.build_reference_replay()
	var brk_frames: Array[CombatTypes.InputFrame] = EncounterSimulation.build_break_punish_replay()

	# The 3D comparison sheet shows the debug HUD only.
	game_hud.visible = false
	hud.visible = true

	# 1. 45-deg Ortho Greybox start
	camera_rig.set_camera_mode(CameraRig.CameraMode.ISO_ORTHO_45)
	presentation.set_model_mode(Presentation3D.ModelMode.GREYBOX_BOX)
	presentation.set_vfx_enabled(true)
	presentation.set_debug_overlay_enabled(false)
	reset_encounter()
	await _save_frame(abs_dir.path_join("01_ortho_greybox_start.png"))

	# 2. 45-deg Ortho Rigged GLB Hero + Sword/Shield v1
	presentation.set_model_mode(Presentation3D.ModelMode.RIGGED_GLB)
	presentation.sync_from_simulation(simulation, [])
	_sync_all([], false)
	await _save_frame(abs_dir.path_join("02_ortho_glb_hero_start.png"))

	# 3. 45-deg Narrow Perspective (32-deg FOV) comparison
	camera_rig.set_camera_mode(CameraRig.CameraMode.ISO_PERSP_45)
	_sync_all([], false)
	await _save_frame(abs_dir.path_join("03_persp_glb_hero_start.png"))

	# 4. 140-deg Guard block with F2 debug sectors & block VFX (tick 148 of ref replay, right after t=147 guard_block)
	camera_rig.set_camera_mode(CameraRig.CameraMode.ISO_ORTHO_45)
	presentation.set_model_mode(Presentation3D.ModelMode.RIGGED_GLB)
	presentation.set_debug_overlay_enabled(true)
	_step_to_tick(ref_frames, 148)
	await _save_frame(abs_dir.path_join("04_guard_block_f2_volumes.png"))

	# 5. BREAK active + swapped gear v2 + Cold Bullet skill burst (tick 160 of break_punish replay)
	presentation.set_debug_overlay_enabled(false)
	presentation.set_vfx_enabled(true)
	_step_to_tick(brk_frames, 160)
	await _save_frame(abs_dir.path_join("05_break_punish_skill_v2.png"))

	# 6. Same frame with VFX OFF for visual readability comparison
	presentation.set_vfx_enabled(false)
	presentation.sync_from_simulation(simulation, [])
	_sync_all([], true)
	await _save_frame(abs_dir.path_join("06_vfx_off_comparison.png"))

	print("[CAPTURE-DIR] Saved 6 comparison screenshots to %s" % abs_dir)


func _step_to_tick(frames: Array[CombatTypes.InputFrame], target_tick: int) -> void:
	reset_encounter()
	var limit: int = mini(target_tick, frames.size())
	for i: int in range(limit):
		var tick_events: Array[CombatTypes.CombatEvent] = simulation.step(frames[i])
		presentation.sync_from_simulation(simulation, tick_events)
		camera_rig.sync_from_logic(simulation.camera_focus)
		_sync_all(tick_events, true)


func _run_cli_ui_capture(dir_path: String) -> void:
	var abs_dir: String = ProjectSettings.globalize_path(dir_path) if dir_path.begins_with("user://") or dir_path.begins_with("res://") else dir_path
	DirAccess.make_dir_recursive_absolute(abs_dir)

	camera_rig.set_camera_mode(CameraRig.CameraMode.ISO_ORTHO_45)
	presentation.set_model_mode(Presentation3D.ModelMode.RIGGED_GLB)
	presentation.set_vfx_enabled(true)
	presentation.set_debug_overlay_enabled(false)
	hud.visible = false
	game_hud.visible = true

	# 1. Live HUD mirroring the simulation at tick 205 of the reference replay.
	var ref_frames: Array[CombatTypes.InputFrame] = EncounterSimulation.build_reference_replay()
	_step_to_tick(ref_frames, 205)
	await _save_frame(abs_dir.path_join("ui_01_hud_live.png"))

	# 2. Static 31-level trial HUD reference sheet with the 3D world hidden.
	game_hud.set_reference_snapshot(true)
	presentation.set_world_visible(false)
	await _save_frame(abs_dir.path_join("ui_02_hud_reference.png"))
	presentation.set_world_visible(true)
	game_hud.set_reference_snapshot(false)
	# Leaving the reference sheet resets the HUD state; re-sync so the later shots show the live values.
	_sync_all([], false)

	# 3. Dialogue box with the recorded sample line (A @ 8:40).
	dialogue.open_dialogue(UiCatalog.sample_dialogue_lines())
	await _save_frame(abs_dir.path_join("ui_03_dialogue.png"))
	dialogue.close_dialogue()

	# 4-10. One screenshot per menu page.
	var page_names: Array[String] = ["items", "equipment", "skill", "growth", "karon", "status", "settings"]
	menu.open_menu()
	for i: int in range(page_names.size()):
		menu.set_tab(i)
		# The growth page opens with the cursor on the fourth node (体力), which is the state of A @ 4:36,
		# so the shot can be compared with the reference frame without moving the cursor.
		await _save_frame(abs_dir.path_join("ui_%02d_menu_%s.png" % [i + 4, page_names[i]]))
	# 11. Karon page in the state of B @ 1:55: 基本型, left column, third row (邪鬼眼).
	menu.set_tab(4)
	menu.handle_key(KEY_A)
	menu.handle_key(KEY_A)
	menu.handle_key(KEY_S)
	menu.handle_key(KEY_S)
	menu.handle_key(KEY_S)
	await _save_frame(abs_dir.path_join("ui_11_menu_karon_row.png"))
	menu.close_menu()

	print("[UI-CAPTURE] Saved 11 UI screenshots to %s" % abs_dir)


func _save_frame(file_path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = get_viewport().get_texture()
	if tex != null:
		var img: Image = tex.get_image()
		if img != null:
			img.save_png(file_path)
