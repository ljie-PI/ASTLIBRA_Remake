class_name DebugHud
extends CanvasLayer
## Pure 2D HUD overlay for M1 greybox verification (HP/ST/Shield, state, replay status).

var _status_label: Label
var _events_label: Label
var _recent_events: Array[String] = []


func _ready() -> void:
	_ensure_ui()


func _ensure_ui() -> void:
	if _status_label != null:
		return
	var panel := PanelContainer.new()
	panel.position = Vector2(20.0, 20.0)
	add_child(panel)

	var vbox := VBoxContainer.new()
	panel.add_child(vbox)

	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	vbox.add_child(_status_label)

	_events_label = Label.new()
	_events_label.name = "EventsLabel"
	vbox.add_child(_events_label)


func reset_hud() -> void:
	_recent_events.clear()
	if _events_label != null:
		_events_label.text = "Events: (reset)"


func sync(
	sim: EncounterSimulation,
	tick_events: Array[CombatTypes.CombatEvent],
	model_mode: int,
	camera_mode: int,
	vfx_enabled: bool,
	debug_overlay_enabled: bool,
	replay_active: bool
) -> void:
	_ensure_ui()
	var p := sim.player
	var d := sim.dummy
	var mode_str: String = "GLB_RIG" if model_mode == Presentation3D.ModelMode.RIGGED_GLB else "GREYBOX_BOX"
	var cam_str: String = "45° ORTHO" if camera_mode == CameraRig.CameraMode.ISO_ORTHO_45 else "45° PERSP (32° FOV)"
	_status_label.text = (
		"[M1 Option A — 45° Isometric 3D Cave Greybox (DEBUG_ Tuning)]\n"
		+ "Tick: %d | Replay: %s | Camera: %s | Model: %s | VFX: %s | Volumes: %s\n" % [
			sim.tick,
			"PLAYING" if replay_active else "LIVE",
			cam_str,
			mode_str,
			"ON" if vfx_enabled else "OFF",
			"ON" if debug_overlay_enabled else "OFF",
		]
		+ "Hero HP: %d/%d | ST: %d/%d | Shield: %d/%d | State: %s | Pos3D: (%.2f, %.2f, %.2f) | Floor: %s\n" % [
			p.hp, p.max_hp, p.st, p.max_st, p.shield, p.max_shield,
			CombatTypes.action_state_name(p.action_state),
			p.foot_position.x, p.foot_position.y, p.foot_position.z, p.floor_id,
		]
		+ "Debug Target HP: %d/%d | Active Projectiles: %d\n" % [d.hp, d.max_hp, sim.projectiles.size()]
		+ "Keys: WASD/Arrows 8-Way Move | Space/K Jump | J/Z Attack | L/X/Shift 140° Guard | U/Q/C Skill | R Reset | F2 Volumes | F3 VFX | F4 Model | F5 Replay | F6 Ortho/Persp"
	)

	for ev: CombatTypes.CombatEvent in tick_events:
		_recent_events.append("t=%d %s (%s -> %s)" % [ev.tick, ev.type, ev.actor_id, ev.target_id])
		if _recent_events.size() > 6:
			_recent_events.pop_front()
	_events_label.text = "Recent Events:\n" + "\n".join(_recent_events)
