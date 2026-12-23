class_name CombatTypes
extends RefCounted
## Shared data models for deterministic 45-degree 3D simulation, event logging, and replay.

enum ActionState {
	IDLE,
	RUN,
	JUMP,
	ATTACK,
	GUARD,
	SKILL,
	HITSTUN,
}

enum Faction {
	PLAYER,
	ENEMY,
}


static func action_state_name(state: int) -> String:
	match state:
		ActionState.IDLE:
			return "idle"
		ActionState.RUN:
			return "run"
		ActionState.JUMP:
			return "jump"
		ActionState.ATTACK:
			return "attack"
		ActionState.GUARD:
			return "guard"
		ActionState.SKILL:
			return "skill"
		ActionState.HITSTUN:
			return "hitstun"
		_:
			return "unknown"


class InputFrame:
	extends RefCounted
	var move_screen_x: int = 0
	var move_screen_y: int = 0
	var jump_pressed: bool = false
	var attack_pressed: bool = false
	var guard_held: bool = false
	var skill_pressed: bool = false
	var swap_equip_pressed: bool = false

	func _init(
		p_move_x: int = 0,
		p_move_y: int = 0,
		p_jump: bool = false,
		p_attack: bool = false,
		p_guard: bool = false,
		p_skill: bool = false,
		p_swap_equip: bool = false
	) -> void:
		move_screen_x = clampi(p_move_x, -1, 1)
		move_screen_y = clampi(p_move_y, -1, 1)
		jump_pressed = p_jump
		attack_pressed = p_attack
		guard_held = p_guard
		skill_pressed = p_skill
		swap_equip_pressed = p_swap_equip

	func to_dict() -> Dictionary:
		return {
			"move_x": move_screen_x,
			"move_y": move_screen_y,
			"jump": jump_pressed,
			"attack": attack_pressed,
			"guard": guard_held,
			"skill": skill_pressed,
			"swap_equip": swap_equip_pressed,
		}

	static func from_dict(data: Dictionary) -> InputFrame:
		return InputFrame.new(
			int(data.get("move_x", 0)),
			int(data.get("move_y", 0)),
			bool(data.get("jump", false)),
			bool(data.get("attack", false)),
			bool(data.get("guard", false)),
			bool(data.get("skill", false)),
			bool(data.get("swap_equip", false))
		)


class Projectile3D:
	extends RefCounted
	var id: int
	var faction: int
	var skill_id: String
	var position: Vector3
	var velocity: Vector3
	var radius: float
	var damage: int
	var ttl_ticks: int
	var active: bool = true

	func _init(
		p_id: int,
		p_faction: int,
		p_skill_id: String,
		p_position: Vector3,
		p_velocity: Vector3,
		p_radius: float,
		p_damage: int,
		p_ttl_ticks: int
	) -> void:
		id = p_id
		faction = p_faction
		skill_id = p_skill_id
		position = p_position
		velocity = p_velocity
		radius = p_radius
		damage = p_damage
		ttl_ticks = p_ttl_ticks

	func snapshot() -> Dictionary:
		return {
			"id": id,
			"faction": faction,
			"skill_id": skill_id,
			"x": snappedf(position.x, 0.01),
			"y": snappedf(position.y, 0.01),
			"z": snappedf(position.z, 0.01),
			"ttl": ttl_ticks,
			"active": active,
		}


class CombatEvent:
	extends RefCounted
	var tick: int
	var type: String
	var actor_id: String
	var target_id: String
	var detail: Dictionary

	func _init(
		p_tick: int,
		p_type: String,
		p_actor_id: String,
		p_target_id: String = "",
		p_detail: Dictionary = {}
	) -> void:
		tick = p_tick
		type = p_type
		actor_id = p_actor_id
		target_id = p_target_id
		detail = p_detail.duplicate(true)

	func to_dict() -> Dictionary:
		return {
			"tick": tick,
			"type": type,
			"actor": actor_id,
			"target": target_id,
			"detail": detail,
		}
