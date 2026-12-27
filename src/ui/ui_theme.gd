class_name UiTheme
extends RefCounted
## 2D drawing helpers shared by the remake HUD, menu and dialogue overlays.
## Geometry and colours are measured from the two trial-mode recordings (see docs/UI.md).
## Pure presentation helpers: nothing here reads or writes gameplay state.

const DESIGN_WIDTH: float = 1920.0
const DESIGN_HEIGHT: float = 1080.0

const PANEL_NAVY := Color(0.055, 0.060, 0.150, 0.97)
const PANEL_NAVY_DARK := Color(0.030, 0.033, 0.085, 0.97)
const PANEL_BLACK := Color(0.015, 0.015, 0.030, 0.94)
const SLOT_BG := Color(0.050, 0.060, 0.105, 0.96)
const SLOT_SELECTED := Color(0.240, 0.290, 0.420, 0.98)
const ROW_BG := Color(0.075, 0.080, 0.170, 0.96)
const ROW_SELECTED := Color(0.150, 0.170, 0.300, 0.98)
const GOLD := Color(0.840, 0.750, 0.480, 1.0)
const GOLD_DIM := Color(0.520, 0.450, 0.270, 1.0)
const CREAM := Color(0.960, 0.920, 0.760, 1.0)
const TEXT := Color(0.970, 0.960, 0.920, 1.0)
const TEXT_DIM := Color(0.660, 0.670, 0.720, 1.0)
const TEXT_GOLD := Color(0.930, 0.830, 0.520, 1.0)
const TEXT_RED := Color(0.930, 0.330, 0.300, 1.0)
const TEXT_GREEN := Color(0.450, 0.880, 0.450, 1.0)
const OUTLINE := Color(0.030, 0.025, 0.050, 1.0)
const HP_BLUE := Color(0.640, 0.760, 1.000, 1.0)
const HP_BLUE_LIGHT := Color(0.880, 0.930, 1.000, 1.0)
const HP_LOW := Color(0.980, 0.560, 0.160, 1.0)
const ST_ORANGE := Color(0.930, 0.480, 0.140, 1.0)
const TICK_CREAM := Color(0.930, 0.900, 0.700, 1.0)
const ENEMY_HP_RED := Color(0.820, 0.160, 0.140, 1.0)
const ENEMY_HP_GHOST := Color(0.960, 0.640, 0.200, 1.0)
const ENEMY_NUM_RED := Color(0.880, 0.100, 0.100, 1.0)
const ENEMY_NUM_YELLOW := Color(0.960, 0.900, 0.220, 1.0)
const ENEMY_NUM_DARK := Color(0.560, 0.500, 0.120, 1.0)
const BREAK_GREEN := Color(0.420, 0.860, 0.300, 1.0)
const COMBO_BLUE := Color(0.800, 0.840, 1.000, 1.0)
const SHIELD_GREEN := Color(0.560, 0.900, 0.500, 1.0)
const WATERMARK := Color(0.950, 0.560, 0.420, 0.95)

const CRYSTAL_RED := Color(0.930, 0.330, 0.360, 1.0)
const CRYSTAL_BLUE := Color(0.360, 0.560, 0.950, 1.0)
const CRYSTAL_GREEN := Color(0.360, 0.860, 0.400, 1.0)
const CRYSTAL_YELLOW := Color(0.950, 0.900, 0.360, 1.0)
const CRYSTAL_PURPLE := Color(0.800, 0.400, 0.900, 1.0)
const CRYSTAL_WHITE := Color(0.950, 0.950, 0.950, 1.0)
const CRYSTAL_GREY := Color(0.550, 0.570, 0.620, 1.0)

const ELEMENT_FIRE := Color(0.900, 0.300, 0.200, 1.0)
const ELEMENT_WATER := Color(0.250, 0.500, 0.900, 1.0)
const ELEMENT_EARTH := Color(0.620, 0.450, 0.300, 1.0)
const ELEMENT_WIND := Color(0.350, 0.800, 0.350, 1.0)
const ELEMENT_THUNDER := Color(0.600, 0.300, 0.850, 1.0)
const ELEMENT_LIGHT := Color(0.900, 0.880, 0.550, 1.0)
const ELEMENT_NONE := Color(0.600, 0.600, 0.620, 1.0)

const SERIF_FONT_NAMES: Array[String] = [
	"SimSun", "NSimSun", "Songti SC", "Noto Serif CJK SC", "Source Han Serif SC",
	"Source Han Serif CN", "STSong", "Noto Sans CJK SC", "Microsoft YaHei", "WenQuanYi Micro Hei",
]
const SANS_FONT_NAMES: Array[String] = ["Arial", "Helvetica", "Liberation Sans", "DejaVu Sans", "Noto Sans"]

static var _serif_font: Font
static var _sans_font: Font
static var _style_cache: Dictionary = {}


static func serif_font() -> Font:
	if _serif_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(SERIF_FONT_NAMES)
		f.allow_system_fallback = true
		_serif_font = f
	return _serif_font


static func sans_font() -> Font:
	if _sans_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(SANS_FONT_NAMES)
		f.font_weight = 700
		f.allow_system_fallback = true
		_sans_font = f
	return _sans_font


static func text_width(text: String, size: int, use_sans: bool = false) -> float:
	var font: Font = sans_font() if use_sans else serif_font()
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


static func draw_text(ci: CanvasItem, pos: Vector2, text: String, size: int, color: Color, use_sans: bool = false, outline: int = 0) -> void:
	var font: Font = sans_font() if use_sans else serif_font()
	if outline > 0:
		ci.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, outline, Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, color.a))
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


static func draw_text_right(ci: CanvasItem, right_x: float, baseline_y: float, text: String, size: int, color: Color, use_sans: bool = false, outline: int = 0) -> void:
	var w: float = text_width(text, size, use_sans)
	draw_text(ci, Vector2(right_x - w, baseline_y), text, size, color, use_sans, outline)


static func draw_text_center(ci: CanvasItem, center_x: float, baseline_y: float, text: String, size: int, color: Color, use_sans: bool = false, outline: int = 0) -> void:
	var w: float = text_width(text, size, use_sans)
	draw_text(ci, Vector2(center_x - w * 0.5, baseline_y), text, size, color, use_sans, outline)


static func draw_panel(ci: CanvasItem, rect: Rect2, bg: Color, border: Color, border_width: int = 2, corner: int = 0) -> void:
	var key: String = "%s|%s|%d|%d" % [bg.to_html(), border.to_html(), border_width, corner]
	var sb: StyleBoxFlat = _style_cache.get(key) as StyleBoxFlat
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(border_width)
		sb.set_corner_radius_all(corner)
		sb.anti_aliasing = false
		_style_cache[key] = sb
	ci.draw_style_box(sb, rect)


static func draw_bar(ci: CanvasItem, rect: Rect2, ratio: float, fill: Color, track: Color, border: Color) -> void:
	ci.draw_rect(rect, track, true)
	var inner: Rect2 = rect.grow(-2.0)
	var w: float = inner.size.x * clampf(ratio, 0.0, 1.0)
	if w > 0.0:
		ci.draw_rect(Rect2(inner.position, Vector2(w, inner.size.y)), fill, true)
	ci.draw_rect(rect, border, false, 1.0)


static func draw_crystal(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0 - PI * 0.5
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(pts, color)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	ci.draw_polyline(closed, color.lightened(0.55), 1.5, true)
	ci.draw_circle(center + Vector2(-r * 0.25, -r * 0.30), r * 0.22, Color(1.0, 1.0, 1.0, 0.55))


static func crystal_color(id: String) -> Color:
	match id:
		"red":
			return CRYSTAL_RED
		"blue":
			return CRYSTAL_BLUE
		"green":
			return CRYSTAL_GREEN
		"yellow":
			return CRYSTAL_YELLOW
		"purple":
			return CRYSTAL_PURPLE
		"white":
			return CRYSTAL_WHITE
		_:
			return CRYSTAL_GREY


static func element_color(id: String) -> Color:
	match id:
		"fire":
			return ELEMENT_FIRE
		"water":
			return ELEMENT_WATER
		"earth":
			return ELEMENT_EARTH
		"wind":
			return ELEMENT_WIND
		"thunder":
			return ELEMENT_THUNDER
		"light":
			return ELEMENT_LIGHT
		_:
			return ELEMENT_NONE


static func draw_coin(ci: CanvasItem, center: Vector2, r: float) -> void:
	ci.draw_circle(center, r, Color(0.80, 0.58, 0.12, 1.0))
	ci.draw_circle(center, r * 0.72, Color(0.98, 0.82, 0.28, 1.0))
	ci.draw_arc(center, r, 0.0, TAU, 24, Color(0.45, 0.30, 0.05, 1.0), 1.5, true)


static func draw_shield_icon(ci: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var h: float = size * 0.5
	var pts := PackedVector2Array([
		center + Vector2(-h, -h),
		center + Vector2(h, -h),
		center + Vector2(h, 0.0),
		center + Vector2(0.0, h * 1.15),
		center + Vector2(-h, 0.0),
	])
	ci.draw_colored_polygon(pts, color)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	ci.draw_polyline(closed, color.lightened(0.5), 1.5, true)


## Pointing-hand cursor. `tip` is the fingertip: the rightmost point of the outline on the finger's
## axis. The sprite is the 69 x 33 px hand measured on A @ 4:36 (its top-left corner is at
## tip + (-67, -9)) in nine grey levels, plus the heavy drop shadow to the lower right of the fist.
static func draw_hand_cursor(ci: CanvasItem, tip: Vector2) -> void:
	var origin := tip + Vector2(-67.0, -9.0)
	ci.draw_colored_polygon(PackedVector2Array([
		origin + Vector2(44.0, 15.0), origin + Vector2(62.0, 15.0), origin + Vector2(62.0, 19.0),
		origin + Vector2(59.0, 20.0), origin + Vector2(59.0, 30.0), origin + Vector2(44.0, 30.0),
	]), Color(0.0, 0.0, 0.0, 0.80))
	var palette: Array[Color] = [
				Color.html("252624"),        Color.html("383737"),        Color.html("4f4f4f"),        Color.html("727270"),        Color.html("939190"),
		Color.html("b2b0b0"),        Color.html("d1d0cf"),        Color.html("e7e5e5"),        Color.html("fbfafa"),
	]
	var rows: Array[String] = [
		".........................1111111.....................................",
		".......................222222222222111...............................",
		".......................2222222222222222211...........................",
		"..............11223333334455566654433222221221122121221122211111.....",
		"............12222233333766788888888888643222222212211211111111111111.",
		"..........12222234567777888888888888888887655544444444444444444332111",
		".......1122222346666688888888888888888888888888888888888888887665521.",
		".....112222234666678888744888888888888888888888888888888888888766531.",
		"....1222234456666788888877788888888888888888888888888888888888766531.",
		"...12223444666678888888887448888888888888888888888888888888887766531.",
		"..122234456666788888888888888888888888877888888888888888888776666531.",
		"..222356777777788888888888874488888887545677777777777777777676665421.",
		".122257887777788888888888888888888888875446666676666666666666666421..",
		".122488887777888888888888888883388888876534555566666666666555443111..",
		".222688887777888888888888888888888788777653332211111111111111111.....",
		".223788888778888888888888888888844444766664332111111111111111111.....",
		"1225888887788888888888888888888888888766665333111111111111...........",
		"1226888887778888888888888888888888444446666432111....................",
		"122688888777788888888888888888878877777666643311.....................",
		"12268888877777777777777778777778776755577764331......................",
		"222678888667777777777777777766566666777776633211.....................",
		"2226788886667777777777777777664356666666666332.......................",
		"1225777776666677777777777777665346666666666322.......................",
		"1224677775566666666666666676666435655426555552.......................",
		"12236666655555666666665556666665355553256666611......................",
		".22366666545555555555444556666552555532344...........................",
		".22246666544555555554434555555552555521222...........................",
		".1222555553334444444432345555554255532111111.........................",
		"..11134555333333333332233455554224432111110..........................",
		"...112345543333333332223333444321221110..............................",
		"...11112333222233322221333333221111110...............................",
		"....111112322111111111122333211111110................................",
		".....1111111110000000011111110010....................................",
	]
	for r: int in range(rows.size()):
		var line: String = rows[r]
		var x: int = 0
		while x < line.length():
			var ch: String = line[x]
			if ch == ".":
				x += 1
				continue
			var x1: int = x + 1
			while x1 < line.length() and line[x1] == ch:
				x1 += 1
			ci.draw_rect(Rect2(origin + Vector2(float(x), float(r)), Vector2(float(x1 - x), 1.0)), palette[ch.to_int()], true)
			x = x1


static func draw_letter_badge(ci: CanvasItem, center: Vector2, r: float, letter: String, bg: Color) -> void:
	ci.draw_circle(center, r, bg)
	ci.draw_arc(center, r, 0.0, TAU, 24, Color(0.85, 0.85, 0.90, 0.9), 1.5, true)
	draw_text_center(ci, center.x, center.y + r * 0.42, letter, int(r * 1.1), UiTheme.TEXT, true)


## D-pad command icon. direction is "" (unassigned), "up", "down", "left", "right" or "all".
static func draw_dpad_icon(ci: CanvasItem, center: Vector2, r: float, direction: String) -> void:
	ci.draw_circle(center, r, Color(0.10, 0.10, 0.13, 1.0))
	ci.draw_arc(center, r, 0.0, TAU, 32, Color(0.55, 0.55, 0.60, 1.0) if direction == "" else GOLD_DIM, 2.0, true)
	if direction == "":
		return
	var arm: float = r * 0.55
	var w: float = r * 0.26
	var base := Color(0.36, 0.26, 0.16, 1.0)
	var hot := Color(0.96, 0.62, 0.18, 1.0)
	ci.draw_rect(Rect2(center.x - w * 0.5, center.y - arm, w, arm * 2.0), base, true)
	ci.draw_rect(Rect2(center.x - arm, center.y - w * 0.5, arm * 2.0, w), base, true)
	match direction:
		"up":
			ci.draw_rect(Rect2(center.x - w * 0.5, center.y - arm, w, arm), hot, true)
		"down":
			ci.draw_rect(Rect2(center.x - w * 0.5, center.y, w, arm), hot, true)
		"left":
			ci.draw_rect(Rect2(center.x - arm, center.y - w * 0.5, arm, w), hot, true)
		"right":
			ci.draw_rect(Rect2(center.x, center.y - w * 0.5, arm, w), hot, true)
		_:
			ci.draw_rect(Rect2(center.x - w * 0.5, center.y - arm, w, arm * 2.0), hot, true)
			ci.draw_rect(Rect2(center.x - arm, center.y - w * 0.5, arm * 2.0, w), hot, true)


static func draw_element_orb(ci: CanvasItem, center: Vector2, r: float, element: String) -> void:
	var col: Color = element_color(element)
	ci.draw_circle(center, r, col.darkened(0.45))
	ci.draw_circle(center + Vector2(-r * 0.15, -r * 0.15), r * 0.72, col)
	ci.draw_circle(center + Vector2(-r * 0.32, -r * 0.34), r * 0.22, Color(1.0, 1.0, 1.0, 0.65))


static func draw_skill_icon(ci: CanvasItem, rect: Rect2, element: String) -> void:
	var col: Color = element_color(element)
	ci.draw_rect(rect, Color(0.06, 0.06, 0.11, 1.0), true)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.45)), Color(col.r, col.g, col.b, 0.35), true)
	var c: Vector2 = rect.get_center()
	var s: float = minf(rect.size.x, rect.size.y)
	match element:
		"fire":
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -s * 0.40), c + Vector2(s * 0.26, s * 0.10), c + Vector2(0, s * 0.38), c + Vector2(-s * 0.26, s * 0.10),
			]), col)
		"water":
			ci.draw_circle(c + Vector2(0, s * 0.06), s * 0.26, col)
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -s * 0.40), c + Vector2(s * 0.18, -s * 0.02), c + Vector2(-s * 0.18, -s * 0.02),
			]), col)
		"earth":
			draw_shield_icon(ci, c, s * 0.60, col)
		"wind":
			for k: int in range(3):
				ci.draw_arc(c + Vector2(-s * 0.10 + float(k) * s * 0.10, 0.0), s * (0.16 + 0.08 * float(k)), -0.6, 2.2, 16, col.lightened(0.2), 2.0, true)
		"thunder":
			ci.draw_polyline(PackedVector2Array([
				c + Vector2(s * 0.10, -s * 0.40), c + Vector2(-s * 0.12, -s * 0.02), c + Vector2(s * 0.10, 0.0), c + Vector2(-s * 0.10, s * 0.40),
			]), col.lightened(0.35), 3.0, true)
		"light":
			ci.draw_circle(c, s * 0.30, col)
			ci.draw_circle(c + Vector2(s * 0.13, -s * 0.08), s * 0.26, Color(0.06, 0.06, 0.11, 1.0))
		_:
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -s * 0.34), c + Vector2(s * 0.34, s * 0.30), c + Vector2(-s * 0.34, s * 0.30),
			]), col)
	ci.draw_rect(rect, UiTheme.GOLD_DIM, false, 1.0)


static func draw_item_icon(ci: CanvasItem, rect: Rect2, icon_id: String) -> void:
	var c: Vector2 = rect.get_center()
	var s: float = minf(rect.size.x, rect.size.y)
	match icon_id:
		"key_copper", "key_silver", "key_gold":
			# B @ 0:13: bow at the upper right, teeth at the lower left; the silver key has a cross-shaped bow.
			var col := Color(0.62, 0.38, 0.22, 1.0)
			if icon_id == "key_silver":
				col = Color(0.88, 0.90, 0.95, 1.0)
			elif icon_id == "key_gold":
				col = Color(0.98, 0.76, 0.18, 1.0)
			var bow := c + Vector2(s * 0.22, -s * 0.22)
			var tip := c + Vector2(-s * 0.30, s * 0.30)
			var dir := (tip - bow).normalized()
			var perp := Vector2(dir.y, -dir.x)
			var stroke: float = maxf(3.0, s * 0.05)
			ci.draw_line(bow, tip, col, stroke, true)
			ci.draw_line(bow + dir * s * 0.40, bow + dir * s * 0.40 + perp * s * 0.11, col, stroke, true)
			ci.draw_line(bow + dir * s * 0.52, bow + dir * s * 0.52 + perp * s * 0.11, col, stroke, true)
			if icon_id == "key_silver":
				ci.draw_line(bow + Vector2(-s * 0.13, 0.0), bow + Vector2(s * 0.13, 0.0), col, stroke, true)
				ci.draw_line(bow + Vector2(0.0, -s * 0.13), bow + Vector2(0.0, s * 0.13), col, stroke, true)
			else:
				ci.draw_arc(bow, s * 0.13, 0.0, TAU, 20, col, stroke, true)
				if icon_id == "key_gold":
					ci.draw_circle(bow, s * 0.06, Color(0.95, 0.35, 0.12, 1.0))
		"arrow":
			ci.draw_line(c + Vector2(-s * 0.30, s * 0.30), c + Vector2(s * 0.26, -s * 0.26), Color(0.75, 0.60, 0.42, 1.0), 3.0, true)
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(s * 0.34, -s * 0.34), c + Vector2(s * 0.12, -s * 0.28), c + Vector2(s * 0.28, -s * 0.12),
			]), Color(0.85, 0.87, 0.92, 1.0))
		"fruit":
			ci.draw_circle(c + Vector2(0, s * 0.06), s * 0.30, Color(0.93, 0.55, 0.16, 1.0))
			ci.draw_circle(c + Vector2(-s * 0.08, -s * 0.02), s * 0.10, Color(0.98, 0.78, 0.36, 1.0))
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(s * 0.04, -s * 0.24), c + Vector2(s * 0.30, -s * 0.40), c + Vector2(s * 0.26, -s * 0.14),
			]), Color(0.36, 0.78, 0.30, 1.0))
		"scroll":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.26, -s * 0.18), Vector2(s * 0.52, s * 0.36)), Color(0.94, 0.92, 0.86, 1.0), true)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.05, -s * 0.18), Vector2(s * 0.10, s * 0.36)), Color(0.78, 0.20, 0.18, 1.0), true)
		"crystal_green":
			draw_crystal(ci, c, s * 0.26, CRYSTAL_GREEN)
		"potion":
			ci.draw_circle(c + Vector2(0, s * 0.12), s * 0.24, Color(0.72, 0.12, 0.16, 1.0))
			ci.draw_rect(Rect2(c + Vector2(-s * 0.07, -s * 0.30), Vector2(s * 0.14, s * 0.24)), Color(0.80, 0.82, 0.88, 1.0), true)
		_:
			ci.draw_rect(Rect2(c + Vector2(-s * 0.24, -s * 0.24), Vector2(s * 0.48, s * 0.48)), Color(0.30, 0.31, 0.38, 1.0), true)
			draw_text_center(ci, c.x, c.y + s * 0.12, "?", int(s * 0.34), TEXT_DIM, true)




static func draw_multiline(ci: CanvasItem, pos: Vector2, text: String, width: float, size: int, color: Color, max_lines: int = 3) -> void:
	ci.draw_multiline_string(serif_font(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, max_lines, color)


static func draw_ellipse(ci: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in range(28):
		var a: float = TAU * float(i) / 28.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	ci.draw_colored_polygon(pts, color)


static func format_int(value: int) -> String:
	var s: String = str(absi(value))
	var out: String = ""
	var count: int = 0
	for i: int in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if value < 0 else out
