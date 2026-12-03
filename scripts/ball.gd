extends RigidBody3D

@export var min_kick_speed: float = 14.0
@export var max_kick_speed: float = 34.0
@export var max_spin: float = 28.0
@export var magnus_strength: float = 0.045

var is_kicked: bool = false
var wind_vector: Vector3 = Vector3.ZERO
const TRAIL_CAPACITY := 26
var trail_points: Array[Vector3] = []
var trail_start := 0
var trail_mesh_inst: MeshInstance3D
var trail_imm: ImmediateMesh
var trail_mat: StandardMaterial3D
var trail_color: Color = Color(0.35, 0.85, 1.0)

func _ready() -> void:
	freeze = true
	mass = 0.45
	custom_integrator = true
	continuous_cd = true
	_setup_trail()

func _setup_trail() -> void:
	trail_imm = ImmediateMesh.new()
	trail_mat = StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	trail_mesh_inst = MeshInstance3D.new()
	trail_mesh_inst.top_level = true
	trail_mesh_inst.mesh = trail_imm
	trail_mesh_inst.material_override = trail_mat
	trail_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail_mesh_inst)

func kick(aim_direction: Vector3, power: float, hit_offset: Vector2) -> void:
	freeze = false
	is_kicked = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	trail_points.clear()
	trail_start = 0
	if is_inside_tree():
		trail_points.append(global_position)

	var is_curved: bool = absf(hit_offset.x) > 0.15
	trail_color = Color(0.76, 0.72, 0.61) if is_curved else Color(0.78, 0.76, 0.70)

	apply_central_impulse(launch_velocity(aim_direction, power, hit_offset) * mass)
	angular_velocity = launch_spin(power, hit_offset)

func launch_velocity(aim_direction: Vector3, power: float, hit_offset: Vector2) -> Vector3:
	var speed: float = lerpf(min_kick_speed, max_kick_speed, clampf(power, 0.0, 1.0))
	var base_loft: float = lerpf(0.18, 0.42, power)
	var loft_adjust: float = -hit_offset.y * 0.22

	var launch_dir: Vector3 = aim_direction.normalized()
	launch_dir.y = clampf(base_loft + loft_adjust, 0.04, 0.72)
	return launch_dir.normalized() * speed

func launch_spin(power: float, hit_offset: Vector2) -> Vector3:

	var side_spin: float = hit_offset.x * max_spin * power
	var top_back_spin: float = -hit_offset.y * (max_spin * 0.45) * power
	return Vector3(top_back_spin, side_spin, 0.0)

func flight_force(spin: Vector3, velocity: Vector3) -> Vector3:
	return spin.cross(velocity) * magnus_strength + wind_vector

# Shared free-flight step. The physics engine still resolves contact impulses.
func flight_velocity(v: Vector3, spin: Vector3, gravity: Vector3, dt: float) -> Vector3:
	return v * maxf(0, 1.0 - 0.1 * dt) + (gravity + flight_force(spin, v) / mass) * dt

func spin_retention(dt: float) -> float:
	return pow(0.996, dt * 60.0) * maxf(0, 1.0 - 0.1 * dt)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if is_kicked:
		state.linear_velocity = flight_velocity(state.linear_velocity, state.angular_velocity, state.total_gravity, state.step)
		state.angular_velocity *= spin_retention(state.step)

func _physics_process(_delta: float) -> void:
	if not is_kicked:
		return

	if trail_points.is_empty() or _trail_point(trail_points.size() - 1).distance_to(global_position) > 0.16:
		_append_trail_point(global_position)
	_redraw_trail()

func _append_trail_point(point: Vector3) -> void:
	if trail_points.size() < TRAIL_CAPACITY:
		trail_points.append(point)
	else:
		trail_points[trail_start] = point
		trail_start = (trail_start + 1) % TRAIL_CAPACITY

func _trail_point(index: int) -> Vector3:
	return trail_points[(trail_start + index) % TRAIL_CAPACITY]

func _redraw_trail() -> void:
	if trail_imm == null:
		return
	trail_imm.clear_surfaces()
	var n: int = trail_points.size()
	if n < 2:
		return
	trail_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(n):
		var t: float = float(i) / float(n - 1)
		var p := _trail_point(i)
		var half_w: float = lerpf(0.006, 0.028, t)
		var c := Color(trail_color.r, trail_color.g, trail_color.b, t * 0.16)
		trail_imm.surface_set_color(c)
		trail_imm.surface_add_vertex(p + Vector3(-half_w, 0.0, 0.0))
		trail_imm.surface_set_color(c)
		trail_imm.surface_add_vertex(p + Vector3(half_w, 0.0, 0.0))
	trail_imm.surface_end()

func reset_ball(pos: Vector3) -> void:
	is_kicked = false
	freeze = true
	global_position = pos
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	rotation = Vector3.ZERO
	trail_points.clear()
	trail_start = 0
	if trail_imm != null:
		trail_imm.clear_surfaces()
