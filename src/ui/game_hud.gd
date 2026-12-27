class_name GameHud
extends CanvasLayer
## In-game 2D HUD laid out from the trial-mode recordings (every measured value is listed in docs/UI.md).
## Strictly read-only: it mirrors simulation state and events and never writes back.

const PANEL_RECT := Rect2(4.0, 905.0, 1912.0, 167.0)
const EXP_BAR_RECT := Rect2(462.0, 943.0, 228.0, 8.0)
const HP_BAR_RECT := Rect2(722.0, 975.0, 478.0, 25.0)
const ST_BAR_RECT := Rect2(722.0, 1010.0, 478.0, 18.0)
const SLOT_ORIGIN := Vector2(1237.0, 925.0)
const SLOT_SIZE := Vector2(104.0, 133.0)
const SLOT_COUNT: int = 6
const SKILL_BOX_CENTER_X: float = 984.0
const SKILL_BOX_TOP: float = 28.0
const SKILL_BOX_HEIGHT: float = 57.0
const COMBO_CENTER := Vector2(1800.0, 132.0)
const COMBO_HALF_DIAG: float = 95.0
const BANNER_RECT := Rect2(10.0, 100.0, 870.0, 70.0)

## ST bar tick pattern measured on both recordings: thick ticks every 0.16 of the bar width
## counted from the right end (6 ticks) with two thin ticks between them.
const ST_TICK_THICK_STEP: float = 0.16
const ST_TICK_THIN_STEP: float = 0.0533

var state: HudState = HudState.new()
var draw_count: int = 0

var _canvas: Control
var _reference_mode: bool = false
var _enemy_combo_damage: int = 0
var _enemy_ghost_hp: int = 0
var _enemy_ghost_ticks: int = 0


class HudCanvas extends Control:
	var hud: GameHud

	func _draw() -> void:
		if hud != null:
			hud.draw_hud(self)


func _ready() -> void:
	_ensure()


func _ensure() -> void:
	if _canvas != null:
		return
	layer = 10
	_canvas = HudCanvas.new()
	_canvas.name = "HudCanvas"
	_canvas.hud = self
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.focus_mode = Control.FOCUS_NONE
	add_child(_canvas)


func is_reference_mode() -> bool:
	return _reference_mode


func get_enemy_combo_damage() -> int:
	return _enemy_combo_damage


func reset_state() -> void:
	_enemy_combo_damage = 0
	_enemy_ghost_hp = 0
	_enemy_ghost_ticks = 0
	if not _reference_mode:
		state.skill_name = ""
		state.skill_name_ticks = 0
		state.enemy_bars = []
	if _canvas != null:
		_canvas.queue_redraw()


## Switches between live simulation mirroring and the static trial-preset reference sheet.
func set_reference_snapshot(enabled: bool) -> void:
	_reference_mode = enabled
	state = HudState.trial_reference() if enabled else HudState.new()
	_enemy_combo_damage = 0
	_enemy_ghost_hp = 0
	_enemy_ghost_ticks = 0
	if _canvas != null:
		_canvas.modulate.a = state.hud_alpha
		_canvas.queue_redraw()


func sync(
	sim: EncounterSimulation,
	tick_events: Array[CombatTypes.CombatEvent],
	camera: Camera3D,
	profile: Dictionary
) -> void:
	_ensure()
	_canvas.modulate.a = state.hud_alpha
	if _reference_mode:
		_canvas.queue_redraw()
		return

	state.level = int(profile.get("level", 1))
	state.exp_to_next = int(profile.get("exp_to_next", 0))
	state.exp_progress = float(profile.get("exp_progress", 0.0))
	state.gold = int(profile.get("gold", 0))
	state.items = profile.get("items", [])
	state.selected_slot = int(profile.get("selected_slot", 0))
	state.crystals = profile.get("crystals", {"grey": 0, "green": 0})
	state.damage_reduction_pct = int(profile.get("damage_reduction_pct", 0))
	state.objective = str(profile.get("objective", ""))
	state.hint = str(profile.get("hint", ""))
	state.watermark = str(profile.get("watermark", ""))

	var p: PlayerController = sim.player
	state.hp = p.hp
	state.max_hp = p.max_hp
	state.st = p.st
	state.max_st = p.max_st
	state.shield = p.shield
	state.max_shield = p.max_shield
	state.combo = p.combo_count
	if p.combo_count == 0:
		_enemy_combo_damage = 0

	for ev: CombatTypes.CombatEvent in tick_events:
		match ev.type:
			"melee_hit", "skill_hit":
				var dmg: int = int(ev.detail.get("damage", 0))
				_enemy_combo_damage += dmg
				_enemy_ghost_hp = sim.dummy.hp + dmg
				_enemy_ghost_ticks = DebugTuning.DEBUG_ENEMY_BAR_GHOST_TICKS
			"skill_cast":
				var names: Dictionary = profile.get("skill_names", {})
				state.skill_name = str(names.get(str(ev.detail.get("skill_id", "")), ""))
				state.skill_name_ticks = DebugTuning.DEBUG_SKILL_NAME_TICKS if state.skill_name != "" else 0

	if _enemy_ghost_ticks > 0:
		_enemy_ghost_ticks -= 1
		if _enemy_ghost_ticks == 0:
			_enemy_ghost_hp = sim.dummy.hp
	if state.skill_name_ticks > 0:
		state.skill_name_ticks -= 1

	_sync_projection(sim, camera)
	_canvas.queue_redraw()


func _sync_projection(sim: EncounterSimulation, camera: Camera3D) -> void:
	state.enemy_bars = []
	state.player_bar_visible = false
	if camera == null or not camera.is_inside_tree():
		return

	var feet: Vector3 = sim.player.foot_position
	if not camera.is_position_behind(feet):
		state.player_screen_pos = camera.unproject_position(feet)
		state.player_bar_visible = true

	var d: TrainingDummy = sim.dummy
	if d.hp <= 0:
		return
	var head: Vector3 = d.foot_position + Vector3(0.0, DebugTuning.DEBUG_DUMMY_HEIGHT + 0.35, 0.0)
	if camera.is_position_behind(head):
		return
	var sp: Vector2 = camera.unproject_position(head)
	var max_hp: int = maxi(1, d.max_hp)
	var ghost_ratio: float = clampf(float(maxi(_enemy_ghost_hp, d.hp)) / float(max_hp), 0.0, 1.0)
	state.enemy_bars = [{
		"screen_pos": Vector2(sp.x, sp.y - 30.0),
		"hp": d.hp,
		"max_hp": d.max_hp,
		"combo_damage": _enemy_combo_damage,
		"break_ratio": float(d.break_gauge) / float(maxi(1, d.max_break_gauge)),
		"width": DebugTuning.DEBUG_ENEMY_BAR_WIDTH,
		"ghost_ratio": ghost_ratio,
		"broken": d.is_broken,
	}]


func draw_hud(ci: CanvasItem) -> void:
	draw_count += 1
	for bar: Dictionary in state.enemy_bars:
		_draw_enemy_bar(ci, bar)
	_draw_player_shield_bar(ci)
	_draw_banner(ci)
	_draw_skill_name_box(ci)
	_draw_combo(ci)
	_draw_bottom_panel(ci)
	if state.watermark != "":
		UiTheme.draw_text(ci, Vector2(14.0, 892.0), state.watermark, 15, UiTheme.WATERMARK, false, 3)


func _draw_enemy_bar(ci: CanvasItem, bar: Dictionary) -> void:
	var w: float = float(bar.get("width", 160.0))
	var sp: Vector2 = bar.get("screen_pos", Vector2.ZERO)
	var top_left := Vector2(sp.x - w * 0.5, sp.y)
	var hp: int = int(bar.get("hp", 0))
	var max_hp: int = maxi(1, int(bar.get("max_hp", 1)))
	var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0)
	var ghost: float = clampf(float(bar.get("ghost_ratio", ratio)), ratio, 1.0)
	var cx: float = top_left.x + w * 0.5

	UiTheme.draw_text_center(ci, cx, top_left.y - 6.0, UiTheme.format_int(max_hp), 22, UiTheme.ENEMY_NUM_DARK, true, 4)
	UiTheme.draw_text_center(ci, cx, top_left.y - 30.0, UiTheme.format_int(hp), 24, UiTheme.ENEMY_NUM_YELLOW, true, 4)
	var combo_dmg: int = int(bar.get("combo_damage", 0))
	if combo_dmg > 0:
		UiTheme.draw_text_center(ci, cx, top_left.y - 64.0, UiTheme.format_int(combo_dmg), 30, UiTheme.ENEMY_NUM_RED, true, 5)
	if bool(bar.get("broken", false)):
		UiTheme.draw_text_center(ci, cx, top_left.y - 98.0, "破防！", 24, UiTheme.TEXT_GOLD, false, 5)

	var rect := Rect2(top_left, Vector2(w, 22.0))
	ci.draw_rect(rect.grow(2.0), Color(0.05, 0.04, 0.03, 0.95), true)
	var inner: Rect2 = rect.grow(-4.0)
	ci.draw_rect(inner, Color(0.16, 0.14, 0.12, 1.0), true)
	if ghost > ratio:
		ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x * ghost, inner.size.y)), UiTheme.ENEMY_HP_GHOST, true)
	if ratio > 0.0:
		ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x * ratio, inner.size.y)), UiTheme.ENEMY_HP_RED, true)
	ci.draw_rect(rect, UiTheme.GOLD, false, 2.0)
	ci.draw_circle(rect.position + Vector2(-3.0, 11.0), 6.0, UiTheme.GOLD)
	ci.draw_circle(rect.end + Vector2(3.0, -11.0), 6.0, UiTheme.GOLD)

	var break_rect := Rect2(top_left.x, top_left.y + 26.0, w, 6.0)
	ci.draw_rect(break_rect, Color(0.05, 0.06, 0.04, 0.90), true)
	ci.draw_rect(Rect2(break_rect.position, Vector2(break_rect.size.x * clampf(float(bar.get("break_ratio", 0.0)), 0.0, 1.0), break_rect.size.y)), UiTheme.BREAK_GREEN, true)


func _draw_player_shield_bar(ci: CanvasItem) -> void:
	if not state.player_bar_visible or state.max_shield <= 0:
		return
	var feet: Vector2 = state.player_screen_pos
	var rect := Rect2(feet.x - 55.0, feet.y + 4.0, 85.0, 18.0)
	UiTheme.draw_shield_icon(ci, Vector2(feet.x - 79.0, feet.y + 13.0), 20.0, UiTheme.SHIELD_GREEN)
	UiTheme.draw_bar(ci, rect, float(state.shield) / float(state.max_shield), Color(0.80, 0.95, 0.72, 1.0), Color(0.05, 0.08, 0.05, 0.90), UiTheme.GOLD_DIM)


func _draw_banner(ci: CanvasItem) -> void:
	var text: String = state.hint if state.hint != "" else state.objective
	if text == "":
		return
	var slices: int = 28
	var slice_w: float = BANNER_RECT.size.x / float(slices)
	for i: int in range(slices):
		var alpha: float = 0.62 * (1.0 - float(i) / float(slices))
		ci.draw_rect(Rect2(BANNER_RECT.position.x + slice_w * float(i), BANNER_RECT.position.y, slice_w + 1.0, BANNER_RECT.size.y), Color(0.0, 0.0, 0.03, alpha), true)
	UiTheme.draw_text(ci, Vector2(140.0, 148.0), text, 24, UiTheme.TEXT, false, 3)


func _draw_skill_name_box(ci: CanvasItem) -> void:
	if state.skill_name == "" or state.skill_name_ticks <= 0:
		return
	var w: float = UiTheme.text_width(state.skill_name, 24) + 92.0
	var rect := Rect2(SKILL_BOX_CENTER_X - w * 0.5, SKILL_BOX_TOP, w, SKILL_BOX_HEIGHT)
	var alpha: float = clampf(float(state.skill_name_ticks) / 15.0, 0.0, 1.0)
	ci.draw_rect(rect, Color(0.04, 0.07, 0.05, 0.92 * alpha), true)
	ci.draw_rect(rect, Color(UiTheme.CREAM.r, UiTheme.CREAM.g, UiTheme.CREAM.b, alpha), false, 2.0)
	UiTheme.draw_text_center(ci, SKILL_BOX_CENTER_X, SKILL_BOX_TOP + 37.0, state.skill_name, 24, Color(UiTheme.TEXT.r, UiTheme.TEXT.g, UiTheme.TEXT.b, alpha))


func _draw_combo(ci: CanvasItem) -> void:
	if state.combo <= 0:
		return
	var c: Vector2 = COMBO_CENTER
	var d: float = COMBO_HALF_DIAG
	var outer := PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)])
	ci.draw_colored_polygon(outer, Color(0.05, 0.05, 0.09, 0.80))
	var closed := PackedVector2Array(outer)
	closed.append(outer[0])
	ci.draw_polyline(closed, UiTheme.GOLD_DIM, 2.0, true)
	var d2: float = d * 0.72
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d2), c + Vector2(d2, 0), c + Vector2(0, d2), c + Vector2(-d2, 0)]), Color(0.10, 0.11, 0.18, 0.85))
	UiTheme.draw_text_center(ci, c.x - 10.0, c.y + 22.0, str(state.combo), 60, UiTheme.TEXT, true, 8)

	var y: float = 185.0
	var steel := Color(0.86, 0.88, 0.92, 1.0)
	ci.draw_line(Vector2(1665.0, y), Vector2(1830.0, y), steel, 4.0, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(1655.0, y), Vector2(1672.0, y - 6.0), Vector2(1672.0, y + 6.0)]), steel)
	ci.draw_line(Vector2(1830.0, y - 16.0), Vector2(1830.0, y + 16.0), Color(0.62, 0.62, 0.68, 1.0), 5.0, true)
	ci.draw_line(Vector2(1830.0, y), Vector2(1866.0, y), Color(0.25, 0.22, 0.20, 1.0), 6.0, true)
	ci.draw_circle(Vector2(1870.0, y), 5.0, Color(0.62, 0.62, 0.68, 1.0))

	if state.damage_reduction_pct > 0:
		UiTheme.draw_shield_icon(ci, Vector2(1569.0, 247.0), 24.0, Color(0.92, 0.95, 0.92, 1.0))
		UiTheme.draw_text(ci, Vector2(1616.0, 260.0), "减伤", 22, Color(0.80, 0.82, 0.86, 1.0), false, 4)
		UiTheme.draw_text_right(ci, 1895.0, 262.0, "%d%%" % state.damage_reduction_pct, 34, UiTheme.COMBO_BLUE, true, 5)


func _draw_bottom_panel(ci: CanvasItem) -> void:
	UiTheme.draw_panel(ci, PANEL_RECT, Color(0.045, 0.050, 0.130, 0.97), UiTheme.GOLD, 2)
	ci.draw_rect(PANEL_RECT.grow(-5.0), Color(0.55, 0.48, 0.30, 0.50), false, 1.0)

	UiTheme.draw_text(ci, Vector2(313.0, 958.0), "等级", 24, UiTheme.TEXT_GOLD)
	UiTheme.draw_text_right(ci, 440.0, 975.0, str(state.level), 50, UiTheme.TEXT, true)
	ci.draw_rect(EXP_BAR_RECT, Color(0.10, 0.10, 0.14, 1.0), true)
	var exp_w: float = EXP_BAR_RECT.size.x * clampf(state.exp_progress, 0.0, 1.0)
	if exp_w > 0.0:
		ci.draw_rect(Rect2(EXP_BAR_RECT.end.x - exp_w, EXP_BAR_RECT.position.y, exp_w, EXP_BAR_RECT.size.y), Color(0.35, 0.80, 0.35, 1.0), true)
	UiTheme.draw_text(ci, Vector2(462.0, 974.0), "升级所需经验", 11, UiTheme.TEXT_GOLD)
	UiTheme.draw_text_right(ci, 690.0, 975.0, str(state.exp_to_next), 17, UiTheme.TEXT, true)
	UiTheme.draw_coin(ci, Vector2(337.0, 1012.0), 14.0)
	UiTheme.draw_text_right(ci, 660.0, 1034.0, str(state.gold), 30, UiTheme.TEXT_GOLD, true)
	UiTheme.draw_text(ci, Vector2(665.0, 1034.0), "金币", 24, UiTheme.TEXT_GOLD)
	ci.draw_line(Vector2(290.0, 1046.0), Vector2(700.0, 1046.0), UiTheme.GOLD_DIM, 2.0, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(290.0, 1046.0), Vector2(302.0, 1038.0), Vector2(310.0, 1046.0), Vector2(302.0, 1054.0)]), UiTheme.GOLD)

	var hp_ratio: float = clampf(float(state.hp) / float(maxi(1, state.max_hp)), 0.0, 1.0)
	var low: bool = hp_ratio <= DebugTuning.DEBUG_HUD_HP_LOW_RATIO
	var hp_col: Color = UiTheme.HP_LOW if low else UiTheme.HP_BLUE
	UiTheme.draw_text(ci, Vector2(722.0, 958.0), "体力", 24, UiTheme.TEXT_GOLD)
	UiTheme.draw_text_right(ci, 1050.0, 965.0, "%d/%d" % [state.hp, state.max_hp], 46, UiTheme.HP_LOW if low else UiTheme.TEXT, true)
	ci.draw_rect(HP_BAR_RECT, Color(0.07, 0.08, 0.13, 1.0), true)
	var hp_inner: Rect2 = HP_BAR_RECT.grow(-3.0)
	if hp_ratio > 0.0:
		ci.draw_rect(Rect2(hp_inner.position, Vector2(hp_inner.size.x * hp_ratio, hp_inner.size.y)), hp_col, true)
		ci.draw_rect(Rect2(hp_inner.position, Vector2(hp_inner.size.x * hp_ratio, hp_inner.size.y * 0.42)), hp_col.lightened(0.35), true)
	ci.draw_rect(HP_BAR_RECT, UiTheme.GOLD_DIM, false, 1.0)

	var st_ratio: float = clampf(float(state.st) / float(maxi(1, state.max_st)), 0.0, 1.0)
	ci.draw_rect(ST_BAR_RECT, Color(0.07, 0.07, 0.09, 1.0), true)
	var st_inner: Rect2 = ST_BAR_RECT.grow(-3.0)
	if st_ratio > 0.0:
		ci.draw_rect(Rect2(st_inner.position, Vector2(st_inner.size.x * st_ratio, st_inner.size.y)), UiTheme.ST_ORANGE, true)
	ci.draw_rect(ST_BAR_RECT, UiTheme.GOLD_DIM, false, 1.0)
	_draw_st_ticks(ci)
	UiTheme.draw_text(ci, Vector2(722.0, 1058.0), "精力", 24, UiTheme.TEXT_GOLD)
	UiTheme.draw_text(ci, Vector2(796.0, 1056.0), "%d/%d" % [state.st, state.max_st], 22, UiTheme.TEXT, true)

	for i: int in range(SLOT_COUNT):
		var r := Rect2(SLOT_ORIGIN + Vector2(SLOT_SIZE.x * float(i), 0.0), SLOT_SIZE)
		var selected: bool = (i == state.selected_slot)
		ci.draw_rect(r, UiTheme.SLOT_SELECTED if selected else UiTheme.SLOT_BG, true)
		ci.draw_rect(r, UiTheme.TEXT if selected else Color(0.25, 0.27, 0.36, 1.0), false, 2.0 if selected else 1.0)
		if i < state.items.size():
			var item: Dictionary = state.items[i]
			UiTheme.draw_item_icon(ci, Rect2(r.position + Vector2(14.0, 16.0), Vector2(76.0, 76.0)), str(item.get("icon", "")))
			var count: int = int(item.get("count", -1))
			if count >= 0:
				UiTheme.draw_text_right(ci, r.end.x - 8.0, r.end.y - 10.0, str(count), 22, UiTheme.TEXT, true, 4)

	var grey: int = int(state.crystals.get("grey", 0))
	var green: int = int(state.crystals.get("green", 0))
	if grey > 0:
		_draw_crystal_counter(ci, Rect2(1553.0, 848.0, 152.0, 44.0), UiTheme.CRYSTAL_GREY, grey)
	if green > 0:
		_draw_crystal_counter(ci, Rect2(1712.0, 848.0, 152.0, 44.0), UiTheme.CRYSTAL_GREEN, green)


func _draw_st_ticks(ci: CanvasItem) -> void:
	var right: float = ST_BAR_RECT.end.x - 3.0
	var w: float = ST_BAR_RECT.size.x - 6.0
	var top: float = ST_BAR_RECT.position.y + 3.0
	var h: float = ST_BAR_RECT.size.y - 6.0
	var min_x: float = ST_BAR_RECT.position.x + 20.0
	for k: int in range(6):
		var x: float = right - ST_TICK_THICK_STEP * w * float(k)
		if x > min_x:
			ci.draw_rect(Rect2(x - 2.5, top, 5.0, h), UiTheme.TICK_CREAM, true)
		for j: int in range(1, 3):
			var tx: float = x - ST_TICK_THIN_STEP * w * float(j)
			if tx > min_x:
				ci.draw_rect(Rect2(tx - 1.5, top + h * 0.30, 3.0, h * 0.40), UiTheme.GOLD_DIM, true)


func _draw_crystal_counter(ci: CanvasItem, rect: Rect2, color: Color, count: int) -> void:
	ci.draw_rect(rect, Color(0.03, 0.04, 0.08, 0.80), true)
	ci.draw_rect(rect, Color(0.45, 0.42, 0.32, 0.90), false, 1.0)
	UiTheme.draw_crystal(ci, rect.position + Vector2(28.0, rect.size.y * 0.5), 13.0, color)
	UiTheme.draw_text_right(ci, rect.end.x - 14.0, rect.position.y + 31.0, str(count), 26, UiTheme.TEXT, true)
