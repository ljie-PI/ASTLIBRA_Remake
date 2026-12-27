class_name DialogueBox
extends CanvasLayer
## 2D dialogue / prompt box with the Karon portrait frame (layout measured from A @ 8:40).
## Presentation only; the scene pauses the simulation while it is open.

const BOX_RECT := Rect2(312.0, 143.0, 1288.0, 247.0)
const PORTRAIT_RECT := Rect2(452.0, 168.0, 136.0, 197.0)
const TEXT_ORIGIN := Vector2(640.0, 212.0)
const TEXT_WIDTH: float = 900.0
const TEXT_BLOCK_CENTER_Y: float = 262.0
const LINE_PITCH: float = 52.0

var is_open: bool = false
var lines: Array[String] = []
var line_index: int = 0
var draw_count: int = 0

var _canvas: Control


class DialogueCanvas extends Control:
	var box: DialogueBox

	func _draw() -> void:
		if box != null:
			box.draw_box(self)


func _ready() -> void:
	_ensure()


func _ensure() -> void:
	if _canvas != null:
		return
	layer = 15
	_canvas = DialogueCanvas.new()
	_canvas.name = "DialogueCanvas"
	_canvas.box = self
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.focus_mode = Control.FOCUS_NONE
	add_child(_canvas)
	visible = false


func open_dialogue(p_lines: Array) -> void:
	_ensure()
	lines.clear()
	for entry: Variant in p_lines:
		lines.append(str(entry))
	if lines.is_empty():
		lines.append("")
	line_index = 0
	is_open = true
	visible = true
	_canvas.queue_redraw()


func close_dialogue() -> void:
	is_open = false
	visible = false


func handle_key(keycode: int) -> bool:
	if not is_open:
		return false
	if keycode == KEY_ENTER or keycode == KEY_KP_ENTER or keycode == KEY_SPACE or keycode == KEY_J:
		if line_index + 1 < lines.size():
			line_index += 1
			_canvas.queue_redraw()
		else:
			close_dialogue()
		return true
	if keycode == KEY_ESCAPE or keycode == KEY_BACKSPACE:
		close_dialogue()
		return true
	return false


func draw_box(ci: CanvasItem) -> void:
	draw_count += 1
	UiTheme.draw_panel(ci, BOX_RECT, UiTheme.PANEL_NAVY, UiTheme.GOLD, 2)
	ci.draw_rect(BOX_RECT.grow(-6.0), Color(0.55, 0.48, 0.30, 0.45), false, 1.0)
	ci.draw_rect(PORTRAIT_RECT, Color(0.55, 0.68, 0.82, 1.0), true)
	_draw_crow_portrait(ci, PORTRAIT_RECT)
	ci.draw_rect(PORTRAIT_RECT, UiTheme.GOLD, false, 2.0)
	if line_index >= 0 and line_index < lines.size():
		# Line breaks are stored with the text ("\n"), as recorded (A @ 8:40); the block is vertically centred.
		var rows: PackedStringArray = lines[line_index].split("\n")
		var row_count: int = mini(3, rows.size())
		for i: int in range(row_count):
			var baseline: float = TEXT_BLOCK_CENTER_Y + (float(i) - float(row_count - 1) * 0.5) * LINE_PITCH + 9.0
			UiTheme.draw_multiline(ci, Vector2(TEXT_ORIGIN.x, baseline), rows[i], TEXT_WIDTH, 26, UiTheme.TEXT, 1)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(1368.0, 348.0), Vector2(1440.0, 348.0), Vector2(1404.0, 392.0)]), Color(0.75, 0.78, 0.86, 1.0))


func _draw_crow_portrait(ci: CanvasItem, rect: Rect2) -> void:
	var c: Vector2 = rect.get_center()
	var body := Color(0.10, 0.10, 0.14, 1.0)
	UiTheme.draw_ellipse(ci, c + Vector2(8.0, 40.0), Vector2(42.0, 52.0), body)
	ci.draw_circle(c + Vector2(-6.0, -20.0), 26.0, body)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-28.0, -28.0), c + Vector2(-62.0, -18.0), c + Vector2(-28.0, -10.0)]), Color(0.17, 0.16, 0.19, 1.0))
	ci.draw_circle(c + Vector2(-14.0, -24.0), 4.5, Color(0.95, 0.85, 0.35, 1.0))
	ci.draw_circle(c + Vector2(-15.0, -24.0), 2.0, Color(0.05, 0.05, 0.05, 1.0))
	UiTheme.draw_ellipse(ci, c + Vector2(20.0, 46.0), Vector2(20.0, 34.0), Color(0.19, 0.19, 0.28, 1.0))
