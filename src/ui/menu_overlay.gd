class_name MenuOverlay
extends CanvasLayer
## Pause-menu overlay with the seven tabs measured from the trial-mode recordings.
##
## Layout, tab order and row geometry follow recordings A (2026-12-26 00-14-50.mkv, 31-level trial)
## and B (2026-12-25 23-36-40.mkv, 50-level preset). Every number and string shown comes from
## UiCatalog and is placeholder data from those recordings, NOT chapter-1 progress (docs/UI.md).
## Presentation only: the scene pauses the simulation while the menu is open, and the confirm key
## never changes gameplay state (it only shows a "not wired" notice).
##
## Key mapping is the remake's own (the original keyboard mapping was not captured):
## Q/E switch tabs, WASD / arrows move inside the page, Enter confirms, Esc / Backspace / Tab close.

const WINDOW_RECT := Rect2(441.0, 39.0, 1314.0, 818.0)
const TAB_COLUMN_RECT := Rect2(200.0, 144.0, 231.0, 531.0)
const TAB_FIRST_Y: float = 215.0
const TAB_PITCH: float = 55.0
## One blank row sits between the 4th and 5th tab (A @ 4:30: 道具 装备 技能 成长 / 嘉隆 状态 设定).
const TAB_BLANK_ROW_AFTER: int = 3
const TAB_SELECT_X: float = 235.0
const TAB_SELECT_OUTER_DY: float = -18.0
const TAB_SELECT_OUTER_W: float = 162.0
const TAB_SELECT_OUTER_H: float = 41.0
const TAB_SELECT_FILL_X: float = 243.0
const TAB_SELECT_FILL_DY: float = -11.0
const TAB_SELECT_FILL_W: float = 147.0
const TAB_SELECT_FILL_H: float = 28.0
## The world is dimmed behind the menu while the bottom HUD stays bright (both recordings).
const DIM_RECT := Rect2(0.0, 0.0, 1920.0, 900.0)
const WINDOW_ALPHA: float = 0.90
## Remake-only key legend drawn in the top-left margin (the original shows its hints in the same corner).
const KEY_HINT_LINES: Array[String] = ["Q/E 页签 · WASD 移动", "Enter 确定 · Esc 返回"]
const STATUS_CENTER_X: float = 1098.0
const STATUS_SECONDS: float = 3.0
const WATERMARK_POS := Vector2(14.0, 892.0)

const TAB_ITEMS: int = 0
const TAB_EQUIP: int = 1
const TAB_SKILL: int = 2
const TAB_GROWTH: int = 3
const TAB_KARON: int = 4
const TAB_STATUS: int = 5
const TAB_SETTINGS: int = 6

## Items page (B @ 0:12-0:34).
const ITEM_CATEGORY_ALL_RECT := Rect2(517.0, 70.0, 91.0, 49.0)
const ITEM_CATEGORY_FIRST_X : float = 604.0
const ITEM_CATEGORY_PITCH : float = 78.6
const ITEM_CATEGORY_SIZE := Vector2(73.0, 43.0)
const ITEM_CATEGORY_NEW_RECT := Rect2(1390.0, 72.0, 73.0, 43.0)
const ITEM_GROOVE_RECT := Rect2(451.0, 113.0, 1294.0, 13.0)
const ITEM_CONTENT_RECT := Rect2(451.0, 183.0, 1294.0, 661.0)
const ITEM_PAGE_TAB_RECT := Rect2(525.0, 143.0, 73.0, 41.0)
const ITEM_GRID_ORIGIN := Vector2(502.0, 232.0)
const ITEM_GRID_PITCH := Vector2(116.67, 148.0)
const ITEM_CELL_SIZE := Vector2(98.0, 126.0)
## In the grid the hand's fingertip rests on the left edge of the selected cell and its body covers the cell to the left (B @ 0:13-0:17.5).
const ITEM_CURSOR_OFFSET := Vector2(4.0, 58.0)
const ITEMS_GRID_COLUMNS: int = 7
const ITEMS_GRID_ROWS: int = 3
const ITEM_SIDE_RECT := Rect2(1344.0, 217.0, 356.0, 455.0)
const ITEM_BAR_A_RECT := Rect2(1378.0, 541.0, 290.0, 42.0)
const ITEM_BAR_B_RECT := Rect2(1378.0, 594.0, 290.0, 42.0)
const DETAIL_RECT := Rect2(490.0, 708.0, 1224.0, 172.0)
## Detail icon frame outer bounds including drop shadow (B @ 0:14.0: x 525..628, y 728..859).
const ITEM_DETAIL_ICON_RECT := Rect2(525.0, 728.0, 104.0, 132.0)
const ITEM_DETAIL_ICON_INNER := Rect2(535.0, 738.0, 84.0, 112.0)
## Only the first ten category icons could be identified in B @ 0:17; the other two stay empty.
const ITEM_CATEGORY_GLYPHS: Array[String] = ["leaf", "bow", "potion", "cake", "paper", "book", "slab", "bone", "gift", "fruit"]

## Equipment page (B @ 0:45-1:11).
const EQUIP_PORTRAIT_RECT := Rect2(482.0, 66.0, 531.0, 289.0)
const EQUIP_CATEGORY_ICON_RECT := Rect2(1030.0, 66.0, 57.0, 54.0)
const EQUIP_NAME_RECT := Rect2(1093.0, 66.0, 607.0, 54.0)
const EQUIP_COMPARE_RECT := Rect2(1030.0, 127.0, 675.0, 168.0)
const EQUIP_EXP_RECT := Rect2(1200.0, 322.0, 255.0, 16.0)
const EQUIP_PAGE_TAB_RECT := Rect2(525.0, 397.0, 70.0, 40.0)
const EQUIP_LIST_ORIGIN := Vector2(487.0, 452.0)
const EQUIP_LIST_PITCH: float = 110.0
const EQUIP_CARD_SIZE := Vector2(98.0, 253.0)
const EQUIP_DESC_RECT := Rect2(480.0, 715.0, 850.0, 145.0)
const EQUIP_STATS_RECT := Rect2(1337.0, 715.0, 371.0, 145.0)

## Skill page (A @ 4:30).
const SKILL_LIST_RECT := Rect2(506.0, 97.0, 599.0, 354.0)
const SKILL_ROW_FIRST_Y: float = 102.0
const SKILL_ROW_PITCH: float = 59.0
const SKILL_ROW_HEIGHT: float = 50.0
## Last bright pixel of a row's name bar; the bar spans x 708..1100 and its bright right edge is the single px at x 1099 (A @ 4:30).
const SKILL_ROW_RIGHT: float = 1100.0
const SKILL_CMD_X: Array[float] = [540.0, 591.0]
const SKILL_CMD_RADIUS: float = 24.0
const SKILL_ICON_X: float = 630.0
const SKILL_ICON_SIZE := Vector2(68.0, 49.0)
const SKILL_NAME_X: float = 708.0
const SKILL_ORB_X: float = 733.5
const SKILL_TEXT_X: float = 756.0
## Fingertip of the list cursor: (504, 176) on row 1, i.e. x is fixed and y is 15 px below the row top.
const SKILL_LIST_CURSOR := Vector2(504.0, 15.0)
const SKILL_SIDE_RECT := Rect2(1181.0, 97.0, 480.0, 296.0)
const SKILL_SIDE_ICON_RECT := Rect2(1186.0, 103.0, 68.0, 49.0)
const SKILL_SIDE_HEADER_RECT := Rect2(1264.0, 103.0, 391.0, 50.0)
const SKILL_SIDE_ORB := Vector2(1293.0, 127.0)
const SKILL_SIDE_TEXT_X: float = 1312.0
const SKILL_ARROW_BASE_X: float = 1132.0
const SKILL_ARROW_TOP: float = 153.0
const SKILL_ARROW_BOTTOM: float = 283.0
const SKILL_ARROW_TIP := Vector2(1165.0, 218.0)
const SKILL_SIDE_CURSOR := Vector2(1183.0, 185.0)
const SKILL_PAUSE_RECT := Rect2(1181.0, 403.0, 480.0, 46.0)
const SKILL_PAUSE_BADGE := Vector2(36.5, 21.5)
const SKILL_PAUSE_VALUE_RIGHT: float = 1581.0
const SKILL_DETAIL_RECT := Rect2(495.0, 480.0, 1223.0, 172.0)
const SKILL_THUMB_RECT := Rect2(500.0, 484.0, 245.0, 162.0)
const SKILL_LEVEL_RECT := Rect2(222.0, 694.0, 186.0, 80.0)

## Growth page (A @ 4:36). Its window is the standard one shifted 71 px to the right and the
## tab column is replaced by a map + legend side panel.
const GROWTH_WINDOW_RECT := Rect2(512.0, 39.0, 1314.0, 818.0)
const GROWTH_SIDE_PANEL_RECT := Rect2(71.0, 185.0, 428.0, 670.0)
const GROWTH_MAP_RECT := Rect2(70.0, 184.0, 430.0, 310.0)
const GROWTH_COUNTER_X: Array[float] = [563.0, 971.0, 1379.0]
const GROWTH_COUNTER_Y: Array[float] = [68.0, 135.0]
const GROWTH_COUNTER_SIZE := Vector2(376.0, 54.0)
const GROWTH_LEGEND_FIRST_Y: float = 526.0
const GROWTH_LEGEND_PITCH: float = 45.0
## Legend rows are x 90..481 with a 2 px side border and a 1 px top / bottom rule (A @ 4:36).
const GROWTH_LEGEND_RECT := Rect2(90.0, 0.0, 392.0, 38.0)
const GROWTH_CONVERT_RECT := Rect2(89.0, 773.0, 393.0, 52.0)
## Band under the counters: black y 208..210, a bright rule at y 211 and a four px fade below it.
const GROWTH_DIVIDER_Y: float = 211.0
## The trunk rail is x 1406..1415; the horizontal connectors use the same colour and width.
const GROWTH_TREE_X: float = 1411.0
const GROWTH_RAIL_WIDTH: float = 10.0
const GROWTH_RAIL_COLOR := Color(104.0 / 255.0, 99.0 / 255.0, 82.0 / 255.0, 1.0)
const GROWTH_NODE_X: float = 1312.0
const GROWTH_NODE_FIRST_Y: float = 282.0
const GROWTH_NODE_PITCH: float = 98.0
const GROWTH_NODE_SIZE := Vector2(184.0, 79.0)
## Branch node column at the far right of row 3 (体力); its right part was under the pad overlay.
const GROWTH_BRANCH_X: float = 1730.0
const GROWTH_BRANCH_SIZE := Vector2(82.0, 79.0)
## The selected node is shown as a large card to the left of the trunk on its row.
const GROWTH_SELECTED_X: float = 1100.0
const GROWTH_SELECTED_SIZE := Vector2(186.0, 149.0)
const GROWTH_SIDE_X: float = 1523.0
const GROWTH_DESC_RECT := Rect2(522.0, 752.0, 1294.0, 62.0)

## Karon page (B @ 1:55).
const KARON_HEADER_RECT := Rect2(451.0, 70.0, 1294.0, 57.0)
const KARON_TAB_FIRST_X: float = 524.0
const KARON_TAB_PITCH: float = 79.0
const KARON_TAB_Y: float = 86.0
const KARON_TAB_SIZE := Vector2(73.0, 42.0)
const KARON_TAB_CURSOR := Vector2(64.0, 22.0)
## Tab icons in the order seen in B @ 1:57 (the 3rd, a sword, is the 武器攻击型 tab).
const KARON_FORM_GLYPHS: Array[String] = ["feather", "flame", "sword", "helm", "leaf", "bone", "scroll", "coin"]
const KARON_TITLE_ICON_RECT := Rect2(1275.0, 40.0, 70.0, 66.0)
const KARON_TITLE_LINE_Y: float = 97.0
const KARON_TITLE_DIVIDER_Y: float = 115.0
const KARON_TITLE_NAME_X: float = 1353.0
const KARON_COL_X: Array[float] = [522.0, 1126.0]
const KARON_ROW_FIRST_Y: float = 160.0
## Measured tops are 160 / 231 / 301 / 371 / 441, i.e. 70.25 px per row rounded up (B @ 1:55).
const KARON_ROW_PITCH: float = 70.25
const KARON_ROW_SIZE := Vector2(430.0, 53.0)
const KARON_ROWS: int = 6
## Empty rows sit 3 px lower and 1 px shorter than filled ones (B @ 1:55).
const KARON_EMPTY_OFFSET := Vector2(3.0, 3.0)
const KARON_ROW_CURSOR := Vector2(-23.0, 12.0)
const KARON_CRYSTAL_OFFSET_X: float = 17.0
const KARON_CRYSTAL_PITCH: float = 11.4
const KARON_CUSTOM_RECT := Rect2(520.0, 604.0, 121.0, 58.0)
const KARON_SLOT_RECT := Rect2(665.0, 595.0, 770.0, 81.0)
const KARON_SLOT_FIRST_X: float = 689.0
const KARON_SLOT_PITCH: float = 63.5
const KARON_SLOT_SIZE := Vector2(50.0, 52.0)
## Custom-set placeholders measured on B @ 1:55: four equipped icons and nine crystals (seven lit).
const KARON_CUSTOM_SLOT_COUNT: int = 4
const KARON_CUSTOM_CRYSTAL_X: float = 937.0
const KARON_CUSTOM_CRYSTAL_COUNT: int = 9
const KARON_CUSTOM_CRYSTAL_LIT: int = 7
const KARON_RECOVER_BADGE := Vector2(1463.0, 648.0)
const KARON_DETAIL_RECT := Rect2(490.0, 708.0, 1224.0, 172.0)

## Status page (B @ 2:03.5, re-measured on a 50 px grid).
const STATUS_TOP_RECT := Rect2(607.0, 73.0, 778.0, 85.0)
const STATUS_ROW_FIRST_Y: float = 181.0
const STATUS_ROW_PITCH: float = 62.0
const STATUS_ROW_HEIGHT: float = 50.0
const STATUS_ROW_LEFT: float = 607.0
const STATUS_ROW_RIGHT: float = 1742.0
const STATUS_ICON_X: float = 615.0
const STATUS_ICON_SIZE := Vector2(62.0, 50.0)
const STATUS_DIGIT_X: float = 695.0
const STATUS_DIGIT_PITCH: float = 26.0
const STATUS_GEM_X: float = 822.0
const STATUS_GEM_PITCH: float = 42.5
const STATUS_DESC_POS := Vector2(515.0, 666.0)
const STATUS_DIVIDER_Y: float = 688.0
const STATUS_STAT_ICON_X: Array[float] = [522.0, 915.0, 1308.0]
const STATUS_STAT_VALUE_RIGHT: Array[float] = [829.0, 1252.0, 1645.0]
const STATUS_STAT_FIRST_Y: float = 729.0
const STATUS_STAT_PITCH: float = 40.0
const STATUS_STAT_ICONS: Array[String] = ["heart", "sword", "armor", "staff", "star", "feather", "drop"]

## Settings page (B @ 2:07.5).
const SETTINGS_TITLE_ICON_A := Vector2(516.0, 16.0)
const SETTINGS_TITLE_SLASH_X: float = 551.5
const SETTINGS_TITLE_ICON_B := Vector2(584.0, 16.0)
const SETTINGS_TITLE_TEXT := Vector2(607.0, 29.0)
const SETTINGS_ROW_FIRST_Y: float = 91.0
const SETTINGS_ROW_PITCH: float = 40.6
const SETTINGS_ROW_HEIGHT: float = 24.0
const SETTINGS_SELECT_RECT := Rect2(647.0, 0.0, 915.0, 24.0)
const SETTINGS_LABEL_X: float = 650.0
const SETTINGS_BASELINE: float = 22.0
const SETTINGS_VALUE_X: float = 1140.0
const SETTINGS_CHOICE_CENTER_X: float = 1186.0
const SETTINGS_ARROW_LEFT_TIP := Vector2(1071.0, 11.0)
const SETTINGS_ARROW_LEFT_BASE_X: float = 1093.0
const SETTINGS_ARROW_RIGHT_TIP := Vector2(1345.0, 11.0)
const SETTINGS_ARROW_RIGHT_BASE_X: float = 1324.0
const SETTINGS_ARROW_HALF_H: float = 24.0
const SETTINGS_BAR_RECT := Rect2(1104.0, 1.0, 365.0, 22.0)
const SETTINGS_NUMBER_RIGHT: float = 1065.0
const SETTINGS_CURSOR := Vector2(615.0, 12.0)

var is_open: bool = false
var tab_index: int = 0
var status_text: String = ""
var status_timer: float = 0.0
var draw_count: int = 0

var _canvas: Control
var _cursor: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var _sub: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var _form_index: int = 0


class MenuCanvas extends Control:
	var overlay: MenuOverlay

	func _draw() -> void:
		if overlay != null and overlay.is_open:
			overlay.draw_menu(self)


func _ready() -> void:
	_ensure()


func _ensure() -> void:
	if _canvas != null:
		return
	layer = 20
	_canvas = MenuCanvas.new()
	_canvas.name = "MenuCanvas"
	_canvas.overlay = self
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.focus_mode = Control.FOCUS_NONE
	add_child(_canvas)
	_reset_cursors()
	visible = false


func _reset_cursors() -> void:
	# Start on the elements the recordings were captured on.
	_cursor = [0, 2, 1, 3, 2, 0, 0]
	_sub = [0, 0, 0, 0, 0, 0, 0]
	_form_index = 2


func open_menu() -> void:
	_ensure()
	is_open = true
	visible = true
	status_text = ""
	status_timer = 0.0
	_request_redraw()


func close_menu() -> void:
	is_open = false
	visible = false


func set_tab(index: int) -> void:
	_ensure()
	tab_index = clampi(index, 0, UiCatalog.TABS.size() - 1)
	status_text = ""
	status_timer = 0.0
	_request_redraw()


func get_cursor() -> int:
	return _cursor[tab_index]


func get_sub_area() -> int:
	return _sub[tab_index]


func get_form_index() -> int:
	return _form_index


func _process(delta: float) -> void:
	if status_timer > 0.0:
		status_timer -= delta
		if status_timer <= 0.0:
			status_timer = 0.0
			status_text = ""
			_request_redraw()


func _request_redraw() -> void:
	if _canvas != null:
		_canvas.queue_redraw()


func _set_status(text: String) -> void:
	status_text = text
	status_timer = STATUS_SECONDS
	_request_redraw()


## Returns true when the key was consumed by the menu.
func handle_key(keycode: int) -> bool:
	if not is_open:
		return false
	if keycode == KEY_ESCAPE or keycode == KEY_BACKSPACE or keycode == KEY_TAB:
		close_menu()
		return true
	if keycode == KEY_Q:
		_switch_tab(-1)
		return true
	if keycode == KEY_E:
		_switch_tab(1)
		return true
	if keycode == KEY_ENTER or keycode == KEY_KP_ENTER or keycode == KEY_SPACE or keycode == KEY_J:
		_confirm()
		return true
	if keycode == KEY_W or keycode == KEY_UP:
		_move(0, -1)
		return true
	if keycode == KEY_S or keycode == KEY_DOWN:
		_move(0, 1)
		return true
	if keycode == KEY_A or keycode == KEY_LEFT:
		_move(-1, 0)
		return true
	if keycode == KEY_D or keycode == KEY_RIGHT:
		_move(1, 0)
		return true
	return false


func _switch_tab(delta: int) -> void:
	tab_index = posmod(tab_index + delta, UiCatalog.TABS.size())
	status_text = ""
	status_timer = 0.0
	_request_redraw()


func _move(dx: int, dy: int) -> void:
	status_text = ""
	status_timer = 0.0
	if tab_index == TAB_ITEMS:
		var idx: int = _cursor[TAB_ITEMS]
		var col: int = clampi(idx % ITEMS_GRID_COLUMNS + dx, 0, ITEMS_GRID_COLUMNS - 1)
		var row: int = clampi(floori(float(idx) / float(ITEMS_GRID_COLUMNS)) + dy, 0, ITEMS_GRID_ROWS - 1)
		_cursor[TAB_ITEMS] = row * ITEMS_GRID_COLUMNS + col
	elif tab_index == TAB_EQUIP:
		var cats: Array = UiCatalog.equipment_categories()
		if dx != 0:
			var entries: Array = cats[_sub[TAB_EQUIP]]["entries"]
			_cursor[TAB_EQUIP] = clampi(_cursor[TAB_EQUIP] + dx, 0, entries.size() - 1)
		if dy != 0:
			_sub[TAB_EQUIP] = clampi(_sub[TAB_EQUIP] + dy, 0, cats.size() - 1)
			var next_entries: Array = cats[_sub[TAB_EQUIP]]["entries"]
			_cursor[TAB_EQUIP] = clampi(_cursor[TAB_EQUIP], 0, next_entries.size() - 1)
	elif tab_index == TAB_SKILL:
		if dy != 0:
			_cursor[TAB_SKILL] = clampi(_cursor[TAB_SKILL] + dy, 0, UiCatalog.skills().size() - 1)
		if dx > 0 and _sub[TAB_SKILL] == 0:
			# A @ 5:48: the right-hand panel is a second focus area of the skill page.
			_sub[TAB_SKILL] = 1
		elif dx < 0 and _sub[TAB_SKILL] == 1:
			_sub[TAB_SKILL] = 0
		elif dx != 0:
			_switch_tab(dx)
	elif tab_index == TAB_GROWTH:
		if dy != 0:
			_cursor[TAB_GROWTH] = clampi(_cursor[TAB_GROWTH] + dy, 0, UiCatalog.growth_nodes().size() - 1)
		if dx != 0:
			_switch_tab(dx)
	elif tab_index == TAB_KARON:
		_move_karon(dx, dy)
	elif tab_index == TAB_STATUS:
		if dy != 0:
			_cursor[TAB_STATUS] = clampi(_cursor[TAB_STATUS] + dy, 0, UiCatalog.status_rows().size() - 1)
		if dx != 0:
			_switch_tab(dx)
	elif tab_index == TAB_SETTINGS:
		if dy != 0:
			_cursor[TAB_SETTINGS] = clampi(_cursor[TAB_SETTINGS] + dy, 0, UiCatalog.settings_rows().size() - 1)
		if dx != 0:
			_switch_tab(dx)
	_request_redraw()


func _move_karon(dx: int, dy: int) -> void:
	var area: int = _sub[TAB_KARON]
	var idx: int = _cursor[TAB_KARON]
	var form_count: int = UiCatalog.karon_forms().size()
	if area == 0:
		if dx != 0:
			_form_index = posmod(_form_index + dx, form_count)
			_cursor[TAB_KARON] = _form_index
		elif dy > 0:
			_sub[TAB_KARON] = 1
			_cursor[TAB_KARON] = 0
	elif area == 1:
		if dx > 0:
			_sub[TAB_KARON] = 2
		elif dy < 0 and idx == 0:
			_sub[TAB_KARON] = 0
			_cursor[TAB_KARON] = _form_index
		elif dy != 0:
			_cursor[TAB_KARON] = clampi(idx + dy, 0, KARON_ROWS - 1)
	else:
		if dx < 0:
			_sub[TAB_KARON] = 1
		elif dy < 0 and idx == 0:
			_sub[TAB_KARON] = 0
			_cursor[TAB_KARON] = _form_index
		elif dy != 0:
			_cursor[TAB_KARON] = clampi(idx + dy, 0, KARON_ROWS - 1)


func _confirm() -> void:
	var label: String = ""
	if tab_index == TAB_ITEMS:
		var items: Array = UiCatalog.items()
		if _cursor[TAB_ITEMS] < items.size():
			label = str(items[_cursor[TAB_ITEMS]].get("name", ""))
	elif tab_index == TAB_EQUIP:
		var cats: Array = UiCatalog.equipment_categories()
		var entries: Array = cats[_sub[TAB_EQUIP]]["entries"]
		if _cursor[TAB_EQUIP] < entries.size():
			label = "装备" + str(entries[_cursor[TAB_EQUIP]].get("name", ""))
	elif tab_index == TAB_SKILL:
		var skills: Array = UiCatalog.skills()
		if _cursor[TAB_SKILL] < skills.size():
			label = str(skills[_cursor[TAB_SKILL]].get("name", ""))
	elif tab_index == TAB_GROWTH:
		var nodes: Array = UiCatalog.growth_nodes()
		if _cursor[TAB_GROWTH] < nodes.size():
			var node: Dictionary = nodes[_cursor[TAB_GROWTH]]
			label = "学习%s +%d" % [str(node.get("name", "")), int(node.get("plus", 0))]
	elif tab_index == TAB_KARON:
		var forms: Array = UiCatalog.karon_forms()
		var form: Dictionary = forms[_form_index]
		if _sub[TAB_KARON] == 0:
			label = "切换形态" + str(form.get("name", ""))
		else:
			var names: Array = form["left"] if _sub[TAB_KARON] == 1 else form["right"]
			var row_name: String = str(names[_cursor[TAB_KARON]])
			label = row_name if row_name != "" else "（空栏位）"
	elif tab_index == TAB_STATUS:
		var rows: Array = UiCatalog.status_rows()
		if _cursor[TAB_STATUS] < rows.size():
			label = str(rows[_cursor[TAB_STATUS]].get("name", ""))
	elif tab_index == TAB_SETTINGS:
		var settings: Array = UiCatalog.settings_rows()
		if _cursor[TAB_SETTINGS] < settings.size():
			label = str(settings[_cursor[TAB_SETTINGS]].get("label", ""))
	if label == "":
		_set_status("未接入（占位数据）")
	else:
		_set_status("「%s」：未接入（占位数据）" % label)


func draw_menu(ci: CanvasItem) -> void:
	draw_count += 1
	ci.draw_rect(DIM_RECT, Color(0.0, 0.0, 0.02, 0.58), true)
	_draw_window_frame(ci, GROWTH_WINDOW_RECT if tab_index == TAB_GROWTH else WINDOW_RECT)
	if tab_index != TAB_GROWTH:
		_draw_tab_column(ci)
	if tab_index == TAB_ITEMS:
		_draw_items_page(ci)
	elif tab_index == TAB_EQUIP:
		_draw_equipment_page(ci)
	elif tab_index == TAB_SKILL:
		_draw_skill_page(ci)
	elif tab_index == TAB_GROWTH:
		_draw_growth_page(ci)
	elif tab_index == TAB_KARON:
		_draw_karon_page(ci)
	elif tab_index == TAB_STATUS:
		_draw_status_page(ci)
	elif tab_index == TAB_SETTINGS:
		_draw_settings_page(ci)
	_draw_status_line(ci)
	for i: int in range(KEY_HINT_LINES.size()):
		UiTheme.draw_text(ci, Vector2(14.0, 26.0 + 24.0 * float(i)), KEY_HINT_LINES[i], 17, UiTheme.TEXT_DIM, false, 3)
	UiTheme.draw_text(ci, WATERMARK_POS, UiCatalog.WATERMARK_TEXT, 15, UiTheme.WATERMARK, false, 3)


static func _rgb(r: int, g: int, b: int, a: float = 1.0) -> Color:
	return Color(float(r) / 255.0, float(g) / 255.0, float(b) / 255.0, a)


static func _draw_gradient(ci: CanvasItem, rect: Rect2, tl: Color, tr: Color, br: Color, bl: Color) -> void:
	ci.draw_polygon(
		PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([tl, tr, br, bl]))


static func _draw_vgradient(ci: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	_draw_gradient(ci, rect, top, top, bottom, bottom)


static func _draw_hgradient(ci: CanvasItem, rect: Rect2, left: Color, right: Color) -> void:
	_draw_gradient(ci, rect, left, right, right, left)


## Rectangle with per-side border widths and per-corner radii.
static func _draw_box(ci: CanvasItem, rect: Rect2, bg: Color, border: Color, top: int, bottom: int, left: int, right: int, corner_tl: int, corner_tr: int, corner_br: int, corner_bl: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_top = top
	sb.border_width_bottom = bottom
	sb.border_width_left = left
	sb.border_width_right = right
	sb.corner_radius_top_left = corner_tl
	sb.corner_radius_top_right = corner_tr
	sb.corner_radius_bottom_right = corner_br
	sb.corner_radius_bottom_left = corner_bl
	sb.anti_aliasing = false
	ci.draw_style_box(sb, rect)


## Thin 1 px frame drawn inside rect.
static func _draw_frame(ci: CanvasItem, rect: Rect2, color: Color) -> void:
	ci.draw_rect(rect, color, false, 1.0)


## Two-tone checker used by the skill page's name bars (A @ 4:30).
static func _draw_checker(ci: CanvasItem, rect: Rect2, base: Color, alt: Color, cell: float = 8.0) -> void:
	ci.draw_rect(rect, base, true)
	var cols: int = ceili(rect.size.x / cell)
	var rows: int = ceili(rect.size.y / cell)
	for r: int in range(rows):
		for c: int in range(cols):
			if (r + c) % 2 == 0:
				continue
			var w: float = minf(cell, rect.end.x - (rect.position.x + cell * float(c)))
			var h: float = minf(cell, rect.end.y - (rect.position.y + cell * float(r)))
			if w > 0.0 and h > 0.0:
				ci.draw_rect(Rect2(rect.position.x + cell * float(c), rect.position.y + cell * float(r), w, h), alt, true)

func _draw_window_frame(ci: CanvasItem, rect: Rect2) -> void:
	var in_l: float = rect.position.x + 8.0
	var in_r: float = rect.end.x - 10.0
	var in_t: float = rect.position.y + 6.0
	var in_b: float = rect.end.y - 7.0
	ci.draw_rect(rect, Color(0.0, 0.0, 0.0, 1.0), true)
	# Interior: navy, lighter at the top-left, fading to near-black at the bottom-right; the scene shows through faintly.
	var inner := Rect2(in_l + 2.0, in_t + 9.0, in_r - in_l - 2.0, in_b - in_t - 9.0)
	_draw_gradient(ci, inner, _rgb(22, 30, 56, WINDOW_ALPHA), _rgb(2, 6, 22, WINDOW_ALPHA), _rgb(0, 2, 10, WINDOW_ALPHA), _rgb(3, 10, 32, WINDOW_ALPHA))
	_draw_vgradient(ci, Rect2(inner.position.x, inner.position.y, inner.size.x, 6.0), Color(0.0, 0.0, 0.0, 1.0), Color(0.0, 0.0, 0.0, 0.0))
	# Outer border: 3 px top and bottom, 4 px left and right. There are no corner ornaments in the remake.
	ci.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 3.0), _rgb(255, 252, 224), true)
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - 3.0, rect.size.x, 3.0), _rgb(254, 247, 201), true)
	ci.draw_rect(Rect2(rect.position.x, rect.position.y, 4.0, rect.size.y), _rgb(248, 247, 210), true)
	ci.draw_rect(Rect2(rect.end.x - 4.0, rect.position.y, 4.0, rect.size.y), _rgb(224, 223, 180), true)
	# Inner line.
	ci.draw_rect(Rect2(in_l, in_t, in_r - in_l + 2.0, 1.0), _rgb(253, 254, 240), true)
	ci.draw_rect(Rect2(in_l, in_b, in_r - in_l + 2.0, 1.0), _rgb(243, 234, 207), true)
	ci.draw_rect(Rect2(in_l, in_t, 2.0, in_b - in_t + 1.0), _rgb(196, 195, 189), true)
	ci.draw_rect(Rect2(in_r, in_t, 2.0, in_b - in_t + 1.0), _rgb(185, 178, 177), true)



func _tab_center_y(index: int) -> float:
	var row: int = index if index <= TAB_BLANK_ROW_AFTER else index + 1
	return TAB_FIRST_Y + TAB_PITCH * float(row)


func _draw_tab_column(ci: CanvasItem) -> void:
	var r: Rect2 = TAB_COLUMN_RECT
	ci.draw_rect(r, _rgb(216, 201, 159), true)
	ci.draw_rect(r.grow(-3.0), Color(0.0, 0.0, 0.0, 1.0), true)
	ci.draw_rect(r.grow(-6.0), _rgb(182, 174, 142), false, 1.0)
	ci.draw_rect(r.grow(-7.0), _rgb(12, 17, 34, 0.88), true)
	for i: int in range(UiCatalog.TABS.size()):
		var cy: float = _tab_center_y(i)
		var label: String = UiCatalog.TABS[i]
		if i == tab_index:
			# Selected tab: thin bright outline, black gap, cream fill that darkens towards the right.
			var outer := Rect2(TAB_SELECT_X, cy + TAB_SELECT_OUTER_DY, TAB_SELECT_OUTER_W, TAB_SELECT_OUTER_H)
			_draw_gradient(ci, outer, _rgb(224, 229, 244), _rgb(150, 140, 110), _rgb(95, 83, 59), _rgb(170, 160, 130))
			ci.draw_rect(outer.grow(-2.0), Color(0.0, 0.0, 0.0, 1.0), true)
			var fill := Rect2(TAB_SELECT_FILL_X, cy + TAB_SELECT_FILL_DY, TAB_SELECT_FILL_W, TAB_SELECT_FILL_H)
			_draw_hgradient(ci, fill, _rgb(248, 241, 207), _rgb(204, 186, 113))
			UiTheme.draw_text_center(ci, fill.get_center().x, cy + 9.0, label, 26, _rgb(20, 14, 8))
		else:
			UiTheme.draw_text_center(ci, r.get_center().x, cy + 9.0, label, 26, _rgb(232, 205, 140))



func _draw_status_line(ci: CanvasItem) -> void:
	if status_text == "":
		return
	var w: float = UiTheme.text_width(status_text, 18) + 40.0
	var r := Rect2(STATUS_CENTER_X - w * 0.5, 42.0, w, 22.0)
	ci.draw_rect(r, Color(0.0, 0.0, 0.0, 0.80), true)
	ci.draw_rect(r, UiTheme.GOLD_DIM, false, 1.0)
	UiTheme.draw_text_center(ci, STATUS_CENTER_X, 59.0, status_text, 18, UiTheme.TEXT)


func _draw_page_tab(ci: CanvasItem, rect: Rect2, number: int) -> void:
	_draw_box(ci, rect, _rgb(16, 28, 62), _rgb(119, 117, 118), 1, 0, 1, 1, 8, 8, 0, 0)
	UiTheme.draw_text_center(ci, rect.get_center().x, rect.position.y + 30.0, str(number), 24, _rgb(176, 176, 176), true)



func _draw_source_tag(ci: CanvasItem, right_x: float, baseline_y: float, source: String) -> void:
	if source == "":
		return
	UiTheme.draw_text_right(ci, right_x, baseline_y, "来源：" + source, 14, UiTheme.TEXT_DIM)


# ---------------------------------------------------------------- items

func _draw_items_groove(ci: CanvasItem) -> void:
	var r: Rect2 = ITEM_GROOVE_RECT
	# 2 px cream rule (shared with the category buttons' bottom edge), a light-dark-light band, then a
	# bright rule at y 125 (B @ 0:17.5).
	ci.draw_rect(Rect2(r.position.x, 113.0, r.size.x, 2.0), _rgb(138, 137, 120), true)
	_draw_vgradient(ci, Rect2(r.position.x, 115.0, r.size.x, 3.0), _rgb(103, 104, 94), _rgb(65, 70, 75))
	_draw_vgradient(ci, Rect2(r.position.x, 118.0, r.size.x, 3.0), _rgb(36, 43, 61), _rgb(30, 37, 55))
	_draw_vgradient(ci, Rect2(r.position.x, 121.0, r.size.x, 4.0), _rgb(47, 54, 72), _rgb(80, 86, 91))
	ci.draw_rect(Rect2(r.position.x, 125.0, r.size.x, 1.0), _rgb(127, 129, 127), true)


func _draw_category_box(ci: CanvasItem, r: Rect2) -> void:
	_draw_box(ci, r, Color(0.0, 0.0, 0.0, 1.0), _rgb(96, 99, 80), 6, 0, 1, 1, 8, 8, 0, 0)
	_draw_box(ci, r, Color(0.0, 0.0, 0.0, 0.0), _rgb(148, 144, 124), 0, 2, 0, 0, 0, 0, 0, 0)


func _draw_item_bar(ci: CanvasItem, rect: Rect2, text: String, color: Color) -> void:
	ci.draw_rect(rect, _rgb(214, 211, 206), true)
	ci.draw_rect(rect.grow(-1.0), _rgb(16, 15, 6), true)
	_draw_hgradient(ci, rect.grow(-4.0), _rgb(43, 43, 39), _rgb(17, 17, 17))
	if text != "":
		UiTheme.draw_text(ci, Vector2(rect.position.x + 42.0, rect.position.y + 30.0), text, 23, color)


## Right edge of a description panel: a 7 px dark-gold band (A @ 4:30 / B @ 1:55).
static func _draw_detail_right(ci: CanvasItem, x_right: float, y: float, h: float) -> void:
	ci.draw_rect(Rect2(x_right - 6.0, y, 1.0, h), _rgb(53, 45, 30), true)
	ci.draw_rect(Rect2(x_right - 5.0, y, 3.0, h), _rgb(65, 56, 35), true)
	ci.draw_rect(Rect2(x_right - 2.0, y, 2.0, h), _rgb(62, 54, 35), true)
	ci.draw_rect(Rect2(x_right, y, 1.0, h), _rgb(41, 35, 25), true)


## Bottom edge of a description panel: one dark line, then three px that fade from cream at the left
## corner to dark gold at the right corner (A @ 4:30 / B @ 1:55). y is the panel's bottom edge.
## Profile along x, measured on the skill page (x0 = 495): cream for the first 5 px, a 2 px ramp to a
## plateau, a second plateau 50 px further right, then a linear fade to the right corner.
## Bottom edge of a description panel: one dark line, then three px that fade from cream at the left
## corner to dark gold at the right corner (A @ 4:30 / B @ 1:55). y is the panel's bottom edge.
## The dark line starts where the left border ends: x0 + 5 on the skill page (5 px border) and x0 + 6
## on the items / Karon pages (6 px border), so shift is 0.0 and 1.0 respectively. Its first eight px
## are measured one by one (A @ 4:30, x 500..507) and a plateau follows.
static func _draw_detail_bottom(ci: CanvasItem, x0: float, x1: float, y: float, shift: float = 0.0) -> void:
	var c0 := _rgb(172, 169, 120)
	var c1 := _rgb(131, 125, 88)
	var c2 := _rgb(130, 117, 94)
	var c3 := _rgb(59, 56, 33)
	var xa: float = x0 + 5.0 + shift
	var xb: float = x0 + 7.0 + shift
	var xc: float = x0 + 55.0
	var dark: Array[Color] = [
		_rgb(191, 188, 139), _rgb(178, 175, 126), _rgb(162, 159, 110), _rgb(140, 137, 88),
		_rgb(100, 100, 52), _rgb(75, 75, 27), _rgb(51, 50, 8), _rgb(45, 44, 2),
	]
	for i: int in range(dark.size()):
		var dark_col: Color = dark[i]
		ci.draw_rect(Rect2(xa + float(i), y - 4.0, 1.0, 1.0), dark_col, true)
	var k := Vector3(0.41, 0.36, 0.15)
	var d2 := Color(c2.r * k.x, c2.g * k.y, c2.b * k.z, 1.0)
	var d3 := Color(c3.r * k.x, c3.g * k.y, c3.b * k.z, 1.0)
	_draw_hgrad_quad(ci, xa + 8.0, xc, x1, y - 4.0, 1.0, _rgb(52, 47, 13), d2, d3)
	# Rows 2 and 3 are the bright profile; row 4 has its green and blue pulled down.
	var k2 := Vector3(0.98, 0.93, 0.80)
	for i: int in range(3):
		var s: Vector3 = k2 if i == 2 else Vector3(1.0, 1.0, 1.0)
		var e0: Color = _rgb(124, 122, 87) if i == 2 else c0
		var e1 := Color(c1.r * s.x, c1.g * s.y, c1.b * s.z, 1.0)
		var e2 := Color(c2.r * s.x, c2.g * s.y, c2.b * s.z, 1.0)
		var e3 := Color(c3.r * s.x, c3.g * s.y, c3.b * s.z, 1.0)
		_draw_hgrad_quad(ci, x0, xa, xb, y - 3.0 + float(i), 1.0, e0, e0, e1)
		_draw_hgrad_quad(ci, xb, xc, x1, y - 3.0 + float(i), 1.0, e1, e2, e3)


## Left edge of the skill description panel (A @ 4:30, x 494..499): a dim px outside the panel rect,
## then cream fading to a darker gold.
static func _skill_detail_left_edge() -> Array[Color]:
	return [
		_rgb(137, 132, 114), _rgb(195, 190, 171), _rgb(244, 237, 204),
		_rgb(243, 236, 204), _rgb(206, 200, 173), _rgb(178, 172, 145),
	]


## Top edge of the skill description panel (A @ 4:30): four rows that fade from cream at the left to
## dark gold at the right. Offsets are measured from the panel's left edge.
static func _skill_detail_top_stops() -> Array:
	return [
		_parse_stops("9:b2a891 20:b2af95 40:aeac8f 100:adab8e 300:a7a681 500:a49f79 700:9e9c75 900:9e946c 1100:9c8c64 1200:958c5b 1205:948f5d 1206:948f5d 1207:96915d 1208:96915d 1209:948f59 1210:918c56 1211:938b56 1212:978f5a 1213:99915e 1214:98905d 1215:968e5b 1216:8f8754"),
		_parse_stops("9:faf0d9 11:fff5e0 14:fff8e8 17:fafbdd 20:faf7dd 40:fbf9dc 100:f6f4d7 300:efeec9 500:eae5bf 700:e0deb7 900:ded4ac 1100:d8c8a0 1200:d2c998 1205:cec997 1206:cfca98 1207:d0cb97 1208:d1cc98 1209:cec993 1210:c8c38d 1211:c8c08b 1212:ccc48f 1213:d1c996 1214:d0c895 1215:c8c08d 1216:c4bc89"),
		_parse_stops("9:f5eccd 11:fcf3d4 15:fcf5dc 18:fffbdf 19:f7f9dd 20:f6f8dc 40:fbf8d7 100:f7f4d3 300:f2f0cf 500:eae5bf 700:e2ddb9 900:ddd3ac 1100:d9c7a2 1200:d2c799 1205:d4c699 1206:d3c598 1207:d2c495 1208:d2c495 1209:d2c394 1210:ccbd8e 1211:cec08d 1212:ccbe8b 1213:ccbd85 1214:c5b67e 1215:b5a768 1216:afa162"),
		_parse_stops("9:cec5a6 10:c6bd9e 11:bab295 12:b3ab8e 13:b0a990 20:aeb094 40:b6b392 100:b1ae8d 300:aeac8b 500:a9a47e 700:a39e7a 900:a0966f 1100:9d8b66 1200:978c5e 1205:9a8c5f 1206:988a5d 1207:968859 1208:958758 1209:98895a 1210:9a8b5c 1211:ac9e6b 1212:b1a370 1213:b3a46c 1214:b8a971 1215:b0a263 1216:ad9f60"),
	]


## Bottom-left corner of the skill description panel (A @ 4:30): 6 x 3 px at x 494..499, y 649..651.
static func _skill_detail_corner() -> Array:
	return [
		[_rgb(37, 36, 19), _rgb(61, 60, 43), _rgb(135, 128, 95), _rgb(228, 221, 188), _rgb(236, 230, 190), _rgb(216, 210, 170)],
		[_rgb(4, 3, 0), _rgb(12, 11, 2), _rgb(41, 31, 25), _rgb(149, 139, 133), _rgb(169, 161, 142), _rgb(167, 159, 140)],
		[_rgb(7, 6, 0), _rgb(8, 7, 0), _rgb(7, 0, 0), _rgb(18, 8, 2), _rgb(41, 33, 14), _rgb(91, 83, 64)],
	]


## Black band and grey frame around the skill description panel (A @ 4:30). The band spans x 490..1717
## and y 477..654; a two-row line sits above it (y 475..476), a three-row line below it (y 655..657)
## and a three-column line to its left (x 487..489). The lines fade towards the right.
func _draw_skill_strip(ci: CanvasItem, d: Rect2) -> void:
	var x0: float = d.position.x - 5.0
	var band_w: float = d.end.x - x0
	ci.draw_rect(Rect2(x0, d.position.y - 3.0, band_w, d.size.y + 6.0), Color(0.0, 0.0, 0.0, 1.0), true)
	# The band's left edge is cut where the rounded corners pass: x 490..496 at the top (y 477..483)
	# and x 490..497 at the bottom (y 650..654).
	_draw_px_table(ci, Vector2(x0, d.position.y - 3.0), _px_table("090d1e 0d1122 151928 1a1e2d 1d212e 1e222f 171516 / 161b23 21262e 24262e 191b23 090b11 000006 010100 / 181d25 181d25 10121a 04060e 000107 000208 000000 / 2b2928 100e0d 030000 020000 070000 0d0300 0a0300 / 2e2c2b 100e0d 060300 040100 070000 0b0100 130c08 / 0f0d0c 010000 040100 020000 100902 140d06 4e4633 / 080605 030100 040100 080500 6c655e a09992 d0c8b5"))
	_draw_px_table(ci, Vector2(x0, d.end.y - 2.0), _px_table("1f2127 05070d 010100 040402 040300 0c0b02 291f19 958b85 / 2c2e34 04060c 000000 040402 070600 080700 070000 120802 / 1e222f 0a0e1b 02020b 000008 000001 000001 0c0310 08000c / 111522 161a27 12121b 101019 020103 020103 06000a 0f0613 / 04081b 0a0e21 111220 1b1c2a 151421 151421 0d0b0c 0d0b0c"))
	# Top line; offsets are measured from x0.
	var top_a: Array = _parse_stops("6:131424 7:1a1b2b 8:232434 9:282939 10:2a2b3b 11:2c2d3d 12:2f303e 13:313240 14:343543 18:343541 22:35353f 25:34343e 27:33333d 29:32323c 30:33323f 110:30303a 210:302e37 310:2a2832 410:2b2933 510:23252e 610:222229 670:201e27 710:1e1c25 810:1d1b22 910:181319 1010:161318 1110:131013 1170:111012 1210:100a13 1220:0f0912 1228:050008")
	var top_b: Array = _parse_stops("6:242223 7:252324 10:232122 12:242223 13:252324 22:252324 23:272323 25:252121 27:242020 30:242022 110:242022 210:211f1e 310:1d1b1c 410:1c1a1b 510:1b1a1c 610:161616 670:131216 710:131216 810:100f11 910:100e0f 1010:0f0d0e 1110:0d0b0a 1170:090c05 1210:0a070a 1220:0b080b 1228:050008")
	_draw_stops(ci, true, x0, d.position.y - 5.0, 1.0, top_a, 6.0, band_w)
	_draw_stops(ci, true, x0, d.position.y - 4.0, 1.0, top_b, 6.0, band_w)
	# Bottom line.
	var bot_a: Array = _parse_stops("4:13121f 5:141320 6:1c1a1b 7:151314 8:100e0d 9:090706 10:11110f 11:080806 12:0a0a08 15:0b0b09 16:0a0a08 17:090909 18:0a0a0a 19:0b0a0c 20:0c0b0d 21:0b0a0e 22:0a090d 23:0b080b 25:0b0a0c 29:0c090e 30:0c070d 110:0b0b0b 210:0a070a 310:080804 410:090708 510:070608 610:030406 670:060606 710:070506 810:040606 910:060604 1010:040404 1110:060105 1170:050304 1210:040400 1220:020305 1228:020105")
	var bot_b: Array = _parse_stops("8:171c2b 9:252a39 10:2c3139 11:2d323a 12:2b3035 13:292e33 14:282b2e 16:292a2e 18:28292d 20:28282f 22:2b2932 29:2b2932 30:2a2831 110:29282c 210:24242b 310:222229 410:222125 510:222125 610:1b1a1e 670:191718 710:1c141b 810:151119 910:111014 1010:0d0c0e 1110:0d0b0c 1170:0b090a 1210:0b0b0b 1220:0a0a0a 1228:020103")
	var bot_c: Array = _parse_stops("10:11161e 11:10151d 12:10151a 13:0f1419 14:111417 16:121317 18:131418 20:13131a 21:14141b 22:16141d 29:16141d 30:14121b 110:1d1c20 210:1b1b22 310:18181f 410:0e0d11 510:121115 610:141317 670:100e0f 710:10080f 810:0a060e 910:07060a 1010:060507 1110:080607 1170:070506 1210:050505 1220:050505 1228:020103")
	_draw_stops(ci, true, x0, d.end.y + 3.0, 1.0, bot_a, 4.0, band_w)
	_draw_stops(ci, true, x0, d.end.y + 4.0, 1.0, bot_b, 8.0, band_w)
	_draw_stops(ci, true, x0, d.end.y + 5.0, 1.0, bot_c, 10.0, band_w)
	# Left line: three columns from y 487 to y 648.
	var line_top: float = d.position.y + 7.0
	var line_h: float = d.end.y - 4.0 - line_top
	_draw_vgradient(ci, Rect2(x0 - 3.0, line_top, 1.0, line_h), _rgb(45, 48, 69), _rgb(44, 50, 58))
	_draw_vgradient(ci, Rect2(x0 - 2.0, line_top, 1.0, line_h), _rgb(48, 46, 43), _rgb(48, 47, 38))
	_draw_vgradient(ci, Rect2(x0 - 1.0, line_top, 1.0, line_h), _rgb(32, 31, 24), _rgb(30, 32, 30))
	# Rounded corners where the left line meets the top and the bottom line; "-" leaves the window's
	# own interior untouched.
	_draw_px_table(ci, Vector2(x0 - 4.0, d.position.y - 6.0), _px_table("- - - - - - - - - - - / - - - - - - - - - - - / - - - - - - - - - - 242223 / - - - - - - - 1d212e 1e222f - / - - - - - 21262e 24262e - - 000006 010100 / - - - - - - - - 000107 000208 000000 / - - - - 2b2928 - 030000 020000 - - - / - - - 212524 2e2c2b - 060300 040100 - - - / - - - - - 010000 040100 020000 - - - / - 22283f 262828 232525 080605 030100 040100 080500 - - - / - 2e3247 3a3c3a 272927 000000 020200 010000 050400 - - - / - 2a2e43 2f312f - 000000 030300 010000 080701 - - - / - 292c41 2f2f2b 1c1c18 020200 020200 000100 060700 - - -"))
	_draw_px_table(ci, Vector2(x0 - 4.0, d.end.y - 6.0), _px_table("- 2c323a 282c27 191d18 020200 - 030000 070400 - - - - - - - / - 2b3139 2d312c 1d211c 030301 - 040100 0a0702 - - - - - - - / - 272c39 323536 1f2223 010303 000000 030200 - - - - - - - - / - - - - 000202 000202 050400 010000 - - - - - - - / - - - 1d222a 1f2127 - 010100 040402 - - - - - - - / - - - - 2c2e34 - 000000 040402 - - - - - - - / - - - - 1e222f - - 000008 000001 000001 - - 080007 050004 070303 / - - - - - - - - 020103 020103 - - 060005 040003 020000 / - - - - - - - 1b1c2a - - - - 010000 030100 000000 / - - - - - - - - - - 1c1a1b - - - - / - - - - - - - - - - - - 171c2b 252a39 2c3139 / - - - - - - - - - - - - - - - / - - - - - - - - - - - - - - -"))

## Bottom-left corner of the items / Karon description panel (B @ 1:55): 6 x 3 px at x 490..495.
static func _detail_corner() -> Array:
	return [
		[_rgb(30, 28, 15), _rgb(66, 64, 51), _rgb(134, 131, 100), _rgb(229, 226, 195), _rgb(228, 222, 182), _rgb(215, 209, 169)],
		[_rgb(3, 1, 0), _rgb(10, 8, 5), _rgb(42, 38, 22), _rgb(146, 142, 126), _rgb(174, 168, 138), _rgb(169, 163, 133)],
		[_rgb(5, 3, 0), _rgb(4, 2, 0), _rgb(4, 0, 0), _rgb(13, 9, 0), _rgb(36, 30, 0), _rgb(94, 88, 58)],
	]


## Horizontal band split at xm so a two-stage fade can be drawn with per-vertex colours.
static func _draw_hgrad_quad(ci: CanvasItem, x0: float, xm: float, x1: float, y: float, h: float, c0: Color, c1: Color, c2: Color) -> void:
	ci.draw_polygon(
		PackedVector2Array([Vector2(x0, y), Vector2(xm, y), Vector2(xm, y + h), Vector2(x0, y + h)]),
		PackedColorArray([c0, c1, c1, c0]))
	ci.draw_polygon(
		PackedVector2Array([Vector2(xm, y), Vector2(x1, y), Vector2(x1, y + h), Vector2(xm, y + h)]),
		PackedColorArray([c1, c2, c2, c1]))


## Parses "0:1e1e30 12:aabbcc" into an Array of [offset, Color] pairs.
static func _parse_stops(text: String) -> Array:
	var out: Array = []
	for token: String in text.split(" ", false):
		var parts: PackedStringArray = token.split(":")
		if parts.size() != 2:
			continue
		out.append([float(parts[0]), Color.html(parts[1])])
	return out


## Parses "070b1c 0d1122 / 0d1221 ..." into rows of Colors ("/" separates rows).
static func _px_table(text: String) -> Array:
	var rows: Array = []
	for row_text: String in text.split("/", false):
		var row: Array = []
		for token: String in row_text.strip_edges().split(" ", false):
			# "-" leaves the pixel underneath untouched.
			row.append(null if token == "-" else Color.html(token))
		rows.append(row)
	return rows


## Draws a pixel table (see _px_table) with its top-left pixel at origin.
static func _draw_px_table(ci: CanvasItem, origin: Vector2, rows: Array) -> void:
	for ry: int in range(rows.size()):
		var row: Array = rows[ry]
		for rx: int in range(row.size()):
			var px: Variant = row[rx]
			if px == null:
				continue
			ci.draw_rect(Rect2(origin.x + float(rx), origin.y + float(ry), 1.0, 1.0), px, true)


## Colour of a stop list at an offset; offsets outside the list take the nearest end colour.
static func _stops_color(stops: Array, offset: float) -> Color:
	var n: int = stops.size()
	if n == 0:
		return Color(0.0, 0.0, 0.0, 1.0)
	if offset <= float(stops[0][0]):
		return stops[0][1]
	for i: int in range(n - 1):
		var a: float = float(stops[i][0])
		var b: float = float(stops[i + 1][0])
		if offset >= a and offset <= b:
			return (stops[i][1] as Color).lerp(stops[i + 1][1], (offset - a) / maxf(b - a, 0.0001))
	return stops[n - 1][1]


## Band whose pixels take the stop colour at their own offset. stops is an Array of [offset, Color];
## the band runs from "from" to "to" ("to" exclusive) along x when horizontal is true and along y
## otherwise, both measured from "origin"; "fixed" is the band's other coordinate and "thick" its
## size. Each segment between two stops is one quad whose vertex colours are solved so that the pixel
## centres land exactly on the linear ramp.
static func _draw_stops(ci: CanvasItem, horizontal: bool, origin: float, fixed: float, thick: float, stops: Array, from: float, to: float) -> void:
	if to <= from or stops.is_empty():
		return
	var pts: Array = [[from, _stops_color(stops, from)]]
	for s: Array in stops:
		var off: float = float(s[0])
		if off > from and off < to:
			pts.append(s)
	pts.append([to, _stops_color(stops, to)])
	for i: int in range(pts.size() - 1):
		var a: float = float(pts[i][0])
		var b: float = float(pts[i + 1][0])
		var c0: Color = pts[i][1]
		var c1: Color = pts[i + 1][1]
		var length: float = b - a
		if length < 0.5:
			continue
		if length < 1.5:
			if horizontal:
				ci.draw_rect(Rect2(origin + a, fixed, 1.0, thick), c0, true)
			else:
				ci.draw_rect(Rect2(fixed, origin + a, thick, 1.0), c0, true)
			continue
		var d: float = length - 1.0
		var delta: Color = c1 - c0
		var va: Color = c0 - delta * (0.01 / d)
		var vb: Color = va + delta * ((length - 0.49) / d)
		if horizontal:
			ci.draw_polygon(
				PackedVector2Array([Vector2(origin + a + 0.49, fixed), Vector2(origin + b, fixed), Vector2(origin + b, fixed + thick), Vector2(origin + a + 0.49, fixed + thick)]),
				PackedColorArray([va, vb, vb, va]))
		else:
			ci.draw_polygon(
				PackedVector2Array([Vector2(fixed, origin + a + 0.49), Vector2(fixed, origin + b), Vector2(fixed + thick, origin + b), Vector2(fixed + thick, origin + a + 0.49)]),
				PackedColorArray([va, vb, vb, va]))


## Remaps the measured horizontal frame stops of the 184 px trunk node to another node width: the
## offsets 6 .. 178 become 6 .. 6 + 172 * scale.
static func _remap_hstops(stops: Array, scale: float) -> Array:
	var out: Array = []
	for s: Array in stops:
		var off: float = float(s[0])
		out.append([6.0 + (clampf(off, 6.0, 178.0) - 6.0) * scale, s[1]])
	return out


## Measured frame of a bright growth node (A @ 4:36): four ring rows above the node (t3, t2, t1, t
## at fy-3 .. fy), four below it (b3 .. b at bottom+3 .. bottom), four ring columns left of it (l3 .. l
## at x-3 .. x) and four right of it (r3 .. r at right+3 .. right). Offsets are relative to x for the
## horizontal lines and to fy for the vertical ones.
static func _growth_frame_stops() -> Dictionary:
	return {
		"t3": _parse_stops("0:1e1e30 1:222234 2:29313a 3:2f313a 4:333639 5:34373a 6:34363e 7:33353d 8:333440 9:333440 10:32343d 11:30323b 12:2f303c 16:272d35 28:292f37 48:262a35 78:282d38 108:2b2d33 138:282d34 158:262b33 171:292b33 172:292b33 173:292b33 174:2a2c34 175:2a2c34 176:2d2d36 177:2f2f38"),
		"t2": _parse_stops("0:32323b 1:3d3d46 2:4b4f4c 3:575b58 4:5e6359 5:60655b 6:61645d 7:62655e 8:696a63 9:6c6d66 10:727168 11:79786f 12:818077 16:908f89 20:999a93 24:9d9e97 28:9e9f98 58:999c95 88:979a93 108:9c9c98 138:9c9b92 158:9a9b94 168:88877f 171:828178 172:807f76 173:7d7c73 174:7b7a71 175:7a7970 176:686960 177:6a6b62"),
		"t1": _parse_stops("0:4e4e57 1:5b5b64 2:6e726f 3:7c807d 4:82877d 5:82877d 6:81847d 7:80837c 8:797a73 9:75766f 10:706f66 11:69685f 12:605e56 13:58574e 16:4f4e48 20:464740 28:3f4039 58:3d4039 78:3c3b32 98:3e3f36 108:3c3d36 158:3c3d36 168:4e4d45 171:57564d 172:5b5a51 173:5f5e55 174:626358 175:64635a 176:717269 177:77786f"),
		"t": _parse_stops("0:6e685a 1:8a8476 2:a2a190 3:acad9a 4:b6b8a9 5:c0c2b3 6:c3c6bc 7:cbcec4 8:dcddd3 9:ddded4 10:e0ded1 11:e3e1d6 12:e5e3d8 32:e5e3d6 52:e6e7d5 72:e7e8d6 92:e8e4d4 112:e5e4d1 132:e3e6d1 152:e5e6d2 171:e3e2d1 172:e3e2d1 173:e3e2d1 174:e3e2d1 175:e3e2d1 176:d2d2c6 177:d3d3c7"),
		"b3": _parse_stops("6:323536 7:343738 8:2e3132 9:2e3132 10:2c3234 11:2d3335 12:2f3235 20:313234 40:2f2f2f 60:32302f 80:2f3131 120:332f31 140:31302a 160:2f2d2a 171:2e2c2b 172:2e2c2b 173:2e2c2b 174:2e2c2b 175:2e2c2b 176:2d2b2c 177:2c2a29"),
		"b2": _parse_stops("6:5f6263 7:626566 8:656869 9:656869 10:63696b 11:646a6c 12:66696c 18:6b6c6e 42:6c6d6f 54:6e6e6e 78:6d6c6e 90:6e6e6e 114:6e6a6c 138:6d6c66 171:6c6a69 172:6c6a69 173:6c6a69 174:6c6a69 175:6c6a69 176:676566 177:636162"),
		"b1": _parse_stops("6:858674 7:80816f 8:7c7f6a 9:7a7d68 10:757a65 11:737663 12:727761 18:706f5a 42:6f6e59 66:6c6b56 90:716c58 114:6e6959 138:6d6d55 162:6d6955 171:736f5b 172:716d59 173:716d59 174:74705c 175:77735f 176:868175 177:817c70"),
		"b": _parse_stops("6:bdbeac 7:c5c6b4 8:d0d3be 9:d0d3be 10:d0d5c0 11:d2d7c2 12:d6dbc6 20:d8d7c2 32:dbdecb 44:dddccb 56:e0dcca 68:dcdbc6 80:dfdcc5 92:e0d9c3 104:dfdbc4 116:dfdac8 128:d9d8c3 140:d9d9c1 152:dfdcc3 164:dedac6 171:dad6c2 172:d9d5c1 173:d8d4c0 174:d6d2be 175:d5d1bd 176:c6c1b5 177:c4bfb3"),
		"l3": _parse_stops("0:1a1e2b 1:202431 2:282c37 3:2d3639 4:31333c 5:32343d 6:35373f 8:34363f 16:31333c 20:32343d 32:333440 40:33353d 48:32343c 56:2e343c 68:30363e 70:31373f 71:31373f 72:363a45 73:323641 74:2d313c"),
		"l2": _parse_stops("0:2b3037 1:363d42 2:474a4d 3:535659 4:5a5d5e 5:5d6061 6:606463 8:676767 11:6a6a6a 16:707070 20:717171 32:727272 40:727270 48:71716f 56:6c736d 64:69706a 68:636a64 70:606761 71:5f6663 72:5c5f62 73:5a5d60 74:54595e"),
		"l1": _parse_stops("0:4b5057 1:585d64 2:6b6e71 3:787b7e 4:7e8182 5:7e8182 6:7d8180 8:787878 12:717171 16:676767 20:666666 24:626262 28:636363 32:646464 40:636361 48:646462 56:606761 64:616862 68:6b726c 70:707771 71:727973 72:7f8285 73:808386 74:7f8489"),
		"l": _parse_stops("0:6e685a 1:837d6f 2:9e9f8d 3:aaab99 4:b7b7a7 5:c4c4b4 6:d0d0be 12:dedccf 20:e3e1d6 28:e5e3d8 36:e4e2d5 44:e3e1d6 52:e4e2d7 60:e0e0d2 68:d9dbce 70:d5d5c9 71:d5d5c9 72:cacdc3 73:c0c3b9 74:b6b9a4"),
		"r3": _parse_stops("5:2f2f38 6:303135 8:2e3030 16:292b2b 24:2d2b2c 32:2d2c2e 36:323025 48:342f25 56:2c2c2c 68:2e2d2f 71:282027 72:2f272e 73:302c2a 74:312d2b"),
		"r2": _parse_stops("5:62635c 6:686962 8:6c6c60 12:78786c 16:828276 32:828178 36:848070 48:847f75 56:827f77 64:7e7b73 68:74716a 71:3c352f 72:48413b 73:524d41 74:5b564a"),
		"r1": _parse_stops("5:7a7b74 6:777871 8:6f6f63 12:626256 16:57574b 24:565447 32:54534a 36:5a5646 40:5d5449 44:585244 48:565147 56:56534b 64:5e5b53 68:6b6861 71:605953 72:736c66 73:7d786c 74:817c70"),
		"r": _parse_stops("4:b9b8b2 5:bcbbb5 6:cccac7 12:dddad5 20:e1ded9 28:e1ded7 36:e4ded8 44:e7e0dc 52:e3dcdd 60:e7e1db 68:dcd6d0 70:d4cec8 72:c2bdb3 74:b4aea0 76:a19b8d 77:817b6d 78:67615d"),
	}


## Corner pixel tables of the bright node frame (A @ 4:36); each table is 9 x 8 pixels and its
## origin is given in _draw_growth_node_frame.
static func _growth_frame_corners() -> Dictionary:
	return {
		"tl": _px_table("070b1c 0d1122 141829 1e1e30 222234 292b34 2f313a 333639 34373a / 0d1221 161b28 202532 32323b 3d3d46 4b4f4c 575b58 5e6359 60655b / 111625 1d222f 292e3b 4e4e57 5b5b64 6e726f 7c807d 82877d 82877d / 1a1e2b 2b3037 4b5057 6e685a 8a8476 a2a190 acab9a b6b8a9 c0c2b3 / 202431 363b42 585d64 837d6f b0aa9c bebdac adac9b 515344 050700 / 282c37 474a4d 6b6e71 9e9f8d bcbdab 838b85 0a120c 01141c 02151d / 2d313c 535659 787b7e aaab99 b2b3a1 08100a 111913 2d4048 4a5d65 / 31333c 5a5d5e 7e8182 b7b7a7 555545 00090f 303b41 425972 425972"),
		"tr": _px_table("2f2f38 2d2d36 2c2c35 2a2a33 22222c 1a1a24 13121f 0e0d1a 070816 / 696a61 62635a 5a5b52 4e4f46 3d3d39 2e2e2a 211f26 1a181f 0e0d1e / 7b7c73 7a7b72 75766d 6b6c63 5a5a56 494945 2c2a31 232128 151425 / bfbfb3 b9b9ad acac9c 9d9d8d 868676 696959 4a4b44 2f3029 181821 / 0c0c00 525246 a7a797 b6b6a6 a2a292 7f7f6f 585952 393a33 1f1f28 / 030009 05010b 110e11 918e91 b9b8b0 9c9b93 696965 464642 272730 / 0f0b15 08040e 120f12 120f12 adaca4 abaaa2 747470 51514d 2b2b34 / 05010b 08040e 0b080d 060308 686761 b9b8b2 797a73 595a53 2e2e37"),
		"bl": _px_table("2d313c 54595e 7f8489 b6b9a4 a5a893 031008 25322a 2c4551 2c4551 / 272b36 4f5459 7b8085 a8ab96 c8cbb6 3b4840 142119 223b47 29424e / 222633 464b52 6f747b 9c9c8c b4b4a4 c6cbc3 41463e 1b2828 2f3c3c / 1d212e 383d44 5a5f66 838373 a6a696 b5bab2 bfc4bc b2bfbf 384545 / 161a29 292d38 414550 645e58 87817b 9e9b93 afaca4 b9b7aa c0beb1 / 121625 1f232e 313540 4d4741 615b55 716e66 807d75 817f72 89877a / 090d1e 121726 181d2c 2d3142 363a4b 434752 4d515c 56585e 5a5c62 / 070b1c 0d1221 121726 191d2e 1f2334 272b36 2c303b 303238 313339"),
		"br": _px_table("090100 0f0706 110b01 1d170d 6c6658 b4aea0 817c70 5b564a 312d2b / 0d0504 130b0a 211b11 1e180e aca698 aea89a 7d786c 524d41 302c2a / 1a140a 171107 252010 988383 beb8aa a19b8d 736c66 48413b 2f272e / 3a342a 7c766c b6b1a1 bbb6a6 a59f91 817b6d 605953 3c352f 282027 / b4afa1 aca799 a6a193 979284 817b77 67615d 49404a 2e252f 1e172a / 8e897b 8b8678 7f7a6c 746f61 655f5b 514b47 3a313b 251c26 171023 / 5d5b5a 575554 4e4c4d 424041 343038 2b272f 1d182a 161123 0e081e / 2c2a29 2d2b2a 2d2b2c 292728 231f27 1e1a22 171224 110c1e 0b051b"),
	}


## Top edge of the items / Karon description panel (B @ 0:17.5 / 1:55): four rows that fade from
## cream at the left to dark gold at the right. Offsets are measured from the panel's left edge.
static func _detail_top_stops() -> Array:
	return [
		_parse_stops("6:bdb99f 7:b5b197 8:aeab8e 12:b0ae8e 20:b0b096 40:acac91 100:aeac8d 300:a8a784 500:a49f79 700:9e9c75 900:9c956d 1100:9b8b63 1200:948b5c 1212:968b5b 1213:978c5c 1214:978c5c 1215:9a8f5f 1216:968b5b 1217:948959"),
		_parse_stops("6:ede9cf 8:edeacd 9:f4f1d4 10:faf8d7 11:fdfbda 14:faf7de 20:f9f9df 30:f8f6d9 40:f7f7dc 100:f7f5d6 300:efeecb 500:e8e3bd 700:e0deb7 900:dbd4ac 1100:d9c9a1 1200:d2c99a 1212:cdc292 1213:ccc191 1214:d0c595 1215:d7cc9c 1216:ccc191 1217:c1b686"),
		_parse_stops("6:f3ecc7 8:f2ebc6 9:f5eec9 10:f8f1d0 12:fcf6d6 14:fdf7db 20:fcf8df 22:faf8db 30:fbf9dc 40:f9fada 100:f7f5d4 300:f2efce 500:ebe4bf 700:e3deb8 900:dfd5ad 1100:dac8a4 1200:d5c697 1212:d0c291 1213:cfc190 1214:c4b87c 1215:c3b77b 1216:b3a865 1217:aca15e"),
		_parse_stops("6:eee7c2 8:e9e2bd 9:e2dbb6 10:d4cdac 11:c4bd9c 12:b8b292 13:b4ae8e 14:b0aa8e 20:b0ac93 30:b4b295 40:b3b494 100:b0ae8d 300:afac8b 500:aba47f 700:a49f79 900:a0966e 1100:a08e6a 1200:9d8e5f 1212:a59766 1213:ab9d6c 1214:b2a66a 1215:baae72 1216:b0a562 1217:aa9f5c"),
	]


## Fill of the items / Karon description panel, measured on the empty panel of B @ 0:17.5: six rows
## of 14 colours at x offsets 30, 70, 110, 210 .. 1210 and y offsets 14, 32, 52, 92, 132, 160. The mesh
## repeats the first / last row and column at the fill's edges.
static func _detail_fill_rows() -> Array:
	return _px_table(
		"1d2748 1c2648 1a2547 192443 16213e 131c36 0d162e 0a1029 050d23 01081c 010518 020313 03000c 060008 / "
		+ "172647 172647 172647 172344 151f40 131b39 0c1430 081029 050d25 01071e 01041a 020214 03000c 060009 / "
		+ "152445 152445 162245 162142 121d3c 0f1a37 0c152e 081029 040c25 00061f 000419 040013 03000c 06000a / "
		+ "132243 132243 142042 121c3d 101b3a 0f1733 0b142d 070f28 020921 00051c 020318 030012 04000c 07000b / "
		+ "0f1e3f 101d40 101c3e 101b3a 0c1736 0c1430 081029 060e27 010720 00051e 020218 040012 03000b 07000b / "
		+ "0e1b3c 0e1b3d 0e1a3d 0e193a 0d1635 0b122f 070d29 030a24 01071f 01051b 030216 040010 05000b 05000a")


## Draws a grid of triangles: rows[j][i] is the colour at (ox + xs[i], oy + ys[j]); xs and ys
## are ascending offsets from (ox, oy).
static func _draw_color_mesh(ci: CanvasItem, ox: float, oy: float, xs: Array[float], ys: Array[float], rows: Array) -> void:
	for j: int in range(ys.size() - 1):
		var row_a: Array = rows[j]
		var row_b: Array = rows[j + 1]
		var y0: float = oy + ys[j]
		var y1: float = oy + ys[j + 1]
		for i: int in range(xs.size() - 1):
			var x0: float = ox + xs[i]
			var x1: float = ox + xs[i + 1]
			if x1 - x0 < 0.5:
				continue
			var c00: Color = row_a[i]
			var c10: Color = row_a[i + 1]
			var c01: Color = row_b[i]
			var c11: Color = row_b[i + 1]
			ci.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1)]), PackedColorArray([c00, c10, c11]))
			ci.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(x0, y1)]), PackedColorArray([c00, c11, c01]))


## Left inner band of the items / Karon description panel (B @ 0:17.5): 12 columns at x offsets 7 .. 18,
## measured at y offsets 22, 52, 92, 132, 152 and 160.
static func _detail_band_rows() -> Array:
	return _px_table(
		"100f07 141213 121011 120e16 110d15 0e0c13 100e15 0d0f18 0f111a 09111f 0d1523 0b142a / "
		+ "0c0b03 110e11 0f0c0f 0e0c13 0f0d14 0c0c15 0c0c15 0a0e19 0b0f1a 0a1220 0a1220 0b142a / "
		+ "0d0c04 120f12 100d10 0f0d14 0f0d14 090e15 090e15 070c17 080d18 090e1d 0a0f1e 091127 / "
		+ "0c0d04 120e10 100c0e 0f0c11 0f0c11 090b11 090b11 080d18 070c17 050c1c 070e1e 060f27 / "
		+ "0b0c03 100c0e 0f0b0d 0e0b10 0d0a0f 080a10 090b11 060b16 070c17 040b1b 050c1c 060f27 / "
		+ "0c0403 0e070a 10090c 0d0b0c 0d0b0c 0d0c0e 0e0d0f 090b13 090b13 070c19 080d1a 050f20")


## Draws the left inner band below the top-left corner table (y offset 15 .. 162).
static func _draw_detail_band(ci: CanvasItem, r: Rect2) -> void:
	var rows: Array = _detail_band_rows()
	var last: int = rows.size() - 1
	# Starts right under the corner table (y offset 15); knots sit on pixel centres.
	var ys: Array[float] = [15.0, 22.5, 52.5, 92.5, 132.5, 152.5, 160.5, 162.0]
	for k: int in range(ys.size() - 1):
		var row_a: Array = rows[mini(k, last)]
		var row_b: Array = rows[mini(k + 1, last)]
		var y0: float = r.position.y + ys[k]
		var y1: float = r.position.y + ys[k + 1]
		for j: int in range(row_a.size()):
			var c0: Color = row_a[j]
			var c1: Color = row_b[j]
			_draw_vgradient(ci, Rect2(r.position.x + 7.0 + float(j), y0, 1.0, y1 - y0), c0, c1)


## Draws the fill as a triangle mesh whose knots take the measured colours. The 1 px line under the top
## border is black and the 7 px band below it takes 58 % / 44 % / 35 % of the fill's red / green / blue
## (B @ 0:17.5); the corners are pixel tables drawn afterwards.
static func _draw_detail_fill(ci: CanvasItem, r: Rect2) -> void:
	var fill: Array = _detail_fill_rows()
	var xs: Array[float] = [6.0, 30.0, 70.0, 110.0, 210.0, 310.0, 410.0, 510.0, 610.0, 710.0, 810.0, 910.0, 1010.0, 1110.0, 1210.0, r.size.x - 1.0]
	# Knots sit on pixel centres (y offset + 0.5) so each pixel row takes its knot's colour.
	var ys: Array[float] = [4.0, 4.5, 5.5, 11.5, 12.5, 14.5, 32.5, 52.5, 92.5, 132.5, 160.5, r.size.y - 4.0]
	# Each measured row is widened with its first / last colour so the mesh reaches the fill's edges.
	var wide: Array = []
	for row: Array in fill:
		var line: Array = [row[0]]
		line.append_array(row)
		line.append(row[row.size() - 1])
		wide.append(line)
	var first: Array = wide[0]
	var black: Array = []
	var band: Array = []
	for c: Color in first:
		black.append(Color(0.0, 0.0, 0.0, 1.0))
		band.append(Color(c.r * 0.58, c.g * 0.44, c.b * 0.35, 1.0))
	var rows: Array = [black, black, band, band, first, first, wide[1], wide[2], wide[3], wide[4], wide[5], wide[5]]
	_draw_color_mesh(ci, r.position.x, r.position.y, xs, ys, rows)


## Draws a pixel-exact knot mesh: each knot pixel (xs[i], ys[j]) is flat-filled with rows[j][i],
## and every gap between knots (dx > 1 or dy > 1) is linearly interpolated across integer pixel
## centres. Avoids the half-pixel blending that _draw_color_mesh causes on 1 px-spaced knots.
static func _draw_pixel_knot_mesh(ci: CanvasItem, xs: Array[float], ys: Array[float], rows: Array) -> void:
	var nx: int = xs.size()
	var ny: int = ys.size()
	for j: int in range(ny):
		var row_a: Array = rows[j]
		var y0: float = ys[j]
		for i: int in range(nx):
			ci.draw_rect(Rect2(xs[i], y0, 1.0, 1.0), row_a[i], true)
		for i: int in range(nx - 1):
			var dx: float = xs[i + 1] - xs[i]
			if dx <= 1.0:
				continue
			var c0: Color = row_a[i]
			var c1: Color = row_a[i + 1]
			var va: Color = c0.lerp(c1, 0.5 / dx)
			var vb: Color = c0.lerp(c1, (dx - 0.5) / dx)
			_draw_hgradient(ci, Rect2(xs[i] + 1.0, y0, dx - 1.0, 1.0), va, vb)
	for j: int in range(ny - 1):
		var dy: float = ys[j + 1] - ys[j]
		if dy <= 1.0:
			continue
		var row_a: Array = rows[j]
		var row_b: Array = rows[j + 1]
		var y_start: float = ys[j] + 1.0
		var h: float = dy - 1.0
		var v0: float = 0.5 / dy
		var v1: float = (dy - 0.5) / dy
		for i: int in range(nx):
			var c0: Color = row_a[i]
			var c1: Color = row_b[i]
			_draw_vgradient(ci, Rect2(xs[i], y_start, 1.0, h), c0.lerp(c1, v0), c0.lerp(c1, v1))
		for i: int in range(nx - 1):
			var dx: float = xs[i + 1] - xs[i]
			if dx <= 1.0:
				continue
			var u0: float = 0.5 / dx
			var u1: float = (dx - 0.5) / dx
			var c00: Color = row_a[i]
			var c10: Color = row_a[i + 1]
			var c01: Color = row_b[i]
			var c11: Color = row_b[i + 1]
			var tl: Color = c00.lerp(c10, u0).lerp(c01.lerp(c11, u0), v0)
			var tr: Color = c00.lerp(c10, u1).lerp(c01.lerp(c11, u1), v0)
			var br: Color = c00.lerp(c10, u1).lerp(c01.lerp(c11, u1), v1)
			var bl: Color = c00.lerp(c10, u0).lerp(c01.lerp(c11, u0), v1)
			_draw_gradient(ci, Rect2(xs[i] + 1.0, y_start, dx - 1.0, h), tl, tr, br, bl)


static var _item_plain_mesh_cache: Array = []

const ITEM_PLAIN_XS: Array[float] = [
	525.0, 526.0, 527.0, 528.0, 529.0, 530.0, 531.0, 532.0, 533.0,
	535.0, 550.0, 560.0, 585.0, 610.0,
	617.0, 618.0, 619.0, 620.0, 621.0, 622.0, 623.0, 624.0, 625.0, 626.0, 627.0, 628.0,
]
const ITEM_PLAIN_YS: Array[float] = [
	728.0, 729.0, 730.0, 731.0, 732.0, 733.0, 734.0, 735.0, 736.0,
	738.0, 750.0, 768.0, 798.0, 828.0, 846.0,
	848.0, 849.0, 850.0, 851.0, 852.0, 853.0, 854.0, 855.0, 856.0, 857.0, 858.0, 859.0,
]


## Plain detail icon frame (26 x 27 measured knots). Border band (x <= 533, x >= 617, y <= 736,
## y >= 848) comes from B @ 0:14.0 (except (560, 848..851) taken from B @ 0:10.25 / 0:14.50 to avoid
## the arrow fletching shadow); interior knots come from B @ 0:17.75 with (535,738), (535,750),
## (585,768) from B @ 0:14.0 and (585,798) interpolated as 22293c.
static func _item_plain_mesh_rows() -> Array:
	if _item_plain_mesh_cache.is_empty():
		_item_plain_mesh_cache = _px_table(
			"071131 0b1326 0a1225 0c1122 0c1122 0d1221 0e1322 141726 131625 0f121f 151825 161924 181d2a 1c2130 1a2232 192131 182030 161e2c 151d2b 171f2d 121a28 0b131f 010915 09111d 0c1420 0d1629 / "
			+ "071131 0b1326 0b1326 0e1324 101526 0e1322 0e1322 141726 131625 101320 131623 131621 151a27 191e2d 182030 171f2f 171f2f 151d2b 131b29 131b29 111927 0a121e 020a16 070f1b 09111d 091225 / "
			+ "061030 0b1326 0e1629 121728 111627 101524 0e1322 101322 101322 101320 101320 10131e 121726 171c2b 151d2d 161e2e 161e2e 151d2b 121a28 111927 101826 09111d 070f1b 030b17 040c18 081124 / "
			+ "050f2f 0a1225 0e1629 131829 121728 101524 0e1322 0d101f 0d101f 0e111e 101320 121520 121726 151a29 121a2a 131b2b 131b2b 151d2b 101826 101826 101826 0e1622 0c1420 050d19 050d19 071023 / "
			+ "081330 0b1323 0f1727 141928 111625 0e1320 0c111e 0d101d 0d101d 0c0f1a 0e111e 0e111e 101522 121726 111929 101828 101828 0f1725 111927 101826 131b29 131b27 121a26 0a121e 040c18 030c1f / "
			+ "091431 0e1626 0f1727 121726 101524 0c111e 0b101d 0d101d 0d101d 090c17 0d101d 0e111e 0d121f 101524 101828 101828 0f1727 0e1624 111927 131b29 161e2c 161e2a 121a26 0c1420 070f1b 020b1e / "
			+ "0c1734 101828 0f1727 111625 0d1221 0b101d 0c111e 0e111e 0e111e 121520 141724 151825 171c2b 1a1f2e 182030 182030 171f2f 121a28 121a28 18202e 19212f 161e2a 101824 0e1622 09111d 00091c / "
			+ "0e1936 111929 0f1727 0e1322 0c1120 0c111e 0c111e 121522 131623 141722 141724 161926 181d2c 1b202f 192131 182030 182030 18202e 171f2d 1a2230 1a2230 151d29 0b131f 050d19 020a16 00081b / "
			+ "0d1a37 121724 0e1320 0f121d 0e111c 0e111c 0f121d 131621 141722 151823 131825 141926 181d2c 1b202f 192232 192232 182131 18212f 18212f 1d2531 1a222e 181d2a 0b101d 060c14 030911 000513 / "
			+ "0d1a37 131825 121724 10131e 0e111c 0e111c 0e111c 131621 141722 151823 151825 151a27 181d2c 1c2132 192232 192232 182131 18212f 18212f 1d2531 1a222e 171c29 0c111e 070d15 020810 000412 / "
			+ "101b38 151a27 121724 101320 0f121f 0e111e 0e111e 151825 151825 151825 131b29 181d2c 1a1f2e 1c2434 202334 1c2434 1d2535 1c2432 1c2432 1f2731 1d252f 181d28 0e131e 0a1018 030911 000412 / "
			+ "13203d 181d2c 171c2b 131825 101522 0e1320 111623 171c29 171c29 181d2a 181d2c 191e32 1b2432 1f273a 202838 20283b 1f273a 202838 202838 252d3b 202836 1d202d 151825 0c0f1a 040712 000412 / "
			+ "172441 1e2332 1c2130 151d2d 121a2a 111929 101828 192131 192131 1b2031 1c2437 1f2438 22293c 252d40 252d40 242d40 242d40 242d40 222b3e 2d3548 262e41 202532 171c29 0d131b 060c14 000513 / "
			+ "202c4c 252a3b 202536 1c2437 192134 161e31 151d30 1f273a 1f273a 1f273a 232b3e 232b3e 262e41 2c3447 2c3349 2c3349 2c3349 2b3248 2b3248 353c52 2d344a 242738 191c2d 0f121f 060916 000415 / "
			+ "253151 272f3f 242c3c 1e2735 1b2432 172030 172030 212939 212939 232b3e 242c3f 252d40 2b3346 2e374a 2c374c 2c374c 2c374c 2b3749 2b3749 323e50 2c384a 272c3b 181d2c 0e1320 050a17 000414 / "
			+ "232f4f 283040 252d3d 202838 1d2535 182033 182033 21293c 232b3e 242c3f 262a41 252d3d 2b3248 2b364b 2a374e 2c374e 2c374e 2b3749 2c384a 323b4b 2c3545 282b38 1a1d2a 10131e 060914 000314 / "
			+ "222e4e 272f3f 242c3c 1f2737 1a2232 171f32 171f32 21293c 232b3e 242c3f 262a41 252d3d 2b3248 2a354a 29364d 2b364d 2b364d 2b3749 2c384a 303949 293242 252835 171a27 10131e 060914 000314 / "
			+ "212d4d 252d3d 232b3b 1e2639 1c2437 182030 182030 212939 232b3b 242c3c 242b41 242b41 2b3248 2a354a 2b364d 2b364b 2b364b 30394c 313a4d 2c3545 252e3e 21242f 131621 0e111c 080b16 000514 / "
			+ "202c4c 242c3c 212939 1d2538 192134 171f2f 171f2f 212939 232b3b 242c3c 242b41 242b41 2b3248 2a354a 2a354c 2a354a 2a354a 30394c 30394c 293242 232c3c 1d202b 0f121d 0d101b 080b16 020716 / "
			+ "1b2747 1f2737 1f2737 182033 161e31 161e2e 182030 1d2533 1f2735 212937 232b3e 212939 2a3245 2c3548 2e374a 2e3649 2e3649 313645 2d3241 262b38 1f2431 171a25 0c0f1a 0c1018 0b0f17 070c1b / "
			+ "182444 1c2434 1c2434 182033 161e31 151d2d 161e2e 1c2432 1d2533 1e2634 1d2538 1e2636 242c3f 252e41 2d3649 2e3649 2e3649 2e3342 272c3b 1e2330 181d2a 151823 0b0e19 070b13 050911 040918 / "
			+ "121e3e 161e2e 151d2d 151d30 161e31 182030 192131 1c2432 1c2432 1f2733 232635 202836 252d3d 273040 283040 28303e 272f3d 252a37 1f2431 181d28 141924 12161e 090d15 040810 00040c 00020f / "
			+ "0b1737 101828 101828 131b2e 161e31 1a2232 1d2535 1d2533 1c2432 1d2531 212433 1f2735 232b3b 242d3d 212939 1e2634 1d2533 1a1f2c 171c29 121722 101520 0c1018 060a12 00040c 000109 00000a / "
			+ "091537 0c1427 0e1629 111a2d 182134 1d2535 1d2535 1f2433 1a1f2e 1a1d2a 151823 161924 1a1d28 191e29 171c27 141924 121722 0f121d 0b0e19 080b16 070a15 04080e 00040a 000007 000004 00000a / "
			+ "091537 0c1427 0e1629 10192c 151e31 192131 192131 151a29 111625 0f121f 0d101b 0e111c 10131e 101520 0d121d 0e131e 0c111c 070a15 020510 00030e 00030e 000309 000107 000007 000006 00000a / "
			+ "0a1636 0d1629 0b1427 0e1626 121a2a 121a2a 111929 0c1120 070c1b 070a17 060914 060914 070a15 050a15 070b13 0b0f17 070b13 02030c 00010a 000006 000008 020108 010007 010005 000004 000008 / "
			+ "0a1636 0d1629 0b1427 0a1222 0f1727 0e1626 0b1323 050a19 030817 020512 00020d 00020d 00030e 00030e 02060e 050911 00040c 01020b 000009 000008 000009 010007 000006 000004 000002 000008")
	return _item_plain_mesh_cache


## Corner ornament level maps of the ornate detail icon frame (B @ 0:17.75), generated with the
## handoff 4.4 rule: warm (r - b > 6) & lum >= 55 -> 2 (gold), warm & lum < 55 -> 1 (dark gold),
## non-warm & (max - min) <= 22 & lum >= 45 -> 3 (grey filigree), else 0. Straight ring segments
## outside the corner flourishes are masked to 0 so the vector ring gradients stay crisp.
const ITEM_ORNATE_TL_ORIGIN := Vector2(526.0, 729.0)
const ITEM_ORNATE_TL_MAP: Array[String] = [
	"0000000000000000000000000000000000000",
	"0000000000000000000000000000000000000",
	"0000000000000000000000000000000000000",
	"0022222222220000000000000000000000000",
	"0022112222210000000000000000000000000",
	"0022000322221100000000000000000000000",
	"0022300022222200000000000000000000000",
	"0022220000330000000322333000000000000",
	"0022223000033003000321000000000000000",
	"0022220003003330003300000000000000000",
	"0022210033300000030000000000000000000",
	"0022000030330000000000000000000000000",
	"0022000000030000000000000000000000000",
	"0022000000300000000000000000000000000",
	"0022000033000000000000000000000000000",
	"0022210321000000000000000000000000000",
	"0022220321000000000000000000000000000",
	"0022300321000000000000000000000000000",
	"0022000012300000000000000000000000000",
	"0021001103300000000000000000000000000",
	"0021002100300000000000000000000000000",
	"0021002212000000000000000000000000000",
	"0021002221000000000000000000000000000",
	"0021002230000000000000000000000000000",
	"0021002100000000000000000000000000000",
	"0021003003000000000000000000000000000",
	"0021003033000000000000000000000000000",
	"0021002230000000000000000000000000000",
	"0021002230000000000000000000000000000",
	"0021003300000000000000000000000000000",
	"0021003300000000000000000000000000000",
]

const ITEM_ORNATE_BR_ORIGIN := Vector2(594.0, 828.0)
const ITEM_ORNATE_BR_MAP: Array[String] = [
	"00000000000000000000000000300000000",
	"00000000000000000000000000300000000",
	"00000000000000000000000003300000000",
	"00000000000000000000000003300000000",
	"00000000000000000000000033300000000",
	"00000000000000000000000033300000000",
	"00000000000000000000000000300000000",
	"00000000000000000000000000300000000",
	"00000000000000000000000033223330000",
	"00000000000000000000000033223330000",
	"00000000000000000000003333003330000",
	"00000000000000000000003333003330000",
	"00000000000000000000000033333322000",
	"00000000000000000000000033333322000",
	"00000000000000000000000000333322000",
	"00000000000000000000000003333322000",
	"00000000000000000000000033000022000",
	"00000000000000000000000333000022000",
	"00000000000000000000003333000022000",
	"00000000000000000000003333000022000",
	"00000000000000333300333333333322000",
	"00000000000000333303333333333322000",
	"00000000333333330030033333002222000",
	"00000000333333330000003333002222000",
	"00000000000000000000002222330322000",
	"00000000000000000000002222300022000",
	"00000000000000000000000322220022000",
	"00000000000000000000000022223322000",
	"00000000000000000000002222222222100",
	"00000000000000000000001111111111100",
]


static func _draw_level_map(ci: CanvasItem, origin: Vector2, map_rows: Array[String], palette: Array[Color]) -> void:
	for ry: int in range(map_rows.size()):
		var line: String = map_rows[ry]
		for rx: int in range(line.length()):
			var code: int = line.unicode_at(rx) - 48
			if code <= 0 or code > palette.size():
				continue
			ci.draw_rect(Rect2(origin.x + float(rx), origin.y + float(ry), 1.0, 1.0), palette[code - 1], true)


static func _draw_item_detail_frame(ci: CanvasItem, ornate: bool) -> void:
	_draw_pixel_knot_mesh(ci, ITEM_PLAIN_XS, ITEM_PLAIN_YS, _item_plain_mesh_rows())
	if not ornate:
		return
	# Dark-gold outer accent lines (B @ 0:17.75): top y 730, bottom y 857, left/right outer x 527 / 626.
	_draw_stops(ci, true, 528.0, 730.0, 1.0, _parse_stops("0:2c281c 20:2e2a1e 50:2d2c1f 85:2f2e21 94:27281a 97:25281a"), 0.0, 98.0)
	_draw_stops(ci, true, 528.0, 857.0, 1.0, _parse_stops("0:332e27 3:3a352e 10:2a261a 18:28271a 88:29281b 96:292517"), 0.0, 98.0)
	_draw_vgradient(ci, Rect2(527.0, 731.0, 1.0, 17.0), _rgb(40, 46, 54), _rgb(41, 47, 55))
	_draw_vgradient(ci, Rect2(626.0, 731.0, 1.0, 126.0), _rgb(32, 32, 25), _rgb(34, 34, 31))
	# Outer bright gold ring: x 528..625, y 731..856.
	_draw_hgradient(ci, Rect2(528.0, 731.0, 98.0, 1.0), _rgb(105, 101, 89), _rgb(106, 105, 92))
	_draw_hgradient(ci, Rect2(528.0, 856.0, 98.0, 1.0), _rgb(104, 99, 92), _rgb(108, 107, 94))
	_draw_vgradient(ci, Rect2(528.0, 731.0, 1.0, 126.0), _rgb(102, 102, 95), _rgb(108, 110, 107))
	_draw_vgradient(ci, Rect2(625.0, 731.0, 1.0, 126.0), _rgb(108, 108, 101), _rgb(108, 108, 108))
	# 3 px gap band between the outer bright ring and inner grey ring.
	_draw_hgradient(ci, Rect2(529.0, 732.0, 96.0, 1.0), _rgb(57, 56, 59), _rgb(57, 58, 63))
	_draw_hgradient(ci, Rect2(529.0, 733.0, 96.0, 1.0), _rgb(19, 18, 21), _rgb(22, 23, 28))
	_draw_hgradient(ci, Rect2(529.0, 734.0, 96.0, 1.0), _rgb(28, 26, 24), _rgb(33, 33, 33))
	_draw_hgradient(ci, Rect2(529.0, 853.0, 96.0, 1.0), _rgb(35, 36, 39), _rgb(42, 43, 50))
	_draw_hgradient(ci, Rect2(529.0, 854.0, 96.0, 1.0), _rgb(37, 36, 39), _rgb(43, 44, 51))
	_draw_hgradient(ci, Rect2(529.0, 855.0, 96.0, 1.0), _rgb(66, 65, 68), _rgb(67, 68, 75))
	_draw_vgradient(ci, Rect2(529.0, 732.0, 1.0, 124.0), _rgb(47, 47, 40), _rgb(52, 54, 51))
	_draw_vgradient(ci, Rect2(530.0, 733.0, 1.0, 122.0), _rgb(16, 20, 26), _rgb(25, 30, 43))
	_draw_vgradient(ci, Rect2(531.0, 734.0, 1.0, 120.0), _rgb(20, 24, 30), _rgb(26, 31, 44))
	_draw_vgradient(ci, Rect2(622.0, 734.0, 1.0, 120.0), _rgb(33, 37, 43), _rgb(54, 57, 68))
	_draw_vgradient(ci, Rect2(623.0, 733.0, 1.0, 122.0), _rgb(30, 34, 40), _rgb(47, 50, 61))
	_draw_vgradient(ci, Rect2(624.0, 732.0, 1.0, 124.0), _rgb(53, 53, 46), _rgb(58, 58, 58))
	# Inner grey ring: interrupted at the TL and BR corner flourishes (B @ 0:17.75).
	_draw_hgradient(ci, Rect2(540.0, 735.0, 82.0, 1.0), _rgb(80, 78, 76), _rgb(82, 82, 82))
	_draw_hgradient(ci, Rect2(532.0, 852.0, 84.0, 1.0), _rgb(84, 85, 88), _rgb(91, 92, 99))
	_draw_vgradient(ci, Rect2(532.0, 748.0, 1.0, 105.0), _rgb(81, 79, 80), _rgb(87, 88, 91))
	_draw_vgradient(ci, Rect2(621.0, 735.0, 1.0, 104.0), _rgb(84, 88, 96), _rgb(87, 92, 105))
	# Corner ornament level maps (TL & BR, B @ 0:17.75).
	_draw_level_map(ci, ITEM_ORNATE_TL_ORIGIN, ITEM_ORNATE_TL_MAP, [_rgb(44, 41, 31), _rgb(90, 87, 76), _rgb(68, 70, 72)])
	_draw_level_map(ci, ITEM_ORNATE_BR_ORIGIN, ITEM_ORNATE_BR_MAP, [_rgb(42, 41, 28), _rgb(97, 95, 82), _rgb(76, 82, 89)])


## Description panel shared by the items and Karon pages (B @ 0:17.5 / 1:55). It overlaps the window's
## bottom border and stops at a dark-gold right band; the window's own inner line stays visible to the
## right of it.
func _draw_detail_panel(ci: CanvasItem, r: Rect2) -> void:
	var fill_l: float = r.position.x + 6.0
	var fill_t: float = r.position.y + 4.0
	var fill_b: float = r.end.y - 4.0
	_draw_vgradient(ci, Rect2(fill_l, r.position.y - 20.0, r.size.x - 6.0, 20.0), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.35))
	# Outer black rim around all four sides (B @ 0:17.75 / 1:55: left x 486..489, top y 705..707,
	# bottom y 880..882, right x 1715..1718; outer grey feathering is omitted as a known difference).
	var rim := Color(0.0, 0.0, 0.0, 1.0)
	ci.draw_rect(Rect2(r.position.x - 4.0, r.position.y + 3.0, 4.0, r.size.y - 5.0), rim, true)
	ci.draw_rect(Rect2(r.position.x - 3.0, r.position.y + 2.0, 3.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.position.x - 2.0, r.position.y, 2.0, 2.0), rim, true)
	ci.draw_rect(Rect2(r.position.x - 3.0, r.end.y - 2.0, 3.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.position.x - 2.0, r.end.y - 1.0, 2.0, 2.0), rim, true)
	ci.draw_rect(Rect2(r.end.x + 1.0, r.position.y + 2.0, 4.0, r.size.y - 4.0), rim, true)
	ci.draw_rect(Rect2(r.end.x + 1.0, r.position.y + 1.0, 3.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.end.x + 1.0, r.position.y, 2.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.end.x + 1.0, r.end.y - 2.0, 3.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.end.x + 1.0, r.end.y - 1.0, 2.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.position.x + 3.0, r.position.y - 3.0, r.size.x - 5.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.position.x, r.position.y - 2.0, r.size.x + 1.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.position.x - 1.0, r.position.y - 1.0, r.size.x + 3.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.position.x - 1.0, r.end.y, r.size.x + 3.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.position.x, r.end.y + 1.0, r.size.x + 1.0, 1.0), rim, true)
	ci.draw_rect(Rect2(r.position.x + 4.0, r.end.y + 2.0, r.size.x - 5.0, 1.0), rim, true)
	# Fill: measured colour grid (B @ 0:17.5, where the panel is empty): navy at the top left fading to
	# near-black at the right.
	_draw_detail_fill(ci, r)
	# Left inner shading (B @ 0:17.5): a 1 px black line next to the border, then a 12 px band of
	# measured colours. The top band's line and its 7 px band are part of the fill mesh.
	ci.draw_rect(Rect2(fill_l, fill_t, 1.0, fill_b - fill_t), Color(0.0, 0.0, 0.0, 1.0), true)
	_draw_detail_band(ci, r)
	# The fill's last row (y 875) lies in the border's shadow.
	_draw_stops(ci, true, fill_l, fill_b - 1.0, 1.0, [[304.0, Color(0.0, 0.0, 0.0, 0.55)], [504.0, Color(0.0, 0.0, 0.0, 0.72)], [704.0, Color(0.0, 0.0, 0.0, 0.85)]], 0.0, r.size.x - 7.0)
	# Border (B @ 0:17.5 / 1:55): a four-row top edge fading from cream at the left to dark gold at the
	# right, a six-column left edge with a slight vertical fade, and a dark-gold bottom.
	var top_rows: Array = _detail_top_stops()
	var top_end: float = r.size.x - 6.0
	for k: int in range(top_rows.size()):
		var row_stops: Array = top_rows[k]
		_draw_stops(ci, true, r.position.x, r.position.y + float(k), 1.0, row_stops, 6.0, top_end)
	# Top-left corner: 6 x 4 px, rounded.
	_draw_px_table(ci, r.position, _px_table("050200 060300 0e0900 060100 352c1f 80776a / 050200 090601 0a0500 4a4539 9b9285 e4dbce / 100b00 100b00 4b442c d3ccb4 e3dac2 ebe2ca / 6c675b a09b8f d3ccb4 efe8d0 ece3cb eee5cd"))
	# The left border runs down to the dark line of the bottom edge (B @ 1:55: cream at y 876).
	var edge_top: Array[Color] = [_rgb(139, 134, 118), _rgb(195, 190, 174), _rgb(245, 238, 213), _rgb(244, 237, 212), _rgb(207, 199, 170), _rgb(180, 172, 143)]
	var edge_bottom: Array[Color] = [_rgb(133, 132, 111), _rgb(192, 191, 170), _rgb(240, 237, 204), _rgb(238, 235, 202), _rgb(205, 197, 168), _rgb(178, 170, 141)]
	for k: int in range(6):
		var col_top: Color = edge_top[k]
		var col_bottom: Color = edge_bottom[k]
		_draw_vgradient(ci, Rect2(r.position.x + float(k), r.position.y + 10.0, 1.0, r.size.y - 13.0), col_top, col_bottom)
	# Rounded top of the left border (6 x 6 px) and inner corner of the fill (6 x 17 px).
	_draw_px_table(ci, Vector2(r.position.x, r.position.y + 4.0), _px_table("8f8b77 cbc7b3 f1eac9 eee7c6 eee6c3 e7dfbc / 8c8874 c8c4b0 f3eccb f1eac9 f0e8c5 e8e0bd / 89866f c5c2ab f2ebc6 f1eac5 ede2be e0d5b1 / 87846d c2bfa8 f1eac5 eee7c2 e0d5b1 cbc09c / 858471 bfbeab f1ebcb ebe5c5 d3caab b6ad8e / 868572 c1c0ad f5efcf ede7c7 cfc6a7 ada485"))
	_draw_px_table(ci, Vector2(fill_l, fill_t), _px_table("e7e2c0 e2ddbb d2ceb5 98947b 5c564a 3f392d / e2ddbb aea987 67634a 28240b 140e02 1f190d / b3ad91 655f43 241e10 110b00 170f10 1d1516 / 7f795d 413b1f 1c1608 181204 160e0f 170f10 / 3c3628 221c0e 18110b 17100a 11090e 140c11 / 1e180a 1a1406 18110b 19120c 181015 140c11 / 0d0a05 181510 161413 110f0e 120f14 120f14 / 050200 13100b 171514 161413 151217 131015 / 060500 100f09 151215 131013 130e14 130e14 / 050400 100f09 151215 131013 130e14 120d13 / 050400 0f0e06 141114 120f12 110e13 110e13 / 040300 0f0e06 141114 120f12 110e13 110e13 / 030400 0e0f06 141114 120f12 110e13 110e13 / 040500 0e0f06 141114 120f12 110e13 110e13 / 040500 0f1006 141414 121212 111014 100f13 / 050600 0f1006 141414 121212 111014 111014 / 020300 0f1006 131313 101010 110f16 100e15"))
	# Corner between the top and left bands (B @ 0:17.5): 10 x 11 px.
	_draw_px_table(ci, Vector2(fill_l + 6.0, fill_t), _px_table("26201a 19130d 090300 090300 060200 060200 050103 050103 030005 030005 / 1a140e 130d07 17110d 17110d 15110f 14100e 141012 130f11 120f14 110e13 / 150d14 170f16 171216 171216 151314 151314 141116 141116 14101b 14101b / 160e15 170f16 140f13 140f13 131112 131112 120f14 120f14 120e19 120e19 / 160d17 110812 151014 151014 131112 131112 121113 121113 121115 121115 / 130a14 150c16 130e12 130e12 121011 121011 111012 111012 111014 111014 / 110f16 141219 0f0f16 0f0f16 0e1016 0e1016 0c1118 0c1118 0c1119 0c1119 / 110f16 0e0c13 0f0f16 0f0f16 0e1016 0e1016 0c1118 0c1118 0d121a 0d121a / 110e13 120f14 131118 100e15 0d0f17 0e1018 060b18 0c111e 0c122b 131932 / 110e13 120f14 110f16 0f0d14 0d0f17 0f1119 090e1b 131825 141a33 191f38 / 100d12 110e13 0e0e15 0d0d14 0c1119 0d121a 0b1321 1a2230 1c233f 1e2541"))
	_draw_detail_bottom(ci, r.position.x, r.end.x, r.end.y, 1.0)
	# Bottom-left corner (B @ 1:55): 6 x 3 px, rounded.
	var corner: Array = _detail_corner()
	for row: int in range(corner.size()):
		var corner_row: Array = corner[row]
		for col: int in range(corner_row.size()):
			var corner_col: Color = corner_row[col]
			ci.draw_rect(Rect2(r.position.x + float(col), r.end.y - 3.0 + float(row), 1.0, 1.0), corner_col, true)
	_draw_detail_right(ci, r.end.x, r.position.y, r.size.y)
	# Top-right corner: 7 x 4 px where the top edge meets the dark-gold band.
	_draw_px_table(ci, Vector2(r.end.x - 6.0, r.position.y), _px_table("887c55 675b34 37290c 0c0000 030000 050200 040201 / b7ab84 a2966f 7b6d50 4c3e21 100d05 040100 010000 / ab9f5f ab9f5f aea169 a3965e 4c4930 27240b 070700 / a79b5b a69a5a a99c64 9c8f57 6d6a51 5d5a41 303024"))
	# Bottom-right corner: 15 x 4 px where the band curves into the bottom rows.
	_draw_px_table(ci, Vector2(r.end.x - 14.0, r.end.y - 4.0), _px_table("191805 21200d 2c2910 322f16 39361c 3c391f 3e3a21 3d3920 403722 403722 3b311f 352b19 19120b 100902 090300 / 3a3926 393825 39361d 39361d 3d3a20 3c391f 3c381f 3e3a21 423924 3a311c 2a200e 1b1100 080100 050000 040000 / 3c3d1f 3b3c1e 3c3a1b 3b391a 3e3c1f 3d3b1e 403923 3e3721 372c20 271c10 150904 090000 050000 050000 040000 / 37381a 37381a 383617 363415 343215 343215 352e18 2c250f 1d1206 0e0300 0a0000 0c0000 070000 060000 040000"))
	# Inner top-right corner: 19 x 8 px where the fill's edge follows the rounded border.
	_draw_px_table(ci, Vector2(r.end.x - 18.0, r.position.y + 4.0), _px_table("040000 040000 060000 080200 0d0700 221c10 494430 6b6652 7c7a57 92906d 9d9a6b a19e6f 989564 8e8b5a 787448 6e6a3e 636144 626043 484637 / 040000 090300 110b04 130d06 0d0700 080200 0e0900 181300 2b2906 52502d 787546 848152 6b6837 565322 444014 3f3b0f 3f3d20 3e3c1f 2c2a1b / 060306 070407 0b0707 0d0909 0b0803 080500 0a0800 100e03 161200 2a2612 454326 535134 474427 434023 423e25 423e25 3c3723 36311d 272218 / 030003 010001 030000 060202 080500 080500 090700 0c0a00 120e00 181400 282609 39371a 3e3b1e 3f3c1f 3e3a21 3b371e 423d29 393420 29241a / 040201 020000 010000 010000 030001 050103 080307 0b060a 0a0302 0b0403 100b00 201b0d 38341d 3e3a23 3c381f 3e3a21 3c3727 373222 28221b / 020000 020000 020000 020000 030001 040002 050004 070206 0d0605 0b0403 060100 130e00 37331c 3e3a23 3a361d 3c381f 3a3525 393424 2c261f / 010003 010003 010000 010000 020000 040002 060204 080406 0a0302 0d0605 0a0400 130d03 373220 3e3927 3a3521 3e3925 3c3421 3a321f 2b2618 / 020004 030005 030102 030102 050103 050103 050103 040002 070000 090201 070100 100a00 373220 3f3a28 3b3622 3b3622 403825 3b3320 2b2618"))
	# Inner bottom-right corner: 15 x 4 px.
	_draw_px_table(ci, Vector2(r.end.x - 14.0, r.end.y - 8.0), _px_table("090408 090408 060105 040003 080102 0a0304 130c06 231c16 332a1f 3a3126 3e3424 403626 3d372b 373125 2a241d / 040003 050004 060105 060105 070001 0e0708 1c150f 2b241e 372e23 3c3328 3d3323 3e3424 3d372b 363024 2a241d / 050200 070400 090700 0b0900 0b0600 181305 2a2513 35301e 3c351f 3d3620 3e351e 3d341d 3d372d 332d23 26201a / 020000 080500 110f04 17150a 262113 312c1e 3c3725 3e3927 3f3822 3e3721 3f361f 3e351e 312b21 251f15 18120c"))
	# Inner bottom-left corner: 19 x 7 px where the left band's inner edge curves into the bottom rows
	# (B @ 0:17.5), and the 7 x 2 px above it where the band darkens.
	_draw_px_table(ci, Vector2(r.position.x + 4.0, r.end.y - 10.0), _px_table("d1c3a8 b3a58a 170c04 120700 0d0602 0f0804 0e0a0a 0f0b0b 0d0c0e 0e0d0f 0a0a11 0a0a11 080c19 090d1a 070d24 141a31 131b39 131b39 0d1c3f / d3c5aa b6a88d 1c1109 150a02 0d0602 0e0703 0e0a0a 0e0a0a 0c0b0d 0d0c0e 0a0a11 0a0a11 080c19 090d1a 070d24 141a31 131b39 131b39 0d1c3f / dacdac c3b695 5f5442 110600 070000 0e0500 110a0d 0f080b 0e0a12 0d0911 100f13 0f0e12 0b0b12 0c0c13 0d111c 111520 121726 131827 0e1a3a / e1d4b3 dccfae aba08e 332816 100700 080000 090205 110a0d 0b070f 0c0810 0e0d11 0e0d11 0c0c13 0d0d14 0c101b 0f131e 111625 141928 0f1b3b / ede3b9 e8deb4 d5cba3 998f67 4d4526 110900 080200 0a0400 0c0508 0f080b 0d090b 0e0a0c 0e090d 0d080c 0b070f 0c0810 0b0b12 0e0e15 141926 / ece2b8 e3d9af d4caa2 b6ac84 9a9273 544c2d 191307 0f0900 0d0609 040000 090507 0a0608 0a0509 090408 07030b 06020a 04040b 05050c 080d1a / e0dab2 e0dab2 c5b990 b7ab82 aba575 8c8656 69653b 4c481e 34320d 312f0a 302e07 302e07 302e09 32300b 34320d 35330e 343407 333306 2f2d10"))
	_draw_px_table(ci, Vector2(fill_l, r.end.y - 12.0), _px_table("0a0201 0c0403 0e070a 10090c 0d0b0c 0d0b0c 0d0c0e / 0e0605 0d0504 0c0508 0f080b 0d0b0c 0e0c0d 0d0c0e"))


func _draw_items_page(ci: CanvasItem) -> void:
	var items: Array = UiCatalog.items()
	var sel: int = _cursor[TAB_ITEMS]
	var has_entry: bool = sel < items.size()
	var entry: Dictionary = {}
	if has_entry:
		entry = items[sel]
	var content: Rect2 = ITEM_CONTENT_RECT

	# Top band (black) with the groove bar and the page-number tab, then the navy content area.
	ci.draw_rect(Rect2(content.position.x, 46.0, content.size.x, content.position.y - 46.0), Color(0.0, 0.0, 0.0, WINDOW_ALPHA), true)
	# Soft highlight above a cream rule 10 px under the window's inner top edge (B @ 0:17.5).
	_draw_vgradient(ci, Rect2(content.position.x, 49.0, content.size.x, 5.0), _rgb(10, 10, 6), _rgb(75, 69, 62))
	ci.draw_rect(Rect2(content.position.x, 54.0, content.size.x, 1.0), _rgb(60, 58, 45), true)
	ci.draw_rect(Rect2(content.position.x, 55.0, content.size.x, 1.0), _rgb(123, 121, 108), true)
	_draw_items_groove(ci)
	_draw_page_tab(ci, ITEM_PAGE_TAB_RECT, 1)
	_draw_gradient(ci, content, _rgb(21, 29, 57, WINDOW_ALPHA), _rgb(1, 5, 20, WINDOW_ALPHA), _rgb(0, 2, 10, WINDOW_ALPHA), _rgb(3, 11, 32, WINDOW_ALPHA))
	_draw_vgradient(ci, Rect2(content.position.x, content.position.y, content.size.x, 7.0), _rgb(118, 118, 111), Color(118.0 / 255.0, 118.0 / 255.0, 111.0 / 255.0, 0.0))

	# Category row: ten icon boxes, the "全部" button on top of the first box, and the "新" button.
	for i: int in range(UiCatalog.ITEM_CATEGORY_COUNT):
		var box := Rect2(ITEM_CATEGORY_FIRST_X + ITEM_CATEGORY_PITCH * float(i), ITEM_CATEGORY_NEW_RECT.position.y, ITEM_CATEGORY_SIZE.x, ITEM_CATEGORY_SIZE.y)
		_draw_category_box(ci, box)
		if i < ITEM_CATEGORY_GLYPHS.size():
			_draw_glyph(ci, Rect2(box.position.x + 18.0, box.position.y + 9.0, 37.0, 26.0), ITEM_CATEGORY_GLYPHS[i])
	var all_rect: Rect2 = ITEM_CATEGORY_ALL_RECT
	_draw_vgradient(ci, all_rect, _rgb(198, 17, 36), _rgb(103, 7, 16))
	ci.draw_rect(Rect2(all_rect.position.x, all_rect.position.y, all_rect.size.x, 3.0), _rgb(202, 210, 199), true)
	ci.draw_rect(Rect2(all_rect.position.x, all_rect.end.y - 2.0, all_rect.size.x, 2.0), _rgb(202, 210, 199), true)
	UiTheme.draw_text_center(ci, all_rect.get_center().x, all_rect.position.y + 34.0, "全部", 24, Color(1.0, 1.0, 1.0, 1.0))
	var new_rect: Rect2 = ITEM_CATEGORY_NEW_RECT
	_draw_category_box(ci, new_rect)
	var new_label := Rect2(new_rect.position.x + 20.0, new_rect.position.y + 8.0, 42.0, 18.0)
	_draw_vgradient(ci, new_label, _rgb(6, 32, 66), _rgb(7, 24, 43))
	UiTheme.draw_text_center(ci, new_label.get_center().x, new_label.end.y - 4.0, "新", 14, _rgb(81, 99, 115))

	# Item grid: 7 x 3 cells; the selected cell gets a second inner line. The hand points at the cell's left edge.
	for idx: int in range(ITEMS_GRID_COLUMNS * ITEMS_GRID_ROWS):
		var col: int = idx % ITEMS_GRID_COLUMNS
		var row: int = floori(float(idx) / float(ITEMS_GRID_COLUMNS))
		var cell := Rect2(ITEM_GRID_ORIGIN + Vector2(ITEM_GRID_PITCH.x * float(col), ITEM_GRID_PITCH.y * float(row)), ITEM_CELL_SIZE)
		var is_sel: bool = (idx == sel)
		var has_item: bool = idx < items.size()
		ci.draw_rect(Rect2(cell.end.x + 1.0, cell.position.y + 3.0, 6.0, cell.size.y + 3.0), Color(0.0, 0.0, 0.0, 0.85), true)
		ci.draw_rect(Rect2(cell.position.x + 3.0, cell.end.y + 1.0, cell.size.x + 4.0, 6.0), Color(0.0, 0.0, 0.0, 0.85), true)
		ci.draw_rect(cell, _rgb(26, 34, 50) if has_item else _rgb(44, 44, 46), true)
		if has_item:
			ci.draw_rect(Rect2(cell.position.x + 2.0, cell.position.y + 2.0, cell.size.x - 1.0, cell.size.y - 1.0), _rgb(100, 100, 88), false, 1.0)
		if is_sel:
			ci.draw_rect(Rect2(cell.position.x + 6.0, cell.position.y + 6.0, cell.size.x - 9.0, cell.size.y - 9.0), _rgb(90, 94, 102), false, 1.0)
		if has_item:
			var item: Dictionary = items[idx]
			UiTheme.draw_item_icon(ci, Rect2(cell.position + Vector2(8.0, 14.0), Vector2(84.0, 84.0)), str(item.get("icon", "")))
			if bool(item.get("new", false)):
				var badge := Rect2(cell.position + Vector2(9.0, 6.0), Vector2(43.0, 24.0))
				var dim: bool = bool(item.get("new_dim", false))
				ci.draw_rect(badge, _rgb(22, 27, 40) if dim else _rgb(27, 63, 100), true)
				UiTheme.draw_text_center(ci, badge.get_center().x, badge.end.y - 6.0, "新", 16, _rgb(70, 80, 100) if dim else _rgb(140, 155, 180))
			var count: int = int(item.get("count", -1))
			if count >= 0:
				UiTheme.draw_text_right(ci, cell.end.x + 2.0, cell.end.y + 1.0, str(count), 34, _rgb(250, 220, 40), true, 3)
		if is_sel:
			UiTheme.draw_hand_cursor(ci, cell.position + ITEM_CURSOR_OFFSET)

	# Right-hand panel: a framed window onto the scene (the recordings show no item artwork here).
	var side: Rect2 = ITEM_SIDE_RECT
	_draw_box(ci, side.grow(6.0), Color(0.0, 0.0, 0.0, 0.0), _rgb(52, 52, 55), 6, 6, 6, 6, 16, 16, 16, 16)
	_draw_box(ci, side, Color(0.0, 0.0, 0.0, 0.0), _rgb(173, 163, 145), 3, 3, 3, 3, 10, 10, 10, 10)
	_draw_box(ci, side.grow(-3.0), Color(0.0, 0.0, 0.0, 1.0), Color(0.0, 0.0, 0.0, 1.0), 3, 3, 3, 3, 8, 8, 8, 8)
	_draw_box(ci, side.grow(-6.0), _rgb(4, 6, 12, 0.30), Color(0.0, 0.0, 0.0, 0.0), 0, 0, 0, 0, 6, 6, 6, 6)

	# Two bars: consumable status on top, shortcut slot below. Both are empty when an empty cell is selected.
	if has_entry:
		var usable: bool = bool(entry.get("usable", false))
		_draw_item_bar(ci, ITEM_BAR_A_RECT, "可消耗" if usable else "不可消耗", _rgb(183, 89, 93) if usable else _rgb(110, 110, 112))
		var shortcut: String = str(entry.get("shortcut", ""))
		var shortcut_text: String = "不可快捷使用"
		var shortcut_col: Color = _rgb(110, 110, 112)
		if shortcut == "A":
			shortcut_text = "快捷使用栏 A"
			shortcut_col = _rgb(198, 103, 66)
		elif shortcut == "B":
			shortcut_text = "快捷使用栏 B"
			shortcut_col = _rgb(113, 150, 171)
		_draw_item_bar(ci, ITEM_BAR_B_RECT, shortcut_text, shortcut_col)
	else:
		_draw_item_bar(ci, ITEM_BAR_A_RECT, "", Color(0.0, 0.0, 0.0, 0.0))
		_draw_item_bar(ci, ITEM_BAR_B_RECT, "", Color(0.0, 0.0, 0.0, 0.0))

	_draw_detail_panel(ci, DETAIL_RECT)
	if not has_entry:
		return
	_draw_item_detail_frame(ci, bool(entry.get("ornate", false)))
	UiTheme.draw_item_icon(ci, ITEM_DETAIL_ICON_INNER, str(entry.get("icon", "")))
	# Name, horizontal rule, and description (B @ 0:10.25 / 0:14.0 / 0:17.75 / 0:19.0).
	UiTheme.draw_text(ci, Vector2(666.0, 753.0), str(entry.get("name", "")), 24, _rgb(233, 228, 206))
	ci.draw_rect(Rect2(666.0, 767.0, 1.0, 1.0), _rgb(56, 69, 96), true)
	ci.draw_rect(Rect2(667.0, 767.0, 962.0, 1.0), _rgb(238, 236, 240, 0.36), true)
	ci.draw_rect(Rect2(1629.0, 767.0, 1.0, 1.0), _rgb(238, 236, 240, 0.29), true)
	ci.draw_rect(Rect2(666.0, 768.0, 1.0, 1.0), _rgb(186, 195, 200), true)
	ci.draw_rect(Rect2(667.0, 768.0, 1.0, 1.0), _rgb(221, 230, 235), true)
	ci.draw_rect(Rect2(668.0, 768.0, 962.0, 1.0), _rgb(237, 228, 201), true)
	ci.draw_rect(Rect2(666.0, 769.0, 1.0, 1.0), _rgb(31, 40, 45), true)
	ci.draw_rect(Rect2(667.0, 769.0, 1.0, 1.0), _rgb(28, 37, 42), true)
	ci.draw_rect(Rect2(668.0, 769.0, 962.0, 1.0), _rgb(11, 2, 0), true)
	ci.draw_rect(Rect2(668.0, 770.0, 962.0, 1.0), _rgb(0, 4, 22, 0.44), true)
	var desc: Array = entry.get("desc", [])
	for i: int in range(mini(2, desc.size())):
		UiTheme.draw_text(ci, Vector2(666.0, 807.0 + 39.0 * float(i)), str(desc[i]), 24, _rgb(251, 254, 255))
	_draw_source_tag(ci, 1700.0, 753.0, str(entry.get("source", "")))


# ---------------------------------------------------------------- equipment

func _stat_key(label: String) -> String:
	if label == "攻击力":
		return "atk"
	if label == "攻击范围":
		return "range"
	if label == "上手度":
		return "ease"
	if label == "重量":
		return "weight"
	if label == "格挡":
		return "guard"
	if label == "全抗性":
		return "resist"
	if label == "防御力":
		return "def"
	if label == "最大体力":
		return "max_hp"
	if label == "最大精力":
		return "max_st"
	if label == "魔导力":
		return "magic"
	return ""


func _draw_stat_value(ci: CanvasItem, right_x: float, baseline_y: float, label: String, entry: Dictionary) -> void:
	var key: String = _stat_key(label)
	var value: int = int(entry.get(key, -1))
	if key == "range" or key == "ease":
		var fill: Color = Color(0.36, 0.75, 0.42, 1.0) if key == "range" else Color(0.66, 0.62, 0.36, 1.0)
		var empty := Color(0.22, 0.23, 0.12, 1.0)
		for k: int in range(3):
			var seg := Rect2(right_x - 42.0 + 14.0 * float(k), baseline_y - 19.0, 12.0, 20.0)
			ci.draw_rect(seg, fill if k < value else empty, true)
		return
	if value < 0:
		UiTheme.draw_text_right(ci, right_x, baseline_y, "？", 22, UiTheme.TEXT_DIM, true)
	else:
		UiTheme.draw_text_right(ci, right_x, baseline_y, str(value), 24, UiTheme.TEXT, true)


func _draw_equipment_page(ci: CanvasItem) -> void:
	var cats: Array = UiCatalog.equipment_categories()
	var cat_index: int = clampi(_sub[TAB_EQUIP], 0, cats.size() - 1)
	var cat: Dictionary = cats[cat_index]
	var entries: Array = cat["entries"]
	var sel: int = clampi(_cursor[TAB_EQUIP], 0, entries.size() - 1)
	var entry: Dictionary = entries[sel]
	var equipped_index: int = clampi(int(cat.get("equipped", 0)), 0, entries.size() - 1)
	var equipped: Dictionary = entries[equipped_index]
	var cat_icon: String = str(cat.get("icon", ""))
	var known: bool = not str(entry.get("name", "")).begins_with("（")

	UiTheme.draw_panel(ci, EQUIP_PORTRAIT_RECT, Color(0.08, 0.08, 0.11, 1.0), UiTheme.GOLD, 2)
	# Equipment artwork was not captured; simple silhouettes stand in for the set preview.
	_draw_glyph(ci, Rect2(520.0, 130.0, 150.0, 150.0), "sword")
	_draw_glyph(ci, Rect2(640.0, 110.0, 170.0, 170.0), "armor")
	_draw_glyph(ci, Rect2(800.0, 150.0, 120.0, 120.0), "shield")

	UiTheme.draw_panel(ci, EQUIP_CATEGORY_ICON_RECT, Color(0.07, 0.09, 0.16, 1.0), UiTheme.GOLD, 2)
	_draw_glyph(ci, EQUIP_CATEGORY_ICON_RECT.grow(-10.0), cat_icon)
	UiTheme.draw_panel(ci, EQUIP_NAME_RECT, Color(0.05, 0.06, 0.12, 0.96), UiTheme.GOLD_DIM, 1)
	UiTheme.draw_letter_badge(ci, Vector2(EQUIP_NAME_RECT.position.x + 30.0, EQUIP_NAME_RECT.get_center().y), 16.0, "E", Color(0.05, 0.05, 0.07, 1.0))
	UiTheme.draw_text(ci, Vector2(EQUIP_NAME_RECT.position.x + 62.0, EQUIP_NAME_RECT.position.y + 36.0), str(entry.get("name", "")), 26, UiTheme.TEXT)

	UiTheme.draw_panel(ci, EQUIP_COMPARE_RECT, UiTheme.PANEL_NAVY, UiTheme.GOLD, 2)
	var stats: Array = cat["stats"]
	for i: int in range(stats.size()):
		var by: float = EQUIP_COMPARE_RECT.position.y + 41.0 + 35.0 * float(i)
		var label: String = str(stats[i])
		UiTheme.draw_text(ci, Vector2(1108.0, by), label + "：", 22, UiTheme.TEXT)
		_draw_stat_value(ci, 1348.0, by, label, equipped)
		_draw_stat_value(ci, 1555.0, by, label, entry)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(1440.0, 165.0), Vector2(1475.0, 211.0), Vector2(1440.0, 257.0)]), Color(0.55, 0.50, 0.20, 1.0))

	# Proficiency ("经验值") bar: the value is unknown, so the segments are drawn dim.
	UiTheme.draw_crystal(ci, Vector2(EQUIP_EXP_RECT.position.x + 12.0, EQUIP_EXP_RECT.get_center().y), 10.0, Color(0.25, 0.70, 0.66, 1.0))
	UiTheme.draw_text(ci, Vector2(EQUIP_EXP_RECT.position.x + 32.0, EQUIP_EXP_RECT.position.y + 16.0), "经验值", 20, UiTheme.TEXT)
	for k: int in range(30):
		ci.draw_rect(Rect2(EQUIP_EXP_RECT.position.x + 100.0 + 5.2 * float(k), EQUIP_EXP_RECT.position.y + 3.0, 3.4, 10.0), Color(0.25, 0.70, 0.66, 0.45), true)

	_draw_page_tab(ci, EQUIP_PAGE_TAB_RECT, 1)
	for i: int in range(entries.size()):
		var card := Rect2(EQUIP_LIST_ORIGIN + Vector2(EQUIP_LIST_PITCH * float(i), 0.0), EQUIP_CARD_SIZE)
		var is_sel: bool = (i == sel)
		ci.draw_rect(card, Color(0.13, 0.13, 0.14, 1.0), true)
		ci.draw_rect(card, UiTheme.CREAM if is_sel else Color(0.25, 0.25, 0.27, 1.0), false, 2.0 if is_sel else 1.0)
		var item: Dictionary = entries[i]
		var item_known: bool = not str(item.get("name", "")).begins_with("（")
		var glyph_rect := Rect2(card.get_center() - Vector2(38.0, 38.0), Vector2(76.0, 76.0))
		if item_known:
			_draw_glyph(ci, glyph_rect, cat_icon)
		else:
			UiTheme.draw_item_icon(ci, glyph_rect, "unknown")
		if i == equipped_index:
			UiTheme.draw_letter_badge(ci, card.position + Vector2(21.0, 23.0), 14.0, "E", Color(0.05, 0.05, 0.07, 1.0))
		if is_sel:
			UiTheme.draw_hand_cursor(ci, card.position + Vector2(22.0, 66.0))

	UiTheme.draw_panel(ci, EQUIP_DESC_RECT, UiTheme.PANEL_NAVY, UiTheme.GOLD, 2)
	UiTheme.draw_text(ci, Vector2(490.0, 757.0), str(entry.get("name", "")), 24, UiTheme.TEXT)
	ci.draw_line(Vector2(490.0, 772.0), Vector2(1305.0, 772.0), Color(0.75, 0.72, 0.60, 0.80), 1.0, true)
	var desc: Array = entry.get("desc", [])
	for i: int in range(mini(2, desc.size())):
		UiTheme.draw_text(ci, Vector2(490.0, 808.0 + 34.0 * float(i)), str(desc[i]), 22, UiTheme.TEXT)
	_draw_source_tag(ci, 1318.0, 852.0, str(entry.get("source", "")))

	UiTheme.draw_panel(ci, EQUIP_STATS_RECT, UiTheme.PANEL_NAVY, UiTheme.GOLD, 2)
	for i: int in range(stats.size()):
		var by: float = EQUIP_STATS_RECT.position.y + 37.0 + 33.0 * float(i)
		var label: String = str(stats[i])
		UiTheme.draw_text(ci, Vector2(1390.0, by), label + "：", 22, UiTheme.TEXT)
		_draw_stat_value(ci, 1600.0, by, label, entry)
	if not known:
		UiTheme.draw_text(ci, Vector2(1390.0, EQUIP_STATS_RECT.position.y + 20.0), "数值未采集", 14, UiTheme.TEXT_DIM)


# ---------------------------------------------------------------- skills

func _draw_skill_page(ci: CanvasItem) -> void:
	var skills: Array = UiCatalog.skills()
	var sel: int = clampi(_cursor[TAB_SKILL], 0, skills.size() - 1)
	var side_focused: bool = _sub[TAB_SKILL] == 1
	var list: Rect2 = SKILL_LIST_RECT
	var border: Color = _rgb(82, 81, 73)

	# List panel: black with a thin dim border. A row's bright frame is drawn on the name bar only; the
	# command and icon part on the left is plain fill (A @ 4:30).
	ci.draw_rect(list, Color(0.0, 0.0, 0.0, 1.0), true)
	_draw_frame(ci, Rect2(list.position.x + 1.0, list.position.y + 1.0, list.size.x - 1.0, list.size.y), border)
	for i: int in range(skills.size()):
		var y: float = SKILL_ROW_FIRST_Y + SKILL_ROW_PITCH * float(i)
		var s: Dictionary = skills[i]
		var is_sel: bool = (i == sel)
		var row := Rect2(list.position.x + 1.0, y, SKILL_NAME_X - list.position.x - 1.0, SKILL_ROW_HEIGHT)
		ci.draw_rect(row, _rgb(41, 42, 32) if is_sel else _rgb(28, 27, 19), true)
		var name_rect := Rect2(SKILL_NAME_X, y, SKILL_ROW_RIGHT - SKILL_NAME_X, SKILL_ROW_HEIGHT)
		_draw_checker(ci, name_rect, _rgb(36, 40, 57) if is_sel else _rgb(19, 23, 42), _rgb(46, 44, 53) if is_sel else _rgb(22, 29, 47))
		var line: Color = _rgb(248, 242, 212) if is_sel else _rgb(232, 224, 189)
		ci.draw_rect(Rect2(name_rect.position.x, name_rect.position.y, name_rect.size.x + 1.0, 1.0), line, true)
		ci.draw_rect(Rect2(name_rect.position.x, name_rect.end.y - 1.0, name_rect.size.x + 1.0, 1.0), line, true)
		ci.draw_rect(Rect2(name_rect.end.x - 1.0, name_rect.position.y, 1.0, name_rect.size.y), line, true)
		ci.draw_rect(Rect2(name_rect.position.x, name_rect.position.y, 1.0, name_rect.size.y), _rgb(192, 191, 146), true)
		var cmd: Array = s.get("cmd", ["", ""])
		for k: int in range(2):
			UiTheme.draw_dpad_icon(ci, Vector2(SKILL_CMD_X[k], y + SKILL_ROW_HEIGHT * 0.5), SKILL_CMD_RADIUS, str(cmd[k]) if k < cmd.size() else "")
		var icon_rect := Rect2(SKILL_ICON_X, y - 1.0, SKILL_ICON_SIZE.x, SKILL_ICON_SIZE.y)
		UiTheme.draw_skill_icon(ci, icon_rect, str(s.get("element", "")))
		ci.draw_rect(icon_rect, _rgb(209, 208, 190), false, 1.0)
		UiTheme.draw_element_orb(ci, Vector2(SKILL_ORB_X, y + SKILL_ROW_HEIGHT * 0.5), 13.0, str(s.get("element", "")))
		UiTheme.draw_text(ci, Vector2(SKILL_TEXT_X, y + 34.0), str(s.get("name", "")), 24, UiTheme.TEXT)
		if is_sel and not side_focused:
			UiTheme.draw_hand_cursor(ci, Vector2(SKILL_LIST_CURSOR.x, y + SKILL_LIST_CURSOR.y))

	# Right-hand panel: header (icon box + name bar) over an empty black body.
	var skill: Dictionary = skills[sel]
	var element: String = str(skill.get("element", ""))
	var side: Rect2 = SKILL_SIDE_RECT
	ci.draw_rect(side, Color(0.0, 0.0, 0.0, 1.0), true)
	_draw_frame(ci, side, border)
	UiTheme.draw_skill_icon(ci, SKILL_SIDE_ICON_RECT, element)
	ci.draw_rect(SKILL_SIDE_ICON_RECT, _rgb(209, 208, 190), false, 1.0)
	var header: Rect2 = SKILL_SIDE_HEADER_RECT
	_draw_checker(ci, header, _rgb(22, 26, 45), _rgb(25, 30, 50))
	_draw_frame(ci, header, _rgb(248, 242, 212) if side_focused else _rgb(232, 224, 189))
	UiTheme.draw_element_orb(ci, SKILL_SIDE_ORB, 12.0, element)
	UiTheme.draw_text(ci, Vector2(SKILL_SIDE_TEXT_X, header.position.y + 34.0), str(skill.get("name", "")), 26, UiTheme.TEXT)

	# Arrow between the list and the panel: dark gold at the base, bright at the tip.
	ci.draw_polygon(
		PackedVector2Array([Vector2(SKILL_ARROW_BASE_X, SKILL_ARROW_TOP), SKILL_ARROW_TIP, Vector2(SKILL_ARROW_BASE_X, SKILL_ARROW_BOTTOM)]),
		PackedColorArray([_rgb(42, 38, 22), _rgb(124, 112, 52), _rgb(42, 38, 22)]))
	if side_focused:
		UiTheme.draw_hand_cursor(ci, SKILL_SIDE_CURSOR)

	var pause: Rect2 = SKILL_PAUSE_RECT
	ci.draw_rect(pause, Color(0.0, 0.0, 0.0, 1.0), true)
	_draw_frame(ci, pause, border)
	UiTheme.draw_letter_badge(ci, pause.position + SKILL_PAUSE_BADGE, 10.0, "Y", _rgb(40, 40, 44))
	UiTheme.draw_text(ci, Vector2(pause.position.x + 64.0, pause.position.y + 31.0), "：开启/关闭时间暂停", 17, UiTheme.TEXT)
	UiTheme.draw_text_right(ci, SKILL_PAUSE_VALUE_RIGHT, pause.position.y + 31.0, "开启", 17, UiTheme.TEXT)

	# Detail panel (A @ 4:30): navy fill; a four-row top edge fading from cream to dark gold; a
	# six-column left edge whose dimmest px sits outside the panel rect; a dark-gold right band and
	# bottom. The rounded corners are pixel tables measured on the reference frame.
	var d: Rect2 = SKILL_DETAIL_RECT
	_draw_skill_strip(ci, d)
	var fill := Rect2(d.position.x + 5.0, d.position.y + 4.0, d.size.x - 11.0, d.size.y - 8.0)
	_draw_gradient(ci, fill, _rgb(27, 31, 50), _rgb(4, 0, 12), _rgb(4, 0, 10), _rgb(16, 26, 59))
	_draw_vgradient(ci, Rect2(fill.position.x, fill.position.y, fill.size.x, 9.0), Color(0.0, 0.0, 0.0, 0.92), Color(0.0, 0.0, 0.0, 0.0))
	# The fill's last row (y 647) lies in the border's shadow: black at 50 % on the left rising to 85 %
	# on the right, and at 75 % over the first 20 px.
	_draw_hgradient(ci, Rect2(fill.position.x, d.end.y - 5.0, fill.size.x, 1.0), Color(0.0, 0.0, 0.0, 0.5), Color(0.0, 0.0, 0.0, 0.85))
	ci.draw_rect(Rect2(fill.position.x, d.end.y - 5.0, 20.0, 1.0), Color(0.0, 0.0, 0.0, 0.75), true)
	var top_rows: Array = _skill_detail_top_stops()
	for k: int in range(top_rows.size()):
		var row_stops: Array = top_rows[k]
		_draw_stops(ci, true, d.position.x, d.position.y + float(k), 1.0, row_stops, 9.0, d.size.x - 6.0)
	# Top-left corner: 10 x 4 px, rounded.
	_draw_px_table(ci, Vector2(d.position.x - 1.0, d.position.y), _px_table("070000 0d0300 0a0300 0b0400 312916 837b68 c7bea6 b6ad95 aaa088 b6ac94 / 070000 0b0100 130c08 49423e 9a927f dcd4c1 f7eed6 f4ebd3 efe5cd f6ecd4 / 100902 140d06 4e4633 cbc3b0 ece6c6 ece6c6 f0e9c6 f0e9c6 f5eccd f5eccd / 6c655e a09992 d0c8b5 f8f0dd f2eccc e6e0c0 eae3c0 ece5c2 eae1c2 ede4c5"))
	_draw_detail_bottom(ci, d.position.x, d.end.x, d.end.y)
	# Left edge: six columns from x 494 to x 499. It sits on top of the bottom rows, so it is drawn
	# after them; its last nine rows are the rounded bottom-left corner.
	var edge: Array[Color] = _skill_detail_left_edge()
	for k: int in range(edge.size()):
		var edge_col: Color = edge[k]
		ci.draw_rect(Rect2(d.position.x - 1.0 + float(k), d.position.y + 4.0, 1.0, d.size.y - 13.0), edge_col, true)
	_draw_detail_right(ci, d.end.x, d.position.y, d.size.y)
	# Top-right corner: 7 x 6 px where the top edge meets the dark-gold band.
	_draw_px_table(ci, Vector2(d.end.x - 6.0, d.position.y), _px_table("858158 656138 2b2509 0d0700 050000 050000 040200 / b0ac83 9f9b72 777155 464024 140e00 0a0400 020000 / ab9f63 aa9e62 ac9e6f a09263 584f30 281f00 080300 / ab9f63 a99d61 a29465 9b8d5e 736a4b 5f5637 3d3828 / a19867 928958 827851 6e643d 635a42 675e46 534d3f / 746b3a 514817 4a4019 433912 463d25 423921 2e281a"))
	# Inner top-right corner: 7 x 7 px where the fill's edge follows the rounded border.
	_draw_px_table(ci, Vector2(d.end.x - 13.0, d.position.y + 4.0), _px_table("1e180c 4e4633 6c6451 7f7a58 999472 a09d6e 9e9b6c / 080200 130b00 191100 292402 534e2c 767344 868354 / 0d0508 0e0703 110a06 1a1406 2f291b 484129 59523a / 0d0508 0c0501 100905 161002 181204 282109 3c351d / 060204 080404 090505 0e0804 100a06 100a04 18120c / 040002 060202 060202 0b0501 0d0703 0d0701 140e08 / 020000 060000 060000 080100 090201 0a0201 110908"))
	# Bottom-right corner: 19 x 8 px where the band curves into the bottom rows.
	_draw_px_table(ci, Vector2(d.end.x - 18.0, d.end.y - 8.0), _px_table("040104 040104 040104 040104 040203 040203 080404 0a0606 080404 070303 120b0a 1e1716 382f22 393023 3c3222 413727 3c3727 393424 282721 / 060306 050205 050205 050205 050304 050304 070303 070303 070303 0c0808 1c1514 2a2322 393023 3a3124 3e3424 423828 3e3929 3b3626 292822 / 050103 050103 040000 040000 040000 040000 080200 0a0400 100903 1a130d 291f19 332923 383224 3b3527 3e3627 3f3728 3b3529 363024 21201a / 030001 020000 020000 020000 020000 080402 120c06 1c1610 28211b 322b25 3a302a 3d332d 3a3426 3e382a 3f3728 3c3425 373125 2e281c 171610 / 110e00 131000 151200 171400 211e07 25220b 2c2811 343019 3b341e 3f3822 423924 423924 3b3527 3b3527 383226 2f291d 1d1710 0d0700 030100 / 3b3821 3c3922 3d3a23 3e3b24 3c3922 3b3821 3a361f 39351e 3b341e 3e3721 413823 433a25 413b2d 3a3426 2a2418 161004 080200 060000 040200 / 434026 434026 423f25 423f25 413e24 3f3c22 3d3a20 3b381e 3b371d 3c381e 3f381f 403920 342f25 231e14 100903 050000 040000 060000 010100 / 3b381e 3b381e 3a371d 39361c 3b381e 3b381e 3a371d 39361c 373319 343016 332c13 312a11 120d03 0c0700 090200 080100 050000 040000 000000"))
	# The recording shows a gameplay screenshot here; only a colour wash is available.
	var thumb: Rect2 = SKILL_THUMB_RECT
	var elem_col: Color = UiTheme.element_color(element)
	ci.draw_rect(thumb, Color(elem_col.r * 0.30, elem_col.g * 0.30, elem_col.b * 0.30, 1.0), true)
	ci.draw_rect(Rect2(thumb.position, Vector2(thumb.size.x, thumb.size.y * 0.45)), Color(elem_col.r, elem_col.g, elem_col.b, 0.30), true)
	# 1 px frame inside the thumbnail: an outline centred on the rect would cover the panel's border.
	var frame_col := Color(0.05, 0.05, 0.08, 1.0)
	ci.draw_rect(Rect2(thumb.position.x, thumb.position.y, thumb.size.x, 1.0), frame_col, true)
	ci.draw_rect(Rect2(thumb.position.x, thumb.end.y - 1.0, thumb.size.x, 1.0), frame_col, true)
	ci.draw_rect(Rect2(thumb.position.x, thumb.position.y, 1.0, thumb.size.y), frame_col, true)
	ci.draw_rect(Rect2(thumb.end.x - 1.0, thumb.position.y, 1.0, thumb.size.y), frame_col, true)
	# The recording shows a 12 px dark margin along the thumbnail's left edge (A @ 4:30, x 500..511).
	_draw_hgradient(ci, Rect2(thumb.position.x, thumb.position.y, 12.0, thumb.size.y), _rgb(5, 2, 0), _rgb(18, 13, 27))
	# Rounded inner corners (A @ 4:30): the fill's top-left corner with the thumbnail's left edge
	# (14 x 7 px), the bottom-left corner of the border and the fill (10 x 6 px), and the outer
	# bottom-left corner (6 x 3 px).
	_draw_px_table(ci, Vector2(d.position.x + 1.0, d.position.y + 4.0), _px_table("f0e9c6 eae3c0 f0eac2 eae4bc e9e2c1 ebe4c3 d3c9b7 9e9482 554a3e 453a2e 2d231d 1a100a 0d0506 0a0203 / f2ebc8 f3ecc9 ebe5bd e9e3bb e4ddbc b1aa89 6d6351 231907 190e02 1b1004 1b110b 1c120c 191112 181011 / f4edcc eee7c6 e9e2c1 dad3b2 b4ab96 6b624d 281e19 120803 140c0b 160e0d 181015 170f14 130d18 120c17 / f1eac9 f5eecd ddd6b5 c9c2a1 867d68 3e3520 201611 150b06 191110 18100f 160e13 150d12 120c17 130d18 / f8f0d3 f1e9cc d4ccb1 b3ab90 382f24 281f14 1a1215 191114 130c0f 130c0f 120e10 120e10 110e13 110e13 / f3ebce ebe3c6 cec6ab ada58a 271e13 231a0f 1a1215 150d10 130c0f 130c0f 120e10 120e10 110e13 110e13 / f4edcc ede6c5 cdc7ab aaa488 130c05 1d160f 1b131a 120a11 110c10 110c10 110e11 110e11 110d17 110d17"))
	# The top two rows of the left edge (x 494..495, y 484..485) are a little brighter than the edge.
	_draw_px_table(ci, Vector2(d.position.x - 1.0, d.position.y + 4.0), _px_table("8c867c cdc7bd / 8e887e ccc6bc"))
	_draw_px_table(ci, Vector2(d.position.x - 1.0, d.end.y - 9.0), _px_table("898472 c4bfad f7f1d1 ede7c7 d4ccb9 a79f8c 201913 0c0500 0e060b 0a0207 / 85816f bfbba9 ece8bc eae6ba d6d1ad beb995 5c583f 0b0700 060100 0d0800 / 837f6d bcb8a6 ebe7bb eae6ba dcd7b3 d4cfab a29e85 37331a 090400 080300 / 878371 c2beac ebe6b8 eee9bb e8e4b8 e3dfb3 d5d0aa 938e68 48442b 0d0900 / 8e8a78 cbc7b5 eee9bb ede8ba e3dfb3 e4e0b4 cec9a3 b4af89 969279 49452c / 807f6e bebdac efe8c7 e7e0bf e0dab2 dad4ac bfbc8b b2af7e a29f6e 8c8958"))
	_draw_px_table(ci, Vector2(d.position.x - 1.0, d.end.y - 3.0), _skill_detail_corner())
	UiTheme.draw_text(ci, Vector2(755.0, 528.0), str(skill.get("name", "")), 24, UiTheme.TEXT)
	UiTheme.draw_text(ci, Vector2(1108.0, 528.0), "消耗精力：", 24, UiTheme.TEXT_GOLD)
	UiTheme.draw_text_right(ci, 1362.0, 526.0, str(int(skill.get("cost", 0))), 22, UiTheme.TEXT, true)
	UiTheme.draw_text(ci, Vector2(1388.0, 528.0), "使用次数：", 24, UiTheme.TEXT_GOLD)
	var uses: int = int(skill.get("uses", -1))
	var uses_text: String = "%d / %d" % [uses, int(skill.get("max_uses", 0))] if uses >= 0 else "？ / %d" % int(skill.get("max_uses", 0))
	UiTheme.draw_text_right(ci, 1650.0, 526.0, uses_text, 22, UiTheme.TEXT, true)
	ci.draw_line(Vector2(748.0, 540.0), Vector2(1661.0, 540.0), _rgb(232, 230, 206), 1.0, false)
	var desc: Array = skill.get("desc", [])
	for i: int in range(mini(2, desc.size())):
		UiTheme.draw_text(ci, Vector2(757.0, 583.0 + 35.0 * float(i)), str(desc[i]), 22, UiTheme.TEXT)
	_draw_source_tag(ci, 1705.0, 640.0, str(skill.get("source", "")))

	# Skill-level box below the tab column (A @ 4:30: "技能等级 ： I").
	var lv: Rect2 = SKILL_LEVEL_RECT
	_draw_box(ci, lv, Color(0.0, 0.0, 0.0, 0.0), _rgb(96, 96, 98), 2, 2, 2, 2, 10, 10, 10, 10)
	_draw_hgradient(ci, lv.grow(-2.0), _rgb(78, 78, 78), _rgb(40, 39, 41))
	UiTheme.draw_text(ci, Vector2(lv.position.x + 21.0, lv.position.y + 46.0), "技能等级：", 18, UiTheme.TEXT_GOLD)
	UiTheme.draw_text_right(ci, lv.end.x - 22.0, lv.position.y + 46.0, UiCatalog.skill_level_text(), 22, UiTheme.TEXT)


# ---------------------------------------------------------------- growth

func _strip_color(id: String) -> Color:
	match id:
		"red":
			return Color(0.36, 0.09, 0.13, 1.0)
		"purple":
			return Color(0.30, 0.10, 0.32, 1.0)
		"olive":
			return Color(0.32, 0.29, 0.10, 1.0)
		"blue":
			return Color(0.10, 0.16, 0.36, 1.0)
		"green":
			return Color(0.14, 0.44, 0.22, 1.0)
	return Color(0.20, 0.17, 0.19, 1.0)


func _growth_counter_index(crystals: Array, id: String) -> int:
	for i: int in range(crystals.size()):
		if str(crystals[i].get("id", "")) == id:
			return i
	return -1


## Horizontal band with several colour stops; stops is an Array of [x, Color] pairs. The band is
## clipped to x_min .. x_max.
static func _draw_hband(ci: CanvasItem, y: float, h: float, stops: Array, x_min: float = -100000.0, x_max: float = 100000.0) -> void:
	for i: int in range(stops.size() - 1):
		var xa: float = maxf(float(stops[i][0]), x_min)
		var xb: float = minf(float(stops[i + 1][0]), x_max)
		if xb <= xa:
			continue
		_draw_hgradient(ci, Rect2(xa, y, xb - xa, h), stops[i][1], stops[i + 1][1])


## Vertical band with several colour stops; stops is an Array of [y, Color] pairs.
static func _draw_vband(ci: CanvasItem, x: float, w: float, stops: Array) -> void:
	for i: int in range(stops.size() - 1):
		var ya: float = float(stops[i][0])
		var yb: float = float(stops[i + 1][0])
		if yb <= ya:
			continue
		_draw_vgradient(ci, Rect2(x, ya, w, yb - ya), stops[i][1], stops[i + 1][1])


## Shifts a list of [offset, Color] stops to absolute x positions.
static func _offset_stops(x: float, stops: Array) -> Array:
	var out: Array = []
	for s: Array in stops:
		out.append([x + float(s[0]), s[1]])
	return out


## Cost-band gradient of a growth node, stops relative to the node's left edge (A @ 4:36). The five
## measured bands are the band colours of 幸运 / 攻击 / 精力 / 防御 / 魔力; any other id falls back to the
## flat strip colour.
func _strip_stops(id: String) -> Array:
	match id:
		"steel":
			return [[0.0, _rgb(79, 110, 127)], [7.0, _rgb(79, 110, 127)], [14.0, _rgb(78, 106, 119)], [38.0, _rgb(66, 89, 108)], [73.0, _rgb(65, 69, 88)], [88.0, _rgb(60, 63, 84)], [158.0, _rgb(61, 61, 61)], [176.0, _rgb(60, 56, 56)], [183.0, _rgb(60, 56, 56)]]
		"purple":
			return [[0.0, _rgb(33, 24, 52)], [14.0, _rgb(37, 22, 49)], [38.0, _rgb(28, 16, 38)], [73.0, _rgb(30, 9, 34)], [88.0, _rgb(28, 5, 31)], [158.0, _rgb(30, 3, 19)], [183.0, _rgb(26, 2, 19)]]
		"olive":
			return [[0.0, _rgb(39, 48, 36)], [14.0, _rgb(38, 47, 35)], [38.0, _rgb(33, 43, 26)], [73.0, _rgb(31, 37, 19)], [88.0, _rgb(30, 32, 15)], [158.0, _rgb(27, 32, 13)], [183.0, _rgb(29, 29, 13)]]
		"blue":
			return [[0.0, _rgb(14, 31, 50)], [14.0, _rgb(16, 25, 49)], [38.0, _rgb(7, 24, 43)], [73.0, _rgb(10, 18, 43)], [88.0, _rgb(7, 13, 38)], [158.0, _rgb(5, 15, 26)], [183.0, _rgb(11, 12, 24)]]
		"green":
			return [[0.0, _rgb(49, 126, 83)], [14.0, _rgb(48, 117, 78)], [38.0, _rgb(33, 110, 65)], [73.0, _rgb(28, 96, 49)], [88.0, _rgb(28, 86, 45)], [158.0, _rgb(30, 79, 25)], [183.0, _rgb(28, 80, 23)]]
	var flat: Color = _strip_color(id)
	return [[0.0, flat], [183.0, flat]]


## Bright frame of a growth node (A @ 4:36): 1 px, brightest in the middle of each side and fading
## towards the corners. The stops are measured on the trunk node; the corner rounding is approximate.
## Frame of a bright growth node (A @ 4:36): the sixteen measured ring lines between the four
## corner tables. The straight parts run x+6 .. x+177 horizontally and fy+5 .. fy+73 vertically; the
## corner tables take TL (x-3, fy-3), TR (right-5, fy-3), BL (x-3, bottom-4) and BR (right-5, bottom-4).
## The horizontal lines are remapped for nodes narrower than the 184 px trunk node.
static func _draw_growth_node_frame(ci: CanvasItem, x: float, fy: float, w: float, h: float) -> void:
	var right: float = x + w - 1.0
	var bottom: float = fy + h - 1.0
	var s: Dictionary = _growth_frame_stops()
	var c: Dictionary = _growth_frame_corners()
	var scale: float = (w - 12.0) / 172.0
	var h_end: float = w - 6.0
	var top_keys: Array = ["t3", "t2", "t1", "t"]
	var bottom_keys: Array = ["b3", "b2", "b1", "b"]
	var left_keys: Array = ["l3", "l2", "l1", "l"]
	var right_keys: Array = ["r3", "r2", "r1", "r"]
	for i: int in range(4):
		_draw_stops(ci, true, x, fy - 3.0 + float(i), 1.0, _remap_hstops(s[top_keys[i]], scale), 6.0, h_end)
		_draw_stops(ci, true, x, bottom + 3.0 - float(i), 1.0, _remap_hstops(s[bottom_keys[i]], scale), 6.0, h_end)
		_draw_stops(ci, false, fy, x - 3.0 + float(i), 1.0, s[left_keys[i]], 5.0, h - 5.0)
		_draw_stops(ci, false, fy, right + 3.0 - float(i), 1.0, s[right_keys[i]], 5.0, h - 5.0)
	_draw_px_table(ci, Vector2(x - 3.0, fy - 3.0), c["tl"])
	_draw_px_table(ci, Vector2(right - 5.0, fy - 3.0), c["tr"])
	_draw_px_table(ci, Vector2(x - 3.0, bottom - 4.0), c["bl"])
	_draw_px_table(ci, Vector2(right - 5.0, bottom - 4.0), c["br"])


## Component-wise scale of a colour, clamped to 0 .. 1.
static func _scaled(c: Color, r: float, g: float, b: float) -> Color:
	return Color(clampf(c.r * r, 0.0, 1.0), clampf(c.g * g, 0.0, 1.0), clampf(c.b * b, 0.0, 1.0), 1.0)


## Cost-band stops of a growth node with the measured end caps (A @ 4:36): x+2 = band * (0.44, 0.39,
## 0.42), x+3 = band * (1.18, 0.92, 0.87), right-2 = band * (0.83, 0.77, 0.82) and right-1 = band *
## (0.20, 0.11, 0.0); the plain band colour runs from x+4 to right-3.
func _band_stops(id: String, w: float) -> Array:
	var stops: Array = _strip_stops(id)
	var out: Array = []
	var last: float = w - 2.0
	for s: Array in stops:
		var off: float = float(s[0])
		if off > 4.0 and off < last - 2.0:
			out.append(s)
	out.append([2.0, _scaled(_stops_color(stops, 2.0), 0.44, 0.39, 0.42)])
	out.append([3.0, _scaled(_stops_color(stops, 3.0), 1.18, 0.92, 0.87)])
	out.append([4.0, _stops_color(stops, 4.0)])
	out.append([last - 2.0, _stops_color(stops, last - 2.0)])
	out.append([last - 1.0, _scaled(_stops_color(stops, last - 1.0), 0.83, 0.77, 0.82)])
	out.append([last, _scaled(_stops_color(stops, last), 0.20, 0.11, 0.0)])
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return out


## Dark seams left and right of a node's icon box (A @ 4:36); the offsets are relative to the node's
## row y and run from the black row above the box to the black row below it.
static func _draw_icon_seams(ci: CanvasItem, x: float, y: float) -> void:
	_draw_stops(ci, false, y, x + 12.0, 1.0, _parse_stops("6:000200 7:151a0f 8:12170d 9:1a1f15 10:141911 11:12170f 18:111709 28:12170f 38:11140b 42:12150c 50:13160d 57:0c1107 58:0c1107 59:151a10 60:10150b 61:12170d 62:10190d 63:030c00 64:000512"), 6.0, 65.0)
	_draw_stops(ci, false, y, x + 75.0, 1.0, _parse_stops("6:070100 7:120c00 8:151000 9:151000 11:151002 30:110d00 58:0a0a00 59:141400 60:141000 61:120e00 62:191400 63:080300 64:07050f"), 6.0, 65.0)


## Cost of a growth node (A @ 4:36): white digits, each centred in a 7 px box 15 px apart with the
## last box at right-41 .. right-34, and a magenta (110, 45, 70) 1 px outline 2 px right and 1 px below.
static func _draw_node_cost(ci: CanvasItem, right: float, fy: float, text: String) -> void:
	var font: Font = UiTheme.sans_font()
	for i: int in range(text.length()):
		var ch: String = text.substr(text.length() - 1 - i, 1)
		var tx: float = right - 41.0 - 15.0 * float(i) + (7.0 - UiTheme.text_width(ch, 12, true)) * 0.5
		ci.draw_string_outline(font, Vector2(tx + 2.0, fy + 71.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, 1, _rgb(110, 45, 70))
		ci.draw_string(font, Vector2(tx, fy + 70.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(1.0, 1.0, 1.0, 1.0))


## One growth-tree node (A @ 4:36). The frame is lifted 2 px above the row origin and is 79 px high;
## bright nodes carry the measured ring frame, dim nodes a 2 px grey box. The cost band keeps its
## measured colour on dim nodes, so it is redrawn outside the icon box after the dimming mask.
func _draw_growth_node(ci: CanvasItem, x: float, y: float, w: float, node: Dictionary, is_trunk: bool, bright: bool) -> void:
	var fy: float = y - 2.0
	var h: float = GROWTH_NODE_SIZE.y
	var right: float = x + w - 1.0
	var bottom: float = fy + h - 1.0
	# Interior: black, a dark column just inside the left frame, the dark row at fy+2, the fy+3 row and
	# then the background gradient (A @ 4:36).
	ci.draw_rect(Rect2(x + 1.0, fy + 1.0, w - 2.0, h - 2.0), Color(0.0, 0.0, 0.0, 1.0), true)
	ci.draw_rect(Rect2(x + 2.0, fy + 2.0, 1.0, h - 3.0), _rgb(6, 17, 28), true)
	_draw_stops(ci, true, x, fy + 2.0, 1.0, _parse_stops("6:0e2538 7:12293c 8:12293d 9:12293d 10:12293a 11:12293a 12:112937 13:102836 14:0e2733 32:051c2d 73:001221 128:000114 173:030007 183:030007"), 3.0, w - 2.0)
	_draw_stops(ci, true, x, fy + 3.0, 1.0, _parse_stops("6:435a6d 7:485f72 8:435a6e 14:3d5662 22:374f60 32:314859 42:2b4253 52:243948 62:1c3442 72:162b3a 82:112839 92:0f222e 102:0d202e 112:0c1927 122:0d1426 132:080c1f 142:030619 152:060312 162:07030e 172:08040c 177:08040c"), 3.0, w - 2.0)
	_draw_stops(ci, true, x, fy + 4.0, h - 5.0, _parse_stops("6:395d77 7:3d617b 8:395e76 9:395e76 10:3a5f75 11:3a5f75 12:395e72 13:385d71 14:365c6b 32:2d4d65 73:132d43 99:0c2032 139:04041a 171:080311 183:080311"), 3.0, w - 2.0)
	# The background darkens towards the bottom of the node.
	_draw_vgradient(ci, Rect2(x + 3.0, fy + 4.0, w - 5.0, h - 5.0), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.26))
	# Cost band (A @ 4:36): bright nodes show ten rows, dim nodes nine (their fy+61 row is dark).
	var band: Array = _band_stops(str(node.get("strip", "dark")), w)
	var band_y: float = fy + 61.0 if bright else fy + 62.0
	var band_h: float = 10.0 if bright else 9.0
	_draw_stops(ci, true, x, band_y, band_h, band, 2.0, w - 1.0)
	# Icon box: x+13 .. x+74, y+7 .. y+63 (A @ 4:36). Black rows above and below, a dark seam on each
	# side, six horizontal lines and three vertical ones.
	var ib := Rect2(x + 13.0, y + 7.0, 62.0, 57.0)
	ci.draw_rect(Rect2(ib.position.x, ib.position.y - 1.0, ib.size.x, 1.0), Color(0.0, 0.0, 0.0, 1.0), true)
	ci.draw_rect(Rect2(ib.position.x, ib.end.y, ib.size.x, 1.0), Color(0.0, 0.0, 0.0, 1.0), true)
	_draw_icon_seams(ci, x, y)
	_draw_vgradient(ci, Rect2(ib.position.x + 1.0, ib.position.y + 3.0, 59.0, 51.0), _rgb(17, 20, 46), _rgb(14, 18, 40))
	var icon_lines: Array = [
		[0.0, _rgb(191, 192, 170), _rgb(188, 189, 167), _rgb(203, 199, 173)],
		[1.0, _rgb(122, 123, 105), _rgb(104, 105, 87), _rgb(104, 102, 95)],
		[2.0, _rgb(38, 37, 36), _rgb(38, 37, 36), _rgb(38, 37, 36)],
		[54.0, _rgb(88, 83, 73), _rgb(75, 70, 60), _rgb(65, 66, 78)],
		[55.0, _rgb(182, 187, 166), _rgb(183, 188, 167), _rgb(188, 183, 144)],
		[56.0, _rgb(91, 96, 75), _rgb(87, 92, 71), _rgb(103, 100, 58)],
	]
	for ln: Array in icon_lines:
		var ly: float = ib.position.y + float(ln[0])
		ci.draw_rect(Rect2(ib.position.x + 1.0, ly, 1.0, 1.0), ln[1], true)
		ci.draw_rect(Rect2(ib.position.x + 2.0, ly, 1.0, 1.0), ln[2], true)
		ci.draw_rect(Rect2(ib.position.x + 3.0, ly, 57.0, 1.0), ln[3], true)
	_draw_stops(ci, false, ib.position.y, ib.position.x, 1.0, _parse_stops("0:babfb4 1:cfd4ca 2:bec3b9 4:b4b9b1 6:aeb3ab 20:adb2a8 46:acafa6 52:aaafa5 54:b9beb4 55:b7c0b4 56:565f53"), 0.0, 57.0)
	_draw_stops(ci, false, ib.position.y, ib.end.x - 2.0, 1.0, _parse_stops("0:dcdbc6 1:9e9f98 2:7e7f78 6:7d7d85 12:83838c 26:85858d 36:82848a 40:85858c 46:83838a 52:7f7f7d 54:9e9a98 55:d3d1b4 56:656346"), 0.0, 57.0)
	_draw_stops(ci, false, ib.position.y, ib.end.x - 1.0, 1.0, _parse_stops("0:969072 1:9c9783 2:9a9581 4:908b7d 8:928d79 12:8e8a73 16:88886d 22:8d8d72 24:88886d 28:8a886b 32:89866d 36:8b876e 40:89856c 44:8a836b 48:88856c 50:85816a 52:84846a 54:9c9886 55:96917d 56:3c3723"), 0.0, 57.0)
	_draw_glyph(ci, Rect2(x + 14.0, fy, 57.0, 57.0), str(node.get("icon", "")))
	UiTheme.draw_text_center(ci, x + 39.0, fy + 58.0, str(node.get("name", "")), 14, UiTheme.TEXT)
	if is_trunk:
		UiTheme.draw_text_center(ci, x + 92.7, fy + 44.4, "+", 42, UiTheme.CREAM, true)
		UiTheme.draw_text(ci, Vector2(x + 123.0, fy + 53.0), str(int(node.get("plus", 0))), 48, Color(1.0, 1.0, 1.0, 1.0), true)
	if not bright:
		# Dim nodes (攻击 / 精力 / 防御 in A @ 4:36): everything but the cost band is darkened; the reason
		# is unverified.
		ci.draw_rect(Rect2(x + 1.0, fy + 1.0, w - 2.0, h - 2.0), Color(0.02, 0.02, 0.04, 0.60), true)
		_draw_stops(ci, true, x, band_y, band_h, band, 2.0, 12.0)
		_draw_stops(ci, true, x, band_y, band_h, band, 75.0, w - 1.0)
		_draw_stops(ci, true, x, fy + 67.0, 4.0, band, 13.0, 75.0)
		_draw_icon_seams(ci, x, y)
	_draw_node_cost(ci, right, fy, str(int(node.get("cost", 0))))
	if bright:
		_draw_growth_node_frame(ci, x, fy, w, h)
	else:
		ci.draw_rect(Rect2(x, fy, w, 2.0), _rgb(44, 45, 48), true)
		ci.draw_rect(Rect2(x, bottom - 1.0, w, 2.0), _rgb(44, 45, 48), true)
		ci.draw_rect(Rect2(x, fy + 2.0, 2.0, h - 4.0), _rgb(44, 45, 48), true)
		ci.draw_rect(Rect2(right - 2.0, fy + 2.0, 2.0, h - 4.0), _rgb(44, 45, 48), true)



## Warm-white halo around the selected card (A @ 4:36): the alpha fades outwards over six rows
## above (the dark-gold ring takes the next three), twelve below, nine columns left and ten right;
## the outer 4 px of each side are scaled by 0.2, the next 4 px by 0.5 and the next 4 px by 0.85.
static func _draw_card_glow(ci: CanvasItem, bx: float, by: float) -> void:
	var warm := Color(1.0, 245.0 / 255.0, 150.0 / 255.0, 1.0)
	var top: Array = [[-11.0, 0.022], [-10.0, 0.035], [-9.0, 0.054], [-8.0, 0.077], [-7.0, 0.11], [-6.0, 0.14], [-5.0, 0.18], [-4.0, 0.25]]
	var bottom: Array = [[150.0, 0.197], [151.0, 0.165], [152.0, 0.149], [153.0, 0.112], [154.0, 0.090], [155.0, 0.072], [156.0, 0.048], [157.0, 0.037], [158.0, 0.030], [159.0, 0.015], [160.0, 0.011], [161.0, 0.004]]
	var left: Array = [[-10.0, 0.02], [-9.0, 0.02], [-8.0, 0.04], [-7.0, 0.06], [-6.0, 0.12], [-5.0, 0.14], [-4.0, 0.18], [-3.0, 0.30], [-2.0, 0.22], [-1.0, 0.44]]
	var right: Array = [[187.0, 0.183], [188.0, 0.156], [189.0, 0.143], [190.0, 0.111], [191.0, 0.087], [192.0, 0.063], [193.0, 0.043], [194.0, 0.030], [195.0, 0.021], [196.0, 0.006]]
	var h_zones: Array = [[-8.0, 4.0, 0.2], [-4.0, 4.0, 0.5], [0.0, 4.0, 0.85], [4.0, 178.0, 1.0], [182.0, 4.0, 0.85], [186.0, 4.0, 0.5], [190.0, 7.0, 0.2]]
	var v_zones: Array = [[-11.0, 4.0, 0.2], [-7.0, 4.0, 0.5], [-3.0, 4.0, 0.85], [1.0, 146.0, 1.0], [147.0, 4.0, 0.85], [151.0, 4.0, 0.5], [155.0, 7.0, 0.2]]
	for z: Array in h_zones:
		var k: float = float(z[2])
		var t: Array = []
		var b: Array = []
		for s: Array in top:
			t.append([by + float(s[0]), Color(warm.r, warm.g, warm.b, float(s[1]) * k)])
		for s: Array in bottom:
			b.append([by + float(s[0]), Color(warm.r, warm.g, warm.b, float(s[1]) * k)])
		_draw_vband(ci, bx + float(z[0]), float(z[1]), t)
		_draw_vband(ci, bx + float(z[0]), float(z[1]), b)
	for z: Array in v_zones:
		var k: float = float(z[2])
		var l: Array = []
		var rr: Array = []
		for s: Array in left:
			l.append([bx + float(s[0]), Color(warm.r, warm.g, warm.b, float(s[1]) * k)])
		for s: Array in right:
			rr.append([bx + float(s[0]), Color(warm.r, warm.g, warm.b, float(s[1]) * k)])
		_draw_hband(ci, by + float(z[0]), float(z[1]), l)
		_draw_hband(ci, by + float(z[0]), float(z[1]), rr)


## Rail between the selected card and its node (A @ 4:36): ten rows that are brightest in the
## middle, fading in over the 8 px next to the card and out over the 4 px next to the node.
static func _draw_growth_connector(ci: CanvasItem, x0: float, y0: float, x1: float) -> void:
	var rows: Array = [_rgb(58, 56, 45), _rgb(85, 81, 65), _rgb(101, 97, 82), _rgb(104, 98, 84), _rgb(104, 98, 84), _rgb(104, 98, 84), _rgb(104, 98, 84), _rgb(99, 94, 80), _rgb(87, 82, 68), _rgb(58, 56, 45)]
	var profile: Array = [[0.0, 0.09], [1.0, 0.69], [2.0, 0.87], [3.0, 0.87], [4.0, 0.93], [8.0, 1.0], [20.0, 1.08], [22.0, 1.08], [23.0, 0.55], [24.0, 0.27], [25.0, 0.22]]
	for i: int in range(rows.size()):
		var c: Color = rows[i]
		var stops: Array = []
		for p: Array in profile:
			stops.append([float(p[0]), _scaled(c, float(p[1]), float(p[1]), float(p[1]))])
		stops.append([26.0, c])
		_draw_stops(ci, true, x0, y0 + float(i), 1.0, stops, 0.0, maxf(x1 - x0, 26.0))


## Large card of the selected growth node (A @ 4:36); every offset is relative to big.position. The
## corner ornaments at the top right and the bottom left are not reproduced.
func _draw_growth_card(ci: CanvasItem, big: Rect2, node: Dictionary) -> void:
	var bx: float = big.position.x
	var by: float = big.position.y
	var crystal: String = str(node.get("crystal", "grey"))
	# Outer dark edge.
	ci.draw_rect(Rect2(bx - 1.0, by - 1.0, 188.0, 1.0), _rgb(4, 2, 0), true)
	ci.draw_rect(Rect2(bx - 1.0, by, 1.0, 149.0), _rgb(8, 7, 0), true)
	ci.draw_rect(Rect2(bx + 186.0, by, 1.0, 149.0), _rgb(5, 4, 0), true)
	_draw_stops(ci, true, bx, by + 149.0, 1.0, _parse_stops("15:2b291c 180:16150d 185:100a00"), -1.0, 187.0)
	# Dark-gold ring.
	ci.draw_rect(Rect2(bx, by, 1.0, 149.0), _rgb(72, 70, 52), true)
	_draw_stops(ci, true, bx, by - 4.0, 1.0, _parse_stops("0:343233 4:444345 12:4d4c46 40:4e4d47 60:484942 92:454541 112:43423c 132:3e403c 148:3e3d34 168:41423b 176:3e3f38 184:2f3029"), -2.0, 187.0)
	_draw_stops(ci, true, bx, by - 3.0, 1.0, _parse_stops("0:333132 4:3f3e40 8:444347 12:494842 36:4b4a44 52:474841 76:46473e 88:43443d 100:41403a 116:403e3b 132:383a36 148:3b3a31 160:44433b 168:373831 180:2e2f28 184:292a23"), -2.0, 187.0)
	_draw_stops(ci, true, bx, by - 2.0, 1.0, _parse_stops("0:45443c 4:5d5d59 8:5e5c5b 16:5a574f 36:59534d 56:55524b 64:514e47 80:504d45 96:4f4c44 112:4c4b42 132:4a4943 148:4a4644 160:4b4a42 168:4f4f3f 176:56564a 180:645e54 184:484339"), -2.0, 187.0)
	_draw_stops(ci, false, by, bx + 185.0, 1.0, _parse_stops("2:42461f 17:403a11 32:3f380d 62:3b3507 77:3a3308 92:3c3101 122:3c2d00 137:362c00"), 0.0, 149.0)
	_draw_stops(ci, true, bx, by + 148.0, 1.0, _parse_stops("0:312b21 15:767467 30:7d7769 45:7f806e 60:6e695b 75:6a685b 90:666153 105:635d4f 120:5f5a4c 135:5a5547 150:575246 165:555344 180:4e4d45"), 0.0, 186.0)
	# Bright frame, 2 px.
	_draw_stops(ci, true, bx, by, 1.0, _parse_stops("1:f1f1e3 4:e1e5c9 15:e5e8c9 30:e4e7c8 45:e4e5c5 60:e3e5c1 75:dfe1b9 90:dcdfb4 105:dadabd 120:d8d9a9 135:d3d7a2 150:d2d2a0 165:d9d4a2 180:d9d8ab 183:d4d3a8 184:d4d4a7"), 1.0, 185.0)
	_draw_stops(ci, true, bx, by + 1.0, 1.0, _parse_stops("4:fbffe3 15:feffe2 30:feffe2 45:ffffe0 60:ffffdd 75:feffd8 90:feffd6 105:ffffd2 120:ffffd1 135:fcffcb 150:fdfdcb 165:e3deac 180:ecebbe 183:e8e8bb 184:e8e8bb"), 1.0, 185.0)
	_draw_stops(ci, true, bx, by + 147.0, 1.0, _parse_stops("15:ffffe4 30:fffcdf 45:fefcdb 60:fdfcd9 75:fdfcd9 90:fdfcd5 105:f9fbd3 120:fbfad3 135:faf9d2 150:f8f7d0 165:f6f6cc 180:eef4c0"), 1.0, 185.0)
	_draw_stops(ci, false, by, bx + 1.0, 1.0, _parse_stops("2:fbfcea 17:fffcee 32:fdfeea 92:f7f8e6 107:f8f3e1 122:f6f2e0 137:f0ecd8"), 0.0, 148.0)
	_draw_stops(ci, false, by, bx + 2.0, 1.0, _parse_stops("2:f7f9e0 17:fcfadd 32:f8fadf 92:f7f4d5 107:faefcf 122:ffebcd 137:efedca"), 0.0, 148.0)
	_draw_stops(ci, false, by, bx + 183.0, 1.0, _parse_stops("2:ced0b4 17:e0dcc5 32:dfdfc5 62:dcdcc2 77:d9d9bf 92:d9d5bb 137:d5d1b7"), 0.0, 148.0)
	_draw_stops(ci, false, by, bx + 184.0, 1.0, _parse_stops("2:dee2bb 17:e3ddb4 32:e5deb3 62:e1dbad 77:dfd8ad 92:dfd4a4 137:dcd29c"), 0.0, 148.0)
	# Inner dark-gold ring.
	_draw_stops(ci, false, by, bx + 3.0, 1.0, _parse_stops("2:7d7f66 17:565437 32:54563b 92:524f30 107:574c2c 122:604a2c 137:42401d"), 0.0, 148.0)
	_draw_stops(ci, true, bx, by + 2.0, 1.0, _parse_stops("4:5d5c54 13:535440 130:2a2e1f 160:26231d 167:28250c 170:262212 180:1a1b07 182:616347"), 3.0, 184.0)
	_draw_stops(ci, false, by, bx + 182.0, 1.0, _parse_stops("2:3d3a21 136:302c12"), 0.0, 148.0)
	_draw_stops(ci, true, bx, by + 146.0, 1.0, _parse_stops("4:232102 24:2f2c0f 28:403d1e 40:474526 60:363512 80:2e2d0a 100:232500 120:1e1d00 140:161500 160:0f0e00 180:070d00"), 3.0, 184.0)
	# Black gap, then the separable interior gradient colour(x, y) = H(x) * V(y).
	ci.draw_rect(Rect2(bx + 4.0, by + 3.0, 178.0, 143.0), Color(0.0, 0.0, 0.0, 1.0), true)
	_draw_stops(ci, true, bx, by + 7.0, 136.0, _parse_stops("8:16160a 10:1c1b1a 30:1f1e23 50:21222a 70:21262e 90:1e202c 110:191b23 130:16171b 150:131312 170:100f10 177:0c0c0c"), 8.0, 178.0)
	_draw_vband(ci, bx + 8.0, 170.0, [
		[by + 7.0, Color(0.0, 0.0, 0.0, 0.0)], [by + 32.0, Color(0.0, 0.0, 0.0, 0.0)], [by + 72.0, Color(0.0, 0.0, 0.0, 0.10)],
		[by + 92.0, Color(0.0, 0.0, 0.0, 0.22)], [by + 130.0, Color(0.0, 0.0, 0.0, 0.38)], [by + 141.0, Color(0.0, 0.0, 0.0, 0.50)],
		[by + 142.0, Color(0.0, 0.0, 0.0, 0.50)],
	])
	# Inner frame lines.
	_draw_stops(ci, false, by, bx + 6.0, 1.0, _parse_stops("6:e3e4d0 132:c4bfb1"), 4.0, 142.0)
	_draw_stops(ci, false, by, bx + 7.0, 1.0, _parse_stops("4:a5a590 141:969687"), 4.0, 142.0)
	_draw_stops(ci, true, bx, by + 4.0, 1.0, _parse_stops("6:787a5e 7:a5a58c 157:828255"), 6.0, 162.0)
	_draw_stops(ci, true, bx, by + 5.0, 1.0, _parse_stops("6:e5e7cb 10:d8d9c3 130:c0be9b 157:dddead 161:676546"), 6.0, 162.0)
	_draw_stops(ci, false, by, bx + 178.0, 1.0, _parse_stops("12:908b77 136:807c62"), 6.0, 144.0)
	_draw_stops(ci, false, by, bx + 179.0, 1.0, _parse_stops("6:afaa91 143:afaa91"), 6.0, 144.0)
	_draw_stops(ci, true, bx, by + 143.0, 1.0, _parse_stops("24:6e6959 25:ffffef 26:fdfad9 28:f6f5ca 30:fffdd8 32:ebe8cb 34:e4e1c4 36:f4f2d1 38:f5f3d6 40:e3e0c7 43:e2e1cc 49:e2e2ca 50:e1e3ca 54:e1e0cb 58:e0dfcc 63:dfdecb 65:deddcc 68:e0dcca 71:dfdbc9 76:ddd9c7 83:d9d9c1 85:d8d8c0 89:d7d7bf 91:d3d3bb 94:d4d4bc 99:d1d1b9 101:d2d2ba 103:d3d3bb 104:d4d4bc 107:d2d2ba 108:d1d1b9 112:d0d0b8 115:d0cdb6 117:cfccb5 119:cecbb4 120:cdcab3 122:ccc9b2 129:cbc8b1 131:cdc6ae 132:ccc5ad 135:cbc4ac 139:c8c1a9 143:c9c2aa 147:c5c3a6 150:c4c2a5 153:c3c1a4 155:c2c0a3 161:c1bfa2 163:c1bea1 165:c1be9f 167:c3bd9f 171:bcb69a 172:c0ba9e 173:c0ba9a 174:bfb999 175:b9b48e 176:b8b38d 178:e6e0b7 179:c0ba91"), 24.0, 180.0)
	# Shadow rows around the divider (A @ 4:36): a warm dark row at y+84, the grey upper edge at
	# y+85 and a black row at y+87. They run over the inner frame lines, which stop at the divider.
	_draw_stops(ci, true, bx, by + 84.0, 1.0, _parse_stops("4:050200 8:160a10 12:261a16 20:181d13 28:14170f 40:1b1811 52:18170e 64:19180f 80:1a1913 96:171713 108:16150f 120:120f08 132:150f08 140:100b01 152:0f0d02 160:0c0a00 168:090b00 176:0a0a0a 180:040000"), 4.0, 183.0)
	_draw_stops(ci, true, bx, by + 85.0, 1.0, _parse_stops("4:020000 8:1f1319 12:241814 20:84897f 28:80857b 40:89867f 52:7e7d74 64:8a8980 76:7e7d75 88:807f79 100:7c7b75 112:81807a 124:79766e 136:7a746d 148:79776c 160:6f6d60 168:737564 172:0c0b05 176:0a0a0a 180:040000"), 4.0, 183.0)
	_draw_stops(ci, true, bx, by + 87.0, 1.0, _parse_stops("4:000101 8:09140d 12:1a1217 20:120e0f 24:090800 28:030500 36:060400 180:060400"), 4.0, 183.0)
	# Divider row at y+86, measured pixel by pixel (A @ 4:36).
	_draw_px_table(ci, Vector2(bx + 4.0, by + 86.0), _px_table("000000 000202 e5d3c1 b7a593 0f1a13 0f1a13 1b1217 1c1318 1d151a 1e161b 64625f f7f5f2 f7b1bd b46e7a ffbac3 ffc6cf ffd6ce ffd3cb e2e5ce e5e8d1 e5e4d1 e2e1ce e1e3d2 e4e6d5 e0e2d1 dfe1d0 e6ddd0 e5dccf dce1ce dce1ce e5ddcc e5ddcc e3dfcd e2decc e0dcca dedac8 dcd8c8 dbd7c7 dbd7c7 dbd7c7 dad6c6 dcd8c8 dddccb deddcc ddd9c9 dbd7c7 dcd7c9 ded9cb dbd9cc dad8cb dad8cb d9d7ca d9d7ca dad8cb dad8cb dad8cb d3d1c4 d3d1c4 d2d0c3 d1cfc2 d1cfc2 d2d0c3 d3d1c4 d3d1c4 d2d0c3 d2d0c3 d2d0c3 d3d1c4 d3d1c4 d4d2c5 d4d2c7 d5d3c8 d6d4c9 d5d3c8 d3d1c6 d1cfc4 ceccc1 cccabf cac7bf c9c6be cac6b6 cbc7b7 ccc8b8 cdc9b9 cdccbb cecdbc cfcebd d0cfbe cbc9ba cbc9ba cac8b9 c8c6b7 c7c5b6 c7c5b6 c8c8b8 cacaba c9c7b8 c9c7b8 c8c6b7 c8c6b7 c8c6b7 c8c6b7 c9c7b8 c9c7b8 c5c3b4 c4c2b3 c3c1b2 c3c1b2 c4c2b3 c4c2b3 c3c1b2 c2c0b1 c9c4b4 c9c4b4 c9c4b2 c9c4b2 c8c3b1 c8c3b1 c8c3b1 c8c3b1 c6c1af c6c1af c6c1af c6c1af c6c1ad c6c1ad c6c1ad c6c1ad c3bba8 c3bba8 c4bca9 c4bca9 c5bdaa c6beab c6beab c6beab c7c0aa c7c0aa c8c1ab c8c1ab c8c1ab c8c1ab c9c2ac c9c2ac c0bca5 bfbba4 bfbba4 bebaa3 bebaa3 bdb9a2 bdb9a2 bdb9a2 bcb89f bdb9a0 bebaa1 c0bca3 c2bea5 c3bfa6 c4c0a7 c5c1a8 c4c4ac bfbfa7 cbcbb3 bebea6 c5c6b2 c7c8b4 020400 0d0f02 0b0a02 0c0b03 0a0c0c 070909 080a0a 040606 868269 b5b198 040000 040000 343118"))
	# Cost band y+104 .. y+125 (A @ 4:36): the rows take the colours measured at x = bx + 100 and the
	# ends are the measured caps; other crystals use their flat strip colour.
	var band_rows: Array = ["2a0e18", "3b1f29", "4b1423", "4b1423", "4e1726", "4d1625", "4c1524", "4d1625", "4f1827", "501928", "501928", "4f1827", "4d1625", "4e1726", "4e1726", "4e1726", "4d1625", "4d1625", "4c1524", "4b1423", "382129", "250e16"]
	var cap_rows: Array = ["150000", "311213", "3e0309", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "41080b", "2a1003", "170000"]
	var flat: Color = _strip_color(crystal)
	for i: int in range(band_rows.size()):
		var ry: float = by + 104.0 + float(i)
		if crystal != "red":
			ci.draw_rect(Rect2(bx + 4.0, ry, 180.0, 1.0), flat, true)
			continue
		ci.draw_rect(Rect2(bx + 4.0, ry, 2.0, 1.0), Color.html(cap_rows[i]), true)
		ci.draw_rect(Rect2(bx + 6.0, ry, 1.0, 1.0), _rgb(218, 157, 146), true)
		ci.draw_rect(Rect2(bx + 7.0, ry, 1.0, 1.0), _rgb(179, 118, 107), true)
		ci.draw_rect(Rect2(bx + 8.0, ry, 170.0, 1.0), Color.html(band_rows[i]), true)
		ci.draw_rect(Rect2(bx + 178.0, ry, 1.0, 1.0), _rgb(155, 97, 81), true)
		ci.draw_rect(Rect2(bx + 179.0, ry, 1.0, 1.0), _rgb(194, 136, 120), true)
		ci.draw_rect(Rect2(bx + 180.0, ry, 2.0, 1.0), _rgb(65, 10, 2), true)
		ci.draw_rect(Rect2(bx + 182.0, ry, 1.0, 1.0), _rgb(91, 44, 24), true)
	# Icon box x+14 .. x+75, y+18 .. y+74 (A @ 4:36): the interior is the card's own gradient.
	_draw_stops(ci, true, bx, by + 18.0, 1.0, _parse_stops("14:bcc099 20:c5c39e 40:cac4a4 60:d0c2a5 70:d5cfb3 74:dad7bd"), 14.0, 75.0)
	_draw_stops(ci, true, bx, by + 19.0, 1.0, _parse_stops("14:bcc099 20:c5c39e 40:cac4a4 60:d0c2a5 70:d5cfb3 74:dad7bd"), 14.0, 75.0)
	_draw_stops(ci, false, by, bx + 14.0, 1.0, _parse_stops("18:bcc099 19:cdd1aa 20:c3c2ad 22:b6b799 36:b1b09b 54:aca79b 71:aaaa92"), 18.0, 75.0)
	_draw_stops(ci, false, by, bx + 75.0, 1.0, _parse_stops("18:97947a 20:97968e 30:8f8d82 40:898a78 60:828677"), 18.0, 75.0)
	_draw_stops(ci, true, bx, by + 72.0, 1.0, _parse_stops("15:5d5c39 20:49422c 40:4a462f 50:4b442e 60:4f4830 68:4e4b2e 72:424429 73:4b4d32 74:a4a281"), 15.0, 75.0)
	_draw_stops(ci, true, bx, by + 73.0, 1.0, _parse_stops("15:b3b28f 20:b7b09a 30:bbb7a0 40:bab7a0 50:bdb6a0 60:bdb9a0 68:c4c1a7 72:b5b79c 73:d0cead"), 15.0, 75.0)
	_draw_stops(ci, true, bx, by + 74.0, 1.0, _parse_stops("14:5c553f 20:625d51 40:5e5e50 60:645e52 68:646352 72:5a5b51 73:62605f 74:6a6a5c"), 14.0, 75.0)
	_draw_glyph(ci, Rect2(bx + 22.0, by + 26.0, 45.0, 41.0), str(node.get("icon", "")))
	UiTheme.draw_text_center(ci, bx + 41.0, by + 66.0, str(node.get("name", "")), 16, UiTheme.TEXT)
	# Plus and value (A @ 4:36): the value is white with a yellow shadow 3 px below it.
	UiTheme.draw_text_center(ci, bx + 94.0, by + 59.0, "+", 42, _rgb(240, 229, 167), true)
	var value: String = str(int(node.get("plus", 0)))
	UiTheme.draw_text(ci, Vector2(bx + 127.0, by + 67.0), value, 48, _rgb(243, 250, 142), true)
	UiTheme.draw_text(ci, Vector2(bx + 127.0, by + 64.0), value, 48, Color(1.0, 1.0, 1.0, 1.0), true)
	UiTheme.draw_text_right(ci, big.end.x - 36.0, by + 120.0, str(int(node.get("cost", 0))), 22, UiTheme.TEXT, true)


## Line in the crystal colour from the counter's crystal to the card's crystal (A @ 4:36).
static func _draw_card_link(ci: CanvasItem, big: Rect2, crystal: String, from: Vector2) -> void:
	# Measured along the line over the dark tree area (A @ 4:36): about (167, 31, 63) there and
	# lighter where it crosses the divider, so it is drawn slightly translucent.
	var col: Color = Color(190.0 / 255.0, 33.0 / 255.0, 68.0 / 255.0, 0.85) if crystal == "red" else Color(UiTheme.crystal_color(crystal), 0.95)
	ci.draw_line(from + Vector2(0.2, 0.0), Vector2(big.position.x + 45.2, big.position.y + 112.5), col, 2.8, true)


## Crystal on the selected card (A @ 4:36): five measured polygons for the red crystal, tinted from
## the catalogue colour for the others.
static func _draw_card_crystal(ci: CanvasItem, big: Rect2, crystal: String) -> void:
	var ox: float = big.position.x
	var oy: float = big.position.y
	var outline := _rgb(186, 46, 67)
	var body := _rgb(255, 214, 216)
	var core := _rgb(255, 246, 240)
	var facet := _rgb(198, 116, 124)
	var band := _rgb(243, 134, 149)
	if crystal != "red":
		var base: Color = UiTheme.crystal_color(crystal)
		outline = base
		body = base.lightened(0.75)
		core = base.lightened(0.92)
		facet = base.lightened(0.30)
		band = base.lightened(0.50)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(ox + 41.0, oy + 92.0), Vector2(ox + 52.0, oy + 92.0), Vector2(ox + 66.0, oy + 106.0), Vector2(ox + 66.0, oy + 120.0), Vector2(ox + 46.0, oy + 132.0), Vector2(ox + 39.0, oy + 132.0), Vector2(ox + 26.0, oy + 122.0), Vector2(ox + 26.0, oy + 112.0), Vector2(ox + 29.0, oy + 101.0), Vector2(ox + 28.0, oy + 98.0)]), outline)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(ox + 42.0, oy + 95.0), Vector2(ox + 51.0, oy + 95.0), Vector2(ox + 63.0, oy + 107.0), Vector2(ox + 63.0, oy + 119.0), Vector2(ox + 45.0, oy + 129.0), Vector2(ox + 40.0, oy + 129.0), Vector2(ox + 29.0, oy + 120.0), Vector2(ox + 29.0, oy + 112.0), Vector2(ox + 31.0, oy + 100.0)]), body)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(ox + 50.0, oy + 102.0), Vector2(ox + 62.0, oy + 106.0), Vector2(ox + 62.0, oy + 120.0), Vector2(ox + 53.0, oy + 123.0), Vector2(ox + 42.0, oy + 118.0), Vector2(ox + 42.0, oy + 110.0), Vector2(ox + 48.0, oy + 105.0)]), facet)
	ci.draw_rect(Rect2(ox + 42.0, oy + 110.0, 14.0, 9.0), band, true)
	ci.draw_rect(Rect2(ox + 38.0, oy + 104.0, 4.0, 21.0), core, true)


func _draw_growth_page(ci: CanvasItem) -> void:
	var crystals: Array = UiCatalog.growth_crystals()
	var nodes: Array = UiCatalog.growth_nodes()
	var legend: Array = UiCatalog.growth_legend()
	var sel: int = clampi(_cursor[TAB_GROWTH], 0, nodes.size() - 1)

	# Left side panel below the map (A @ 4:36). This page has no tab column. The fill is nearly black and
	# lightens slightly towards the bottom; the side rules fade in under the map and the bottom rule is dim.
	var side_x: float = GROWTH_SIDE_PANEL_RECT.position.x
	var side_w: float = GROWTH_SIDE_PANEL_RECT.size.x
	_draw_vgradient(ci, Rect2(side_x, 494.0, side_w, 16.0), Color(0.0, 0.0, 0.0, 1.0), _rgb(13, 13, 11))
	_draw_vgradient(ci, Rect2(side_x, 510.0, side_w, 342.0), _rgb(10, 10, 10), _rgb(14, 14, 14))
	_draw_vgradient(ci, Rect2(side_x, 507.0, 1.0, 346.0), _rgb(34, 34, 34), _rgb(76, 76, 76))
	_draw_vgradient(ci, Rect2(side_x + side_w - 1.0, 507.0, 1.0, 347.0), _rgb(61, 61, 61), _rgb(93, 91, 92))
	ci.draw_rect(Rect2(side_x + 1.0, 852.0, side_w - 2.0, 1.0), _rgb(50, 50, 49), true)
	# Map box: x 70..499, y 184..493. The fill brightens towards the bottom right (the map image itself is
	# not available); 2 px top, left and right edges and a 1 px bottom edge.
	var map: Rect2 = GROWTH_MAP_RECT
	_draw_gradient(ci, map, _rgb(15, 15, 11), _rgb(44, 43, 37), _rgb(60, 59, 51), _rgb(29, 29, 25))
	ci.draw_rect(Rect2(map.position.x, map.position.y, map.size.x, 2.0), _rgb(178, 178, 176), true)
	ci.draw_rect(Rect2(map.position.x, 492.0, map.size.x, 1.0), _rgb(159, 154, 144), true)
	ci.draw_rect(Rect2(map.position.x, map.position.y, 1.0, map.size.y), _rgb(108, 108, 106), true)
	ci.draw_rect(Rect2(map.position.x + 1.0, map.position.y, 1.0, map.size.y), _rgb(192, 192, 190), true)
	ci.draw_rect(Rect2(map.end.x - 2.0, map.position.y, 2.0, map.size.y), _rgb(220, 220, 216), true)
	ci.draw_circle(map.position + Vector2(214.0, 155.0), 4.0, Color(0.95, 0.90, 0.20, 1.0))

	var dot_colors: Array[Color] = [
		Color(0.95, 0.90, 0.20, 1.0), Color(0.60, 0.60, 0.62, 1.0), Color(0.45, 0.85, 0.45, 1.0), Color(0.85, 0.20, 0.22, 1.0),
	]
	for i: int in range(legend.size()):
		var r := Rect2(GROWTH_LEGEND_RECT.position.x, GROWTH_LEGEND_FIRST_Y + GROWTH_LEGEND_PITCH * float(i), GROWTH_LEGEND_RECT.size.x, GROWTH_LEGEND_RECT.size.y)
		_draw_box(ci, r, _rgb(5, 8, 24), _rgb(100, 95, 75), 1, 1, 2, 2, 11, 11, 11, 11)
		if i < dot_colors.size():
			ci.draw_circle(Vector2(r.position.x + 37.5, r.position.y + 19.0), 9.0, dot_colors[i])
		else:
			_draw_glyph(ci, Rect2(r.position.x + 23.5, r.position.y + 6.5, 26.0, 23.0), "chest")
		UiTheme.draw_text(ci, Vector2(r.position.x + 65.0, r.position.y + 24.5), str(legend[i]), 16, UiTheme.TEXT)

	var convert: Rect2 = GROWTH_CONVERT_RECT
	_draw_box(ci, convert, _rgb(22, 25, 52), _rgb(213, 205, 165), 1, 1, 1, 1, 10, 10, 10, 10)
	UiTheme.draw_letter_badge(ci, convert.position + Vector2(45.0, 23.5), 13.0, "Y", Color(0.10, 0.10, 0.13, 1.0))
	UiTheme.draw_text(ci, convert.position + Vector2(63.0, 33.0), "：转换力量晶体", 22, UiTheme.TEXT)

	for i: int in range(crystals.size()):
		var cx: float = GROWTH_COUNTER_X[i % 3]
		var cy: float = GROWTH_COUNTER_Y[floori(float(i) / 3.0)]
		var c: Dictionary = crystals[i]
		# Rounded box x cx+1 .. cx+375, y cy+1 .. cy+53; the bottom rule is dimmer than the other three.
		var r := Rect2(cx + 1.0, cy + 1.0, GROWTH_COUNTER_SIZE.x - 1.0, GROWTH_COUNTER_SIZE.y - 1.0)
		_draw_box(ci, r, _rgb(5, 5, 23), _rgb(131, 127, 109), 1, 1, 1, 1, 11, 11, 11, 11)
		# A dim line under the top rule and a six px fade above the bottom rule (A @ 4:36).
		ci.draw_rect(Rect2(r.position.x + 8.0, r.position.y + 1.0, r.size.x - 16.0, 1.0), _rgb(43, 40, 45), true)
		_draw_vgradient(ci, Rect2(r.position.x + 8.0, r.end.y - 7.0, r.size.x - 16.0, 6.0), _rgb(3, 7, 26), _rgb(21, 21, 39))
		ci.draw_rect(Rect2(r.position.x + 8.0, r.end.y - 1.0, r.size.x - 16.0, 1.0), _rgb(104, 103, 97), true)
		UiTheme.draw_crystal(ci, Vector2(cx + 75.0, cy + 25.0), 20.0, UiTheme.crystal_color(str(c.get("id", ""))))
		UiTheme.draw_text(ci, Vector2(cx + 112.0, cy + 36.5), "x", 25, UiTheme.TEXT, true)
		UiTheme.draw_text(ci, Vector2(cx + 148.0, cy + 32.5), str(int(c.get("count", 0))), 21, UiTheme.TEXT, true)

	# Band under the counters (A @ 4:36): three black lines, a bright rule and a four px fade below it.
	ci.draw_rect(Rect2(523.0, GROWTH_DIVIDER_Y - 3.0, 1291.0, 3.0), Color(0.0, 0.0, 0.0, 1.0), true)
	# The five rows under the rule fade from left to right (A @ 4:36: x 600 -> x 1800).
	_draw_stops(ci, true, 0.0, GROWTH_DIVIDER_Y, 1.0, _parse_stops("523:57564e 535:615e57 540:74756e 1000:73746d 1100:6e6c69 1700:6a6760 1800:625f57 1814:5b5c53"), 523.0, 1814.0)
	_draw_stops(ci, true, 0.0, GROWTH_DIVIDER_Y + 1.0, 1.0, _parse_stops("523:46453c 535:4a473f 540:565652 550:5d5c5e 600:5d5e60 1000:575753 1400:504e4b 1800:4c473d 1814:4d4e45"), 523.0, 1814.0)
	_draw_stops(ci, true, 0.0, GROWTH_DIVIDER_Y + 2.0, 1.0, _parse_stops("523:3a3930 535:45423a 540:545450 600:545557 1000:545450 1400:474542 1800:484339 1814:393a31"), 523.0, 1814.0)
	_draw_stops(ci, true, 0.0, GROWTH_DIVIDER_Y + 3.0, 1.0, _parse_stops("523:28271f 535:313131 540:41434c 600:40464e 1000:3f3f49 1400:323239 1800:373331 1814:28292b"), 523.0, 1814.0)
	_draw_stops(ci, true, 0.0, GROWTH_DIVIDER_Y + 4.0, 1.0, _parse_stops("523:1e1d15 535:2a2a2a 540:3a3c45 600:373d45 1000:373741 1400:2b2b32 1800:2d2927 1814:222325"), 523.0, 1814.0)
	# Left edge of the tree area: a black strip with a soft inner edge.
	ci.draw_rect(Rect2(523.0, 216.0, 9.0, 529.0), Color(0.0, 0.0, 0.0, 1.0), true)
	_draw_hgradient(ci, Rect2(532.0, 216.0, 8.0, 529.0), Color(0.0, 0.0, 0.0, 1.0), Color(0.0, 0.0, 0.0, 0.0))
	# Trunk rail: 10 px, from the band down to the bottom of the last node row.
	var rail_bottom: float = GROWTH_NODE_FIRST_Y + GROWTH_NODE_PITCH * 4.0 + GROWTH_NODE_SIZE.y - 2.0
	ci.draw_rect(Rect2(GROWTH_TREE_X - GROWTH_RAIL_WIDTH * 0.5, 216.0, GROWTH_RAIL_WIDTH, rail_bottom - 216.0), GROWTH_RAIL_COLOR, true)

	# Selected node: the large card sits to the left of the trunk at the selected node's row (A @ 4:36).
	var sel_node: Dictionary = nodes[sel]
	var sel_y: float = GROWTH_NODE_FIRST_Y + GROWTH_NODE_PITCH * float(int(sel_node.get("row", 0)))
	var big := Rect2(GROWTH_SELECTED_X, sel_y - 10.0, GROWTH_SELECTED_SIZE.x, GROWTH_SELECTED_SIZE.y)
	var crystal: String = str(sel_node.get("crystal", "grey"))
	var sel_x: float = GROWTH_NODE_X if str(sel_node.get("col", "trunk")) == "trunk" else GROWTH_BRANCH_X
	_draw_card_glow(ci, big.position.x, big.position.y)
	# The connector runs at the row's centre (A @ 4:36: y 515..524) and passes under the trunk node.
	_draw_growth_connector(ci, big.end.x, sel_y + 37.0, minf(sel_x - 1.0, GROWTH_TREE_X - 5.0))

	for i: int in range(nodes.size()):
		var node: Dictionary = nodes[i]
		var y: float = GROWTH_NODE_FIRST_Y + GROWTH_NODE_PITCH * float(int(node.get("row", 0)))
		var is_trunk: bool = str(node.get("col", "trunk")) == "trunk"
		var x: float = GROWTH_NODE_X if is_trunk else GROWTH_BRANCH_X
		var w: float = GROWTH_NODE_SIZE.x if is_trunk else GROWTH_BRANCH_SIZE.x
		var bright: bool = str(node.get("state", "bright")) == "bright"
		_draw_growth_node(ci, x, y, w, node, is_trunk, bright)

		var side_strip: String = str(node.get("side", ""))
		if side_strip != "":
			var side := Rect2(GROWTH_SIDE_X, y, 185.0, 75.0)
			ci.draw_rect(Rect2(x + w, y + 37.0, side.position.x - (x + w), GROWTH_RAIL_WIDTH), GROWTH_RAIL_COLOR, true)
			var tag := Rect2(side.position.x, y, 82.0, 75.0)
			ci.draw_rect(tag, Color(0.09, 0.10, 0.14, 0.97), true)
			ci.draw_rect(tag, Color(0.30, 0.31, 0.36, 1.0), false, 1.0)
			ci.draw_circle(tag.get_center() + Vector2(0.0, -12.0), 16.0, Color(0.30, 0.30, 0.26, 1.0))
			UiTheme.draw_text_center(ci, tag.get_center().x, tag.end.y - 10.0, "新技能", 16, Color(0.55, 0.56, 0.60, 1.0))
			var icon_rect := Rect2(side.position.x + 92.0, y + 10.0, 82.0, 58.0)
			ci.draw_rect(icon_rect, Color(0.03, 0.03, 0.05, 1.0), true)
			ci.draw_rect(icon_rect, Color(0.30, 0.31, 0.36, 1.0), false, 1.0)
			ci.draw_circle(icon_rect.get_center(), 12.0, Color(0.45, 0.16, 0.14, 1.0))
			ci.draw_rect(Rect2(side.position.x, y + 62.0, side.size.x, 13.0), _strip_color(side_strip), true)
			UiTheme.draw_text_right(ci, side.end.x - 27.0, y + 73.0, "10", 12, Color(0.85, 0.85, 0.85, 1.0), true)
		elif not is_trunk:
			ci.draw_rect(Rect2(GROWTH_SIDE_X + 185.0, y + 37.0, x - (GROWTH_SIDE_X + 185.0), GROWTH_RAIL_WIDTH), GROWTH_RAIL_COLOR, true)

	_draw_growth_card(ci, big, sel_node)
	UiTheme.draw_hand_cursor(ci, Vector2(big.position.x + 14.0, big.position.y + 44.0))
	if crystal != "grey":
		# A @ 4:36 / 4:43.5: a line in the crystal colour runs from its counter to the card's crystal,
		# over the hand cursor.
		var counter_index: int = _growth_counter_index(crystals, crystal)
		if counter_index >= 0:
			var link_from := Vector2(GROWTH_COUNTER_X[counter_index % 3] + 75.0, GROWTH_COUNTER_Y[floori(float(counter_index) / 3.0)] + 25.0)
			_draw_card_link(ci, big, crystal, link_from)
		_draw_card_crystal(ci, big, crystal)

	# Description panel (A @ 4:36): a six px fade above a bright rule at y 751, then plain black down to
	# y 813. There is no side or bottom border.
	ci.draw_rect(Rect2(523.0, 745.0, 1291.0, 1.0), _rgb(13, 13, 20), true)
	ci.draw_rect(Rect2(523.0, 746.0, 1291.0, 1.0), _rgb(17, 16, 18), true)
	ci.draw_rect(Rect2(523.0, 747.0, 1291.0, 1.0), _rgb(35, 34, 36), true)
	ci.draw_rect(Rect2(523.0, 748.0, 1291.0, 1.0), _rgb(51, 50, 48), true)
	ci.draw_rect(Rect2(523.0, 749.0, 1291.0, 1.0), _rgb(73, 72, 68), true)
	ci.draw_rect(Rect2(523.0, 750.0, 1291.0, 1.0), _rgb(62, 59, 48), true)
	ci.draw_rect(Rect2(523.0, 751.0, 1291.0, 1.0), _rgb(126, 123, 107), true)
	ci.draw_rect(GROWTH_DESC_RECT, Color(0.0, 0.0, 0.0, 1.0), true)
	UiTheme.draw_text(ci, Vector2(561.0, 789.0), str(sel_node.get("desc", "")), 24, UiTheme.TEXT)


# ---------------------------------------------------------------- karon

func _draw_karon_cost(ci: CanvasItem, x: float, cy: float, count: int, lit: int = -1) -> void:
	var on: int = count if lit < 0 else lit
	for k: int in range(count):
		var cx: float = x + KARON_CRYSTAL_PITCH * float(k) + 5.5
		var w: float = 5.5
		var h: float = 13.0
		var bright: bool = k < on
		# Grey halo, dark outline, then the two faces (B @ 1:55).
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(cx, cy - h - 5.0), Vector2(cx + w + 4.0, cy - 8.5), Vector2(cx + w + 4.0, cy + 8.5),
			Vector2(cx, cy + h + 5.0), Vector2(cx - w - 4.0, cy + 8.5), Vector2(cx - w - 4.0, cy - 8.5),
		]), _rgb(75, 83, 105, 0.70))
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(cx, cy - h - 1.0), Vector2(cx + w + 1.0, cy - 7.5), Vector2(cx + w + 1.0, cy + 7.5),
			Vector2(cx, cy + h + 1.0), Vector2(cx - w - 1.0, cy + 7.5), Vector2(cx - w - 1.0, cy - 7.5),
		]), Color(0.02, 0.05, 0.02, 1.0))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - h), Vector2(cx, cy + h), Vector2(cx - w, cy + 7.0), Vector2(cx - w, cy - 7.0)]), _rgb(117, 249, 40) if bright else _rgb(126, 124, 108))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - h), Vector2(cx + w, cy - 7.0), Vector2(cx + w, cy + 7.0), Vector2(cx, cy + h)]), _rgb(0, 89, 0) if bright else _rgb(35, 33, 18))


func _draw_karon_page(ci: CanvasItem) -> void:
	var forms: Array = UiCatalog.karon_forms()
	_form_index = clampi(_form_index, 0, forms.size() - 1)
	var form: Dictionary = forms[_form_index]
	var area: int = _sub[TAB_KARON]
	var idx: int = _cursor[TAB_KARON]

	# Header band: black, with a grey top edge and a brighter bottom edge.
	ci.draw_rect(KARON_HEADER_RECT, Color(0.0, 0.0, 0.0, WINDOW_ALPHA), true)
	ci.draw_rect(Rect2(KARON_HEADER_RECT.position.x, 69.0, KARON_HEADER_RECT.size.x, 1.0), _rgb(127, 128, 130), true)
	ci.draw_rect(Rect2(KARON_HEADER_RECT.position.x, 125.0, KARON_HEADER_RECT.size.x, 2.0), _rgb(71, 69, 56), true)
	ci.draw_rect(Rect2(KARON_HEADER_RECT.position.x, 127.0, KARON_HEADER_RECT.size.x, 1.0), _rgb(145, 144, 125), true)
	ci.draw_rect(Rect2(KARON_HEADER_RECT.position.x, 128.0, KARON_HEADER_RECT.size.x, 4.0), _rgb(103, 104, 95, 0.70), true)
	for i: int in range(forms.size()):
		var r := Rect2(KARON_TAB_FIRST_X + KARON_TAB_PITCH * float(i), KARON_TAB_Y, KARON_TAB_SIZE.x, KARON_TAB_SIZE.y)
		var is_form: bool = (i == _form_index)
		var is_cur: bool = (area == 0 and idx == i)
		_draw_box(ci, r, _rgb(17, 28, 57) if is_form else _rgb(8, 8, 8), _rgb(110, 116, 132) if is_form else _rgb(96, 93, 80), 2, 0, 2, 2, 8, 8, 0, 0)
		_draw_glyph(ci, r.grow(-11.0), KARON_FORM_GLYPHS[i])
		if is_cur:
			UiTheme.draw_hand_cursor(ci, r.position + KARON_TAB_CURSOR)

	# Title: form icon on a short rule, name, and a divider below.
	ci.draw_line(Vector2(1244.0, KARON_TITLE_LINE_Y), Vector2(1350.0, KARON_TITLE_LINE_Y), _rgb(105, 102, 97), 1.0, false)
	_draw_glyph(ci, KARON_TITLE_ICON_RECT, KARON_FORM_GLYPHS[_form_index])
	UiTheme.draw_text(ci, Vector2(KARON_TITLE_NAME_X, 106.0), str(form.get("name", "")), 22, UiTheme.TEXT)
	ci.draw_line(Vector2(1260.0, KARON_TITLE_DIVIDER_Y), Vector2(1703.0, KARON_TITLE_DIVIDER_Y), _rgb(68, 67, 69), 1.0, false)

	var desc_text: String = "使用左右键可在魔法页面翻页。"
	if area != 0:
		var names: Array = form["left"] if area == 1 else form["right"]
		var row_name: String = str(names[idx])
		var desc_map: Dictionary = form.get("desc", {})
		if row_name != "" and desc_map.has(row_name):
			var lines: Array = desc_map[row_name]
			desc_text = str(lines[0]) if lines.size() > 0 else ""
			if lines.size() > 1:
				desc_text += "\n" + str(lines[1])
		elif row_name != "":
			desc_text = "（说明文字未采集）"
		else:
			desc_text = ""

	for col: int in range(2):
		var names: Array = form["left"] if col == 0 else form["right"]
		var costs: Array = form["left_cost"] if col == 0 else form["right_cost"]
		var states: Array = form.get("left_state", []) if col == 0 else form.get("right_state", [])
		for row: int in range(KARON_ROWS):
			var r := Rect2(KARON_COL_X[col], KARON_ROW_FIRST_Y + ceilf(KARON_ROW_PITCH * float(row)), KARON_ROW_SIZE.x, KARON_ROW_SIZE.y)
			var is_cur: bool = (area == col + 1 and idx == row)
			var label: String = str(names[row])
			if label == "":
				var empty := Rect2(r.position + KARON_EMPTY_OFFSET, Vector2(r.size.x, r.size.y - 1.0))
				_draw_box(ci, empty, _rgb(2, 4, 13), _rgb(66, 62, 56), 1, 1, 1, 1, 8, 8, 8, 8)
				continue
			ci.draw_rect(r.grow(3.0), Color(0.0, 0.0, 0.0, 1.0), true)
			_draw_box(ci, r, _rgb(9, 12, 42) if is_cur else _rgb(5, 8, 32), _rgb(252, 252, 246) if is_cur else _rgb(226, 218, 181), 1, 1, 1, 1, 8, 8, 8, 8)
			# The bottom 12 px of a row is a little lighter than the rest.
			_draw_vgradient(ci, Rect2(r.position.x + 8.0, r.end.y - 13.0, r.size.x - 16.0, 12.0), Color(1.0, 1.0, 1.0, 0.0), _rgb(41, 45, 98, 0.85) if is_cur else _rgb(24, 29, 60, 0.85))
			UiTheme.draw_text(ci, Vector2(r.position.x + 18.0, r.position.y + 37.0), label, 22, UiTheme.TEXT)
			var st: String = str(states[row]) if row < states.size() else "on"
			var cost: int = int(costs[row])
			_draw_karon_cost(ci, r.end.x + KARON_CRYSTAL_OFFSET_X, r.get_center().y, cost, cost if st != "off" else 0)
			if is_cur:
				UiTheme.draw_hand_cursor(ci, r.position + KARON_ROW_CURSOR)

	_draw_box(ci, KARON_CUSTOM_RECT, _rgb(14, 14, 20), _rgb(66, 64, 70), 1, 1, 1, 1, 6, 6, 6, 6)
	UiTheme.draw_text_center(ci, 585.0, 641.0, "自定义套装", 21, _rgb(110, 108, 120))
	# Slot area (B @ 1:55): black fill; a 1 px grey outer box whose top rule starts at x 666; a dim line
	# above a bright bottom rule; and an inner frame inset 5 px whose bottom line is the brightest.
	ci.draw_rect(Rect2(KARON_SLOT_RECT.position, Vector2(KARON_SLOT_RECT.size.x, 82.0)), Color(0.0, 0.0, 0.0, 1.0), true)
	ci.draw_rect(Rect2(665.0, 595.0, 1.0, 82.0), _rgb(82, 83, 84), true)
	ci.draw_rect(Rect2(1434.0, 595.0, 1.0, 82.0), _rgb(82, 83, 84), true)
	ci.draw_rect(Rect2(666.0, 595.0, 769.0, 1.0), _rgb(71, 71, 71), true)
	ci.draw_rect(Rect2(666.0, 674.0, 768.0, 1.0), _rgb(50, 50, 48), true)
	ci.draw_rect(Rect2(665.0, 675.0, 770.0, 1.0), _rgb(185, 185, 183), true)
	ci.draw_rect(Rect2(670.0, 600.0, 760.0, 1.0), _rgb(44, 44, 44), true)
	ci.draw_rect(Rect2(670.0, 600.0, 1.0, 71.0), _rgb(44, 44, 44), true)
	ci.draw_rect(Rect2(1429.0, 600.0, 1.0, 71.0), _rgb(44, 44, 44), true)
	ci.draw_rect(Rect2(670.0, 670.0, 760.0, 1.0), _rgb(111, 111, 111), true)
	for k: int in range(KARON_CUSTOM_SLOT_COUNT):
		var slot := Rect2(KARON_SLOT_FIRST_X + KARON_SLOT_PITCH * float(k), 609.0, KARON_SLOT_SIZE.x, KARON_SLOT_SIZE.y)
		# Stone pedestal stand-in for the equipped-skill icon (no artwork was captured). The reference
		# shows the icon itself with no bright outline, so the stand-in has no border either.
		_draw_box(ci, slot, _rgb(52, 49, 44), _rgb(52, 49, 44), 0, 0, 0, 0, 6, 6, 6, 6)
		ci.draw_rect(Rect2(slot.position.x + 10.0, slot.position.y + 8.0, slot.size.x - 20.0, 12.0), _rgb(70, 66, 58), true)
		ci.draw_rect(Rect2(slot.position.x + 16.0, slot.end.y - 16.0, slot.size.x - 32.0, 8.0), _rgb(36, 34, 30), true)
	_draw_karon_cost(ci, KARON_CUSTOM_CRYSTAL_X, 635.0, KARON_CUSTOM_CRYSTAL_COUNT, KARON_CUSTOM_CRYSTAL_LIT)
	UiTheme.draw_letter_badge(ci, KARON_RECOVER_BADGE, 11.0, "Y", _rgb(40, 40, 44))
	UiTheme.draw_text(ci, KARON_RECOVER_BADGE + Vector2(17.0, 7.0), "：全部回收", 20, _rgb(120, 120, 122))

	_draw_detail_panel(ci, KARON_DETAIL_RECT)
	var lines: PackedStringArray = desc_text.split("\n")
	for i: int in range(mini(2, lines.size())):
		UiTheme.draw_text(ci, Vector2(576.0, 781.0 + 41.0 * float(i)), lines[i], 22, UiTheme.TEXT)
	_draw_source_tag(ci, 1700.0, 866.0, str(form.get("source", "")))


# ---------------------------------------------------------------- status

func _draw_status_gem(ci: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var r := Rect2(center - Vector2(size, size) * 0.5, Vector2(size, size))
	UiTheme.draw_panel(ci, r, color, color.lightened(0.45), 2, 6)
	ci.draw_colored_polygon(PackedVector2Array([
		r.position + Vector2(4.0, 4.0), r.position + Vector2(r.size.x * 0.55, 4.0), r.position + Vector2(r.size.x * 0.30, r.size.y * 0.45),
	]), Color(1.0, 1.0, 1.0, 0.30))


func _draw_status_page(ci: CanvasItem) -> void:
	var rows: Array = UiCatalog.status_rows()
	var stats: Array = UiCatalog.status_stats()
	var sel: int = clampi(_cursor[TAB_STATUS], 0, rows.size() - 1)

	UiTheme.draw_panel(ci, STATUS_TOP_RECT, Color(0.0, 0.0, 0.0, 0.97), Color(0.30, 0.30, 0.33, 1.0), 1)
	UiTheme.draw_crystal(ci, Vector2(662.0, 113.0), 16.0, UiTheme.CRYSTAL_BLUE)
	UiTheme.draw_text(ci, Vector2(686.0, 122.0), "x", 20, UiTheme.TEXT)
	UiTheme.draw_text(ci, Vector2(708.0, 130.0), "0", 44, UiTheme.TEXT, true)
	UiTheme.draw_letter_badge(ci, Vector2(862.0, 116.0), 14.0, "A", Color(0.10, 0.10, 0.13, 1.0))
	UiTheme.draw_text(ci, Vector2(886.0, 124.0), "：改变显示方式", 22, UiTheme.TEXT_DIM)

	for i: int in range(rows.size()):
		var y: float = STATUS_ROW_FIRST_Y + STATUS_ROW_PITCH * float(i)
		var row: Dictionary = rows[i]
		var is_sel: bool = (i == sel)
		ci.draw_rect(Rect2(STATUS_ROW_LEFT, y, STATUS_ROW_RIGHT - STATUS_ROW_LEFT, STATUS_ROW_HEIGHT), Color(0.06, 0.08, 0.16, 0.90), true)
		ci.draw_line(Vector2(STATUS_ROW_LEFT, y + 1.0), Vector2(STATUS_ROW_RIGHT, y + 1.0), Color(0.30, 0.36, 0.52, 0.90), 2.0)
		var icon_rect := Rect2(STATUS_ICON_X, y, STATUS_ICON_SIZE.x, STATUS_ICON_SIZE.y)
		ci.draw_rect(icon_rect, Color(0.04, 0.04, 0.06, 1.0), true)
		ci.draw_rect(icon_rect, UiTheme.CREAM if is_sel else Color(0.55, 0.55, 0.58, 1.0), false, 2.0 if is_sel else 1.0)
		_draw_glyph(ci, Rect2(icon_rect.position + Vector2(15.0, 3.0), Vector2(32.0, 32.0)), str(row.get("icon", "")))
		UiTheme.draw_text_center(ci, icon_rect.get_center().x, icon_rect.end.y - 5.0, str(row.get("name", "")), 14, UiTheme.TEXT)

		# Three digit cells: blank leading digits are drawn as dark squares (B @ 2:03.5).
		var points: String = str(int(row.get("points", 0)))
		var lead: int = maxi(0, 3 - points.length())
		for k: int in range(3):
			var cell_x: float = STATUS_DIGIT_X + STATUS_DIGIT_PITCH * float(k)
			if k < lead:
				ci.draw_rect(Rect2(cell_x, y + 14.0, 20.0, 22.0), Color(0.10, 0.10, 0.12, 1.0), true)
			else:
				UiTheme.draw_text_center(ci, cell_x + 10.0, y + 36.0, points.substr(k - lead, 1), 28, Color(0.95, 0.85, 0.25, 1.0), true)

		var pips: int = int(row.get("pips", 0))
		for k: int in range(5):
			var c := Vector2(STATUS_GEM_X + STATUS_GEM_PITCH * float(k) + 20.0, y + 25.0)
			if k < pips:
				_draw_status_gem(ci, c, 36.0, UiTheme.CRYSTAL_BLUE)
			else:
				_draw_status_gem(ci, c, 36.0, Color(0.12, 0.13, 0.18, 1.0))
		if is_sel:
			UiTheme.draw_hand_cursor(ci, Vector2(STATUS_ROW_LEFT, y + 27.0))

	UiTheme.draw_text(ci, STATUS_DESC_POS, str(rows[sel].get("desc", "")), 22, UiTheme.TEXT)
	ci.draw_line(Vector2(WINDOW_RECT.position.x + 8.0, STATUS_DIVIDER_Y), Vector2(STATUS_ROW_RIGHT, STATUS_DIVIDER_Y), Color(0.45, 0.45, 0.48, 1.0), 2.0)

	for i: int in range(stats.size()):
		var col: int = floori(float(i) / 3.0)
		var line: int = i % 3
		var by: float = STATUS_STAT_FIRST_Y + STATUS_STAT_PITCH * float(line)
		var icon_x: float = STATUS_STAT_ICON_X[col]
		var icon_box := Rect2(icon_x, by - 24.0, 33.0, 33.0)
		ci.draw_rect(icon_box, Color(0.04, 0.04, 0.06, 1.0), true)
		ci.draw_rect(icon_box, UiTheme.CREAM, false, 1.0)
		_draw_glyph(ci, icon_box.grow(-5.0), STATUS_STAT_ICONS[i])
		UiTheme.draw_text(ci, Vector2(icon_x + 67.0, by), str(stats[i][0]) + "：", 22, UiTheme.TEXT)
		UiTheme.draw_text_right(ci, STATUS_STAT_VALUE_RIGHT[col], by, str(int(stats[i][1])), 24, UiTheme.TEXT, true)


# ---------------------------------------------------------------- settings

## Volume bar (B @ 2:07.5): white top line, black gap, track, black gap, grey bottom line.
func _draw_settings_bar(ci: CanvasItem, r: Rect2, ratio: float) -> void:
	ci.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), _rgb(229, 229, 229), true)
	ci.draw_rect(Rect2(r.position.x, r.position.y + 2.0, r.size.x, 2.0), Color(0.0, 0.0, 0.0, 1.0), true)
	var track := Rect2(r.position.x + 4.0, r.position.y + 4.0, r.size.x - 8.0, 13.0)
	ci.draw_rect(track, _rgb(52, 49, 42), true)
	ci.draw_rect(Rect2(track.position, Vector2(track.size.x * clampf(ratio, 0.0, 1.0), track.size.y)), _rgb(210, 197, 130), true)
	ci.draw_rect(Rect2(r.position.x, r.position.y + 17.0, r.size.x, 3.0), Color(0.0, 0.0, 0.0, 1.0), true)
	ci.draw_rect(Rect2(r.position.x, r.position.y + 20.0, r.size.x, 2.0), _rgb(179, 176, 171), true)


func _draw_settings_page(ci: CanvasItem) -> void:
	var rows: Array = UiCatalog.settings_rows()
	var sel: int = clampi(_cursor[TAB_SETTINGS], 0, rows.size() - 1)

	# Title sits above the window frame.
	UiTheme.draw_dpad_icon(ci, SETTINGS_TITLE_ICON_A, 10.0, "all")
	UiTheme.draw_text_center(ci, SETTINGS_TITLE_SLASH_X, SETTINGS_TITLE_TEXT.y, "/", 22, UiTheme.TEXT)
	UiTheme.draw_dpad_icon(ci, SETTINGS_TITLE_ICON_B, 10.0, "all")
	UiTheme.draw_text(ci, SETTINGS_TITLE_TEXT, "修改设定", 23, UiTheme.TEXT)

	for i: int in range(rows.size()):
		var row: Dictionary = rows[i]
		var y: float = SETTINGS_ROW_FIRST_Y + SETTINGS_ROW_PITCH * float(i)
		if bool(row.get("gap", false)):
			y += SETTINGS_ROW_PITCH
		var is_sel: bool = (i == sel)
		if is_sel:
			# Highlight band with a bright line 30 px below the row top (only under the selected row).
			var band := Rect2(SETTINGS_SELECT_RECT.position.x, y, SETTINGS_SELECT_RECT.size.x, SETTINGS_SELECT_RECT.size.y)
			_draw_hgradient(ci, band, _rgb(60, 66, 78), _rgb(53, 57, 65))
			ci.draw_line(Vector2(band.position.x, y + 30.0), Vector2(band.end.x, y + 30.0), _rgb(233, 229, 203), 1.0, false)
		UiTheme.draw_text(ci, Vector2(SETTINGS_LABEL_X, y + SETTINGS_BASELINE), str(row.get("label", "")), 22, UiTheme.TEXT)
		var value: String = str(row.get("value", ""))
		if row.has("bar"):
			UiTheme.draw_text_right(ci, SETTINGS_NUMBER_RIGHT, y + SETTINGS_BASELINE, value, 22, UiTheme.TEXT)
			_draw_settings_bar(ci, Rect2(SETTINGS_BAR_RECT.position.x, y + SETTINGS_BAR_RECT.position.y, SETTINGS_BAR_RECT.size.x, SETTINGS_BAR_RECT.size.y), float(row["bar"]))
		elif value != "":
			var col: Color = Color(0.80, 0.90, 0.45, 1.0) if bool(row.get("green", false)) else UiTheme.TEXT
			if is_sel and bool(row.get("choice", false)):
				# Selected choice row: dark triangles at both ends of the value area, value centred.
				var ly: float = y + SETTINGS_ARROW_LEFT_TIP.y
				var ry: float = y + SETTINGS_ARROW_RIGHT_TIP.y
				ci.draw_colored_polygon(PackedVector2Array([Vector2(SETTINGS_ARROW_LEFT_TIP.x, ly), Vector2(SETTINGS_ARROW_LEFT_BASE_X, ly - SETTINGS_ARROW_HALF_H), Vector2(SETTINGS_ARROW_LEFT_BASE_X, ly + SETTINGS_ARROW_HALF_H)]), _rgb(21, 17, 30))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(SETTINGS_ARROW_RIGHT_TIP.x, ry), Vector2(SETTINGS_ARROW_RIGHT_BASE_X, ry - SETTINGS_ARROW_HALF_H), Vector2(SETTINGS_ARROW_RIGHT_BASE_X, ry + SETTINGS_ARROW_HALF_H)]), _rgb(21, 17, 30))
				UiTheme.draw_text_center(ci, SETTINGS_CHOICE_CENTER_X, y + SETTINGS_BASELINE, value, 22, _rgb(236, 231, 197))
			else:
				UiTheme.draw_text(ci, Vector2(SETTINGS_VALUE_X, y + SETTINGS_BASELINE), value, 22, col)
		if is_sel:
			UiTheme.draw_hand_cursor(ci, Vector2(SETTINGS_CURSOR.x, y + SETTINGS_CURSOR.y))


# ---------------------------------------------------------------- glyphs

## Small procedural stand-ins for menu icons (no icon artwork was captured).
func _draw_glyph(ci: CanvasItem, rect: Rect2, id: String) -> void:
	if id == "potion" or id == "fruit" or id == "scroll" or id == "arrow" or id == "key_gold" or id == "key_silver" or id == "key_copper" or id == "crystal_green":
		UiTheme.draw_item_icon(ci, rect, id)
		return
	var c: Vector2 = rect.get_center()
	var s: float = minf(rect.size.x, rect.size.y)
	var steel := Color(0.86, 0.88, 0.93, 1.0)
	var wood := Color(0.55, 0.38, 0.22, 1.0)
	if id == "sword":
		ci.draw_line(c + Vector2(-s * 0.34, s * 0.34), c + Vector2(s * 0.30, -s * 0.30), steel, maxf(2.0, s * 0.07), true)
		ci.draw_line(c + Vector2(-s * 0.26, s * 0.06), c + Vector2(-s * 0.06, s * 0.26), UiTheme.GOLD, maxf(2.0, s * 0.07), true)
		ci.draw_line(c + Vector2(-s * 0.36, s * 0.36), c + Vector2(-s * 0.22, s * 0.22), wood, maxf(2.0, s * 0.09), true)
	elif id == "shield":
		UiTheme.draw_shield_icon(ci, c, s * 0.62, Color(0.72, 0.76, 0.84, 1.0))
	elif id == "armor":
		ci.draw_colored_polygon(PackedVector2Array([
			c + Vector2(-s * 0.30, -s * 0.30), c + Vector2(s * 0.30, -s * 0.30), c + Vector2(s * 0.36, s * 0.05),
			c + Vector2(s * 0.20, s * 0.36), c + Vector2(-s * 0.20, s * 0.36), c + Vector2(-s * 0.36, s * 0.05),
		]), Color(0.86, 0.74, 0.42, 1.0))
		ci.draw_line(c + Vector2(0.0, -s * 0.30), c + Vector2(0.0, s * 0.36), Color(0.45, 0.36, 0.18, 1.0), 2.0, true)
	elif id == "heart":
		var red := Color(0.88, 0.16, 0.20, 1.0)
		ci.draw_circle(c + Vector2(-s * 0.14, -s * 0.08), s * 0.17, red)
		ci.draw_circle(c + Vector2(s * 0.14, -s * 0.08), s * 0.17, red)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.30, -s * 0.02), c + Vector2(s * 0.30, -s * 0.02), c + Vector2(0.0, s * 0.32)]), red)
	elif id == "book":
		ci.draw_rect(Rect2(c + Vector2(-s * 0.28, -s * 0.24), Vector2(s * 0.56, s * 0.48)), Color(0.50, 0.32, 0.72, 1.0), true)
		ci.draw_line(c + Vector2(0.0, -s * 0.24), c + Vector2(0.0, s * 0.24), Color(0.92, 0.88, 0.70, 1.0), 2.0, true)
	elif id == "boot":
		ci.draw_colored_polygon(PackedVector2Array([
			c + Vector2(-s * 0.18, -s * 0.32), c + Vector2(s * 0.04, -s * 0.32), c + Vector2(s * 0.04, s * 0.08),
			c + Vector2(s * 0.32, s * 0.14), c + Vector2(s * 0.32, s * 0.30), c + Vector2(-s * 0.18, s * 0.30),
		]), Color(0.78, 0.80, 0.86, 1.0))
	elif id == "clover":
		var green := Color(0.35, 0.80, 0.40, 1.0)
		for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			ci.draw_circle(c + d * s * 0.13, s * 0.13, green)
	elif id == "drop":
		var blue := Color(0.35, 0.72, 0.95, 1.0)
		ci.draw_circle(c + Vector2(0.0, s * 0.10), s * 0.20, blue)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -s * 0.34), c + Vector2(s * 0.18, s * 0.02), c + Vector2(-s * 0.18, s * 0.02)]), blue)
	elif id == "star":
		var pts := PackedVector2Array()
		for k: int in range(10):
			var a: float = -PI * 0.5 + TAU * float(k) / 10.0
			var rad: float = s * (0.34 if k % 2 == 0 else 0.14)
			pts.append(c + Vector2(cos(a), sin(a)) * rad)
		ci.draw_colored_polygon(pts, Color(0.95, 0.88, 0.45, 1.0))
	elif id == "feather":
		ci.draw_line(c + Vector2(-s * 0.30, s * 0.30), c + Vector2(s * 0.28, -s * 0.28), Color(0.85, 0.82, 0.75, 1.0), 2.0, true)
		UiTheme.draw_ellipse(ci, c + Vector2(s * 0.06, -s * 0.06), Vector2(s * 0.26, s * 0.12), Color(0.80, 0.78, 0.72, 1.0))
	elif id == "staff":
		ci.draw_line(c + Vector2(-s * 0.28, s * 0.30), c + Vector2(s * 0.20, -s * 0.20), wood, maxf(2.0, s * 0.08), true)
		ci.draw_circle(c + Vector2(s * 0.24, -s * 0.24), s * 0.12, Color(0.55, 0.85, 0.95, 1.0))
	elif id == "chest":
		ci.draw_rect(Rect2(c + Vector2(-s * 0.30, -s * 0.16), Vector2(s * 0.60, s * 0.36)), Color(0.62, 0.42, 0.22, 1.0), true)
		ci.draw_rect(Rect2(c + Vector2(-s * 0.30, -s * 0.26), Vector2(s * 0.60, s * 0.12)), Color(0.74, 0.52, 0.28, 1.0), true)
		ci.draw_rect(Rect2(c + Vector2(-s * 0.05, -s * 0.06), Vector2(s * 0.10, s * 0.14)), UiTheme.GOLD, true)
	elif id == "coin":
		UiTheme.draw_coin(ci, c, s * 0.30)
	elif id == "leaf":
		UiTheme.draw_ellipse(ci, c, Vector2(s * 0.30, s * 0.14), Color(0.35, 0.72, 0.36, 1.0))
		ci.draw_line(c + Vector2(-s * 0.30, s * 0.10), c + Vector2(s * 0.30, -s * 0.10), Color(0.20, 0.45, 0.22, 1.0), 1.5, true)
	elif id == "bow":
		ci.draw_arc(c + Vector2(-s * 0.10, 0.0), s * 0.34, -1.1, 1.1, 16, wood, maxf(2.0, s * 0.06), true)
		ci.draw_line(c + Vector2(s * 0.05, -s * 0.30), c + Vector2(s * 0.05, s * 0.30), Color(0.85, 0.85, 0.80, 1.0), 1.0, true)
	elif id == "cake":
		ci.draw_rect(Rect2(c + Vector2(-s * 0.28, -s * 0.02), Vector2(s * 0.56, s * 0.26)), Color(0.90, 0.86, 0.80, 1.0), true)
		ci.draw_rect(Rect2(c + Vector2(-s * 0.28, -s * 0.10), Vector2(s * 0.56, s * 0.10)), Color(0.80, 0.30, 0.34, 1.0), true)
		ci.draw_circle(c + Vector2(0.0, -s * 0.18), s * 0.07, Color(0.88, 0.20, 0.24, 1.0))
	elif id == "paper":
		ci.draw_rect(Rect2(c + Vector2(-s * 0.22, -s * 0.28), Vector2(s * 0.44, s * 0.56)), Color(0.86, 0.80, 0.62, 1.0), true)
		for k: int in range(3):
			ci.draw_line(c + Vector2(-s * 0.14, -s * 0.14 + s * 0.12 * float(k)), c + Vector2(s * 0.14, -s * 0.14 + s * 0.12 * float(k)), Color(0.45, 0.38, 0.26, 1.0), 1.0, true)
	elif id == "slab":
		ci.draw_rect(Rect2(c + Vector2(-s * 0.22, -s * 0.30), Vector2(s * 0.44, s * 0.60)), Color(0.14, 0.14, 0.18, 1.0), true)
		ci.draw_rect(Rect2(c + Vector2(-s * 0.22, -s * 0.30), Vector2(s * 0.44, s * 0.60)), Color(0.45, 0.45, 0.50, 1.0), false, 1.0)
	elif id == "bone":
		ci.draw_line(c + Vector2(-s * 0.24, s * 0.24), c + Vector2(s * 0.24, -s * 0.24), Color(0.90, 0.88, 0.80, 1.0), maxf(2.0, s * 0.08), true)
		ci.draw_circle(c + Vector2(-s * 0.26, s * 0.26), s * 0.08, Color(0.90, 0.88, 0.80, 1.0))
		ci.draw_circle(c + Vector2(s * 0.26, -s * 0.26), s * 0.08, Color(0.90, 0.88, 0.80, 1.0))
	elif id == "gift":
		ci.draw_rect(Rect2(c + Vector2(-s * 0.26, -s * 0.14), Vector2(s * 0.52, s * 0.40)), Color(0.30, 0.62, 0.34, 1.0), true)
		ci.draw_rect(Rect2(c + Vector2(-s * 0.04, -s * 0.14), Vector2(s * 0.08, s * 0.40)), Color(0.85, 0.22, 0.22, 1.0), true)
		ci.draw_rect(Rect2(c + Vector2(-s * 0.30, -s * 0.22), Vector2(s * 0.60, s * 0.10)), Color(0.36, 0.70, 0.40, 1.0), true)
	elif id == "flame":
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -s * 0.36), c + Vector2(s * 0.22, s * 0.08), c + Vector2(0.0, s * 0.34), c + Vector2(-s * 0.22, s * 0.08)]), Color(0.92, 0.48, 0.16, 1.0))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -s * 0.12), c + Vector2(s * 0.10, s * 0.12), c + Vector2(0.0, s * 0.26), c + Vector2(-s * 0.10, s * 0.12)]), Color(0.98, 0.85, 0.35, 1.0))
	elif id == "helm":
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.28, s * 0.26), c + Vector2(-s * 0.28, -s * 0.10), c + Vector2(0.0, -s * 0.34), c + Vector2(s * 0.28, -s * 0.10), c + Vector2(s * 0.28, s * 0.26), c + Vector2(s * 0.10, s * 0.26), c + Vector2(s * 0.10, 0.0), c + Vector2(-s * 0.10, 0.0), c + Vector2(-s * 0.10, s * 0.26)]), Color(0.62, 0.64, 0.70, 1.0))
	else:
		ci.draw_circle(c, maxf(2.0, s * 0.12), UiTheme.TEXT_DIM)
