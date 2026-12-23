class_name DebugHud
extends CanvasLayer
## Pure 2D HUD overlay for M1/M2 verification:
## - Top-left telemetry & resource gauges (HP / ST / Shield / Combo / Equipped Gear)
## - Camera-projected 2D enemy HP & BREAK bar + floating combat callouts
## Strictly read-only; cleared cleanly on reset_hud() with zero feedback into simulation.

var _status_label: Label
var _events_label: Label
var _hp_bar: ProgressBar
var _st_bar: ProgressBar
var _shield_bar: ProgressBar
var _combo_label: Label
var _recent_events: Array[String] = []

var _world_overlay: Control
var _enemy_panel: PanelContainer
var _enemy_title_label: Label
var _enemy_hp_bar: ProgressBar
var _enemy_break_bar: ProgressBar
var _floating_callouts: Array[Dictionary] = []


func _ready() -> void:
	_ensure_ui()


func _ensure_ui() -> void:
	if _status_label != null:
		return

	_world_overlay = Control.new()
	_world_overlay.name = "ProjectedWorldOverlay"
	_world_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_world_overlay)

	# Projected enemy HP + green BREAK bar positioned above the debug target via Camera3D.
	_enemy_panel = PanelContainer.new()
	_enemy_panel.name = "EnemyProjectedBar"
	_enemy_panel.custom_minimum_size = Vector2(180.0, 0.0)
	_enemy_panel.visible = false
	_world_overlay.add_child(_enemy_panel)

	var enemy_vbox := VBoxContainer.new()
	enemy_vbox.add_theme_constant_override("separation", 3)
	_enemy_panel.add_child(enemy_vbox)

	_enemy_title_label = Label.new()
	_enemy_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enemy_title_label.add_theme_font_size_override("font_size", 13)
	enemy_vbox.add_child(_enemy_title_label)

	_enemy_hp_bar = _make_gauge(Color(0.86, 0.24, 0.24, 1.0), 10.0)
	enemy_vbox.add_child(_enemy_hp_bar)

	_enemy_break_bar = _make_gauge(Color(0.28, 0.86, 0.42, 1.0), 8.0)
	enemy_vbox.add_child(_enemy_break_bar)

	# Top-left compact telemetry & hero gauge panel (kept narrow so northern altar stays unobstructed).
	var panel := PanelContainer.new()
	panel.position = Vector2(20.0, 18.0)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	_status_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(_status_label)

	var gauge_row := HBoxContainer.new()
	gauge_row.add_theme_constant_override("separation", 10)
	vbox.add_child(gauge_row)

	_hp_bar = _make_labeled_gauge(gauge_row, "HP", Color(0.82, 0.22, 0.26, 1.0), 120.0)
	_st_bar = _make_labeled_gauge(gauge_row, "ST", Color(0.95, 0.72, 0.18, 1.0), 120.0)
	_shield_bar = _make_labeled_gauge(gauge_row, "SHD", Color(0.28, 0.78, 0.96, 1.0), 100.0)

	_combo_label = Label.new()
	_combo_label.name = "ComboLabel"
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0))
	gauge_row.add_child(_combo_label)

	_events_label = Label.new()
	_events_label.name = "EventsLabel"
	_events_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_events_label)

	# Compact bottom key-hint bar anchored away from gameplay action.
	var key_panel := PanelContainer.new()
	key_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	key_panel.offset_left = 20.0
	key_panel.offset_right = -20.0
	key_panel.offset_top = -38.0
	key_panel.offset_bottom = -10.0
	add_child(key_panel)

	var key_lbl := Label.new()
	key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_lbl.add_theme_font_size_override("font_size", 13)
	key_lbl.text = "WASD: 8-Way Move | Space/K: Jump | J/Z: Attack | L/X: 140° Guard | U/Q: Skill | E/F7: Swap Gear | R: Reset | F2: Volumes | F3: VFX | F4: Model | F5/F8: Replay | F6: Ortho/Persp"
	key_panel.add_child(key_lbl)


func _make_gauge(fill_color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(120.0, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.10, 0.14, 0.85)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar


func _make_labeled_gauge(parent: HBoxContainer, title: String, fill_color: Color, width: float) -> ProgressBar:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var lbl := Label.new()
	lbl.text = title
	box.add_child(lbl)
	var bar := _make_gauge(fill_color, 14.0)
	bar.custom_minimum_size = Vector2(width, 14.0)
	box.add_child(bar)
	parent.add_child(box)
	return bar


func get_active_callout_count() -> int:
	return _floating_callouts.size()


func reset_hud() -> void:
	_recent_events.clear()
	for entry: Dictionary in _floating_callouts:
		var lbl: Label = entry["label"] as Label
		if is_instance_valid(lbl):
			lbl.queue_free()
	_floating_callouts.clear()
	if _enemy_panel != null:
		_enemy_panel.visible = false
	if _events_label != null:
		_events_label.text = "Events: (reset)"


func sync(
	sim: EncounterSimulation,
	tick_events: Array[CombatTypes.CombatEvent],
	model_mode: int,
	camera_mode: int,
	vfx_enabled: bool,
	debug_overlay_enabled: bool,
	replay_active: bool,
	camera: Camera3D = null
) -> void:
	_ensure_ui()
	var p := sim.player
	var d := sim.dummy
	var mode_str: String = "GLB_RIG" if model_mode == Presentation3D.ModelMode.RIGGED_GLB else "GREYBOX_BOX"
	var cam_str: String = "45° ORTHO" if camera_mode == CameraRig.CameraMode.ISO_ORTHO_45 else "45° PERSP (32° FOV)"
	var dummy_state: String = "BREAK (%dt)" % d.break_ticks_remaining if d.is_broken else ("TELEGRAPH" if d.telegraphing else "ACTIVE")

	_status_label.text = (
		"[M1/M2 Option A — 45° Cave Slice (DEBUG_)]\n"
		+ "Tick:%d | %s | %s | %s | VFX:%s | Vol:%s\n" % [
			sim.tick,
			"REPLAY" if replay_active else "LIVE",
			cam_str,
			mode_str,
			"ON" if vfx_enabled else "OFF",
			"ON" if debug_overlay_enabled else "OFF",
		]
		+ "Hero HP:%d/%d ST:%d/%d SHD:%d/%d | %s (%s)\n" % [
			p.hp, p.max_hp, p.st, p.max_st, p.shield, p.max_shield,
			CombatTypes.action_state_name(p.action_state),
			p.floor_id,
		]
		+ "Gear: %s + %s\n" % [p.weapon_id, p.shield_id]
		+ "Target HP:%d/%d Break:%d/%d (%s) Proj:%d" % [
			d.hp, d.max_hp, d.break_gauge, d.max_break_gauge, dummy_state, sim.projectiles.size(),
		]
	)

	_hp_bar.max_value = float(p.max_hp)
	_hp_bar.value = float(p.hp)
	_st_bar.max_value = float(p.max_st)
	_st_bar.value = float(p.st)
	_shield_bar.max_value = float(p.max_shield)
	_shield_bar.value = float(p.shield)
	_combo_label.text = "%d HIT" % p.combo_count if p.combo_count > 0 else ""

	for ev: CombatTypes.CombatEvent in tick_events:
		_recent_events.append("t=%d %s (%s -> %s)" % [ev.tick, ev.type, ev.actor_id, ev.target_id])
		if _recent_events.size() > 6:
			_recent_events.pop_front()
		_spawn_callout_for_event(ev, sim)
	_events_label.text = "Recent Events:\n" + "\n".join(_recent_events)

	_sync_projected_overlay(sim, camera)


func _spawn_callout_for_event(ev: CombatTypes.CombatEvent, sim: EncounterSimulation) -> void:
	match ev.type:
		"melee_hit", "skill_hit":
			var dmg: int = int(ev.detail.get("damage", 0))
			var is_brk: bool = bool(ev.detail.get("break_bonus", false))
			var txt: String = "-%d BREAK!" % dmg if is_brk else "-%d" % dmg
			var col: Color = Color(1.0, 0.84, 0.22, 1.0) if is_brk else Color(1.0, 0.96, 0.88, 1.0)
			_add_callout(sim.dummy.foot_position + Vector3(0.65, DebugTuning.DEBUG_DUMMY_HEIGHT + 0.15, -0.35), txt, col, 38)
		"break_triggered":
			_add_callout(sim.dummy.foot_position + Vector3(0.0, DebugTuning.DEBUG_DUMMY_HEIGHT + 1.15, 0.0), "BREAK!", Color(1.0, 0.86, 0.16, 1.0), 54)
		"break_recovered":
			_add_callout(sim.dummy.foot_position + Vector3(0.0, DebugTuning.DEBUG_DUMMY_HEIGHT + 1.05, 0.0), "RECOVER", Color(0.55, 0.95, 0.62, 1.0), 36)
		"guard_block":
			_add_callout(sim.player.foot_position + Vector3(0.0, DebugTuning.DEBUG_PLAYER_HEIGHT + 0.35, 0.0), "GUARD!", Color(0.45, 0.92, 1.0, 1.0), 38)
		"player_hit":
			var p_dmg: int = int(ev.detail.get("damage", 0))
			_add_callout(sim.player.foot_position + Vector3(0.0, DebugTuning.DEBUG_PLAYER_HEIGHT + 0.35, 0.0), "-%d" % p_dmg, Color(1.0, 0.32, 0.32, 1.0), 38)
		"skill_denied_st":
			_add_callout(sim.player.foot_position + Vector3(0.0, DebugTuning.DEBUG_PLAYER_HEIGHT + 0.35, 0.0), "LOW ST", Color(0.95, 0.62, 0.32, 1.0), 32)
		"equipment_changed":
			if str(ev.detail.get("slot", "")) == "weapon":
				_add_callout(sim.player.foot_position + Vector3(0.0, DebugTuning.DEBUG_PLAYER_HEIGHT + 0.55, 0.0), "GEAR SWAP", Color(0.86, 0.88, 1.0, 1.0), 34)


func _add_callout(world_pos: Vector3, text: String, color: Color, ttl: int) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_font_size_override("font_size", 20)
	_world_overlay.add_child(lbl)
	_floating_callouts.append({
		"label": lbl,
		"world_pos": world_pos,
		"ttl": ttl,
		"max_ttl": ttl,
	})


func _sync_projected_overlay(sim: EncounterSimulation, camera: Camera3D) -> void:
	var can_project: bool = camera != null and camera.is_inside_tree()

	if not can_project or sim.dummy.hp <= 0:
		_enemy_panel.visible = false
	else:
		var head_pos: Vector3 = sim.dummy.foot_position + Vector3(0.0, DebugTuning.DEBUG_DUMMY_HEIGHT + 0.45, 0.0)
		if camera.is_position_behind(head_pos):
			_enemy_panel.visible = false
		else:
			var screen_pos: Vector2 = camera.unproject_position(head_pos)
			_enemy_panel.visible = true
			_enemy_panel.position = screen_pos - Vector2(_enemy_panel.size.x * 0.5, _enemy_panel.size.y + 8.0)
			_enemy_hp_bar.max_value = float(sim.dummy.max_hp)
			_enemy_hp_bar.value = float(sim.dummy.hp)
			if sim.dummy.is_broken:
				_enemy_title_label.text = "DEBUG TARGET — BREAK!"
				_enemy_title_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.22, 1.0))
				_enemy_break_bar.max_value = float(DebugTuning.DEBUG_BREAK_DURATION_TICKS)
				_enemy_break_bar.value = float(sim.dummy.break_ticks_remaining)
			else:
				_enemy_title_label.text = "DEBUG TARGET"
				_enemy_title_label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96, 1.0))
				_enemy_break_bar.max_value = float(sim.dummy.max_break_gauge)
				_enemy_break_bar.value = float(sim.dummy.break_gauge)

	var remaining: Array[Dictionary] = []
	for entry: Dictionary in _floating_callouts:
		var ttl: int = int(entry["ttl"]) - 1
		var lbl: Label = entry["label"] as Label
		if ttl <= 0 or not is_instance_valid(lbl):
			if is_instance_valid(lbl):
				lbl.queue_free()
			continue
		entry["ttl"] = ttl
		var progress: float = 1.0 - float(ttl) / float(entry["max_ttl"])
		if can_project:
			var wp: Vector3 = entry["world_pos"]
			if camera.is_position_behind(wp):
				lbl.visible = false
			else:
				var sp: Vector2 = camera.unproject_position(wp)
				lbl.visible = true
				lbl.position = sp + Vector2(-lbl.size.x * 0.5, -24.0 - progress * 36.0)
				lbl.modulate.a = clampf(1.0 - progress * 0.75, 0.2, 1.0)
		else:
			lbl.visible = false
		remaining.append(entry)
	_floating_callouts = remaining
