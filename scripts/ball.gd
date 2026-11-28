extends RigidBody3D

@export var min_kick_speed: float = 14.0
@export var max_kick_speed: float = 34.0
@export var max_spin: float = 28.0
@export var magnus_strength: float = 0.045

var is_kicked: bool = false
var wind_vector: Vector3 = Vector3.ZERO

func _ready() -> void:
	freeze = true
	mass = 0.45
	continuous_cd = true

func kick(aim_direction: Vector3, power: float, hit_offset: Vector2) -> void:
	freeze = false
	is_kicked = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	var speed: float = lerpf(min_kick_speed, max_kick_speed, clampf(power, 0.0, 1.0))
	var base_loft: float = lerpf(0.18, 0.42, power)
	var loft_adjust: float = -hit_offset.y * 0.22

	var launch_dir: Vector3 = aim_direction.normalized()
	launch_dir.y = clampf(base_loft + loft_adjust, 0.04, 0.72)
	launch_dir = launch_dir.normalized()

	apply_central_impulse(launch_dir * speed * mass)

	var side_spin: float = hit_offset.x * max_spin * power
	var top_back_spin: float = -hit_offset.y * (max_spin * 0.45) * power
	angular_velocity = Vector3(top_back_spin, side_spin, 0.0)

func _physics_process(_delta: float) -> void:
	if not is_kicked:
		return
	var magnus_force: Vector3 = angular_velocity.cross(linear_velocity) * magnus_strength
	apply_central_force(magnus_force + wind_vector)
	angular_velocity *= 0.996

func reset_ball(pos: Vector3) -> void:
	is_kicked = false
	freeze = true
	global_position = pos
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	rotation = Vector3.ZERO
