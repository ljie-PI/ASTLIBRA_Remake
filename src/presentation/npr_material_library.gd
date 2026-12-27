class_name NprMaterialLibrary
extends RefCounted
## Shared NPR cel-shading & inverted-hull outline material factory keyed by Blender material prefixes
## (HeroBasic_, Karon_, Skeleton_, Flier_, plus equipment SwordV*/ShieldV* and legacy debug Hero*Mat).
## Tuning protects dark-cave readability (background ~0.05..0.10) and disables inverted-hull outlines on
## facial/eye/cavity surfaces so small recessed features never bloat into solid black blotches.

const NPR_TOON_SHADER_PATH: String = "res://src/presentation/npr_toon.gdshader"
const NPR_OUTLINE_SHADER_PATH: String = "res://src/presentation/npr_outline.gdshader"

static var _toon_shader: Shader
static var _outline_shader: Shader


static func get_toon_shader() -> Shader:
	if _toon_shader == null:
		_toon_shader = ResourceLoader.load(NPR_TOON_SHADER_PATH) as Shader
	return _toon_shader


static func get_outline_shader() -> Shader:
	if _outline_shader == null:
		_outline_shader = ResourceLoader.load(NPR_OUTLINE_SHADER_PATH) as Shader
	return _outline_shader


static func extract_albedo(mat: Material, fallback: Color) -> Color:
	if mat is StandardMaterial3D:
		return (mat as StandardMaterial3D).albedo_color
	return fallback


## Resolves NPR shader parameters for a given Blender material name and base albedo.
static func resolve_profile(mat_name: String, base_albedo: Color) -> Dictionary:
	var p := {
		"albedo": base_albedo,
		"shadow_tint": Color(0.42, 0.46, 0.62, 1.0),
		"rim_color": Color(0.95, 0.88, 0.72, 1.0),
		"rim_strength": 0.28,
		"rim_power": 3.2,
		"specular_strength": 0.14,
		"specular_shininess": 24.0,
		"with_outline": true,
		"outline_color": Color(0.05, 0.04, 0.07, 1.0),
		"outline_width": 0.011,
	}

	if mat_name.begins_with("HeroBasic_"):
		match mat_name:
			"HeroBasic_Feature":
				p["with_outline"] = false
				p["rim_strength"] = 0.08
				p["specular_strength"] = 0.20
			"HeroBasic_Hair", "HeroBasic_Ribbon":
				p["rim_strength"] = 0.44
				p["outline_width"] = 0.011
			"HeroBasic_Skin":
				p["shadow_tint"] = Color(0.50, 0.46, 0.58, 1.0)
				p["rim_strength"] = 0.24
				p["outline_width"] = 0.010
			"HeroBasic_Buckle":
				p["rim_strength"] = 0.46
				p["specular_strength"] = 0.34
				p["outline_width"] = 0.009
			"HeroBasic_Tunic":
				p["shadow_tint"] = Color(0.46, 0.48, 0.64, 1.0)
				p["rim_strength"] = 0.34
				p["outline_width"] = 0.011
			_:
				# Dark hero accessories (Belt, Bracer, Boots, BootSole, Trim, Pants): boost shadow fill & rim.
				p["shadow_tint"] = Color(0.52, 0.56, 0.74, 1.0)
				p["rim_color"] = Color(0.95, 0.90, 0.78, 1.0)
				p["rim_strength"] = 0.52
				p["rim_power"] = 2.8
				p["outline_width"] = 0.011
		return p

	if mat_name.begins_with("Karon_"):
		# Karon is a 0.44 m black-feathered crow in a dark cave: thin outline and strong cool-silver rim
		# keep the silhouette readable without turning black feathers grey.
		p["outline_color"] = Color(0.03, 0.03, 0.06, 1.0)
		p["outline_width"] = 0.0055
		match mat_name:
			"Karon_Eye":
				p["with_outline"] = false
				p["rim_strength"] = 0.16
				p["specular_strength"] = 0.55
				p["specular_shininess"] = 40.0
			"Karon_Beak", "Karon_Belly":
				p["shadow_tint"] = Color(0.54, 0.60, 0.80, 1.0)
				p["rim_color"] = Color(0.84, 0.90, 1.0, 1.0)
				p["rim_strength"] = 0.68
				p["rim_power"] = 2.6
				p["specular_strength"] = 0.24
				p["outline_width"] = 0.005
			_:
				# Karon_Body, Karon_Wing, Karon_Tail, Karon_Leg (albedo lum 0.14..0.21).
				# Lift dark-cave silhouette separation via a stronger cool-silver rim and blue shadow fill.
				p["albedo"] = base_albedo.lightened(0.06)
				p["shadow_tint"] = Color(0.64, 0.72, 0.96, 1.0)
				p["rim_color"] = Color(0.74, 0.86, 1.0, 1.0)
				p["rim_strength"] = 1.28
				p["rim_power"] = 1.9
				p["specular_strength"] = 0.28
		return p

	if mat_name.begins_with("Skeleton_"):
		p["outline_width"] = 0.010
		match mat_name:
			"Skeleton_Cavity":
				p["with_outline"] = false
				p["rim_strength"] = 0.05
			"Skeleton_Bone":
				p["shadow_tint"] = Color(0.42, 0.48, 0.66, 1.0)
				p["rim_color"] = Color(0.96, 0.92, 0.80, 1.0)
				p["rim_strength"] = 0.34
			_:
				# Skeleton_Steel, Skeleton_Iron, Skeleton_Rust.
				p["shadow_tint"] = Color(0.48, 0.52, 0.68, 1.0)
				p["rim_strength"] = 0.46
				p["specular_strength"] = 0.32
				p["outline_width"] = 0.009
		return p

	if mat_name.begins_with("Flier_"):
		p["outline_width"] = 0.007
		match mat_name:
			"Flier_Wing", "Flier_Beak":
				p["shadow_tint"] = Color(0.46, 0.52, 0.70, 1.0)
				p["rim_color"] = Color(0.90, 0.93, 1.0, 1.0)
				p["rim_strength"] = 0.44
			_:
				# Flier_Body, Flier_FeatherDark.
				p["shadow_tint"] = Color(0.52, 0.58, 0.78, 1.0)
				p["rim_color"] = Color(0.84, 0.90, 1.0, 1.0)
				p["rim_strength"] = 0.66
				p["rim_power"] = 2.6
		return p

	if mat_name.begins_with("SwordV") or mat_name.begins_with("ShieldV"):
		p["rim_strength"] = 0.38
		p["specular_strength"] = 0.30
		p["outline_width"] = 0.009
		return p

	return p


static func build_material(profile: Dictionary) -> Material:
	var toon: Shader = get_toon_shader()
	var albedo: Color = profile.get("albedo", Color(0.8, 0.8, 0.8, 1.0))
	if toon == null:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = albedo
		fallback.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		fallback.specular_mode = BaseMaterial3D.SPECULAR_TOON
		fallback.roughness = 0.85
		return fallback

	var mat := ShaderMaterial.new()
	mat.shader = toon
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("shadow_tint", profile.get("shadow_tint", Color(0.42, 0.46, 0.62, 1.0)))
	mat.set_shader_parameter("rim_color", profile.get("rim_color", Color(0.95, 0.88, 0.72, 1.0)))
	mat.set_shader_parameter("rim_strength", float(profile.get("rim_strength", 0.28)))
	mat.set_shader_parameter("rim_power", float(profile.get("rim_power", 3.2)))
	mat.set_shader_parameter("specular_strength", float(profile.get("specular_strength", 0.14)))
	mat.set_shader_parameter("specular_shininess", float(profile.get("specular_shininess", 24.0)))

	var outline_shader: Shader = get_outline_shader()
	if bool(profile.get("with_outline", true)) and outline_shader != null:
		var outline := ShaderMaterial.new()
		outline.shader = outline_shader
		outline.set_shader_parameter("outline_color", profile.get("outline_color", Color(0.05, 0.04, 0.07, 1.0)))
		outline.set_shader_parameter("outline_width", float(profile.get("outline_width", 0.011)))
		mat.next_pass = outline
	return mat


static func make_npr_material(
	albedo: Color,
	rim_strength: float = 0.28,
	with_outline: bool = true,
	outline_width: float = 0.013
) -> Material:
	return build_material({
		"albedo": albedo,
		"rim_strength": rim_strength,
		"with_outline": with_outline,
		"outline_width": outline_width,
	})


## Applies NPR ShaderMaterial overrides to every MeshInstance3D surface in `node`.
## Returns metadata including applied surface count, source material names, any prefix mismatches,
## and per-mesh normal override arrays for visual state restoration.
static func apply_to_subtree(
	node: Node,
	expected_prefix: String = "",
	fallback_color_fn: Callable = Callable()
) -> Dictionary:
	var report := {
		"surface_count": 0,
		"material_names": [] as Array[String],
		"prefix_mismatches": [] as Array[String],
		"normal_overrides": {},
	}
	_apply_recursive(node, expected_prefix, fallback_color_fn, report)
	return report


static func _apply_recursive(
	node: Node,
	expected_prefix: String,
	fallback_color_fn: Callable,
	report: Dictionary
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var surf_mats: Array[Material] = []
			for surf_idx: int in range(mi.mesh.get_surface_count()):
				var src_mat: Material = mi.mesh.surface_get_material(surf_idx)
				var mat_name: String = src_mat.resource_name if src_mat != null else ""
				var fallback_col := Color(0.75, 0.75, 0.78, 1.0)
				if fallback_color_fn.is_valid():
					fallback_col = fallback_color_fn.call(mi.name)
				var base_col: Color = extract_albedo(src_mat, fallback_col)
				var profile: Dictionary = resolve_profile(mat_name, base_col)
				# Preserve legacy debug_hero Hair/Ribbon extra rim when no HeroBasic_ prefix is present.
				if mat_name.is_empty() or not mat_name.begins_with("HeroBasic_"):
					if mi.name.containsn("Hair") or mi.name.containsn("Ribbon"):
						profile["rim_strength"] = maxf(float(profile["rim_strength"]), 0.42)
				var override_mat: Material = build_material(profile)
				mi.set_surface_override_material(surf_idx, override_mat)
				surf_mats.append(override_mat)
				report["surface_count"] = int(report["surface_count"]) + 1
				var names: Array[String] = report["material_names"]
				if not mat_name.is_empty() and not names.has(mat_name):
					names.append(mat_name)
				if not expected_prefix.is_empty() and not mat_name.begins_with(expected_prefix):
					var bad: Array[String] = report["prefix_mismatches"]
					bad.append("%s[%d]:%s" % [mi.name, surf_idx, mat_name])
			var overrides: Dictionary = report["normal_overrides"]
			overrides[mi] = surf_mats
	for child: Node in node.get_children():
		_apply_recursive(child, expected_prefix, fallback_color_fn, report)
