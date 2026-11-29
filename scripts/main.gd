extends Node3D

const BallScript = preload("res://scripts/ball.gd")
const GoalkeeperScript = preload("res://scripts/goalkeeper.gd")
const HitPointWidgetScript = preload("res://scripts/hit_point_widget.gd")

var ball: RigidBody3D
var goalkeeper: CharacterBody3D
var camera_pivot: Node3D
var cam: Camera3D
var aim_dots: Array[MeshInstance3D] = []
var wall_nodes: Array[Node3D] = []
var wind_particles: CPUParticles3D
var goal_particles: CPUParticles3D
var kick_particles: CPUParticles3D

var current_level: int = 1
var level_config: Dictionary = {}
var aim_angle_deg: float = 0.0
var is_shot_in_progress: bool = false
var shot_resolved: bool = false

var level_label: Label
var info_label: Label
var wind_label: Label
var result_panel: PanelContainer
var result_label: Label
var power_bar: ProgressBar
var power_fill_style: StyleBoxFlat
var hit_widget: Control
var kick_btn: Button
var is_charging: bool = false
var power_value: float = 0.0
var power_dir: float = 1.0
var aim_left_held: bool = false
var aim_right_held: bool = false
var cam_base_pos: Vector3 = Vector3(0.0, 2.15, 5.1)

func _ready() -> void:
	StadiumBuilder.build_environment(self)
	StadiumBuilder.build_pitch(self)
	StadiumBuilder.build_goal(self, _on_goal_zone_entered)
	StadiumBuilder.build_stadium_surround(self)
	_build_ball_and_goalkeeper()
	_build_camera_and_aim()
	_build_vfx()
	_build_ui()
	load_level(1)

func _build_ball_and_goalkeeper() -> void:
	ball = RigidBody3D.new()
	ball.set_script(BallScript)
	var custom_ball := AssetLoader.load_first_scene("res://assets/ball")
	if custom_ball != null:
		ball.add_child(AssetLoader.normalize_ball_scene(custom_ball, 0.14))
	else:
		var b_mesh := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.14
		sph.height = 0.28
		b_mesh.mesh = sph
		ball.add_child(b_mesh)

	var b_col := CollisionShape3D.new()
	var b_shape := SphereShape3D.new()
	b_shape.radius = 0.14
	b_col.shape = b_shape
	ball.add_child(b_col)
	add_child(ball)

	goalkeeper = CharacterBody3D.new()
	goalkeeper.set_script(GoalkeeperScript)
	var gk_visual := PlayerVisuals.create_player_rig(
		Color(0.96, 0.56, 0.08),
		Color(0.12, 0.14, 0.18),
		true,
		0
	)
	goalkeeper.visual_node = gk_visual
	goalkeeper.add_child(gk_visual)

	var gk_col := CollisionShape3D.new()
	var gk_shape := CapsuleShape3D.new()
	gk_shape.radius = 0.38
	gk_shape.height = 1.9
	gk_col.shape = gk_shape
	gk_col.position = Vector3(0.0, 0.92, 0.0)
	goalkeeper.add_child(gk_col)
	add_child(goalkeeper)

func _build_camera_and_aim() -> void:
	camera_pivot = Node3D.new()
	add_child(camera_pivot)

	cam = Camera3D.new()
	cam.fov = 56.0
	cam.position = cam_base_pos
	cam.rotation_degrees = Vector3(-11.0, 0.0, 0.0)
	camera_pivot.add_child(cam)

	var dot_mat := StandardMaterial3D.new()
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot_mat.albedo_color = Color(1.0, 0.85, 0.15, 0.95)
	dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for i in range(10):
		var dot := MeshInstance3D.new()
		var sph := SphereMesh.new()
		var r: float = lerpf(0.06, 0.032, float(i) / 9.0)
		sph.radius = r
		sph.height = r * 2.0
		sph.material = dot_mat
		dot.mesh = sph
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera_pivot.add_child(dot)
		aim_dots.append(dot)

func _build_vfx() -> void:
	# Wind streaks across the field
	wind_particles = CPUParticles3D.new()
	wind_particles.amount = 36
	wind_particles.lifetime = 1.4
	wind_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind_particles.emission_box_extents = Vector3(12.0, 3.5, 16.0)
	wind_particles.gravity = Vector3.ZERO
	wind_particles.initial_velocity_min = 4.0
	wind_particles.initial_velocity_max = 7.5
	wind_particles.scale_amount_min = 0.05
	wind_particles.scale_amount_max = 0.12
	var wp_mesh := BoxMesh.new()
	wp_mesh.size = Vector3(0.85, 0.035, 0.035)
	var wp_mat := StandardMaterial3D.new()
	wp_mat.albedo_color = Color(0.82, 0.94, 1.0, 0.55)
	wp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wp_mesh.material = wp_mat
	wind_particles.mesh = wp_mesh
	wind_particles.position = Vector3(0.0, 2.5, 11.0)
	wind_particles.emitting = false
	add_child(wind_particles)

	# Kick dust / spark burst
	kick_particles = CPUParticles3D.new()
	kick_particles.one_shot = true
	kick_particles.explosiveness = 0.95
	kick_particles.amount = 18
	kick_particles.lifetime = 0.55
	kick_particles.direction = Vector3(0.0, 0.6, -1.0)
	kick_particles.spread = 48.0
	kick_particles.initial_velocity_min = 2.0
	kick_particles.initial_velocity_max = 5.0
	kick_particles.gravity = Vector3(0.0, -9.8, 0.0)
	var kp_mesh := SphereMesh.new()
	kp_mesh.radius = 0.04
	kp_mesh.height = 0.08
	var kp_mat := StandardMaterial3D.new()
	kp_mat.albedo_color = Color(0.85, 0.92, 0.65)
	kp_mesh.material = kp_mat
	kick_particles.mesh = kp_mesh
	kick_particles.emitting = false
	add_child(kick_particles)

	# Goal celebration confetti/sparks
	goal_particles = CPUParticles3D.new()
	goal_particles.one_shot = true
	goal_particles.explosiveness = 0.9
	goal_particles.amount = 48
	goal_particles.lifetime = 1.4
	goal_particles.direction = Vector3(0.0, 1.0, 0.3)
	goal_particles.spread = 75.0
	goal_particles.initial_velocity_min = 4.0
	goal_particles.initial_velocity_max = 9.0
	goal_particles.gravity = Vector3(0.0, -6.5, 0.0)
	var gp_mesh := BoxMesh.new()
	gp_mesh.size = Vector3(0.09, 0.09, 0.03)
	var gp_mat := StandardMaterial3D.new()
	gp_mat.albedo_color = Color(1.0, 0.88, 0.25)
	gp_mat.emission_enabled = true
	gp_mat.emission = Color(1.0, 0.82, 0.2)
	gp_mat.emission_energy_multiplier = 1.3
	gp_mesh.material = gp_mat
	goal_particles.mesh = gp_mesh
	goal_particles.emitting = false
	add_child(goal_particles)

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(root)

	# Top HUD card
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", _glass_panel_style(12))
	top_panel.position = Vector2(18, 16)
	root.add_child(top_panel)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	top_panel.add_child(top_bar)

	var prev_btn := _styled_button("◀", Vector2(40, 36))
	prev_btn.pressed.connect(func(): load_level(current_level - 1))
	top_bar.add_child(prev_btn)

	level_label = Label.new()
	level_label.add_theme_font_size_override("font_size", 21)
	level_label.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	top_bar.add_child(level_label)

	var next_btn := _styled_button("▶", Vector2(40, 36))
	next_btn.pressed.connect(func(): load_level(current_level + 1))
	top_bar.add_child(next_btn)

	info_label = Label.new()
	info_label.add_theme_font_size_override("font_size", 16)
	info_label.add_theme_color_override("font_color", Color(0.78, 0.86, 0.94))
	top_bar.add_child(info_label)

	wind_label = Label.new()
	wind_label.add_theme_font_size_override("font_size", 16)
	wind_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	top_bar.add_child(wind_label)

	# Centered goal / miss banner
	result_panel = PanelContainer.new()
	result_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	result_panel.offset_left = -260
	result_panel.offset_top = 84
	result_panel.offset_right = 260
	result_panel.offset_bottom = 148
	result_panel.add_theme_stylebox_override("panel", _glass_panel_style(16))
	result_panel.visible = false
	root.add_child(result_panel)

	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 28)
	result_panel.add_child(result_label)

	# Bottom-left kick & aim card
	var left_panel := PanelContainer.new()
	left_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_panel.offset_left = 20
	left_panel.offset_top = -232
	left_panel.offset_right = 262
	left_panel.offset_bottom = -18
	left_panel.add_theme_stylebox_override("panel", _glass_panel_style(14))
	root.add_child(left_panel)

	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 10)
	left_panel.add_child(left_box)

	var p_title := Label.new()
	p_title.text = "СИЛА УДАРА"
	p_title.add_theme_font_size_override("font_size", 14)
	p_title.add_theme_color_override("font_color", Color(0.75, 0.83, 0.92))
	left_box.add_child(p_title)

	power_bar = ProgressBar.new()
	power_bar.min_value = 0.0
	power_bar.max_value = 100.0
	power_bar.show_percentage = false
	power_bar.custom_minimum_size = Vector2(214, 22)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.08, 0.11, 0.16, 0.95)
	bg_sb.set_corner_radius_all(8)
	power_bar.add_theme_stylebox_override("background", bg_sb)
	power_fill_style = StyleBoxFlat.new()
	power_fill_style.bg_color = Color(0.2, 0.85, 0.4)
	power_fill_style.set_corner_radius_all(8)
	power_bar.add_theme_stylebox_override("fill", power_fill_style)
	left_box.add_child(power_bar)

	kick_btn = _styled_button("ЗАЖАТЬ ДЛЯ УДАРА", Vector2(214, 52), Color(0.14, 0.56, 0.3))
	kick_btn.button_down.connect(_start_charge)
	kick_btn.button_up.connect(_release_charge)
	left_box.add_child(kick_btn)

	var aim_row := HBoxContainer.new()
	aim_row.add_theme_constant_override("separation", 10)
	var btn_l := _styled_button("◀ ПРИЦЕЛ", Vector2(102, 42))
	btn_l.button_down.connect(func(): aim_left_held = true)
	btn_l.button_up.connect(func(): aim_left_held = false)
	var btn_r := _styled_button("ПРИЦЕЛ ▶", Vector2(102, 42))
	btn_r.button_down.connect(func(): aim_right_held = true)
	btn_r.button_up.connect(func(): aim_right_held = false)
	aim_row.add_child(btn_l)
	aim_row.add_child(btn_r)
	left_box.add_child(aim_row)

	# Bottom-right spin widget card
	var right_panel := PanelContainer.new()
	right_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_panel.offset_left = -204
	right_panel.offset_top = -248
	right_panel.offset_right = -20
	right_panel.offset_bottom = -18
	right_panel.add_theme_stylebox_override("panel", _glass_panel_style(14))
	root.add_child(right_panel)

	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 6)
	right_panel.add_child(right_box)

	var h_title := Label.new()
	h_title.text = "ТОЧКА УДАРА"
	h_title.add_theme_font_size_override("font_size", 14)
	h_title.add_theme_color_override("font_color", Color(0.75, 0.83, 0.92))
	h_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_box.add_child(h_title)

	hit_widget = Control.new()
	hit_widget.set_script(HitPointWidgetScript)
	hit_widget.hit_offset_changed.connect(func(_off): _update_aim_preview())
	right_box.add_child(hit_widget)

	var center_btn := _styled_button("ПО ЦЕНТРУ", Vector2(156, 30))
	center_btn.pressed.connect(func(): hit_widget.reset_to_center())
	right_box.add_child(center_btn)

func _glass_panel_style(radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.14, 0.78)
	sb.border_color = Color(0.85, 0.92, 1.0, 0.16)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _styled_button(text_str: String, min_sz: Vector2, base_col: Color = Color(0.16, 0.22, 0.32)) -> Button:
	var btn := Button.new()
	btn.text = text_str
	btn.custom_minimum_size = min_sz
	var normal := StyleBoxFlat.new()
	normal.bg_color = base_col
	normal.border_color = Color(1, 1, 1, 0.18)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	var hover := normal.duplicate()
	hover.bg_color = base_col.lightened(0.14)
	var pressed := normal.duplicate()
	pressed.bg_color = base_col.darkened(0.18)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	return btn

func load_level(level_num: int) -> void:
	current_level = clampi(level_num, 1, 30)
	level_config = LevelsData.get_level(current_level)
	is_shot_in_progress = false
	shot_resolved = false
	is_charging = false
	power_value = 0.0
	power_bar.value = 0.0
	power_fill_style.bg_color = Color(0.2, 0.85, 0.4)
	aim_angle_deg = 0.0
	_set_aim_visible(true)
	result_panel.visible = false

	var ball_pos := Vector3(level_config["angle_x"], 0.14, level_config["distance"])
	ball.reset_ball(ball_pos)
	ball.wind_vector = Vector3(level_config["wind_x"], 0.0, 0.0)

	camera_pivot.global_position = ball_pos
	camera_pivot.look_at(Vector3(0.0, 1.2, 0.0), Vector3.UP)
	cam.position = cam_base_pos
	cam.rotation_degrees = Vector3(-11.0, 0.0, 0.0)

	var gk_x: float = 0.0
	if level_config["wall_count"] > 0:
		gk_x = -1.1 if level_config["angle_x"] >= 0.0 else 1.1
	goalkeeper.setup(Vector3(gk_x, 0.0, 0.4), level_config["gk_skill"])

	_spawn_wall(ball_pos)
	_update_aim_preview()
	_update_wind_vfx(level_config["wind_x"])

	level_label.text = "УРОВЕНЬ %d / 30" % current_level
	info_label.text = "Дист: %.0fм • Стенка: %d" % [level_config["distance"], level_config["wall_count"]]
	var wx: float = level_config["wind_x"]
	if absf(wx) > 0.1:
		var arrow: String = "→" if wx > 0.0 else "←"
		wind_label.text = "• Ветер %s %.1f" % [arrow, absf(wx)]
	else:
		wind_label.text = "• Штиль"

func _update_wind_vfx(wx: float) -> void:
	if wind_particles == null:
		return
	if absf(wx) <= 0.1:
		wind_particles.emitting = false
		return
	wind_particles.direction = Vector3(signf(wx), 0.0, 0.0)
	wind_particles.initial_velocity_min = absf(wx) * 2.2
	wind_particles.initial_velocity_max = absf(wx) * 3.5
	wind_particles.emitting = true

func _set_aim_visible(vis: bool) -> void:
	for dot in aim_dots:
		dot.visible = vis

func _update_aim_preview() -> void:
	var spin_x: float = hit_widget.hit_offset.x if hit_widget != null else 0.0
	var spin_y: float = hit_widget.hit_offset.y if hit_widget != null else 0.0
	for i in range(aim_dots.size()):
		var t: float = float(i + 1) / float(aim_dots.size())
		var dist: float = lerpf(0.8, 8.2, t)
		var bend_x: float = -spin_x * (t * t) * 1.45
		var arc_y: float = lerpf(0.08, 1.05 - spin_y * 0.45, t)
		aim_dots[i].position = Vector3(bend_x, maxf(0.05, arc_y), -dist)

func _spawn_wall(ball_pos: Vector3) -> void:
	for d in wall_nodes:
		if is_instance_valid(d):
			d.queue_free()
	wall_nodes.clear()

	var count: int = level_config["wall_count"]
	if count <= 0:
		return

	var near_post_x: float = 2.5 if ball_pos.x >= 0.0 else -2.5
	var dir_to_post: Vector3 = (Vector3(near_post_x, 0.0, 0.0) - Vector3(ball_pos.x, 0.0, ball_pos.z)).normalized()
	var wall_center: Vector3 = Vector3(ball_pos.x, 0.0, ball_pos.z) + dir_to_post * 9.15
	var wall_right := Vector3(-dir_to_post.z, 0.0, dir_to_post.x).normalized()

	for i in range(count):
		var def_node := _create_defender_body(Color(0.14, 0.34, 0.85), i)
		add_child(def_node)
		var offset_idx: float = float(i) - float(count - 1) / 2.0
		def_node.global_position = wall_center + wall_right * (offset_idx * 0.62)
		def_node.look_at(Vector3(ball_pos.x, 0.0, ball_pos.z), Vector3.UP)
		wall_nodes.append(def_node)

	if level_config["lying_defender"]:
		var lying := _create_defender_body(Color(0.11, 0.25, 0.68), 99)
		add_child(lying)
		lying.global_position = wall_center + dir_to_post * 0.72 + Vector3(0.0, 0.22, 0.0)
		lying.look_at(Vector3(ball_pos.x, 0.22, ball_pos.z), Vector3.UP)
		lying.rotate_object_local(Vector3.FORWARD, deg_to_rad(90.0))
		lying.position += wall_right * 0.9
		wall_nodes.append(lying)

func _create_defender_body(jersey_col: Color, variant_idx: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	var rig := PlayerVisuals.create_player_rig(jersey_col, Color(0.95, 0.96, 0.98), false, variant_idx)
	body.add_child(rig)

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.84
	col.shape = shape
	col.position = Vector3(0.0, 0.91, 0.0)
	body.add_child(col)
	return body

func _process(delta: float) -> void:
	if is_shot_in_progress:
		# Smooth cinematic follow during flight
		var target_cam := cam_base_pos + Vector3(0.0, 0.35, -3.2)
		cam.position = cam.position.lerp(target_cam, minf(delta * 2.2, 1.0))
		cam.look_at(ball.global_position.lerp(Vector3(0.0, 1.2, 0.0), 0.45), Vector3.UP)
		return

	var input_dir: float = Input.get_axis("ui_left", "ui_right")
	if aim_left_held:
		input_dir -= 1.0
	if aim_right_held:
		input_dir += 1.0

	if absf(input_dir) > 0.01:
		aim_angle_deg = clampf(aim_angle_deg + input_dir * 34.0 * delta, -28.0, 28.0)
		camera_pivot.look_at(Vector3(0.0, 1.2, 0.0), Vector3.UP)
		camera_pivot.rotate_y(deg_to_rad(-aim_angle_deg))

	if Input.is_action_just_pressed("ui_accept"):
		_start_charge()
	elif Input.is_action_just_released("ui_accept"):
		_release_charge()

	if is_charging:
		power_value += power_dir * 1.15 * delta
		if power_value >= 1.0:
			power_value = 1.0
			power_dir = -1.0
		elif power_value <= 0.15:
			power_value = 0.15
			power_dir = 1.0
		power_bar.value = power_value * 100.0
		var col := Color(0.2, 0.85, 0.4).lerp(Color(0.95, 0.8, 0.15), clampf(power_value * 1.4, 0.0, 1.0))
		if power_value > 0.7:
			col = col.lerp(Color(0.95, 0.25, 0.2), (power_value - 0.7) / 0.3)
		power_fill_style.bg_color = col

func _start_charge() -> void:
	if is_shot_in_progress:
		return
	is_charging = true
	power_value = 0.15
	power_dir = 1.0

func _release_charge() -> void:
	if not is_charging or is_shot_in_progress:
		return
	is_charging = false
	is_shot_in_progress = true
	_set_aim_visible(false)

	var aim_dir: Vector3 = -camera_pivot.global_transform.basis.z
	aim_dir.y = 0.0

	kick_particles.global_position = ball.global_position + Vector3(0.0, -0.08, 0.0)
	kick_particles.restart()
	kick_particles.emitting = true

	ball.kick(aim_dir, power_value, hit_widget.hit_offset)
	goalkeeper.on_ball_kicked(ball)

	if level_config["wall_jumps"]:
		var standing: int = level_config["wall_count"]
		for i in range(mini(standing, wall_nodes.size())):
			var d: Node3D = wall_nodes[i]
			var tw := create_tween()
			tw.tween_property(d, "position:y", 0.58, 0.24)
			tw.tween_property(d, "position:y", 0.0, 0.26)

	_wait_for_shot_end()

func _on_goal_zone_entered(body: Node3D) -> void:
	if body != ball or shot_resolved:
		return
	shot_resolved = true
	goal_particles.global_position = ball.global_position
	goal_particles.restart()
	goal_particles.emitting = true

	var top_corner: bool = absf(ball.global_position.x) > 2.2 and ball.global_position.y > 1.55
	result_panel.visible = true
	if top_corner:
		result_label.text = "ГОЛ В ДЕВЯТКУ! ★★★"
		result_label.modulate = Color(1.0, 0.88, 0.2)
	else:
		result_label.text = "ГОЛ! ★★"
		result_label.modulate = Color(0.3, 1.0, 0.45)

	await get_tree().create_timer(2.2).timeout
	load_level(current_level + 1 if current_level < 30 else 1)

func _wait_for_shot_end() -> void:
	await get_tree().create_timer(3.4).timeout
	if not shot_resolved and is_shot_in_progress:
		shot_resolved = true
		result_panel.visible = true
		result_label.text = "МИМО / СЕЙВ! ПОПРОБУЙ ЕЩЕ"
		result_label.modulate = Color(1.0, 0.45, 0.35)
		await get_tree().create_timer(1.5).timeout
		load_level(current_level)
