class_name DebugTuning
extends RefCounted
## Temporary M1 45-degree 2.5D ARPG greybox tuning constants (units in meters & 60Hz ticks).
## Per docs/ENGINEERING.md#数据来源, all unverified parameters are isolated here
## with explicit DEBUG_ prefixes and will be calibrated after M0 capture & playtesting.

const FIXED_FPS: int = 60
const FIXED_DT: float = 1.0 / 60.0

## Viewport & 45-degree camera framing baseline.
const BASE_VIEWPORT_WIDTH: float = 1920.0
const BASE_VIEWPORT_HEIGHT: float = 1080.0
const DEBUG_ORTHO_CAMERA_SIZE: float = 12.5
const DEBUG_PERSP_CAMERA_FOV_DEG: float = 32.0
const DEBUG_CAMERA_DISTANCE: float = 24.0

## Player movement & body geometry (meters, foot origin at (x, y, z)).
const DEBUG_PLAYER_RADIUS: float = 0.42
const DEBUG_PLAYER_HEIGHT: float = 1.62
const DEBUG_MOVE_SPEED: float = 5.4
const DEBUG_GRAVITY: float = 24.0
const DEBUG_JUMP_VELOCITY: float = 8.8
const DEBUG_MAX_FALL_SPEED: float = 18.0
const DEBUG_STEP_ASSIST_HEIGHT: float = 0.34

## Player resources (skill ST cost references visible 80 ST for Cold Bullet in docs/COMBAT.md).
const DEBUG_PLAYER_MAX_HP: int = 200
const DEBUG_PLAYER_MAX_ST: int = 120
const DEBUG_PLAYER_INITIAL_ST: int = 60
const DEBUG_PLAYER_MAX_SHIELD: int = 100

## Melee attack timing & vertical-tolerant 45-degree sweep arc.
const DEBUG_ATTACK_STARTUP_TICKS: int = 6
const DEBUG_ATTACK_ACTIVE_TICKS: int = 8
const DEBUG_ATTACK_RECOVERY_TICKS: int = 10
const DEBUG_ATTACK_RANGE: float = 2.45
const DEBUG_ATTACK_HALF_ANGLE_DEG: float = 65.0
const DEBUG_ATTACK_VERTICAL_TOLERANCE: float = 1.45
const DEBUG_ATTACK_DAMAGE: int = 24
const DEBUG_ATTACK_ST_GAIN: int = 30
const DEBUG_ATTACK_BREAK_DAMAGE: int = 35

## Soft auto-aim assist for 45-degree melee & ranged skills.
const DEBUG_AUTO_AIM_MELEE_RANGE: float = 3.4
const DEBUG_AUTO_AIM_SKILL_RANGE: float = 10.0
const DEBUG_AUTO_AIM_HALF_ANGLE_DEG: float = 75.0

## Skill (debug Cold-Bullet-like 3D projectile) timing & values.
const DEBUG_SKILL_ID: String = "debug_cold_bullet"
const DEBUG_SKILL_ST_COST: int = 80
const DEBUG_SKILL_STARTUP_TICKS: int = 8
const DEBUG_SKILL_RECOVERY_TICKS: int = 14
const DEBUG_SKILL_PROJECTILE_SPEED: float = 11.5
const DEBUG_SKILL_PROJECTILE_RADIUS: float = 0.36
const DEBUG_SKILL_PROJECTILE_TTL_TICKS: int = 90
const DEBUG_SKILL_DAMAGE: int = 55
const DEBUG_SKILL_BREAK_DAMAGE: int = 45

## Guard (wide 140-degree front sector), combo & hitstun.
const DEBUG_GUARD_HALF_ANGLE_DEG: float = 70.0
const DEBUG_GUARD_AUTO_FACE_RANGE: float = 9.0
const DEBUG_GUARD_SHIELD_COST: int = 25
const DEBUG_HITSTUN_TICKS: int = 14
const DEBUG_COMBO_TIMEOUT_TICKS: int = 150

## M1/M2 greybox debug target (explicitly a debug test fixture, not an original ASTLIBRA enemy).
const DEBUG_DUMMY_RADIUS: float = 0.65
const DEBUG_DUMMY_HEIGHT: float = 1.95
const DEBUG_DUMMY_MAX_HP: int = 400
const DEBUG_DUMMY_MAX_BREAK: int = 100
const DEBUG_BREAK_DURATION_TICKS: int = 120
const DEBUG_BREAK_DAMAGE_MULTIPLIER: float = 1.5
const DEBUG_DUMMY_ATTACK_INTERVAL_TICKS: int = 140
const DEBUG_DUMMY_TELEGRAPH_TICKS: int = 28
const DEBUG_DUMMY_PROJECTILE_SPEED: float = 6.2
const DEBUG_DUMMY_PROJECTILE_RADIUS: float = 0.34
const DEBUG_DUMMY_PROJECTILE_TTL_TICKS: int = 180
const DEBUG_DUMMY_PROJECTILE_DAMAGE: int = 30

## UI display constants measured from the trial-mode recordings (docs/UI.md).
## Low-HP colour switch is a guess between two observed states (orange at 46.7%, blue at 71.5%).
const DEBUG_HUD_HP_LOW_RATIO: float = 0.5
## Orange "recent damage" tip on the enemy HP bar; observed in A @ 10:20, decay time unverified.
const DEBUG_ENEMY_BAR_GHOST_TICKS: int = 24
## Skill-name box display time after a cast; duration unverified.
const DEBUG_SKILL_NAME_TICKS: int = 90
const DEBUG_ENEMY_BAR_WIDTH: float = 160.0
