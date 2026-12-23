class_name HeroAssembly3D
extends Node3D
## Engine-assembled 3D hero scene separated from imported debug_hero.glb per docs/ENGINEERING.md.
## Holds NPR cel-shaded ShaderMaterial overrides, animation loop policy, and hot-swappable
## WeaponSocket / ShieldSocket equipment bindings so Blender .glb reimports preserve configuration.

const HERO_GLB_PATH: String = "res://assets/models/debug_hero/debug_hero.glb"
const NPR_TOON_SHADER_PATH: String = "res://src/presentation/npr_toon.gdshader"
const NPR_OUTLINE_SHADER_PATH: String = "res://src/presentation/npr_outline.gdshader"

const WEAPON_ASSET_PATHS: Dictionary = {
	"debug_sword_v1": "res://assets/models/debug_equipment/debug_sword_v1.glb",
	"debug_sword_v2": "res://assets/models/debug_equipment/debug_sword_v2.glb",
}

const SHIELD_ASSET_PATHS: Dictionary = {
	"debug_shield_v1": "res://assets/models/debug_equipment/debug_shield_v1.glb",
	"debug_shield_v2": "res://assets/models/debug_equipment/debug_shield_v2.glb",
}

const LOOPING_CLIPS: Array[String] = ["idle", "run", "guard"]
const ONESHOT_CLIPS: Array[String] = ["jump", "attack"]

var _model_instance: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _weapon_attachment: BoneAttachment3D
var _shield_attachment: BoneAttachment3D
var _weapon_visual: Node3D
var _shield_visual: Node3D

var _current_anim: String = ""
var _equipped_weapon_id: String = ""
var _equipped_shield_id: String = ""
var _missing_asset_ids: Array[String] = []

var _toon_shader: Shader
var _outline_shader: Shader


func setup() -> bool:
	_clear_assembly()
	_toon_shader = ResourceLoader.load(NPR_TOON_SHADER_PATH) as Shader
	_outline_shader = ResourceLoader.load(NPR_OUTLINE_SHADER_PATH) as Shader

	if not ResourceLoader.exists(HERO_GLB_PATH):
		return false
	var packed := ResourceLoader.load(HERO_GLB_PATH) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false

	inst.name = "ImportedHeroGLB"
	add_child(inst)
	_model_instance = inst
	_skeleton = _find_skeleton(inst)
	_anim_player = _find_animation_player(inst)

	_configure_animation_loops()
	_apply_npr_material_overrides(inst)
	_bind_equipment_sockets()
	equip_weapon("debug_sword_v1")
	equip_shield("debug_shield_v1")
	return true


func is_loaded() -> bool:
	return _model_instance != null and _skeleton != null


func get_skeleton() -> Skeleton3D:
	return _skeleton


func get_animation_player() -> AnimationPlayer:
	return _anim_player


func get_equipped_weapon_id() -> String:
	return _equipped_weapon_id


func get_equipped_shield_id() -> String:
	return _equipped_shield_id


func get_missing_asset_ids() -> Array[String]:
	return _missing_asset_ids.duplicate()


func has_mesh_named(mesh_name: String) -> bool:
	if _model_instance == null:
		return false
	return _find_mesh_named(_model_instance, mesh_name) != null


func equip_weapon(item_id: String) -> bool:
	if item_id == _equipped_weapon_id and _weapon_visual != null:
		return true
	_equipped_weapon_id = item_id
	if _weapon_visual != null and is_instance_valid(_weapon_visual):
		_weapon_visual.queue_free()
		_weapon_visual = null
	if _weapon_attachment == null:
		return false

	var asset_path: String = str(WEAPON_ASSET_PATHS.get(item_id, ""))
	var mounted: Node3D = _instantiate_equipment_glb(item_id, asset_path)
	if mounted == null:
		return false
	mounted.name = "EquippedWeapon_" + item_id
	# Slightly pitch blade forward/down for readable 45-degree combat stance.
	mounted.rotation_degrees = Vector3(0.0, 0.0, -14.0)
	_weapon_attachment.add_child(mounted)
	_weapon_visual = mounted
	return true


func equip_shield(item_id: String) -> bool:
	if item_id == _equipped_shield_id and _shield_visual != null:
		return true
	_equipped_shield_id = item_id
	if _shield_visual != null and is_instance_valid(_shield_visual):
		_shield_visual.queue_free()
		_shield_visual = null
	if _shield_attachment == null:
		return false

	var asset_path: String = str(SHIELD_ASSET_PATHS.get(item_id, ""))
	var mounted: Node3D = _instantiate_equipment_glb(item_id, asset_path)
	if mounted == null:
		return false
	mounted.name = "EquippedShield_" + item_id
	_shield_attachment.add_child(mounted)
	_shield_visual = mounted
	return true


func sync_from_player(player: PlayerController) -> void:
	if not is_loaded():
		return
	if player.weapon_id != _equipped_weapon_id:
		equip_weapon(player.weapon_id)
	if player.shield_id != _equipped_shield_id:
		equip_shield(player.shield_id)

	if _anim_player != null:
		var desired_anim: String = _map_state_to_anim(player.action_state)
		if desired_anim != "" and _anim_player.has_animation(desired_anim):
			var needs_restart: bool = (
				desired_anim != _current_anim
				or (desired_anim in ONESHOT_CLIPS and player.action_tick <= 1)
			)
			if needs_restart:
				_anim_player.play(desired_anim)
				_current_anim = desired_anim


func reset_pose(player: PlayerController) -> void:
	_current_anim = ""
	sync_from_player(player)


func make_npr_material(albedo: Color, rim_strength: float = 0.28, with_outline: bool = true, outline_width: float = 0.013) -> Material:
	if _toon_shader == null:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = albedo
		fallback.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		fallback.specular_mode = BaseMaterial3D.SPECULAR_TOON
		fallback.roughness = 0.85
		return fallback

	var mat := ShaderMaterial.new()
	mat.shader = _toon_shader
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("rim_strength", rim_strength)
	if with_outline and _outline_shader != null:
		var outline := ShaderMaterial.new()
		outline.shader = _outline_shader
		outline.set_shader_parameter("outline_color", Color(0.05, 0.04, 0.07, 1.0))
		outline.set_shader_parameter("outline_width", outline_width)
		mat.next_pass = outline
	return mat


func _clear_assembly() -> void:
	for child: Node in get_children():
		child.queue_free()
	_model_instance = null
	_skeleton = null
	_anim_player = null
	_weapon_attachment = null
	_shield_attachment = null
	_weapon_visual = null
	_shield_visual = null
	_current_anim = ""
	_equipped_weapon_id = ""
	_equipped_shield_id = ""
	_missing_asset_ids.clear()


func _configure_animation_loops() -> void:
	if _anim_player == null:
		return
	for clip_name: String in LOOPING_CLIPS:
		if _anim_player.has_animation(clip_name):
			var anim: Animation = _anim_player.get_animation(clip_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
	for clip_name: String in ONESHOT_CLIPS:
		if _anim_player.has_animation(clip_name):
			var anim: Animation = _anim_player.get_animation(clip_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE


func _bind_equipment_sockets() -> void:
	if _skeleton == null:
		return
	var weapon_bone: int = _skeleton.find_bone("WeaponSocket")
	if weapon_bone == -1:
		weapon_bone = _skeleton.find_bone("Hand_R")
	if weapon_bone != -1:
		_weapon_attachment = BoneAttachment3D.new()
		_weapon_attachment.name = "WeaponSocketAttachment"
		_weapon_attachment.bone_name = _skeleton.get_bone_name(weapon_bone)
		_skeleton.add_child(_weapon_attachment)

	var shield_bone: int = _skeleton.find_bone("ShieldSocket")
	if shield_bone == -1:
		shield_bone = _skeleton.find_bone("Hand_L")
	if shield_bone != -1:
		_shield_attachment = BoneAttachment3D.new()
		_shield_attachment.name = "ShieldSocketAttachment"
		_shield_attachment.bone_name = _skeleton.get_bone_name(shield_bone)
		_skeleton.add_child(_shield_attachment)


func _instantiate_equipment_glb(item_id: String, asset_path: String) -> Node3D:
	if asset_path.is_empty() or not ResourceLoader.exists(asset_path):
		if not _missing_asset_ids.has(item_id):
			_missing_asset_ids.append(item_id)
		push_warning("HeroAssembly3D: Missing equipment asset for id '%s' (path='%s')" % [item_id, asset_path])
		return null
	var packed := ResourceLoader.load(asset_path) as PackedScene
	if packed == null:
		if not _missing_asset_ids.has(item_id):
			_missing_asset_ids.append(item_id)
		return null
	var inst := packed.instantiate() as Node3D
	if inst != null:
		_apply_npr_to_equipment(inst)
	return inst


func _apply_npr_material_overrides(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for surf_idx: int in range(mi.mesh.get_surface_count()):
				var src_mat: Material = mi.mesh.surface_get_material(surf_idx)
				var base_col: Color = _extract_albedo(src_mat, _fallback_color_for_mesh(mi.name))
				var rim: float = 0.42 if mi.name.containsn("Hair") or mi.name.containsn("Ribbon") else 0.26
				mi.set_surface_override_material(surf_idx, make_npr_material(base_col, rim, true, 0.012))
	for child: Node in node.get_children():
		_apply_npr_material_overrides(child)


func _apply_npr_to_equipment(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for surf_idx: int in range(mi.mesh.get_surface_count()):
				var src_mat: Material = mi.mesh.surface_get_material(surf_idx)
				var base_col: Color = _extract_albedo(src_mat, Color(0.82, 0.85, 0.90, 1.0))
				mi.set_surface_override_material(surf_idx, make_npr_material(base_col, 0.36, true, 0.009))
	for child: Node in node.get_children():
		_apply_npr_to_equipment(child)


func _extract_albedo(mat: Material, fallback: Color) -> Color:
	if mat is StandardMaterial3D:
		return (mat as StandardMaterial3D).albedo_color
	return fallback


func _fallback_color_for_mesh(mesh_name: String) -> Color:
	if mesh_name.containsn("Hair"):
		return Color(0.92, 0.78, 0.38, 1.0)
	if mesh_name.containsn("Head"):
		return Color(0.94, 0.80, 0.68, 1.0)
	if mesh_name.containsn("Ribbon"):
		return Color(0.95, 0.94, 0.88, 1.0)
	if mesh_name.containsn("Legs") or mesh_name.containsn("Boot"):
		return Color(0.32, 0.10, 0.15, 1.0)
	return Color(0.46, 0.28, 0.18, 1.0)


func _map_state_to_anim(state: int) -> String:
	match state:
		CombatTypes.ActionState.RUN:
			return "run"
		CombatTypes.ActionState.JUMP:
			return "jump"
		CombatTypes.ActionState.ATTACK, CombatTypes.ActionState.SKILL:
			return "attack"
		CombatTypes.ActionState.GUARD:
			return "guard"
		_:
			return "idle"


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child: Node in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _find_mesh_named(node: Node, target_name: String) -> MeshInstance3D:
	if node is MeshInstance3D and node.name == target_name:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found := _find_mesh_named(child, target_name)
		if found != null:
			return found
	return null
