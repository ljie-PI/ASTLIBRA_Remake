class_name CoordinateSpace
extends RefCounted
## Single source of truth for Option A 45-degree isometric ARPG coordinate conventions.
## Simulation space directly uses 3D meters (X/Z ground plane, +Y elevation).
## Camera looks from south-east (+X, +Y, +Z) toward north-west (-X, 0, -Z) at 45 deg yaw
## and -45 deg pitch:
## - Screen Up (W)    -> world XZ (-0.707, -0.707) (toward north cave altar)
## - Screen Right (D) -> world XZ (+0.707, -0.707)
## - Models authored facing +X align with any facing_xz via yaw = atan2(-fz, fx).

const CAMERA_YAW_DEG: float = 45.0
const CAMERA_PITCH_DEG: float = -45.0

const SCREEN_RIGHT_XZ := Vector2(0.70710678, -0.70710678)
const SCREEN_DOWN_XZ := Vector2(0.70710678, 0.70710678)


static func screen_move_to_world_xz(screen_x: int, screen_y: int) -> Vector2:
	if screen_x == 0 and screen_y == 0:
		return Vector2.ZERO
	var v: Vector2 = SCREEN_RIGHT_XZ * float(screen_x) + SCREEN_DOWN_XZ * float(screen_y)
	return v.normalized()


static func facing_xz_to_yaw_rad(facing_xz: Vector2) -> float:
	if facing_xz.length_squared() < 0.000001:
		return 0.0
	var n: Vector2 = facing_xz.normalized()
	return atan2(-n.y, n.x)


static func yaw_rad_to_facing_xz(yaw_rad: float) -> Vector2:
	return Vector2(cos(yaw_rad), -sin(yaw_rad))


static func angle_between_xz_deg(a: Vector2, b: Vector2) -> float:
	if a.length_squared() < 0.000001 or b.length_squared() < 0.000001:
		return 0.0
	var dot_val: float = clampf(a.normalized().dot(b.normalized()), -1.0, 1.0)
	return rad_to_deg(acos(dot_val))


static func camera_offset_vector(distance: float = DebugTuning.DEBUG_CAMERA_DISTANCE) -> Vector3:
	# Unit offset pointing from focus toward camera at yaw=+45 deg, pitch=-45 deg.
	var pitch_rad: float = deg_to_rad(-CAMERA_PITCH_DEG)
	var yaw_rad: float = deg_to_rad(CAMERA_YAW_DEG)
	var horiz: float = cos(pitch_rad) * distance
	var y_off: float = sin(pitch_rad) * distance
	return Vector3(sin(yaw_rad) * horiz, y_off, cos(yaw_rad) * horiz)


static func ortho_camera_size() -> float:
	return DebugTuning.DEBUG_ORTHO_CAMERA_SIZE


static func perspective_camera_fov() -> float:
	return DebugTuning.DEBUG_PERSP_CAMERA_FOV_DEG
