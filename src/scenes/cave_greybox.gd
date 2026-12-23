class_name CaveGreyboxScene
extends Node3D
## M1 Option A 45-degree Cave Altar Greybox scene entry point.
## Connects live 8-way input or deterministic replay to EncounterSimulation
## and projects state onto CameraRig, Presentation3D, and DebugHud.

var simulation: EncounterSimulation
var camera_rig: CameraRig
var presentation: Presentation3D
var hud: DebugHud

var _replay_frames: Array[CombatTypes.InputFrame] = []
var _replay_index: int = 0
var _replay_active: bool = false


func _ready() -> void:
	_ensure_components()
	reset_encounter()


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


func reset_encounter() -> void:
	_ensure_components()
	_replay_active = false
	_replay_frames.clear()
	_replay_index = 0
	simulation.reset()
	presentation.reset_visuals(simulation)
	camera_rig.sync_from_logic(simulation.camera_focus)
	hud.reset_hud()
	hud.sync(simulation, [], presentation.model_mode, camera_rig.camera_mode, presentation.vfx_enabled, presentation.debug_overlay_enabled, _replay_active)


func start_reference_replay() -> void:
	reset_encounter()
	_replay_frames = EncounterSimulation.build_reference_replay()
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
	for frame: CombatTypes.InputFrame in frames:
		var tick_events: Array[CombatTypes.CombatEvent] = simulation.step(frame)
		presentation.sync_from_simulation(simulation, tick_events)
		camera_rig.sync_from_logic(simulation.camera_focus)
		hud.sync(simulation, tick_events, presentation.model_mode, camera_rig.camera_mode, presentation.vfx_enabled, presentation.debug_overlay_enabled, true)
		digests.append(simulation.get_state_digest())
	return {
		"final_state": simulation.get_state_digest(),
		"digests": digests,
		"events": simulation.get_event_dicts(),
		"glb_loaded": presentation.has_loaded_glb(),
	}


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_encounter"):
		reset_encounter()
	elif event.is_action_pressed("toggle_replay"):
		start_reference_replay()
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
	hud.sync(simulation, tick_events, presentation.model_mode, camera_rig.camera_mode, presentation.vfx_enabled, presentation.debug_overlay_enabled, _replay_active)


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
		Input.is_action_just_pressed("skill")
	)
