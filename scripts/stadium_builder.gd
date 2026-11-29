class_name StadiumBuilder

static func build_environment(parent: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_tex: Texture2D = AssetLoader.load_first_texture("res://assets/sky")
	if sky_tex != null:
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = sky_tex
		pano.energy_multiplier = 0.48
		sky.sky_material = pano
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.14, 0.34, 0.65)
		proc.sky_horizon_color = Color(0.58, 0.74, 0.9)
		proc.ground_bottom_color = Color(0.12, 0.16, 0.14)
		sky.sky_material = proc
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.28
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.78
	e.glow_enabled = true
	e.glow_intensity = 0.25
	e.glow_bloom = 0.06
	env.environment = e
	parent.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75.0
	parent.add_child(sun)

static func build_pitch(parent: Node3D) -> void:
	var ground := StaticBody3D.new()
	var g_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(110.0, 0.4, 120.0)
	box.material = _create_grass_material()
	g_mesh.mesh = box
	g_mesh.position = Vector3(0.0, -0.2, 24.0)
	ground.add_child(g_mesh)

	var g_col := CollisionShape3D.new()
	var g_shape := BoxShape3D.new()
	g_shape.size = box.size
	g_col.shape = g_shape
	g_col.position = g_mesh.position
	ground.add_child(g_col)
	parent.add_child(ground)

	_build_pitch_markings(parent)

static func _create_grass_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	bool in_pitch = abs(world_pos.x) <= 34.0 && world_pos.z >= 0.0 && world_pos.z <= 105.0;
	float stripe = step(0.5, fract(world_pos.z / 11.0));
	float cross_stripe = step(0.5, fract((world_pos.x + 34.0) / 11.33));
	float micro = fract(sin(dot(floor(world_pos.xz * 55.0), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 dark_grass = vec3(0.055, 0.24, 0.075);
	vec3 light_grass = vec3(0.085, 0.33, 0.11);
	vec3 apron_grass = vec3(0.04, 0.17, 0.06);
	vec3 col = mix(dark_grass, light_grass, stripe * 0.78 + cross_stripe * 0.12);
	if (!in_pitch) {
		col = apron_grass;
	}
	col *= 0.97 + micro * 0.06;
	ALBEDO = col;
	ROUGHNESS = 0.88;
	SPECULAR = 0.15;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

static func _build_pitch_markings(parent: Node3D) -> void:
	var lines_root := Node3D.new()
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.95, 0.97, 0.98)
	line_mat.roughness = 0.72

	var lw: float = 0.12
	# Goal line, halfway line, touchlines
	_add_line_rect(lines_root, Vector3(0.0, 0.006, 0.0), Vector2(68.12, lw), line_mat)
	_add_line_rect(lines_root, Vector3(0.0, 0.006, 52.5), Vector2(68.12, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-34.0, 0.006, 26.25), Vector2(lw, 52.62), line_mat)
	_add_line_rect(lines_root, Vector3(34.0, 0.006, 26.25), Vector2(lw, 52.62), line_mat)

	# Penalty area (40.32m x 16.5m)
	_add_line_rect(lines_root, Vector3(0.0, 0.006, 16.5), Vector2(40.44, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-20.16, 0.006, 8.25), Vector2(lw, 16.5), line_mat)
	_add_line_rect(lines_root, Vector3(20.16, 0.006, 8.25), Vector2(lw, 16.5), line_mat)

	# Six-yard goal area (18.32m x 5.5m)
	_add_line_rect(lines_root, Vector3(0.0, 0.006, 5.5), Vector2(18.44, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-9.16, 0.006, 2.75), Vector2(lw, 5.5), line_mat)
	_add_line_rect(lines_root, Vector3(9.16, 0.006, 2.75), Vector2(lw, 5.5), line_mat)

	# Penalty spot (11m)
	var spot := MeshInstance3D.new()
	var spot_cyl := CylinderMesh.new()
	spot_cyl.top_radius = 0.14
	spot_cyl.bottom_radius = 0.14
	spot_cyl.height = 0.008
	spot_cyl.material = line_mat
	spot.mesh = spot_cyl
	spot.position = Vector3(0.0, 0.006, 11.0)
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lines_root.add_child(spot)

	# Penalty arc (R = 9.15m from (0, 11.0), outside Z > 16.5)
	_add_arc(lines_root, Vector3(0.0, 0.006, 11.0), 9.15, -0.92, 0.92, 22, lw, line_mat)
	# Center circle (R = 9.15m around (0, 52.5), pitch-side half)
	_add_arc(lines_root, Vector3(0.0, 0.006, 52.5), 9.15, PI * 0.5, PI * 1.5, 28, lw, line_mat)

	# Corner flags
	for cx in [-34.0, 34.0]:
		var pole := MeshInstance3D.new()
		var pole_cyl := CylinderMesh.new()
		pole_cyl.top_radius = 0.025
		pole_cyl.bottom_radius = 0.025
		pole_cyl.height = 1.5
		pole_cyl.material = line_mat
		pole.mesh = pole_cyl
		pole.position = Vector3(cx, 0.75, 0.0)
		lines_root.add_child(pole)

		var flag := MeshInstance3D.new()
		var flag_box := BoxMesh.new()
		flag_box.size = Vector3(0.35, 0.24, 0.02)
		var flag_mat := StandardMaterial3D.new()
		flag_mat.albedo_color = Color(0.95, 0.25, 0.15)
		flag_box.material = flag_mat
		flag.mesh = flag_box
		flag.position = Vector3(cx + (0.18 if cx < 0.0 else -0.18), 1.36, 0.0)
		lines_root.add_child(flag)

	parent.add_child(lines_root)

static func _add_line_rect(parent: Node3D, pos: Vector3, size_xz: Vector2, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size_xz.x, 0.008, size_xz.y)
	box.material = mat
	mi.mesh = box
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _add_arc(parent: Node3D, center: Vector3, radius: float, a0: float, a1: float, segs: int, width: float, mat: Material) -> void:
	for i in range(segs):
		var t0: float = lerpf(a0, a1, float(i) / float(segs))
		var t1: float = lerpf(a0, a1, float(i + 1) / float(segs))
		var p0 := center + Vector3(sin(t0) * radius, 0.0, cos(t0) * radius)
		var p1 := center + Vector3(sin(t1) * radius, 0.0, cos(t1) * radius)
		var mid: Vector3 = (p0 + p1) * 0.5
		var seg_len: float = p0.distance_to(p1) + width * 0.35
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(width, 0.008, seg_len)
		box.material = mat
		mi.mesh = box
		mi.position = mid
		mi.rotation.y = atan2(p1.x - p0.x, p1.z - p0.z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

static func build_goal(parent: Node3D, goal_area_callback: Callable) -> void:
	var goal_body := StaticBody3D.new()
	var custom_goal := AssetLoader.load_first_scene("res://assets/goal")

	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.97, 0.98, 0.99)
	post_mat.metallic = 0.25
	post_mat.roughness = 0.22

	for post_x in [-3.66, 3.66]:
		var col := CollisionShape3D.new()
		var cshape := CylinderShape3D.new()
		cshape.radius = 0.07
		cshape.height = 2.44
		col.shape = cshape
		col.position = Vector3(post_x, 1.22, 0.0)
		goal_body.add_child(col)
		if custom_goal == null:
			var post := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.07
			cyl.bottom_radius = 0.07
			cyl.height = 2.44
			cyl.material = post_mat
			post.mesh = cyl
			post.position = col.position
			goal_body.add_child(post)

	var bar_col := CollisionShape3D.new()
	var bar_shape := CylinderShape3D.new()
	bar_shape.radius = 0.07
	bar_shape.height = 7.46
	bar_col.shape = bar_shape
	bar_col.position = Vector3(0.0, 2.44, 0.0)
	bar_col.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	goal_body.add_child(bar_col)

	if custom_goal != null:
		goal_body.add_child(custom_goal)
	else:
		var bar := MeshInstance3D.new()
		var bar_cyl := CylinderMesh.new()
		bar_cyl.top_radius = 0.07
		bar_cyl.bottom_radius = 0.07
		bar_cyl.height = 7.46
		bar_cyl.material = post_mat
		bar.mesh = bar_cyl
		bar.position = bar_col.position
		bar.rotation_degrees = bar_col.rotation_degrees
		goal_body.add_child(bar)

		_build_goal_frame_and_net(goal_body)

	parent.add_child(goal_body)

	var goal_area := Area3D.new()
	var area_col := CollisionShape3D.new()
	var area_shape := BoxShape3D.new()
	area_shape.size = Vector3(7.1, 2.34, 1.2)
	area_col.shape = area_shape
	area_col.position = Vector3(0.0, 1.18, -0.7)
	goal_area.add_child(area_col)
	goal_area.body_entered.connect(goal_area_callback)
	parent.add_child(goal_area)

static func _build_goal_frame_and_net(goal_body: StaticBody3D) -> void:
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.8, 0.84, 0.88)
	frame_mat.metallic = 0.4
	frame_mat.roughness = 0.35

	var net_depth: float = 2.0
	for sx in [-3.66, 3.66]:
		# Top horizontal support
		_add_bar(goal_body, Vector3(sx, 2.44, -net_depth * 0.5), Vector3(0.035, 0.035, net_depth), frame_mat)
		# Back vertical support
		_add_bar(goal_body, Vector3(sx, 1.22, -net_depth), Vector3(0.035, 2.44, 0.035), frame_mat)
		# Ground side support
		_add_bar(goal_body, Vector3(sx, 0.02, -net_depth * 0.5), Vector3(0.035, 0.035, net_depth), frame_mat)
	# Ground back bar
	_add_bar(goal_body, Vector3(0.0, 0.02, -net_depth), Vector3(7.36, 0.035, 0.035), frame_mat)
	# Top back bar
	_add_bar(goal_body, Vector3(0.0, 2.44, -net_depth), Vector3(7.36, 0.035, 0.035), frame_mat)

	var net_mat := _create_net_material()
	# Back net
	_add_net_quad(goal_body, Vector3(0.0, 1.22, -net_depth), Vector2(7.32, 2.44), Vector3.ZERO, net_mat)
	# Top roof net
	_add_net_quad(goal_body, Vector3(0.0, 2.44, -net_depth * 0.5), Vector2(7.32, net_depth), Vector3(90.0, 0.0, 0.0), net_mat)
	# Left & Right side nets
	_add_net_quad(goal_body, Vector3(-3.66, 1.22, -net_depth * 0.5), Vector2(net_depth, 2.44), Vector3(0.0, 90.0, 0.0), net_mat)
	_add_net_quad(goal_body, Vector3(3.66, 1.22, -net_depth * 0.5), Vector2(net_depth, 2.44), Vector3(0.0, -90.0, 0.0), net_mat)

static func _add_bar(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	mi.position = pos
	parent.add_child(mi)

static func _add_net_quad(parent: Node3D, pos: Vector3, size_xy: Vector2, rot_deg: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size_xy
	quad.material = mat
	mi.mesh = quad
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _create_net_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 p = world_pos * 8.5;
	float gx = min(fract(p.x), 1.0 - fract(p.x));
	float gy = min(fract(p.y), 1.0 - fract(p.y));
	float gz = min(fract(p.z), 1.0 - fract(p.z));
	float line = 1.0 - smoothstep(0.06, 0.14, min(min(gx, gy), gz) + max(min(gx, gy), min(gy, gz)) * 0.25);
	float d1 = abs(fract((world_pos.x + world_pos.y + world_pos.z) * 6.0) - 0.5);
	float d2 = abs(fract((world_pos.x - world_pos.y - world_pos.z) * 6.0) - 0.5);
	float mesh_mask = 1.0 - smoothstep(0.04, 0.12, min(d1, d2));
	ALBEDO = vec3(0.95, 0.96, 0.98);
	ALPHA = clamp(max(mesh_mask * 0.85, line * 0.35), 0.0, 0.9);
	ROUGHNESS = 0.6;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

static func build_stadium_surround(parent: Node3D) -> void:
	var custom_stadium := AssetLoader.load_first_scene("res://assets/stadiums")
	if custom_stadium != null:
		parent.add_child(custom_stadium)
		return

	var stad := Node3D.new()
	var concrete_mat := StandardMaterial3D.new()
	concrete_mat.albedo_color = Color(0.2, 0.22, 0.26)
	concrete_mat.roughness = 0.85

	var seat_mat_a := StandardMaterial3D.new()
	seat_mat_a.albedo_color = Color(0.11, 0.24, 0.52)
	seat_mat_a.roughness = 0.55

	var seat_mat_b := StandardMaterial3D.new()
	seat_mat_b.albedo_color = Color(0.85, 0.18, 0.18)
	seat_mat_b.roughness = 0.55

	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color(0.06, 0.12, 0.24)
	board_mat.emission_enabled = true
	board_mat.emission = Color(0.12, 0.55, 0.95)
	board_mat.emission_energy_multiplier = 0.9

	# Perimeter LED boards behind goal & sides
	_add_bar(stad, Vector3(0.0, 0.55, -5.0), Vector3(68.0, 1.0, 0.25), board_mat)
	_add_bar(stad, Vector3(-37.0, 0.55, 25.0), Vector3(0.25, 1.0, 60.0), board_mat)
	_add_bar(stad, Vector3(37.0, 0.55, 25.0), Vector3(0.25, 1.0, 60.0), board_mat)

	# North Stand behind goal (low-profile tiered seating that blends with stadium HDRI)
	for tier in range(4):
		var y: float = 1.1 + float(tier) * 0.95
		var z: float = -8.2 - float(tier) * 1.65
		_add_bar(stad, Vector3(0.0, y * 0.5, z), Vector3(72.0, y, 1.65), concrete_mat)
		var smat: Material = seat_mat_b if (tier == 2) else seat_mat_a
		_add_bar(stad, Vector3(0.0, y + 0.14, z + 0.2), Vector3(70.0, 0.32, 1.15), smat)

	# Side stands (left & right)
	for side in [-1.0, 1.0]:
		for tier in range(4):
			var y: float = 1.1 + float(tier) * 0.95
			var x: float = side * (40.5 + float(tier) * 1.65)
			_add_bar(stad, Vector3(x, y * 0.5, 22.0), Vector3(1.65, y, 64.0), concrete_mat)
			_add_bar(stad, Vector3(x - side * 0.2, y + 0.14, 22.0), Vector3(1.15, 0.32, 62.0), seat_mat_a)

	# 4 Corner Floodlight Towers
	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.55, 0.58, 0.62)
	metal_mat.metallic = 0.65
	metal_mat.roughness = 0.35

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.98, 0.9)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.96, 0.85)
	lamp_mat.emission_energy_multiplier = 2.6

	for fx in [-40.0, 40.0]:
		for fz in [-10.0, 56.0]:
			var tower := Node3D.new()
			tower.position = Vector3(fx, 0.0, fz)
			tower.look_at_from_position(tower.position, Vector3(0.0, 0.0, 15.0), Vector3.UP)
			_add_bar(tower, Vector3(0.0, 11.0, 0.0), Vector3(0.65, 22.0, 0.65), metal_mat)
			_add_bar(tower, Vector3(0.0, 22.2, -0.35), Vector3(5.2, 2.2, 0.45), metal_mat)
			_add_bar(tower, Vector3(0.0, 22.2, -0.6), Vector3(4.8, 1.8, 0.15), lamp_mat)
			stad.add_child(tower)

	parent.add_child(stad)
