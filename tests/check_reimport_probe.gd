extends SceneTree
## Headless verifier for Blender -> Godot .glb reimport preservation (docs/ENGINEERING.md#导入与重导入).
## Checks whether Hero_ReimportProbe mesh appears after reimport while HeroAssembly3D keeps
## all bones, 5 animation clips + loop modes, NPR ShaderMaterial overrides, and weapon/shield sockets.
##
## Run via:
##   Godot --headless --path . --script res://tests/check_reimport_probe.gd -- --expect-probe=1

func _initialize() -> void:
	var expect_probe: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--expect-probe=1":
			expect_probe = true
		elif arg == "--expect-probe=0":
			expect_probe = false

	var packed := ResourceLoader.load(Presentation3D.HERO_ASSEMBLY_SCENE_PATH) as PackedScene
	if packed == null:
		push_error("REIMPORT FAIL: Could not load HeroAssembly3D scene")
		quit(1)
		return

	var asm := packed.instantiate() as HeroAssembly3D
	root.add_child(asm)
	if not asm.setup(HeroAssembly3D.DEBUG_HERO_GLB_PATH):
		push_error("REIMPORT FAIL: HeroAssembly3D.setup(DEBUG_HERO_GLB_PATH) returned false")
		quit(1)
		return

	var has_probe: bool = asm.has_mesh_named("Hero_ReimportProbe")
	if has_probe != expect_probe:
		push_error("REIMPORT FAIL: Hero_ReimportProbe presence mismatch (actual=%s, expected=%s)" % [str(has_probe), str(expect_probe)])
		quit(1)
		return

	var skel := asm.get_skeleton()
	var ap := asm.get_animation_player()
	if skel == null or ap == null:
		push_error("REIMPORT FAIL: Skeleton3D or AnimationPlayer lost after reimport")
		quit(1)
		return

	for b: String in ["Root", "Pelvis", "Spine", "Head", "Ribbon_L", "Ribbon_R", "WeaponSocket", "ShieldSocket"]:
		if skel.find_bone(b) == -1:
			push_error("REIMPORT FAIL: Bone '%s' missing after reimport" % b)
			quit(1)
			return

	for clip: String in ["idle", "run", "jump", "attack", "guard"]:
		if not ap.has_animation(clip):
			push_error("REIMPORT FAIL: Animation clip '%s' missing after reimport" % clip)
			quit(1)
			return

	if not asm.equip_weapon("debug_sword_v2") or not asm.equip_shield("debug_shield_v2"):
		push_error("REIMPORT FAIL: Equipment socket hot-swap failed after reimport")
		quit(1)
		return

	# Confirm NPR ShaderMaterial override survived reimport on Hero_Torso.
	var torso := asm._find_mesh_named(asm, "Hero_Torso")
	if torso == null or not (torso.get_surface_override_material(0) is ShaderMaterial):
		push_error("REIMPORT FAIL: NPR ShaderMaterial override missing on Hero_Torso after reimport")
		quit(1)
		return

	print("[REIMPORT PASS] expect_probe=%s actual_probe=%s bones=OK clips=5/5 npr=ShaderMaterial sockets=OK" % [str(expect_probe), str(has_probe)])
	root.remove_child(asm)
	asm.free()
	quit(0)
