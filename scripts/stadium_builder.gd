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
		pano.energy_multiplier = 0.65
		sky.sky_material = pano
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.22, 0.38, 0.62)
		proc.sky_horizon_color = Color(0.88, 0.72, 0.54)
		proc.ground_bottom_color = Color(0.12, 0.16, 0.12)
		sky.sky_material = proc
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.36
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.88
	e.fog_enabled = true
	e.fog_light_color = Color(0.9, 0.76, 0.62)
	e.fog_light_energy = 0.75
	e.fog_density = 0.0022
	e.fog_sky_affect = 0.15
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.glow_bloom = 0.06
	e.glow_hdr_threshold = 1.05
	env.environment = e
	parent.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24.0, 38.0, 0.0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.89, 0.74)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85.0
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
	var ly: float = 0.015
	_add_line_rect(lines_root, Vector3(0.0, ly, 0.0), Vector2(68.12, lw), line_mat)
	_add_line_rect(lines_root, Vector3(0.0, ly, 52.5), Vector2(68.12, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-34.0, ly, 26.25), Vector2(lw, 52.62), line_mat)
	_add_line_rect(lines_root, Vector3(34.0, ly, 26.25), Vector2(lw, 52.62), line_mat)

	# Penalty area (40.32m x 16.5m)
	_add_line_rect(lines_root, Vector3(0.0, ly, 16.5), Vector2(40.44, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-20.16, ly, 8.25), Vector2(lw, 16.5), line_mat)
	_add_line_rect(lines_root, Vector3(20.16, ly, 8.25), Vector2(lw, 16.5), line_mat)

	# Six-yard box (18.32m x 5.5m)
	_add_line_rect(lines_root, Vector3(0.0, ly, 5.5), Vector2(18.44, lw), line_mat)
	_add_line_rect(lines_root, Vector3(-9.16, ly, 2.75), Vector2(lw, 5.5), line_mat)
	_add_line_rect(lines_root, Vector3(9.16, ly, 2.75), Vector2(lw, 5.5), line_mat)

	var spot := MeshInstance3D.new()
	var spot_cyl := CylinderMesh.new()
	spot_cyl.top_radius = 0.14
	spot_cyl.bottom_radius = 0.14
	spot_cyl.height = 0.01
	spot_cyl.material = line_mat
	spot.mesh = spot_cyl
	spot.position = Vector3(0.0, ly, 11.0)
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lines_root.add_child(spot)

	_add_arc(lines_root, Vector3(0.0, ly, 11.0), 9.15, -0.92, 0.92, 22, lw, line_mat)
	_add_arc(lines_root, Vector3(0.0, ly, 52.5), 9.15, PI * 0.5, PI * 1.5, 28, lw, line_mat)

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
	box.size = Vector3(size_xz.x, 0.012, size_xz.y)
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
		box.size = Vector3(width, 0.012, seg_len)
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

static func build_stadium_surround(parent: Node3D) -> void:
	var custom_stadium := AssetLoader.load_first_scene("res://assets/stadiums")
	if custom_stadium != null:
		for hide_name in ["Pitch", "Goals", "Pitch surround"]:
			var hn := custom_stadium.find_child(hide_name, true, false)
			if hn:
				hn.visible = false
		_style_loaded_stadium(custom_stadium)
		custom_stadium.rotation_degrees.y = 90.0
		custom_stadium.position = Vector3(0.0, -0.04, 52.5)
		parent.add_child(custom_stadium)
		return

	var stad := Node3D.new()
	parent.add_child(stad)

static func _style_loaded_stadium(stadium: Node3D) -> void:
	var led_shader := Shader.new()
	led_shader.code = """
shader_type spatial;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float seg = step(0.35, fract((world_pos.x + world_pos.z) * 0.08));
	vec3 col = mix(vec3(0.04, 0.14, 0.42), vec3(0.08, 0.62, 0.90), seg);
	ALBEDO = col;
	EMISSION = col * 0.85;
}
"""
	var led_mat := ShaderMaterial.new()
	led_mat.shader = led_shader

	# Moody, high-contrast spectator bowl so the white goal and net pop cleanly
	var crowd_shader := Shader.new()
	crowd_shader.code = """
shader_type spatial;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float rx = world_pos.x * 3.1;
	float rz = world_pos.z * 3.1;
	float ry = world_pos.y * 2.1;
	float col_coord = rx + rz * 0.37;
	float seat = fract(col_coord);
	float row = fract(ry);
	float h = fract(sin(dot(floor(vec2(col_coord, ry)), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 empty_seat = vec3(0.045, 0.085, 0.19);
	vec3 fan_a = vec3(0.42, 0.11, 0.12);
	vec3 fan_b = vec3(0.42, 0.44, 0.48);
	vec3 fan_c = vec3(0.11, 0.24, 0.52);
	vec3 fan_d = vec3(0.45, 0.35, 0.14);
	vec3 fan = h < 0.28 ? fan_a : (h < 0.52 ? fan_b : (h < 0.8 ? fan_c : fan_d));
	bool is_fan = h > 0.25 && row > 0.2 && seat > 0.18 && seat < 0.82;
	vec3 col = is_fan ? mix(fan, empty_seat, 0.28) : empty_seat;
	col *= 0.48 + row * 0.45;
	ALBEDO = col;
	ROUGHNESS = 0.9;
}
"""
	var crowd_mat := ShaderMaterial.new()
	crowd_mat.shader = crowd_shader

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.06, 0.1, 0.16)
	glass_mat.metallic = 0.72
	glass_mat.roughness = 0.18

	var queue: Array[Node] = [stadium]
	while not queue.is_empty():
		var n: Node = queue.pop_front()
		for c in n.get_children():
			queue.append(c)
		if n is MeshInstance3D and n.mesh != null:
			var nm := n.name.to_lower()
			if "perimeter" in nm:
				n.material_override = led_mat
			elif "tier" in nm:
				for s in range(n.mesh.get_surface_count()):
					n.set_surface_override_material(s, crowd_mat)
			elif "hospitality glass" in nm:
				n.material_override = glass_mat
			elif "floodlight" in nm:
				for s in range(n.mesh.get_surface_count()):
					var m: Material = n.mesh.surface_get_material(s)
					if m and "lamp" in m.resource_name.to_lower():
						var lm := StandardMaterial3D.new()
						lm.albedo_color = Color(1.0, 0.96, 0.85)
						lm.emission_enabled = true
						lm.emission = Color(1.0, 0.92, 0.75)
						lm.emission_energy_multiplier = 3.0
						n.set_surface_override_material(s, lm)
