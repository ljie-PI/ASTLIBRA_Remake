class_name Presentation3D
extends Node3D
## Read-only 45-degree 3D presentation layer for Option A cave altar greybox & M2 validation.
## Renders north-high modular cave terraces, real-time shadows, warm cave torches,
## ground drop shadows, projectile warning rings, and 360-degree hero/equipment presentation
## without ever writing back to EncounterSimulation.

enum ModelMode {
	GREYBOX_BOX,
	RIGGED_GLB,
}

const DEBUG_HERO_GLB_PATH: String = "res://assets/models/debug_hero/debug_hero.glb"

var model_mode: int = ModelMode.GREYBOX_BOX
var vfx_enabled: bool = true
var debug_overlay_enabled: bool = false

var _stage_root: Node3D
var _actors_root: Node3D
var _projectiles_root: Node3D
var _vfx_root: Node3D
var _debug_root: Node3D

var _hero_root: Node3D
var _hero_greybox: Node3D
var _hero_glb_instance: Node3D
var _hero_anim_player: AnimationPlayer
var _hero_current_anim: String = ""
var _hero_sword_visual: Node3D
var _hero_shield_visual: Node3D
var _hero_guard_aura: MeshInstance3D
var _hero_drop_shadow: MeshInstance3D

var _dummy_root: Node3D
var _dummy_mesh: MeshInstance3D
var _dummy_drop_shadow: MeshInstance3D
var _dummy_base_mat: StandardMaterial3D
var _dummy_telegraph_mat: StandardMaterial3D
var _dummy_hit_mat: StandardMaterial3D

var _projectile_nodes: Dictionary = {}
var _vfx_bursts: Array[Dictionary] = []

var _debug_player_cyl: MeshInstance3D
var _debug_melee_disc: MeshInstance3D
var _debug_dummy_cyl: MeshInstance3D


func setup(arena: PlayableArena3D) -> void:
	_clear_children()
	_setup_lighting()
	_stage_root = _make_group("StageRoot")
	_actors_root = _make_group("ActorsRoot")
	_projectiles_root = _make_group("ProjectilesRoot")
	_vfx_root = _make_group("VfxRoot")
	_debug_root = _make_group("DebugOverlayRoot")

	_build_stage(arena)
	_build_hero()
	_build_dummy()
	_build_debug_overlays()
	set_model_mode(model_mode)
	set_debug_overlay_enabled(debug_overlay_enabled)


func set_model_mode(mode: int) -> void:
	model_mode = mode
	if _hero_greybox == null:
		return
	if mode == ModelMode.RIGGED_GLB and _hero_glb_instance == null:
		_try_load_hero_glb()
	var use_glb: bool = (mode == ModelMode.RIGGED_GLB and _hero_glb_instance != null)
	_hero_greybox.visible = not use_glb
	if _hero_glb_instance != null:
		_hero_glb_instance.visible = use_glb


func has_loaded_glb() -> bool:
	return _hero_glb_instance != null


func set_vfx_enabled(enabled: bool) -> void:
	vfx_enabled = enabled
	if not vfx_enabled:
		clear_transient_effects()
		if _hero_guard_aura != null:
			_hero_guard_aura.visible = false


func set_debug_overlay_enabled(enabled: bool) -> void:
	debug_overlay_enabled = enabled
	if _debug_root != null:
		_debug_root.visible = enabled


func clear_transient_effects() -> void:
	for entry: Dictionary in _vfx_bursts:
		var node: Node3D = entry["node"] as Node3D
		if is_instance_valid(node):
			node.queue_free()
	_vfx_bursts.clear()


func reset_visuals(sim: EncounterSimulation) -> void:
	clear_transient_effects()
	for id_key: Variant in _projectile_nodes.keys():
		var pair: Dictionary = _projectile_nodes[id_key]
		var orb: Node3D = pair.get("orb") as Node3D
		var ring: Node3D = pair.get("ring") as Node3D
		if is_instance_valid(orb):
			orb.queue_free()
		if is_instance_valid(ring):
			ring.queue_free()
	_projectile_nodes.clear()
	_hero_current_anim = ""
	sync_from_simulation(sim, [])


func sync_from_simulation(sim: EncounterSimulation, tick_events: Array[CombatTypes.CombatEvent]) -> void:
	if _hero_root == null:
		return

	# Sync hero root & 360-degree yaw strictly from simulation.
	_hero_root.position = sim.player.foot_position
	_hero_root.rotation = Vector3(0.0, CoordinateSpace.facing_xz_to_yaw_rad(sim.player.facing_xz), 0.0)
	_sync_hero_pose(sim.player)

	# Ground drop shadow directly below hero (essential 45-degree jump height readability).
	var hero_ground_y: float = sim.arena.sample_ground_y_below(
		sim.player.foot_position.x,
		sim.player.foot_position.z,
		sim.player.foot_position.y
	)
	var height_above_ground: float = maxf(0.0, sim.player.foot_position.y - hero_ground_y)
	_hero_drop_shadow.position = Vector3(sim.player.foot_position.x, hero_ground_y + 0.025, sim.player.foot_position.z)
	var shadow_scale: float = clampf(1.0 - height_above_ground * 0.22, 0.45, 1.0)
	_hero_drop_shadow.scale = Vector3(shadow_scale, 1.0, shadow_scale)

	# Sync debug dummy.
	_dummy_root.position = sim.dummy.foot_position
	_dummy_root.rotation = Vector3(0.0, CoordinateSpace.facing_xz_to_yaw_rad(sim.dummy.facing_xz), 0.0)
	_dummy_root.visible = sim.dummy.hp > 0
	_dummy_drop_shadow.visible = sim.dummy.hp > 0
	var dummy_ground_y: float = sim.arena.sample_ground_y_below(
		sim.dummy.foot_position.x,
		sim.dummy.foot_position.z,
		sim.dummy.foot_position.y
	)
	_dummy_drop_shadow.position = Vector3(sim.dummy.foot_position.x, dummy_ground_y + 0.025, sim.dummy.foot_position.z)
	if sim.dummy.hit_flash_ticks > 0:
		_dummy_mesh.material_override = _dummy_hit_mat
	elif sim.dummy.telegraphing:
		_dummy_mesh.material_override = _dummy_telegraph_mat
	else:
		_dummy_mesh.material_override = _dummy_base_mat

	_sync_projectiles(sim.projectiles, sim.arena)
	_sync_debug_overlays(sim)
	_step_vfx_bursts()

	if vfx_enabled:
		for ev: CombatTypes.CombatEvent in tick_events:
			_handle_event_vfx(ev, sim)


func _clear_children() -> void:
	for child: Node in get_children():
		child.queue_free()
	_projectile_nodes.clear()
	_vfx_bursts.clear()
	_hero_glb_instance = null
	_hero_anim_player = null


func _make_group(group_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = group_name
	add_child(node)
	return node


func _setup_lighting() -> void:
	var env_node := WorldEnvironment.new()
	env_node.name = "CaveEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.10, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.40, 0.56, 1.0)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.09, 0.15, 1.0)
	env.fog_density = 0.012
	env_node.environment = env
	add_child(env_node)

	var key_light := DirectionalLight3D.new()
	key_light.name = "CaveKeyLight"
	key_light.light_color = Color(0.95, 0.88, 0.76, 1.0)
	key_light.light_energy = 1.25
	key_light.shadow_enabled = true
	key_light.rotation_degrees = Vector3(-52.0, 25.0, 0.0)
	add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.name = "CaveCoolRim"
	rim_light.light_color = Color(0.38, 0.62, 1.0, 1.0)
	rim_light.light_energy = 0.48
	rim_light.rotation_degrees = Vector3(-28.0, -135.0, 0.0)
	add_child(rim_light)


func _build_stage(arena: PlayableArena3D) -> void:
	# Base deep stone foundation beneath the modular stone floor tiles.
	var base := MeshInstance3D.new()
	base.name = "CaveFoundation"
	var base_box := BoxMesh.new()
	base_box.size = Vector3(arena.arena_xz_bounds.size.x + 2.0, 1.2, arena.arena_xz_bounds.size.y + 2.0)
	base.mesh = base_box
	base.position = Vector3(arena.arena_xz_bounds.get_center().x, -0.62, arena.arena_xz_bounds.get_center().y)
	base.material_override = _make_toon_mat(Color(0.11, 0.12, 0.16, 1.0))
	_stage_root.add_child(base)

	# Modular checkered stone floor tiles so 45-degree ground grid & movement read crisply.
	var tile_size: float = 2.125
	var cols: int = int(round(arena.arena_xz_bounds.size.x / tile_size))
	var rows: int = int(round(arena.arena_xz_bounds.size.y / tile_size))
	var tile_mat_a := _make_toon_mat(Color(0.24, 0.23, 0.26, 1.0))
	var tile_mat_b := _make_toon_mat(Color(0.20, 0.20, 0.24, 1.0))
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(tile_size - 0.06, 0.06, tile_size - 0.06)
	for ix: int in range(cols):
		for iz: int in range(rows):
			var tile := MeshInstance3D.new()
			tile.mesh = tile_mesh
			tile.position = Vector3(
				arena.arena_xz_bounds.position.x + (float(ix) + 0.5) * tile_size,
				-0.03,
				arena.arena_xz_bounds.position.y + (float(iz) + 0.5) * tile_size
			)
			tile.material_override = tile_mat_a if ((ix + iz) % 2 == 0) else tile_mat_b
			_stage_root.add_child(tile)

	# North-High / South-Open decorative cave perimeter cliff walls (north -Z and west -X only).
	var wall_mat := _make_toon_mat(Color(0.16, 0.16, 0.21, 1.0))
	_add_box_visual(_stage_root, "NorthCliffWall", Vector3(arena.arena_xz_bounds.size.x + 2.4, 4.8, 1.4), Vector3(0.0, 2.2, arena.arena_xz_bounds.position.y - 0.7), wall_mat)
	_add_box_visual(_stage_root, "WestCliffWall", Vector3(1.4, 4.2, arena.arena_xz_bounds.size.y + 1.2), Vector3(arena.arena_xz_bounds.position.x - 0.7, 1.9, 0.0), wall_mat)

	# Walkable terraces, steps, altar & stone pillars aligned strictly with PlayableArena3D blocks.
	for block: PlayableArena3D.ArenaBlock3D in arena.blocks:
		var col: Color
		match block.kind:
			"altar":
				col = Color(0.32, 0.29, 0.34, 1.0)
			"step":
				col = Color(0.36, 0.33, 0.32, 1.0)
			"pillar":
				col = Color(0.26, 0.25, 0.30, 1.0)
			_:
				col = Color(0.30, 0.28, 0.31, 1.0)
		var center: Vector3 = block.aabb.get_center()
		_add_box_visual(_stage_root, "Block_" + block.id, block.aabb.size, center, _make_toon_mat(col))

		# Warm stone top rim highlights terrace edges cleanly from 45 deg above.
		if not block.is_wall:
			var rim_size := Vector3(block.aabb.size.x + 0.06, 0.05, block.aabb.size.z + 0.06)
			var rim_pos := Vector3(center.x, block.top_y() - 0.025, center.z)
			_add_box_visual(_stage_root, "Rim_" + block.id, rim_size, rim_pos, _make_toon_mat(Color(0.58, 0.50, 0.36, 1.0)))
		else:
			# Mount warm cave torch atop carved pillars.
			_add_cave_torch(Vector3(center.x, block.top_y() + 0.25, center.z))

	# Two additional altar torches framing the northern encounter arena.
	_add_cave_torch(Vector3(-3.3, 2.3, -7.5))
	_add_cave_torch(Vector3(3.3, 2.3, -7.5))


func _add_cave_torch(pos: Vector3) -> void:
	var flame := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.20
	sphere.height = 0.42
	flame.mesh = sphere
	flame.position = pos
	flame.material_override = _make_unshaded_mat(Color(1.0, 0.72, 0.26, 1.0))
	_stage_root.add_child(flame)

	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 0.25, 0.0)
	light.light_color = Color(1.0, 0.64, 0.26, 1.0)
	light.light_energy = 2.6
	light.omni_range = 9.5
	light.omni_attenuation = 1.4
	_stage_root.add_child(light)


func _add_box_visual(parent: Node3D, node_name: String, size_3d: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = size_3d
	mi.mesh = box
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _build_hero() -> void:
	_hero_root = Node3D.new()
	_hero_root.name = "HeroPresentationRoot"
	_actors_root.add_child(_hero_root)

	_hero_drop_shadow = _make_ground_disc("HeroDropShadow", DebugTuning.DEBUG_PLAYER_RADIUS * 1.15, Color(0.02, 0.02, 0.05, 0.65))
	_actors_root.add_child(_hero_drop_shadow)

	# Greybox proxy with exact foot origin (0, 0, 0), facing +X.
	_hero_greybox = Node3D.new()
	_hero_greybox.name = "HeroGreyboxProxy"
	_hero_root.add_child(_hero_greybox)

	var h: float = DebugTuning.DEBUG_PLAYER_HEIGHT
	var w: float = DebugTuning.DEBUG_PLAYER_RADIUS * 1.35

	_add_box_visual(_hero_greybox, "Torso", Vector3(w * 0.85, h * 0.48, w * 0.95), Vector3(0.0, h * 0.52, 0.0), _make_toon_mat(Color(0.45, 0.28, 0.18, 1.0)))
	_add_box_visual(_hero_greybox, "Legs", Vector3(w * 0.72, h * 0.28, w * 0.80), Vector3(0.0, h * 0.14, 0.0), _make_toon_mat(Color(0.28, 0.10, 0.14, 1.0)))
	# Rear white twin headband ribbon cue so facing direction reads instantly from 45 deg above.
	_add_box_visual(_hero_greybox, "RibbonCue", Vector3(0.18, 0.62, 0.24), Vector3(-0.24, h * 0.62, 0.0), _make_toon_mat(Color(0.95, 0.94, 0.88, 1.0)))

	var head := MeshInstance3D.new()
	head.name = "Head"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = h * 0.13
	head_mesh.height = h * 0.26
	head.mesh = head_mesh
	head.position = Vector3(0.0, h * 0.87, 0.0)
	head.material_override = _make_toon_mat(Color(0.90, 0.78, 0.44, 1.0))
	_hero_greybox.add_child(head)

	_hero_sword_visual = _build_sword_mesh()
	_hero_sword_visual.position = Vector3(0.22, h * 0.54, 0.34)
	_hero_greybox.add_child(_hero_sword_visual)

	_hero_shield_visual = _build_shield_mesh()
	_hero_shield_visual.position = Vector3(0.24, h * 0.50, -0.34)
	_hero_greybox.add_child(_hero_shield_visual)

	# Translucent front guard arc aura (visible while guarding & VFX enabled).
	_hero_guard_aura = MeshInstance3D.new()
	_hero_guard_aura.name = "GuardArcAura"
	var aura_mesh := CylinderMesh.new()
	aura_mesh.top_radius = 0.85
	aura_mesh.bottom_radius = 0.85
	aura_mesh.height = 1.15
	_hero_guard_aura.mesh = aura_mesh
	_hero_guard_aura.position = Vector3(0.32, h * 0.52, 0.0)
	_hero_guard_aura.material_override = _make_transparent_mat(Color(0.35, 0.88, 1.0, 0.28))
	_hero_guard_aura.visible = false
	_hero_root.add_child(_hero_guard_aura)

	_try_load_hero_glb()


func _build_sword_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "SwordAttachment"
	_add_box_visual(root, "Blade", Vector3(1.05, 0.10, 0.05), Vector3(0.45, 0.0, 0.0), _make_toon_mat(Color(0.84, 0.88, 0.96, 1.0)))
	return root


func _build_shield_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "ShieldAttachment"
	var shield := MeshInstance3D.new()
	var shield_mesh := CylinderMesh.new()
	shield_mesh.top_radius = 0.30
	shield_mesh.bottom_radius = 0.30
	shield_mesh.height = 0.08
	shield.mesh = shield_mesh
	shield.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	shield.material_override = _make_toon_mat(Color(0.58, 0.22, 0.16, 1.0))
	root.add_child(shield)
	return root


func _try_load_hero_glb() -> void:
	if not ResourceLoader.exists(DEBUG_HERO_GLB_PATH):
		return
	var packed := ResourceLoader.load(DEBUG_HERO_GLB_PATH) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return
	inst.name = "HeroRiggedGLB"
	_hero_root.add_child(inst)
	_hero_glb_instance = inst
	_hero_anim_player = _find_animation_player(inst)
	_apply_engine_npr_overrides(inst)
	_attach_equipment_to_glb_skeleton(inst)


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


func _apply_engine_npr_overrides(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.name.containsn("Head") or mi.name.containsn("Hair"):
			mi.material_override = _make_toon_mat(Color(0.90, 0.78, 0.44, 1.0))
		elif mi.name.containsn("Legs") or mi.name.containsn("Boot"):
			mi.material_override = _make_toon_mat(Color(0.28, 0.11, 0.15, 1.0))
		else:
			mi.material_override = _make_toon_mat(Color(0.46, 0.29, 0.19, 1.0))
	for child: Node in node.get_children():
		_apply_engine_npr_overrides(child)


func _attach_equipment_to_glb_skeleton(root: Node3D) -> void:
	var skel := _find_skeleton(root)
	if skel == null:
		return
	var weapon_bone: int = skel.find_bone("WeaponSocket")
	if weapon_bone == -1:
		weapon_bone = skel.find_bone("Hand_R")
	if weapon_bone != -1:
		var weapon_attach := BoneAttachment3D.new()
		weapon_attach.name = "WeaponSocketAttachment"
		weapon_attach.bone_name = skel.get_bone_name(weapon_bone)
		skel.add_child(weapon_attach)
		weapon_attach.add_child(_build_sword_mesh())

	var shield_bone: int = skel.find_bone("ShieldSocket")
	if shield_bone == -1:
		shield_bone = skel.find_bone("Hand_L")
	if shield_bone != -1:
		var shield_attach := BoneAttachment3D.new()
		shield_attach.name = "ShieldSocketAttachment"
		shield_attach.bone_name = skel.get_bone_name(shield_bone)
		skel.add_child(shield_attach)
		shield_attach.add_child(_build_shield_mesh())


func _sync_hero_pose(player: PlayerController) -> void:
	if _hero_guard_aura != null:
		_hero_guard_aura.visible = vfx_enabled and player.is_guarding()

	if _hero_sword_visual != null and _hero_shield_visual != null:
		match player.action_state:
			CombatTypes.ActionState.ATTACK:
				_hero_sword_visual.rotation_degrees = Vector3(0.0, 45.0 if player.is_attack_active() else -55.0, 0.0)
				_hero_shield_visual.position = Vector3(0.16, DebugTuning.DEBUG_PLAYER_HEIGHT * 0.50, -0.34)
			CombatTypes.ActionState.GUARD:
				_hero_sword_visual.rotation_degrees = Vector3(0.0, -70.0, 0.0)
				_hero_shield_visual.position = Vector3(0.48, DebugTuning.DEBUG_PLAYER_HEIGHT * 0.52, 0.0)
			CombatTypes.ActionState.SKILL:
				_hero_sword_visual.rotation_degrees = Vector3(0.0, 0.0, 20.0)
				_hero_shield_visual.position = Vector3(0.24, DebugTuning.DEBUG_PLAYER_HEIGHT * 0.50, -0.34)
			_:
				_hero_sword_visual.rotation_degrees = Vector3(0.0, -25.0, -35.0)
				_hero_shield_visual.position = Vector3(0.24, DebugTuning.DEBUG_PLAYER_HEIGHT * 0.50, -0.34)

	if _hero_anim_player != null:
		var desired_anim: String = _map_state_to_anim(player.action_state)
		if desired_anim != "" and desired_anim != _hero_current_anim and _hero_anim_player.has_animation(desired_anim):
			_hero_anim_player.play(desired_anim)
			_hero_current_anim = desired_anim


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


func _build_dummy() -> void:
	_dummy_root = Node3D.new()
	_dummy_root.name = "DebugDummyPresentation"
	_actors_root.add_child(_dummy_root)

	_dummy_drop_shadow = _make_ground_disc("DummyDropShadow", DebugTuning.DEBUG_DUMMY_RADIUS * 1.15, Color(0.02, 0.02, 0.05, 0.65))
	_actors_root.add_child(_dummy_drop_shadow)

	_dummy_base_mat = _make_toon_mat(Color(0.62, 0.32, 0.36, 1.0))
	_dummy_telegraph_mat = _make_unshaded_mat(Color(1.0, 0.65, 0.18, 1.0))
	_dummy_hit_mat = _make_unshaded_mat(Color(1.0, 0.96, 0.96, 1.0))

	_dummy_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = DebugTuning.DEBUG_DUMMY_RADIUS * 0.78
	cyl.bottom_radius = DebugTuning.DEBUG_DUMMY_RADIUS * 0.95
	cyl.height = DebugTuning.DEBUG_DUMMY_HEIGHT
	_dummy_mesh.mesh = cyl
	_dummy_mesh.position = Vector3(0.0, DebugTuning.DEBUG_DUMMY_HEIGHT * 0.5, 0.0)
	_dummy_mesh.material_override = _dummy_base_mat
	_dummy_root.add_child(_dummy_mesh)

	# Front eye/crest facing indicator (+X) on the debug target.
	_add_box_visual(_dummy_root, "DummyCrest", Vector3(0.35, 0.24, 0.42), Vector3(DebugTuning.DEBUG_DUMMY_RADIUS * 0.75, DebugTuning.DEBUG_DUMMY_HEIGHT * 0.72, 0.0), _make_unshaded_mat(Color(1.0, 0.82, 0.32, 1.0)))


func _build_debug_overlays() -> void:
	_debug_player_cyl = _make_debug_cylinder("DebugPlayerCyl", DebugTuning.DEBUG_PLAYER_RADIUS, DebugTuning.DEBUG_PLAYER_HEIGHT, Color(0.2, 0.85, 0.4, 0.26))
	_debug_dummy_cyl = _make_debug_cylinder("DebugDummyCyl", DebugTuning.DEBUG_DUMMY_RADIUS, DebugTuning.DEBUG_DUMMY_HEIGHT, Color(0.95, 0.65, 0.2, 0.26))
	_debug_melee_disc = _make_ground_disc("DebugMeleeRange", DebugTuning.DEBUG_ATTACK_RANGE, Color(1.0, 0.25, 0.25, 0.32))
	_debug_root.add_child(_debug_melee_disc)


func _make_debug_cylinder(node_name: String, r: float, h: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = h
	mi.mesh = cyl
	mi.material_override = _make_transparent_mat(color)
	_debug_root.add_child(mi)
	return mi


func _make_ground_disc(node_name: String, r: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.02
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _make_transparent_mat(color)
	return mi


func _sync_debug_overlays(sim: EncounterSimulation) -> void:
	if not debug_overlay_enabled:
		return
	_debug_player_cyl.position = sim.player.foot_position + Vector3(0.0, DebugTuning.DEBUG_PLAYER_HEIGHT * 0.5, 0.0)
	_debug_dummy_cyl.visible = sim.dummy.hp > 0
	_debug_dummy_cyl.position = sim.dummy.foot_position + Vector3(0.0, DebugTuning.DEBUG_DUMMY_HEIGHT * 0.5, 0.0)
	_debug_melee_disc.visible = sim.player.is_attack_active()
	_debug_melee_disc.position = sim.player.foot_position + Vector3(0.0, 0.05, 0.0)


func _sync_projectiles(projectiles: Array[CombatTypes.Projectile3D], arena: PlayableArena3D) -> void:
	var live_ids: Dictionary = {}
	for proj: CombatTypes.Projectile3D in projectiles:
		live_ids[proj.id] = true
		var pair: Dictionary = _projectile_nodes.get(proj.id, {})
		if pair.is_empty():
			var orb := MeshInstance3D.new()
			orb.name = "Projectile_%d" % proj.id
			var sphere := SphereMesh.new()
			sphere.radius = proj.radius
			sphere.height = proj.radius * 2.0
			orb.mesh = sphere
			var is_player: bool = proj.faction == CombatTypes.Faction.PLAYER
			orb.material_override = _make_unshaded_mat(Color(0.42, 0.88, 1.0, 1.0) if is_player else Color(1.0, 0.38, 0.16, 1.0))
			_projectiles_root.add_child(orb)

			# Ground warning/shadow ring directly beneath projectile for crisp 45-degree depth judgment.
			var ring_col := Color(0.28, 0.72, 1.0, 0.45) if is_player else Color(1.0, 0.24, 0.16, 0.55)
			var ring := _make_ground_disc("ProjectileRing_%d" % proj.id, proj.radius * 1.45, ring_col)
			_projectiles_root.add_child(ring)

			pair = {"orb": orb, "ring": ring}
			_projectile_nodes[proj.id] = pair

		var orb_node: MeshInstance3D = pair["orb"]
		var ring_node: MeshInstance3D = pair["ring"]
		orb_node.position = proj.position
		var g_y: float = arena.sample_ground_y_below(proj.position.x, proj.position.z, proj.position.y)
		ring_node.position = Vector3(proj.position.x, g_y + 0.035, proj.position.z)

	for id_key: Variant in _projectile_nodes.keys():
		if not live_ids.has(id_key):
			var stale: Dictionary = _projectile_nodes[id_key]
			var orb_s: Node3D = stale.get("orb") as Node3D
			var ring_s: Node3D = stale.get("ring") as Node3D
			if is_instance_valid(orb_s):
				orb_s.queue_free()
			if is_instance_valid(ring_s):
				ring_s.queue_free()
			_projectile_nodes.erase(id_key)


func _handle_event_vfx(ev: CombatTypes.CombatEvent, sim: EncounterSimulation) -> void:
	match ev.type:
		"melee_hit", "skill_hit":
			_spawn_burst(sim.dummy.foot_position + Vector3(0.0, DebugTuning.DEBUG_DUMMY_HEIGHT * 0.55, 0.0), Color(1.0, 0.92, 0.45, 1.0), 0.65, 10)
		"guard_block":
			var shield_pos := sim.player.foot_position + Vector3(sim.player.facing_xz.x * 0.6, DebugTuning.DEBUG_PLAYER_HEIGHT * 0.55, sim.player.facing_xz.y * 0.6)
			_spawn_burst(shield_pos, Color(0.55, 0.94, 1.0, 1.0), 0.72, 12)
		"player_hit":
			_spawn_burst(sim.player.foot_position + Vector3(0.0, DebugTuning.DEBUG_PLAYER_HEIGHT * 0.55, 0.0), Color(1.0, 0.25, 0.25, 1.0), 0.65, 12)


func _spawn_burst(pos_3d: Vector3, color: Color, radius: float, ttl_ticks: int) -> void:
	var burst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	burst.mesh = sphere
	burst.position = pos_3d
	burst.material_override = _make_unshaded_mat(color)
	_vfx_root.add_child(burst)
	_vfx_bursts.append({"node": burst, "ttl": ttl_ticks})


func _step_vfx_bursts() -> void:
	var remaining: Array[Dictionary] = []
	for entry: Dictionary in _vfx_bursts:
		var ttl: int = int(entry["ttl"]) - 1
		var node: Node3D = entry["node"] as Node3D
		if ttl <= 0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
		else:
			entry["ttl"] = ttl
			node.scale = Vector3.ONE * (float(ttl) / 10.0)
			remaining.append(entry)
	_vfx_bursts = remaining


func _make_toon_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	mat.roughness = 0.85
	return mat


func _make_unshaded_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat


func _make_transparent_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	return mat
