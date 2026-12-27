class_name RiggedActorAssembly3D
extends Node3D
## Engine-side assembly wrapper for imported rigged GLB actors (karon, enemy_skeleton_swordsman,
## enemy_flier). Decouples NPR material overrides, animation loop policy, socket attachments,
## and combat visual feedback states from the raw Blender .glb export.

var _glb_path: String = ""
var _expected_prefix: String = ""
var _model_instance: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _weapon_attachment: BoneAttachment3D

var _loop_clips: Array[String] = []
var _oneshot_clips: Array[String] = []
var _current_anim: String = ""
var _visual_state: String = "normal"

var _surface_count: int = 0
var _material_names: Array[String] = []
var _prefix_mismatches: Array[String] = []
var _normal_overrides: Dictionary = {}

var _hit_mat: StandardMaterial3D
var _telegraph_mat: Material
var _broken_mat: Material


func setup(
	glb_path: String,
	expected_prefix: String,
	loop_clips: Array[String],
	oneshot_clips: Array[String]
) -> bool:
	_clear_assembly()
	_glb_path = glb_path
	_expected_prefix = expected_prefix
	_loop_clips = loop_clips.duplicate()
	_oneshot_clips = oneshot_clips.duplicate()

	if not ResourceLoader.exists(glb_path):
		return false
	var packed := ResourceLoader.load(glb_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false

	inst.name = "ImportedActorGLB"
	add_child(inst)
	_model_instance = inst
	_skeleton = _find_skeleton(inst)
	_anim_player = _find_animation_player(inst)

	_configure_animation_loops()
	var report: Dictionary = NprMaterialLibrary.apply_to_subtree(inst, expected_prefix)
	_surface_count = int(report["surface_count"])
	_material_names = report["material_names"]
	_prefix_mismatches = report["prefix_mismatches"]
	_normal_overrides = report["normal_overrides"]
	_bind_optional_weapon_socket()
	_init_feedback_materials()
	return _skeleton != null


func is_loaded() -> bool:
	return _model_instance != null and _skeleton != null


func get_glb_path() -> String:
	return _glb_path


func get_skeleton() -> Skeleton3D:
	return _skeleton


func get_animation_player() -> AnimationPlayer:
	return _anim_player


func get_weapon_attachment() -> BoneAttachment3D:
	return _weapon_attachment


func get_current_anim() -> String:
	return _current_anim


func get_surface_count() -> int:
	return _surface_count


func get_material_names() -> Array[String]:
	return _material_names.duplicate()


func get_prefix_mismatches() -> Array[String]:
	return _prefix_mismatches.duplicate()


func has_all_npr_overrides() -> bool:
	if _normal_overrides.is_empty():
		return false
	for mi: Variant in _normal_overrides.keys():
		var mesh_inst := mi as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		for surf_idx: int in range(mesh_inst.mesh.get_surface_count()):
			if not (mesh_inst.get_surface_override_material(surf_idx) is ShaderMaterial):
				return false
	return true


func compute_local_aabb() -> AABB:
	var combined := AABB()
	var has_any := false
	for mi: Variant in _normal_overrides.keys():
		var mesh_inst := mi as MeshInstance3D
		if mesh_inst == null:
			continue
		var rel_xform: Transform3D = _get_transform_relative_to_self(mesh_inst)
		var box: AABB = rel_xform * mesh_inst.get_aabb()
		if not has_any:
			combined = box
			has_any = true
		else:
			combined = combined.merge(box)
	return combined


func play_clip(clip_name: String, force_restart: bool = false) -> bool:
	if _anim_player == null or not _anim_player.has_animation(clip_name):
		return false
	if force_restart or clip_name != _current_anim:
		_anim_player.play(clip_name)
		_current_anim = clip_name
	return true


func reset_pose(default_clip: String = "idle") -> void:
	_current_anim = ""
	set_visual_state("normal")
	play_clip(default_clip, true)


func set_visual_state(state_name: String) -> void:
	if state_name == _visual_state:
		return
	_visual_state = state_name
	for mi: Variant in _normal_overrides.keys():
		var mesh_inst := mi as MeshInstance3D
		if mesh_inst == null or not is_instance_valid(mesh_inst) or mesh_inst.mesh == null:
			continue
		var normal_list: Array = _normal_overrides[mi]
		for surf_idx: int in range(mesh_inst.mesh.get_surface_count()):
			match state_name:
				"hit":
					mesh_inst.set_surface_override_material(surf_idx, _hit_mat)
				"telegraph":
					mesh_inst.set_surface_override_material(surf_idx, _telegraph_mat)
				"broken":
					mesh_inst.set_surface_override_material(surf_idx, _broken_mat)
				_:
					if surf_idx < normal_list.size():
						mesh_inst.set_surface_override_material(surf_idx, normal_list[surf_idx])


func _clear_assembly() -> void:
	for child: Node in get_children():
		child.queue_free()
	_model_instance = null
	_skeleton = null
	_anim_player = null
	_weapon_attachment = null
	_current_anim = ""
	_visual_state = "normal"
	_surface_count = 0
	_material_names.clear()
	_prefix_mismatches.clear()
	_normal_overrides.clear()


func _configure_animation_loops() -> void:
	if _anim_player == null:
		return
	for clip_name: String in _loop_clips:
		if _anim_player.has_animation(clip_name):
			var anim: Animation = _anim_player.get_animation(clip_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
	for clip_name: String in _oneshot_clips:
		if _anim_player.has_animation(clip_name):
			var anim: Animation = _anim_player.get_animation(clip_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE


func _bind_optional_weapon_socket() -> void:
	if _skeleton == null:
		return
	var weapon_bone: int = _skeleton.find_bone("WeaponSocket")
	if weapon_bone != -1:
		_weapon_attachment = BoneAttachment3D.new()
		_weapon_attachment.name = "WeaponSocketAttachment"
		_weapon_attachment.bone_name = _skeleton.get_bone_name(weapon_bone)
		_skeleton.add_child(_weapon_attachment)


func _init_feedback_materials() -> void:
	_hit_mat = StandardMaterial3D.new()
	_hit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hit_mat.albedo_color = Color(1.0, 0.96, 0.96, 1.0)
	_telegraph_mat = NprMaterialLibrary.build_material({
		"albedo": Color(1.0, 0.62, 0.22, 1.0),
		"shadow_tint": Color(0.75, 0.42, 0.18, 1.0),
		"rim_color": Color(1.0, 0.85, 0.42, 1.0),
		"rim_strength": 0.90,
		"outline_width": 0.011,
	})
	_broken_mat = NprMaterialLibrary.build_material({
		"albedo": Color(0.95, 0.82, 0.30, 1.0),
		"shadow_tint": Color(0.58, 0.48, 0.24, 1.0),
		"rim_color": Color(1.0, 0.94, 0.56, 1.0),
		"rim_strength": 0.85,
		"outline_width": 0.011,
	})


func _get_transform_relative_to_self(node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != self:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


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
