class_name UiCatalog
extends RefCounted
## Placeholder UI data transcribed from the two trial-mode recordings.
##
## IMPORTANT: both recordings are the demo's late-game battle showcase presets
## (31-level and 50-level), NOT chapter-1 story progress. Nothing here may be treated as
## chapter-1 content or values. After the chapter-1 capture (docs/CAPTURE_GUIDE.md) replace
## every entry and keep the per-entry source tags.

const SRC_A: String = "2026-12-26 00-14-50.mkv（31 级试炼）"
const SRC_B: String = "2026-12-25 23-36-40.mkv（50 级预设）"
const WATERMARK_TEXT: String = "占位数据：试炼/预设模式录屏（2026-12-25 / 12-26），非第一章进度"

const TABS: Array[String] = ["道具", "装备", "技能", "成长", "嘉隆", "状态", "设定"]

## Ten icon cells sit between the "全部" button and the "新" button (B @ 0:13).
const ITEM_CATEGORY_COUNT: int = 10


static func profile_greybox() -> Dictionary:
	return {
		"name": "greybox",
		"level": 1,
		"exp_to_next": 0,
		"exp_progress": 0.0,
		"gold": 0,
		"items": [],
		"selected_slot": 0,
		"crystals": {"grey": 0, "green": 0},
		"damage_reduction_pct": 0,
		"objective": "",
		"hint": "",
		"skill_names": {"debug_cold_bullet": "冷弹"},
		"watermark": "",
	}


static func profile_trial_reference() -> Dictionary:
	return {
		"name": "trial_31",
		"level": 31,
		"exp_to_next": 42440,
		"exp_progress": 0.053,
		"gold": 360,
		"items": [{"icon": "fruit", "count": 29}, {"icon": "potion", "count": 5}],
		"selected_slot": 0,
		"crystals": {"grey": 8, "green": 8},
		"damage_reduction_pct": 10,
		"objective": "下一个目标：前往洞窟深处",
		"hint": "",
		"skill_names": {"debug_cold_bullet": "冷弹"},
		"watermark": "UI 参照：试炼 31 级预设（A 录像 3:40 / 10:20），非实时状态",
	}


## cmd holds the two d-pad directions shown next to each skill ("" = unassigned; A @ 5:48).
static func skills() -> Array:
	return [
		{
			"id": "fire_dragon", "name": "火龙", "cost": 100, "uses": 1, "max_uses": 30, "element": "fire",
			"cmd": ["up", ""],
			"desc": ["化身为小型龙，喷射出强力的火焰弹。", "能够轻易击中地面的敌人。"],
			"source": "A @ 4:26",
		},
		{
			"id": "cold_bullet", "name": "冷弹", "cost": 80, "uses": 1, "max_uses": 30, "element": "water",
			"cmd": ["up", ""],
			"desc": ["召唤设置型的精灵集中攻击前方的地面。"],
			"source": "A @ 4:29",
		},
		{
			"id": "rock_shield", "name": "岩盾", "cost": 100, "uses": -1, "max_uses": 30, "element": "earth",
			"cmd": ["up", "right"],
			"desc": ["（说明文字未采集）"],
			"source": "A @ 5:48（消耗为前轮菜单读数）",
		},
		{
			"id": "wind_tiger", "name": "风虎", "cost": 110, "uses": 0, "max_uses": 30, "element": "wind",
			"cmd": ["left", "right"],
			"desc": ["召唤身缠旋风的老虎向前奔跑。", "攻击的直线范围很窄，但是横向范围很广。"],
			"source": "A @ 5:42",
		},
		{
			"id": "thunder_lance", "name": "雷枪", "cost": 100, "uses": 1, "max_uses": 30, "element": "thunder",
			"cmd": ["left", "right"],
			"desc": ["（说明文字未采集）"],
			"source": "A @ 5:48 / 10:20",
		},
		{
			"id": "moonlight", "name": "月光", "cost": 120, "uses": 0, "max_uses": 30, "element": "light",
			"cmd": ["up", "down"],
			"desc": ["施展斩击二连击，虽然攻击范围不远，但是威力强大。"],
			"source": "A @ 5:49",
		},
	]


static func skill_level_text() -> String:
	# A @ 4:30 shows the level as the Roman numeral I.
	return "I"


static func items() -> Array:
	# Grid order as seen in B @ 0:13-0:22: row 1 = three keys, 木箭, 刺刺果, two scrolls; row 2 = four scrolls, 魔导水晶.
	# "new" marks the blue "新" badge. Its brightness animates in the recording, so "new_dim" is only a static
	# approximation of the frames where the badge is faint (木箭, 魔导水晶); the meaning is unverified.
	# "ornate" marks the gold corner-ornament detail icon frame observed in B @ 0:10.25-0:22.25:
	# keys, 木箭, 刺刺果 use the plain bevel frame; all seven scrolls and 魔导水晶 use the ornate frame.
	# The underlying rule (rarity / category / item kind) is UNVERIFIED — tagged per observed item only.
	return [
		{"name": "铜宝箱的钥匙", "icon": "key_copper", "count": 50, "usable": true, "shortcut": "B", "new": true, "ornate": false,
			"desc": ["能够打开敌人掉落箱子的神奇钥匙。", "可以打开铜宝箱。"], "source": "B @ 0:10.25"},
		{"name": "银宝箱的钥匙", "icon": "key_silver", "count": 50, "usable": true, "shortcut": "B", "new": true, "ornate": false,
			"desc": ["能够打开敌人掉落箱子的神奇钥匙。", "可以打开银宝箱。"], "source": "B @ 0:11.5"},
		{"name": "金宝箱的钥匙", "icon": "key_gold", "count": 50, "usable": true, "shortcut": "B", "new": true, "ornate": false,
			"desc": ["能够打开敌人掉落箱子的神奇钥匙。", "可以打开金宝箱。"], "source": "B @ 0:12.25"},
		{"name": "木箭", "icon": "arrow", "count": 81, "usable": true, "shortcut": "B", "new": true, "new_dim": true, "ornate": false,
			"desc": ["结实的木箭。", "与弓等道具搭配使用。"], "source": "B @ 0:13.25"},
		{"name": "刺刺果", "icon": "fruit", "count": 20, "usable": true, "shortcut": "A", "new": true, "ornate": false,
			"desc": ["回复300点体力。", "吃的时候要多加注意，超级好吃。"], "source": "B @ 0:14.25"},
		{"name": "飞剑的奥义卷轴", "icon": "scroll", "count": -1, "usable": false, "shortcut": "", "ornate": true,
			"desc": ["飞剑的奥义卷轴。", "打开后可查看内容。"], "source": "B @ 0:15"},
		{"name": "破甲的奥义卷轴", "icon": "scroll", "count": -1, "usable": false, "shortcut": "", "ornate": true,
			"desc": ["破甲扣杀的奥义卷轴。", "打开后可浏览详情。"], "source": "B @ 0:16.25"},
		{"name": "闪避的奥义卷轴", "icon": "scroll", "count": -1, "usable": false, "shortcut": "", "new": true, "ornate": true,
			"desc": ["后跳的奥义卷轴。", "打开后可查看内容。"], "source": "B @ 0:22.25"},
		{"name": "空剑的奥义卷轴", "icon": "scroll", "count": -1, "usable": false, "shortcut": "", "new": true, "ornate": true,
			"desc": ["空剑的奥义卷轴。", "打开后可浏览详情。"], "source": "B @ 0:21"},
		{"name": "龙卷的奥义卷轴", "icon": "scroll", "count": -1, "usable": false, "shortcut": "", "new": true, "ornate": true,
			"desc": ["龙卷斩的奥义卷轴。", "打开后可浏览详情。"], "source": "B @ 0:20"},
		{"name": "升剑的奥义卷轴", "icon": "scroll", "count": -1, "usable": false, "shortcut": "", "new": true, "ornate": true,
			"desc": ["跳劈的奥义卷轴。", "打开后可浏览详情。"], "source": "B @ 0:19"},
		{"name": "魔导水晶", "icon": "crystal_green", "count": 49, "usable": false, "shortcut": "", "new": true, "new_dim": true, "ornate": true,
			"desc": ["填充了魔力的石头，原本的用途是让魔导师将其打碎后补充魔力用。", "嘉隆持续使用魔法的必需品。"], "source": "B @ 0:18"},
	]


static func equipment_categories() -> Array:
	return [
		{
			"id": "weapon", "label": "武器", "icon": "sword",
			"stats": ["攻击力", "攻击范围", "上手度", "重量"],
			"equipped": 2,
			"entries": [
				{"name": "铜枪", "atk": 60, "range": 3, "ease": 1, "weight": 120,
					"desc": ["可攻击远处敌人的双手武器。", "双手武器无法与盾同时装备。"], "source": "B @ 0:47"},
				{"name": "罗马短剑", "atk": 68, "range": 1, "ease": 2, "weight": 95,
					"desc": ["用铁锻造而成的短剑，剑刃较宽。", "以前的竞技者对其情有独钟。"], "source": "B @ 0:49"},
				{"name": "阔剑", "atk": 86, "range": 2, "ease": 2, "weight": 120,
					"desc": ["经历了千锤百炼，尽显美感的绝对正统派。"], "source": "B @ 0:50"},
				{"name": "（名称未采集）", "atk": -1, "range": -1, "ease": -1, "weight": -1,
					"desc": ["（说明文字未采集）"], "source": "B @ 0:50 图标"},
				{"name": "（名称未采集）", "atk": -1, "range": -1, "ease": -1, "weight": -1,
					"desc": ["（说明文字未采集）"], "source": "B @ 0:50 图标"},
				{"name": "（名称未采集）", "atk": -1, "range": -1, "ease": -1, "weight": -1,
					"desc": ["（说明文字未采集）"], "source": "B @ 0:50 图标"},
				{"name": "（名称未采集）", "atk": -1, "range": -1, "ease": -1, "weight": -1,
					"desc": ["（说明文字未采集）"], "source": "B @ 0:50 图标"},
			],
		},
		{
			"id": "shield", "label": "盾牌", "icon": "shield",
			"stats": ["格挡", "重量", "全抗性"],
			"equipped": 0,
			"entries": [
				{"name": "（名称未采集）", "guard": 30, "weight": 2, "resist": 0,
					"desc": ["用铁锻造而成的小型盾牌。", "平衡感相当不错。"], "source": "B @ 0:56"},
				{"name": "（名称未采集）", "guard": 50, "weight": 7, "resist": 0,
					"desc": ["使用珍稀的秘银矿石打造而成。"], "source": "B @ 0:59"},
			],
		},
		{
			"id": "armor", "label": "盔甲", "icon": "armor",
			"stats": ["防御力", "最大体力", "最大精力", "魔导力"],
			"equipped": 0,
			"entries": [
				{"name": "正统国王盔甲", "def": 170, "max_hp": 200, "max_st": 0, "magic": 0,
					"desc": ["只能由拥有国王资质的人着装的盔甲。", "充满着王者气度。"], "source": "B @ 1:07"},
				{"name": "（名称未采集）", "def": -1, "max_hp": 0, "max_st": 0, "magic": 0,
					"desc": ["虽然不能防御外敌，但是穿着最舒心。"], "source": "B @ 1:09"},
				{"name": "（名称未采集）", "def": -1, "max_hp": 220, "max_st": 20, "magic": 5,
					"desc": ["以光辉命名的美丽盔甲。", "见者无不为之颤抖。"], "source": "B @ 1:11"},
			],
		},
	]


static func growth_crystals() -> Array:
	return [
		{"id": "red", "count": 38}, {"id": "blue", "count": 64}, {"id": "green", "count": 227},
		{"id": "yellow", "count": 47}, {"id": "purple", "count": 55}, {"id": "white", "count": 22},
	]


## Growth nodes as seen in A @ 4:36 (体力 selected) and A @ 4:41.5-4:43.5 (精力 selected).
## row / col place a node on the tree: five trunk rows plus one branch node at the far right of row 3.
## crystal is the crystal type the node consumes: 体力 = red (red link line, 4:36) and 精力 = yellow
## (yellow link line, 4:43.5) are confirmed; the others are "grey" (unknown).
## strip is the observed colour of the node's bottom cost band (a left-to-right gradient, see
## MenuOverlay._strip_stops) and state its observed brightness; whether either encodes crystal type
## or learnable state is unverified. 幸运's band is the blue-grey "steel" measured on A @ 4:36; an
## earlier pass recorded it as red.
## side is the strip colour of the "新技能" box on that row ("" = none).
static func growth_nodes() -> Array:
	return [
		{"name": "幸运", "plus": 5, "cost": 10, "crystal": "grey", "strip": "steel", "state": "bright", "icon": "coin", "row": 0, "col": "trunk", "side": "red", "desc": "（说明文字未采集）"},
		{"name": "攻击", "plus": 5, "cost": 10, "crystal": "grey", "strip": "purple", "state": "dim", "icon": "sword", "row": 1, "col": "trunk", "side": "", "desc": "（说明文字未采集）"},
		{"name": "精力", "plus": 3, "cost": 10, "crystal": "yellow", "strip": "olive", "state": "dim", "icon": "drop", "row": 2, "col": "trunk", "side": "green", "desc": "（说明文字未采集）"},
		{"name": "体力", "plus": 5, "cost": 10, "crystal": "red", "strip": "red", "state": "bright", "icon": "heart", "row": 2, "col": "branch", "side": "", "desc": "提升最大体力。更加难以被打倒。"},
		{"name": "防御", "plus": 5, "cost": 10, "crystal": "grey", "strip": "blue", "state": "dim", "icon": "shield", "row": 3, "col": "trunk", "side": "", "desc": "（说明文字未采集）"},
		{"name": "魔力", "plus": 5, "cost": 10, "crystal": "grey", "strip": "green", "state": "bright", "icon": "book", "row": 4, "col": "trunk", "side": "red", "desc": "（说明文字未采集）"},
	]


static func growth_legend() -> Array:
	return ["当前所在地", "力量晶体不足", "可学习", "锁定", "需要钥匙"]


static func karon_forms() -> Array:
	return [
		{
			"name": "基本型",
			"left": ["魔眼", "", "邪鬼眼", "第三只眼", "奔跑", ""],
			"right": ["磁吸硬币", "磁吸力量晶体", "", "", "", ""],
			"left_cost": [1, 0, 1, 1, 1, 0],
			"right_cost": [2, 2, 0, 0, 0, 0],
			"left_state": ["on", "", "on", "on", "on", ""],
			"right_state": ["on", "on", "", "", "", ""],
			"desc": {
				"邪鬼眼": ["显示敌人的属性。", "显示破防绿条。"],
				"魔眼": ["（说明文字未采集）"],
				"第三只眼": ["（说明文字未采集）"],
				"奔跑": ["（说明文字未采集）"],
				"吸收硬币": ["（说明文字未采集）"],
				"吸收力量晶体": ["（说明文字未采集）"],
			},
			"source": "B @ 1:52",
		},
		{
			"name": "探索型",
			"left": ["", "LED", "", "", "", ""],
			"right": ["", "", "", "伊卡洛斯之翼", "弹跳鞋", "空中跃动"],
			"left_cost": [0, 3, 0, 0, 0, 0],
			"right_cost": [0, 0, 0, 3, 3, 4],
			"left_state": ["", "off", "", "", "", ""],
			"right_state": ["", "", "", "off", "off", "on"],
			"desc": {},
			"source": "B @ 1:27.5",
		},
		{
			"name": "武器攻击型",
			"left": ["", "角斗士", "", "", "", ""],
			"right": ["枪锤", "", "", "", "剑气", ""],
			"left_cost": [0, 3, 0, 0, 0, 0],
			"right_cost": [7, 0, 0, 0, 7, 0],
			"left_state": ["", "on", "", "", "", ""],
			"right_state": ["off", "", "", "", "on", ""],
			"desc": {
				"角斗士": ["（说明文字未采集）"],
				"枪锤": ["（说明文字未采集）"],
				"剑气": ["普通攻击时能打出剑气。", "剑气的攻击距离不受武器种类影响。"],
			},
			"source": "B @ 1:57",
		},
		{
			"name": "防御型",
			"left": ["神盾", "", "", "", "", ""],
			"right": ["", "", "", "", "", ""],
			"left_cost": [1, 0, 0, 0, 0, 0],
			"right_cost": [0, 0, 0, 0, 0, 0],
			"left_state": ["on", "", "", "", "", ""],
			"right_state": ["", "", "", "", "", ""],
			"desc": {"神盾": ["（说明文字未采集）"]},
			"source": "B @ 1:59",
		},
		{
			"name": "凭依技型",
			"left": ["调整呼吸", "", "", "大魔导", "", ""],
			"right": ["", "", "", "", "", ""],
			"left_cost": [2, 0, 0, 4, 0, 0],
			"right_cost": [0, 0, 0, 0, 0, 0],
			"left_state": ["on", "", "", "on", "", ""],
			"right_state": ["", "", "", "", "", ""],
			"desc": {
				"调整呼吸": ["（说明文字未采集）"],
				"大魔导": ["（说明文字未采集）"],
			},
			"source": "B @ 2:00",
		},
		{
			"name": "属性·状态型",
			"left": ["", "", "", "", "", ""],
			"right": ["", "", "", "", "", ""],
			"left_cost": [0, 0, 0, 0, 0, 0],
			"right_cost": [0, 0, 0, 0, 0, 0],
			"desc": {},
			"source": "B @ 2:00.5",
		},
		{
			"name": "技能变化型",
			"left": ["", "", "", "", "", ""],
			"right": ["", "", "", "", "", ""],
			"left_cost": [0, 0, 0, 0, 0, 0],
			"right_cost": [0, 0, 0, 0, 0, 0],
			"desc": {},
			"source": "B @ 2:01.5",
		},
		{
			"name": "（名称未采集）",
			"left": ["", "", "", "", "", ""],
			"right": ["", "", "", "", "", ""],
			"left_cost": [0, 0, 0, 0, 0, 0],
			"right_cost": [0, 0, 0, 0, 0, 0],
			"desc": {},
			"source": "B @ 2:01 页签",
		},
	]


static func status_rows() -> Array:
	return [
		{"name": "体力", "points": 50, "pips": 5, "icon": "heart", "desc": "提升最大体力。更加难以被打倒。"},
		{"name": "攻击", "points": 50, "pips": 5, "icon": "sword", "desc": "提升攻击力。提高使用武器给予敌人伤害。"},
		{"name": "防御", "points": 50, "pips": 5, "icon": "shield", "desc": "（说明文字未采集）"},
		{"name": "魔力", "points": 50, "pips": 5, "icon": "book", "desc": "（说明文字未采集）"},
		{"name": "敏捷", "points": 50, "pips": 5, "icon": "boot", "desc": "提升敏捷。提高攻击速度、攻击范围、部分奥义的连击数。"},
		{"name": "幸运", "points": 0, "pips": 0, "icon": "clover", "desc": "（说明文字未采集）"},
		{"name": "适应", "points": 0, "pips": 0, "icon": "drop", "desc": "（说明文字未采集）"},
	]


static func status_stats() -> Array:
	return [
		["最大体力", 2294], ["攻击力", 606], ["防御力", 849],
		["魔导力", 235], ["敏捷", 330], ["幸运", 100],
		["适应力", 300],
	]


static func settings_rows() -> Array:
	return [
		{"label": "语言设定 (Language)", "value": "简体中文", "choice": true},
		{"label": "BGM音量", "value": "200", "bar": 0.78},
		{"label": "SE音量", "value": "200", "bar": 0.78},
		{"label": "CV音量", "value": "200", "bar": 0.78},
		{"label": "手柄震动设定", "value": "开启"},
		{"label": "手柄按键设定", "value": ""},
		{"label": "键盘按键映射", "value": ""},
		{"label": "显示模式", "value": "窗口"},
		{"label": "分辨率", "value": "1920 x 1080"},
		{"label": "FPS", "value": "60"},
		{"label": "选择显示器", "value": "0"},
		{"label": "Direct 3D", "value": "9.0"},
		{"label": "Sound API", "value": "XAudio"},
		{"label": "游戏启动时加载所有粒子特效", "value": "关闭"},
		{"label": "减少画面闪烁", "value": "关闭"},
		{"label": "难度", "value": "中等", "green": true},
		{"label": "返回标题", "value": "", "gap": true},
	]


static func sample_dialogue_lines() -> Array[String]:
	# "\n" marks the line break exactly where the recording shows it (A @ 8:40).
	return ["又到了其他地方了吗……真是搞不懂。\n是刚刚的神把我们弄到这里来的吗……？"]


static func dialogue_source() -> String:
	return "A @ 8:40"
