class_name HudState
extends RefCounted
## Plain display snapshot consumed by GameHud. Built from simulation state plus a UI profile;
## it never feeds back into gameplay.

var level: int = 1
var exp_to_next: int = 0
var exp_progress: float = 0.0
var gold: int = 0

var hp: int = 0
var max_hp: int = 1
var st: int = 0
var max_st: int = 1
var shield: int = 0
var max_shield: int = 0

var items: Array = []
var selected_slot: int = 0
var crystals: Dictionary = {"grey": 0, "green": 0}

var combo: int = 0
var damage_reduction_pct: int = 0
var skill_name: String = ""
var skill_name_ticks: int = 0

var objective: String = ""
var hint: String = ""
var hud_alpha: float = 1.0
var watermark: String = ""

var player_screen_pos: Vector2 = Vector2.ZERO
var player_bar_visible: bool = false
var enemy_bars: Array = []


static func greybox_default() -> HudState:
	return HudState.new()


## Static snapshot of the 31-level trial preset HUD exactly as recorded (A @ 3:40 / 10:20).
## Used only for UI comparison sheets; it is not live gameplay state.
static func trial_reference() -> HudState:
	var s := HudState.new()
	s.level = 31
	s.exp_to_next = 42440
	s.exp_progress = 0.053
	s.gold = 360
	s.hp = 502
	s.max_hp = 502
	s.st = 210
	s.max_st = 210
	s.shield = 100
	s.max_shield = 100
	s.items = [{"icon": "fruit", "count": 29}, {"icon": "potion", "count": 5}]
	s.selected_slot = 0
	s.crystals = {"grey": 8, "green": 8}
	s.combo = 21
	s.damage_reduction_pct = 10
	s.skill_name = "雷枪"
	s.skill_name_ticks = 100000
	s.objective = "下一个目标：前往洞窟深处"
	s.watermark = "UI 参照：试炼 31 级预设（A 录像 3:40 / 10:20），非实时状态"
	s.player_screen_pos = Vector2(960.0, 800.0)
	s.player_bar_visible = true
	s.enemy_bars = [{
		"screen_pos": Vector2(802.0, 460.0),
		"hp": 2663,
		"max_hp": 7000,
		"combo_damage": 1196,
		"break_ratio": 1.0,
		"width": 160.0,
		"ghost_ratio": 0.47,
		"broken": false,
	}]
	return s
