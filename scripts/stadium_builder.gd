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
		pano.energy_multiplier = 0.56
		sky.sky_material = pano
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.22, 0.38, 0.62)
		proc.sky_horizon_color = Color(0.88, 0.72, 0.54)
		proc.ground_bottom_color = Color(0.12, 0.16, 0.12)
		sky.sky_material = proc
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.34
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.86
	e.fog_enabled = true
	e.fog_light_color = Color(0.86, 0.78, 0.65)
	e.fog_light_energy = 0.75
	e.fog_density = 0.0042
	e.fog_sky_affect = 0.18
	e.glow_enabled = true
	e.glow_intensity = 0.28
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.08
	env.environment = e
	parent.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28.0, 42.0, 0.0)
	sun.light_energy = 1.05
	sun.light_color = Color(1.0, 0.9, 0.76)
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
	var diff_tex := load("res://assets/textures/grass_diffuse_1k.jpg") as Texture2D
	var norm_tex := load("res://assets/textures/grass_nor_gl_1k.jpg") as Texture2D
	var rough_tex := load("res://assets/textures/grass_rough_1k.jpg") as Texture2D

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_textures = false;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	bool in_pitch = abs(world_pos.x) <= 34.0 && world_pos.z >= 0.0 && world_pos.z <= 105.0;
	float stripe = smoothstep(0.46, 0.54, fract(world_pos.z / 11.0));
	float cross_s = smoothstep(0.45, 0.55, fract((world_pos.x + 34.0) / 11.33));
	vec3 dark_tint = vec3(0.46, 0.66, 0.36);
	vec3 light_tint = vec3(0.66, 0.85, 0.50);
	vec3 apron_tint = vec3(0.32, 0.46, 0.25);
	vec3 tint = mix(dark_tint, light_tint, stripe * 0.8 + cross_s * 0.12);
	if (!in_pitch) {
		tint = apron_tint;
	}
	if (has_textures) {
		vec2 uv1 = world_pos.xz * 0.45;
		vec2 uv2 = world_pos.xz * 0.13;
		vec3 tex_a = mix(texture(grass_albedo, uv1).rgb, texture(grass_albedo, uv2).rgb, 0.42);
		vec3 nrm_a = mix(texture(grass_normal, uv1).rgb, texture(grass_normal, uv2).rgb, 0.4);
		float rgh = texture(grass_rough, uv1).r;
		ALBEDO = tex_a * tint * 1.45;
		NORMAL_MAP = nrm_a;
		NORMAL_MAP_DEPTH = 0.85;
		ROUGHNESS = clamp(mix(0.76, 0.94, rgh), 0.72, 0.95);
	} else {
		ALBEDO = tint * 0.42;
		ROUGHNESS = 0.88;
	}
	SPECULAR = 0.18;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	if diff_tex != null and norm_tex != null and rough_tex != null:
		mat.set_shader_parameter("has_textures", true)
		mat.set_shader_parameter("grass_albedo", diff_tex)
		mat.set_shader_parameter("grass_normal", norm_tex)
		mat.set_shader_parameter("grass_rough", rough_tex)
	return mat

static func create_ball_ground_contact() -> MeshInstance3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d: float = Vector2((float(x) - 31.5) / 31.5, (float(y) - 31.5) / 31.5).length()
			var alpha: float = clampf(1.0 - smoothstep_f(0.15, 0.95, d), 0.0, 1.0) * 0.55
			img.set_pixel(x, y, Color(0.03, 0.05, 0.02, alpha))
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.52, 0.52)
	quad.material = mat
	mi.mesh = quad
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func smoothstep_f(e0: float, e1: float, x: float) -> float:
	var t: float = clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func _build_pitch_markings(parent: Node3D) -> void:
	var lines_root := Node3D.new()
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.92, 0.94, 0.95)
	line_mat.roughness = 0.85

	var lw: float = 0.12
	_add_line_rect(lines_root, Vector3(0.0, 0.006, 0.0), Vector2(68.12, lw), line_mat)
	_add_line_rect(lines_root, Vector3(0.0, 0.006, 52.5), Vector2(68.12, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-34.0, 0.006, 26.25), Vector2(lw, 52.62), line_mat)
	_add_line_rect(lines_root, Vector3(34.0, 0.006, 26.25), Vector2(lw, 52.62), line_mat)

	# Penalty area (40.32m x 16.5m)
	_add_line_rect(lines_root, Vector3(0.0, 0.006, 16.5), Vector2(40.44, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-20.16, 0.006, 8.25), Vector2(lw, 16.5), line_mat)
	_add_line_rect(lines_root, Vector3(20.16, 0.006, 8.25), Vector2(lw, 16.5), line_mat)

	# Six-yard box (18.32m x 5.5m)
	_add_line_rect(lines_root, Vector3(0.0, 0.006, 5.5), Vector2(18.44, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-9.16, 0.006, 2.75), Vector2(lw, 5.5), line_mat)
	_add_line_rect(lines_root, Vector3(9.16, 0.006, 2.75), Vector2(lw, 5.5), line_mat)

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

	_add_arc(lines_root, Vector3(0.0, 0.006, 11.0), 9.15, -0.92, 0.92, 22, lw, line_mat)
	_add_arc(lines_root, Vector3(0.0, 0.006, 52.5), 9.15, PI * 0.5, PI * 1.5, 28, lw, line_mat)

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
	post_mat.albedo_color = Color(0.95, 0.96, 0.98)
	post_mat.metallic = 0.2
	post_mat.roughness = 0.24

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
			cyl.top_radius = 0.068
			cyl.bottom_radius = 0.068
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
		bar_cyl.top_radius = 0.068
		bar_cyl.bottom_radius = 0.068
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
	var tension_pole_mat := StandardMaterial3D.new()
	tension_pole_mat.albedo_color = Color(0.18, 0.25, 0.2)
	tension_pole_mat.metallic = 0.35
	tension_pole_mat.roughness = 0.45

	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.84, 0.86, 0.88)
	frame_mat.metallic = 0.3
	frame_mat.roughness = 0.35

	var net_depth: float = 2.05
	for sx in [-3.66, 3.66]:
		_add_bar(goal_body, Vector3(sx, 0.02, -net_depth * 0.5), Vector3(0.032, 0.032, net_depth), frame_mat)
		_add_bar(goal_body, Vector3(sx, 2.44, -net_depth * 0.5), Vector3(0.02, 0.02, net_depth), frame_mat)
		# Outer back tension support poles like modern European stadiums
		var pole_x: float = sx + (0.48 if sx > 0.0 else -0.48)
		var pole := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.038
		cyl.bottom_radius = 0.042
		cyl.height = 2.9
		cyl.material = tension_pole_mat
		pole.mesh = cyl
		pole.position = Vector3(pole_x, 1.45, -net_depth - 0.15)
		goal_body.add_child(pole)

	_add_bar(goal_body, Vector3(0.0, 0.02, -net_depth), Vector3(7.36, 0.032, 0.032), frame_mat)
	_add_bar(goal_body, Vector3(0.0, 2.44, -net_depth), Vector3(7.36, 0.02, 0.02), frame_mat)

	var net_mat := _create_net_material()
	_add_net_quad(goal_body, Vector3(0.0, 1.22, -net_depth), Vector2(7.32, 2.44), Vector3.ZERO, net_mat)
	_add_net_quad(goal_body, Vector3(0.0, 2.44, -net_depth * 0.5), Vector2(7.32, net_depth), Vector3(90.0, 0.0, 0.0), net_mat)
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
	vec3 p = world_pos * 12.0;
	float gx = abs(fract(p.x) - 0.5);
	float gy = abs(fract(p.y) - 0.5);
	float gz = abs(fract(p.z) - 0.5);
	float sx = 1.0 - smoothstep(0.05, 0.14, gx);
	float sy = 1.0 - smoothstep(0.05, 0.14, gy);
	float sz = 1.0 - smoothstep(0.05, 0.14, gz);
	float grid = max(max(sx * step(0.1, abs(NORMAL.z) + abs(NORMAL.y)), sy * step(0.1, abs(NORMAL.z) + abs(NORMAL.x))), sz * step(0.1, abs(NORMAL.x) + abs(NORMAL.y)));
	float net_alpha = max(max(sx, sy), sz);
	ALBEDO = vec3(0.95, 0.96, 0.98);
	ALPHA = clamp(max(grid, net_alpha * 0.55) * 0.82, 0.0, 0.88);
	ROUGHNESS = 0.55;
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
	var crowd_mat := _create_crowd_material()
	var concrete_mat := StandardMaterial3D.new()
	concrete_mat.albedo_color = Color(0.16, 0.18, 0.22)
	concrete_mat.roughness = 0.88

	# Glowing cyan/blue LED perimeter boards
	var led_shader := Shader.new()
	led_shader.code = """
shader_type spatial;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float seg = step(0.35, fract((world_pos.x + world_pos.z) * 0.09));
	vec3 dark_b = vec3(0.04, 0.12, 0.38);
	vec3 cyan_b = vec3(0.08, 0.65, 0.92);
	vec3 col = mix(dark_b, cyan_b, seg);
	ALBEDO = col;
	EMISSION = col * (0.65 + seg * 0.75);
	ROUGHNESS = 0.3;
}
"""
	var board_mat := ShaderMaterial.new()
	board_mat.shader = led_shader

	_add_bar(stad, Vector3(0.0, 0.52, -4.8), Vector3(68.0, 0.98, 0.22), board_mat)
	_add_bar(stad, Vector3(-37.0, 0.52, 25.0), Vector3(0.22, 0.98, 60.0), board_mat)
	_add_bar(stad, Vector3(37.0, 0.52, 25.0), Vector3(0.22, 0.98, 60.0), board_mat)

	# Sloped crowd stands behind goal & sides (blending into stadium HDRI)
	var north_stand := MeshInstance3D.new()
	var n_quad := QuadMesh.new()
	n_quad.size = Vector2(76.0, 7.5)
	n_quad.material = crowd_mat
	north_stand.mesh = n_quad
	north_stand.position = Vector3(0.0, 3.2, -9.8)
	north_stand.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
	stad.add_child(north_stand)

	for side in [-1.0, 1.0]:
		var side_stand := MeshInstance3D.new()
		var s_quad := QuadMesh.new()
		s_quad.size = Vector2(64.0, 7.0)
		s_quad.material = crowd_mat
		side_stand.mesh = s_quad
		side_stand.position = Vector3(side * 42.5, 3.0, 22.0)
		side_stand.rotation_degrees = Vector3(-28.0, side * -90.0, 0.0)
		stad.add_child(side_stand)

	# Concrete fascia below crowd
	_add_bar(stad, Vector3(0.0, 0.75, -6.2), Vector3(74.0, 1.5, 1.2), concrete_mat)

	# 4 Corner Floodlight Towers
	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.45, 0.48, 0.52)
	metal_mat.metallic = 0.65
	metal_mat.roughness = 0.35

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.95, 0.84)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.92, 0.78)
	lamp_mat.emission_energy_multiplier = 2.8

	for fx in [-40.0, 40.0]:
		for fz in [-10.0, 56.0]:
			var tower := Node3D.new()
			tower.position = Vector3(fx, 0.0, fz)
			tower.look_at_from_position(tower.position, Vector3(0.0, 0.0, 15.0), Vector3.UP)
			_add_bar(tower, Vector3(0.0, 11.0, 0.0), Vector3(0.55, 22.0, 0.55), metal_mat)
			_add_bar(tower, Vector3(0.0, 22.2, -0.35), Vector3(5.0, 2.0, 0.4), metal_mat)
			_add_bar(tower, Vector3(0.0, 22.2, -0.6), Vector3(4.6, 1.6, 0.14), lamp_mat)
			stad.add_child(tower)

	parent.add_child(stad)

static func _create_crowd_material() -> StandardMaterial3D:
	var w := 256
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42077
	var row_cols: Array[Color] = [
		Color(0.14, 0.17, 0.24),
		Color(0.26, 0.14, 0.15),
		Color(0.22, 0.22, 0.25),
		Color(0.12, 0.18, 0.28),
		Color(0.28, 0.22, 0.16),
	]
	for y in range(h):
		var row_idx: int = y / 4
		var row_tint: Color = row_cols[row_idx % row_cols.size()]
		var shade: float = lerpf(0.55, 1.0, float(y) / float(h))
		var is_aisle_step: bool = (y % 4) == 0
		for x in range(w):
			if is_aisle_step:
				img.set_pixel(x, y, Color(0.08, 0.09, 0.12) * shade)
			else:
				var jitter: float = rng.randf_range(0.72, 1.22)
				var c: Color = row_tint * shade * jitter
				if (x % 3) == 0 and (y % 4) == 1:
					c = c.lerp(Color(0.58, 0.46, 0.38) * shade, 0.45)
				img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(5.0, 1.2, 1.0)
	mat.roughness = 0.95
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat
