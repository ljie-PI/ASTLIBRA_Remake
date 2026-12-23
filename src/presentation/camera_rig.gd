class_name CameraRig
extends Node3D
## Fixed 45-degree isometric Camera3D rig (Option A).
## Supports live toggling between 45-deg Orthogonal and 32-deg Narrow Perspective
## without affecting simulation coordinates or gameplay logic.

enum CameraMode {
	ISO_ORTHO_45,
	ISO_PERSP_45,
}

var camera_mode: int = CameraMode.ISO_ORTHO_45
var camera: Camera3D


func _ready() -> void:
	_ensure_camera()


func _ensure_camera() -> void:
	if camera != null:
		return
	camera = get_node_or_null("IsoCamera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "IsoCamera3D"
		add_child(camera)
	camera.near = 0.2
	camera.far = 140.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.current = true
	_apply_camera_mode()


func set_camera_mode(mode: int) -> void:
	camera_mode = mode
	_ensure_camera()
	_apply_camera_mode()


func toggle_camera_mode() -> void:
	set_camera_mode(
		CameraMode.ISO_PERSP_45
		if camera_mode == CameraMode.ISO_ORTHO_45
		else CameraMode.ISO_ORTHO_45
	)


func _apply_camera_mode() -> void:
	if camera_mode == CameraMode.ISO_ORTHO_45:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = CoordinateSpace.ortho_camera_size()
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = CoordinateSpace.perspective_camera_fov()
	camera.position = CoordinateSpace.camera_offset_vector(DebugTuning.DEBUG_CAMERA_DISTANCE)
	camera.rotation_degrees = Vector3(CoordinateSpace.CAMERA_PITCH_DEG, CoordinateSpace.CAMERA_YAW_DEG, 0.0)


func sync_from_logic(camera_focus: Vector3) -> void:
	_ensure_camera()
	position = camera_focus


func get_camera() -> Camera3D:
	_ensure_camera()
	return camera
