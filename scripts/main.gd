extends Node3D

const BallScript = preload("res://scripts/ball.gd")
const STRIKE_CONTACT_TIME := 0.145
const GoalkeeperScript = preload("res://scripts/goalkeeper.gd")
const HitPointWidgetScript = preload("res://scripts/hit_point_widget.gd")

var ball: RigidBody3D
var ball_contact: MeshInstance3D
var striker: Node3D
var goalkeeper: CharacterBody3D
var camera_pivot: Node3D
var cam: Camera3D
var aim_dots: Array[MeshInstance3D] = []
var wall_nodes: Array[Node3D] = []
var wind_particles: CPUParticles3D
var net_material: ShaderMaterial
var net_recoil: Tween
var kick_particles: CPUParticles3D
var sfx: SoundFx

var attempt_id := 0
var run_up: Tween
var keeper_touched := false
var crossed_high := false
var previous_ball_position := Vector3.ZERO
var current_level: int = 1
var level_config: Dictionary = {}
var aim_angle_deg: float = 0.0
var is_shot_in_progress: bool = false
var is_running_up: bool = false
var shot_resolved: bool = false
var idle_cam_time: float = 0.0

var level_label: Label
var info_label: Label
var wind_label: Label
var result_panel: PanelContainer
var result_label: Label
var power_bar: ProgressBar
var power_fill_style: StyleBoxFlat
var controls_panel: Control
var spin_panel: Control
var controls_toggle: Button
var desktop_help: Label
var hit_widget: Control
var kick_btn: Button
var is_charging: bool = false
var power_value: float = 0.0
var power_dir: float = 1.0
var aim_left_held: bool = false
var aim_right_held: bool = false
var cam_base_pos: Vector3 = Vector3(0.3, 1.60, 6.9)
var cam_kick_punch: float = 0.0

func _ready() -> void:
	StadiumBuilder.build_environment(self)
	StadiumBuilder.build_pitch(self)
	net_material = StadiumBuilder.build_goal(self, _on_goal_zone_entered)
	StadiumBuilder.build_stadium_surround(self)
	_build_ball_striker_and_goalkeeper()
	_build_camera_and_aim()
	_build_vfx()
	_build_ui()
	sfx = SoundFx.new()
	sfx.setup(self)
	load_level(1)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _build_ball_striker_and_goalkeeper() -> void:
	ball = RigidBody3D.new()
	ball.set_script(BallScript)
	var shell := SphereMesh.new()
	shell.radius = 0.14
	shell.height = 0.28
	var leather := ShaderMaterial.new()
	leather.shader = preload("res://scripts/match_ball.gdshader")
	shell.material = leather
	var visual := MeshInstance3D.new()
	visual.mesh = shell
	ball.add_child(visual)

	var b_col := CollisionShape3D.new()
	var b_shape := SphereShape3D.new()
	b_shape.radius = 0.14
	b_col.shape = b_shape
	ball.add_child(b_col)
	add_child(ball)
	ball.contact_monitor = true
	ball.max_contacts_reported = 6
	ball.body_entered.connect(func(body):
		if body == goalkeeper and ball.is_kicked:
			keeper_touched = true)

	ball_contact = StadiumBuilder.create_ball_ground_contact()
	add_child(ball_contact)

	striker = PlayerVisuals.create_player_rig(
		Color(0.95, 0.26, 0.24),
		Color(0.79, 0.78, 0.74),
		false,
		0,
		true
	)
	add_child(striker)

	goalkeeper = CharacterBody3D.new()
	goalkeeper.set_script(GoalkeeperScript)
	var gk_visual := PlayerVisuals.create_player_rig(
		Color(1.0, 0.56, 0.16),
		Color(0.12, 0.14, 0.18),
		true,
		1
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
	cam.fov = 36.0
	cam.position = cam_base_pos
	camera_pivot.add_child(cam)

	var dot_mat := StandardMaterial3D.new()
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	dot_mat.albedo_color = Color(0.90, 0.87, 0.74, 0.54)
	for i in range(3):
		var dot := MeshInstance3D.new()
		var mark := BoxMesh.new()
		mark.size = Vector3(0.115, 0.004, 0.055)
		mark.material = dot_mat
		dot.mesh = mark
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera_pivot.add_child(dot)
		aim_dots.append(dot)

func _build_vfx() -> void:
	wind_particles = CPUParticles3D.new()
	wind_particles.amount = 28
	wind_particles.lifetime = 1.4
	wind_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind_particles.emission_box_extents = Vector3(12.0, 3.5, 16.0)
	wind_particles.gravity = Vector3.ZERO
	wind_particles.initial_velocity_min = 4.0
	wind_particles.initial_velocity_max = 7.5
	wind_particles.scale_amount_min = 0.04
	wind_particles.scale_amount_max = 0.1
	var wp_mesh := BoxMesh.new()
	wp_mesh.size = Vector3(0.85, 0.028, 0.028)
	var wp_mat := StandardMaterial3D.new()
	wp_mat.albedo_color = Color(0.85, 0.94, 1.0, 0.35)
	wp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wp_mesh.material = wp_mat
	wind_particles.mesh = wp_mesh
	wind_particles.position = Vector3(0.0, 2.5, 11.0)
	wind_particles.emitting = false
	add_child(wind_particles)

	kick_particles = CPUParticles3D.new()
	kick_particles.one_shot = true
	kick_particles.explosiveness = 0.95
	kick_particles.amount = 9
	kick_particles.lifetime = 0.55
	kick_particles.direction = Vector3(0.0, 0.6, -1.0)
	kick_particles.spread = 48.0
	kick_particles.initial_velocity_min = 2.0
	kick_particles.initial_velocity_max = 2.5
	kick_particles.gravity = Vector3(0.0, -9.8, 0.0)
	var kp_mesh := SphereMesh.new()
	kp_mesh.radius = 0.032
	kp_mesh.height = 0.064
	var kp_mat := StandardMaterial3D.new()
	kp_mat.albedo_color = Color(0.76, 0.84, 0.52)
	kp_mesh.material = kp_mat
	kick_particles.mesh = kp_mesh
	kick_particles.emitting = false
	add_child(kick_particles)

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(root)

	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", _pill_style(6, Color(0.075, 0.08, 0.08, 0.66)))
	top_panel.position = Vector2(22, 18)
	root.add_child(top_panel)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_panel.add_child(top_bar)

	var prev_btn := _styled_button("", Vector2(30, 28), Color(0.14, 0.18, 0.26, 0.7), 14)
	prev_btn.icon = preload("res://assets/arrow_left.svg")
	prev_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prev_btn.pressed.connect(func(): load_level(current_level - 1))
	top_bar.add_child(prev_btn)

	level_label = Label.new()
	level_label.add_theme_font_size_override("font_size", 17)
	level_label.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	top_bar.add_child(level_label)

	var next_btn := _styled_button("", Vector2(30, 28), Color(0.14, 0.18, 0.26, 0.7), 14)
	next_btn.icon = preload("res://assets/arrow_right.svg")
	next_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_btn.pressed.connect(func(): load_level(current_level + 1))
	top_bar.add_child(next_btn)

	info_label = Label.new()
	info_label.add_theme_font_size_override("font_size", 15)
	info_label.add_theme_color_override("font_color", Color(0.8, 0.86, 0.92))
	top_bar.add_child(info_label)

	wind_label = Label.new()
	wind_label.add_theme_font_size_override("font_size", 15)
	wind_label.add_theme_color_override("font_color", Color(0.91, 0.89, 0.84))
	top_bar.add_child(wind_label)

	result_panel = PanelContainer.new()
	result_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	result_panel.offset_left = -250
	result_panel.offset_top = 82
	result_panel.offset_right = 250
	result_panel.offset_bottom = 138
	result_panel.add_theme_stylebox_override("panel", _pill_style(26, Color(0.06, 0.09, 0.14, 0.84)))
	result_panel.visible = false
	root.add_child(result_panel)

	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 26)
	result_panel.add_child(result_label)

	var left_box := VBoxContainer.new()
	left_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_box.offset_left = 26
	left_box.offset_top = -156
	left_box.offset_right = 248
	left_box.offset_bottom = -22
	left_box.add_theme_constant_override("separation", 8)
	root.add_child(left_box)

	power_bar = ProgressBar.new()
	power_bar.min_value = 0.0
	power_bar.max_value = 100.0
	power_bar.show_percentage = false
	power_bar.custom_minimum_size = Vector2(210, 18)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.06, 0.09, 0.13, 0.72)
	bg_sb.border_color = Color(0.95, 0.86, 0.62, 0.45)
	bg_sb.set_border_width_all(1)
	bg_sb.set_corner_radius_all(9)
	power_bar.add_theme_stylebox_override("background", bg_sb)
	power_fill_style = StyleBoxFlat.new()
	power_fill_style.bg_color = Color(0.22, 0.88, 0.55)
	power_fill_style.set_corner_radius_all(8)
	power_bar.add_theme_stylebox_override("fill", power_fill_style)
	left_box.add_child(power_bar)

	kick_btn = _styled_button("УДАР (ЗАЖАТЬ)", Vector2(210, 44), Color(0.11, 0.16, 0.14, 0.82), 22)
	kick_btn.button_down.connect(_start_charge)
	kick_btn.button_up.connect(_release_charge)
	left_box.add_child(kick_btn)

	var aim_row := HBoxContainer.new()
	aim_row.add_theme_constant_override("separation", 8)
	var btn_l := _styled_button("ПРИЦЕЛ", Vector2(101, 34), Color(0.09, 0.12, 0.18, 0.75), 17)
	btn_l.icon = prev_btn.icon
	btn_l.button_down.connect(func(): aim_left_held = true)
	btn_l.button_up.connect(func(): aim_left_held = false)
	var btn_r := _styled_button("ПРИЦЕЛ", Vector2(101, 34), Color(0.09, 0.12, 0.18, 0.75), 17)
	btn_r.icon = next_btn.icon
	btn_r.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	btn_r.button_down.connect(func(): aim_right_held = true)
	btn_r.button_up.connect(func(): aim_right_held = false)
	aim_row.add_child(btn_l)
	aim_row.add_child(btn_r)
	left_box.add_child(aim_row)

	var right_box := VBoxContainer.new()
	right_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_box.offset_left = -168
	right_box.offset_top = -182
	right_box.offset_right = -24
	right_box.offset_bottom = -18
	right_box.add_theme_constant_override("separation", 4)
	root.add_child(right_box)

	hit_widget = Control.new()
	hit_widget.set_script(HitPointWidgetScript)
	hit_widget.hit_offset_changed.connect(func(_off): _update_aim_preview())
	right_box.add_child(hit_widget)

	var center_btn := _styled_button("ЦЕНТР", Vector2(96, 26), Color(0.09, 0.12, 0.18, 0.72), 13)
	center_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center_btn.pressed.connect(func(): hit_widget.reset_to_center())
	right_box.add_child(center_btn)

	desktop_help = Label.new()
	desktop_help.text = "A/D — прицел · Пробел — удар"
	desktop_help.add_theme_font_size_override("font_size", 15)
	left_box.add_child(desktop_help)
	controls_panel = left_box
	spin_panel = right_box
	controls_toggle = _styled_button("Управление", Vector2(104, 28), Color(0.09, 0.11, 0.12, 0.45), 5)
	top_bar.add_child(controls_toggle)
	controls_toggle.focus_mode = Control.FOCUS_NONE
	controls_toggle.tooltip_text = "A/D — прицел, пробел — удар. Открыть кнопки и точку удара."
	controls_toggle.pressed.connect(func(): _show_controls(not spin_panel.visible))
	# The power gauge floats above the ball while the player holds the kick.
	power_bar.reparent(root)
	power_bar.custom_minimum_size = Vector2(96, 6)
	power_bar.size = power_bar.custom_minimum_size
	power_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_bar.visible = false
	_show_controls(DisplayServer.is_touchscreen_available())

	var rotate_hint := PanelContainer.new()
	rotate_hint.add_theme_stylebox_override("panel", _pill_style(20, Color(0.06, 0.09, 0.14, 0.9)))
	root.add_child(rotate_hint)
	var hint := Label.new()
	hint.text = "Поверните экран для игры"
	hint.add_theme_font_size_override("font_size", 54)
	rotate_hint.add_child(hint)
	rotate_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var update_orientation := func():
		rotate_hint.visible = root.size.y > root.size.x
	root.resized.connect(update_orientation)
	update_orientation.call()

func _show_controls(show_panels: bool) -> void:
	controls_panel.visible = show_panels
	spin_panel.visible = show_panels
	desktop_help.visible = not DisplayServer.is_touchscreen_available()
	controls_toggle.text = "Скрыть" if show_panels else "Управление"

func _pill_style(radius: int, col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = Color(0.92, 0.94, 0.98, 0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb

func _styled_button(text_str: String, min_sz: Vector2, base_col: Color, radius: int) -> Button:
	var btn := Button.new()
	btn.text = text_str
	btn.custom_minimum_size = min_sz
	var normal := StyleBoxFlat.new()
	normal.bg_color = base_col
	normal.border_color = Color(0.92, 0.9, 0.8, 0.35)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(radius)
	var hover := normal.duplicate()
	hover.bg_color = base_col.lightened(0.14)
	var pressed := normal.duplicate()
	pressed.bg_color = base_col.darkened(0.18)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	return btn

func load_level(level_num: int) -> void:
	Engine.time_scale = 1.0
	attempt_id += 1
	if net_recoil:
		net_recoil.kill()
	net_material.set_shader_parameter("displacement", 0.0)
	if run_up != null:
		run_up.kill()
		run_up = null
	keeper_touched = false
	crossed_high = false
	current_level = clampi(level_num, 1, 30)
	level_config = LevelsData.get_level(current_level)
	is_shot_in_progress = false
	is_running_up = false
	shot_resolved = false
	is_charging = false
	power_value = 0.0
	cam_kick_punch = 0.0
	power_bar.visible = false
	power_bar.value = 0.0
	power_fill_style.bg_color = Color(0.22, 0.88, 0.55)
	aim_angle_deg = 0.0
	_set_aim_visible(true)
	result_panel.visible = false

	var ball_pos := Vector3(level_config["angle_x"], 0.14, level_config["distance"])
	ball.reset_ball(ball_pos)
	ball.wind_vector = Vector3(level_config["wind_x"], 0.0, 0.0)
	if ball_contact != null:
		ball_contact.global_position = Vector3(ball_pos.x, 0.005, ball_pos.z)
		ball_contact.visible = true

	camera_pivot.global_position = ball_pos
	camera_pivot.look_at(Vector3(0.0, 1.2, 0.0), Vector3.UP)
	cam.position = cam_base_pos
	cam.look_at(Vector3(0.0, 1.15, 0.0), Vector3.UP)

	_reset_striker(ball_pos)

	var gk_x: float = 0.0
	if level_config["wall_count"] > 0:
		gk_x = -1.1 if level_config["angle_x"] >= 0.0 else 1.1
	goalkeeper.setup(Vector3(gk_x, 0.0, 0.4), level_config["gk_skill"])

	_spawn_wall(ball_pos)
	_update_aim_preview()
	_update_wind_vfx(level_config["wind_x"])

	level_label.text = "%02d / 30" % current_level
	info_label.text = "%.0f м" % level_config["distance"]
	if level_config["wall_count"] > 0:
		info_label.text += "   Стенка %d" % level_config["wall_count"]
	var wx: float = level_config["wind_x"]
	if absf(wx) > 0.1:
		var arrow: String = "→" if wx > 0.0 else "←"
		wind_label.text = "• ВЕТЕР %s %.1f" % [arrow, absf(wx)]
	else:
		wind_label.text = "Штиль"

func _reset_striker(ball_pos: Vector3) -> void:
	if striker == null:
		return
	var dir_to_goal := (Vector3(0.0, 0.0, 0.0) - Vector3(ball_pos.x, 0.0, ball_pos.z)).normalized()
	var right_vec := Vector3(-dir_to_goal.z, 0.0, dir_to_goal.x).normalized()
	striker.global_position = Vector3(ball_pos.x, 0.0, ball_pos.z) - dir_to_goal * 2.15 - right_vec * 1.48
	striker.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	var ap: AnimationPlayer = striker.find_child("AnimationPlayer", true, false)
	if ap != null and ap.has_animation("idle"):
		ap.speed_scale = 1.0
		ap.play("idle")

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
	var direction := -camera_pivot.global_basis.z
	direction.y = 0.0
	var power := power_value if is_charging else 0.5
	var v: Vector3 = ball.launch_velocity(direction, power, hit_widget.hit_offset)
	var spin: Vector3 = ball.launch_spin(power, hit_widget.hit_offset)
	var pos := ball.global_position
	var dt := 0.025
	for dot in aim_dots:
		v += ball.flight_force(spin, v) / ball.mass * dt
		pos += v * dt
		dot.global_position = Vector3(pos.x, 0.036, pos.z)
		dot.visible = not is_shot_in_progress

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
		var def_node := _create_defender_body(Color(0.26, 0.56, 1.0), Color(0.14, 0.32, 0.78), i)
		add_child(def_node)
		var offset_idx: float = float(i) - float(count - 1) / 2.0
		def_node.global_position = wall_center + wall_right * (offset_idx * 0.58)
		def_node.look_at(Vector3(ball_pos.x, 0.0, ball_pos.z), Vector3.UP)
		wall_nodes.append(def_node)

	if level_config["lying_defender"]:
		var lying := _create_defender_body(Color(0.22, 0.48, 0.92), Color(0.12, 0.28, 0.7), 99)
		add_child(lying)
		PlayerVisuals.set_lying_pose(lying)
		lying.global_position = wall_center + dir_to_post * 0.72 + wall_right * 0.85 + Vector3(0.0, 0.16, 0.0)
		lying.look_at(Vector3(ball_pos.x, 0.16, ball_pos.z), Vector3.UP)
		lying.rotate_object_local(Vector3.FORWARD, deg_to_rad(90.0))
		wall_nodes.append(lying)

func _create_defender_body(jersey_col: Color, shorts_col: Color, variant_idx: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	var rig := PlayerVisuals.create_player_rig(jersey_col, shorts_col, false, variant_idx, false)
	body.add_child(rig)

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.84
	col.shape = shape
	col.position = Vector3(0.0, 0.91, 0.0)
	body.add_child(col)
	return body

func _physics_process(_delta: float) -> void:
	if not is_shot_in_progress or not ball.is_kicked:
		return
	var pos := ball.global_position
	if previous_ball_position.z > 0 and pos.z <= 0:
		var t := previous_ball_position.z / (previous_ball_position.z - pos.z)
		var crossing := previous_ball_position.lerp(pos, t)
		crossed_high = absf(crossing.x) <= 3.66 and crossing.y > 2.44
	previous_ball_position = pos

func _process(delta: float) -> void:
	if is_shot_in_progress:
		if ball_contact != null:
			ball_contact.visible = ball.global_position.y < 0.32
			ball_contact.global_position = Vector3(ball.global_position.x, 0.005, ball.global_position.z)
		cam_kick_punch = maxf(0.0, cam_kick_punch - delta * 2.5)
		var shake := Vector3(sin(idle_cam_time * 45.0), cos(idle_cam_time * 38.0), 0.0) * cam_kick_punch * 0.055
		if is_running_up:
			var run_cam := cam_base_pos + Vector3(0.05, -0.05, -0.55)
			cam.position = cam.position.lerp(run_cam, minf(delta * 4.0, 1.0))
			cam.look_at(ball.global_position.lerp(Vector3(0.0, 1.2, 0.0), 0.65), Vector3.UP)
		else:
			var target_cam := cam_base_pos + Vector3(-0.12, 0.18, -1.55) + shake
			cam.position = cam.position.lerp(target_cam, minf(delta * 2.4, 1.0))
			cam.look_at(Vector3(0.0, 1.3, 0.0), Vector3.UP)
		idle_cam_time += delta
		return

	# Subtle live camera breathing while aiming
	idle_cam_time += delta
	var sway := Vector3(sin(idle_cam_time * 1.1) * 0.04, cos(idle_cam_time * 0.85) * 0.025, 0.0)
	cam.position = cam.position.lerp(cam_base_pos + sway, minf(delta * 6.0, 1.0))
	cam.look_at(Vector3(0.0, 1.15, 0.0), Vector3.UP)

	var input_dir: float = Input.get_axis("aim_left", "aim_right")
	if aim_left_held:
		input_dir -= 1.0
	if aim_right_held:
		input_dir += 1.0

	if absf(input_dir) > 0.01:
		aim_angle_deg = clampf(aim_angle_deg + input_dir * 34.0 * delta, -28.0, 28.0)
		camera_pivot.look_at(Vector3(0.0, 1.2, 0.0), Vector3.UP)
		camera_pivot.rotate_y(deg_to_rad(-aim_angle_deg))
		_update_aim_preview()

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
		_update_aim_preview()
		power_bar.position = cam.unproject_position(ball.global_position) + Vector2(-48, -29)
		power_bar.visible = true
		power_bar.value = power_value * 100.0
		var col := Color(0.22, 0.88, 0.55).lerp(Color(0.95, 0.8, 0.25), clampf(power_value * 1.4, 0.0, 1.0))
		if power_value > 0.7:
			col = col.lerp(Color(0.95, 0.28, 0.2), (power_value - 0.7) / 0.3)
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
	power_bar.visible = false
	is_running_up = true
	_set_aim_visible(false)

	var captured_power: float = power_value
	var captured_hit: Vector2 = hit_widget.hit_offset
	var aim_dir: Vector3 = -camera_pivot.global_transform.basis.z
	aim_dir.y = 0.0

	if sfx != null:
		sfx.play_whistle()

	# Striker run-up -> strike
	var ball_pos := ball.global_position
	var strike_pos := Vector3(ball_pos.x, 0.0, ball_pos.z) - aim_dir.normalized() * 0.45 + Vector3(-aim_dir.z, 0.0, aim_dir.x).normalized() * -0.25
	var s_ap: AnimationPlayer = striker.find_child("AnimationPlayer", true, false)
	var skel := striker.find_child("Skeleton3D", true, false) as Skeleton3D
	if s_ap != null and s_ap.has_animation("shoot") and skel != null:
		var foot := skel.find_bone("foot_r")
		if foot >= 0:
			# Sample the contact pose in the oriented rig so angled free kicks
			# plant the support foot in the same place relative to the ball.
			s_ap.play("shoot")
			s_ap.seek(STRIKE_CONTACT_TIME, true)
			var ankle := skel.to_global(skel.get_bone_global_pose(foot).origin)
			strike_pos = striker.global_position + ball_pos - ankle - aim_dir * 0.075
			strike_pos.y = 0.0
	if s_ap != null and s_ap.has_animation("jog"):
		s_ap.speed_scale = 1.35
		s_ap.play("jog")
	var active_attempt := attempt_id
	run_up = create_tween()
	run_up.tween_property(striker, "global_position", strike_pos, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await run_up.finished

	if attempt_id != active_attempt:
		return
	is_running_up = false
	if s_ap != null and s_ap.has_animation("shoot"):
		s_ap.speed_scale = 1.3
		s_ap.play("shoot")
		s_ap.advance(0.0)
		while s_ap.current_animation_position < STRIKE_CONTACT_TIME and s_ap.is_playing():
			await get_tree().process_frame
			if active_attempt != attempt_id:
				return
	if active_attempt != attempt_id:
		return

	cam_kick_punch = 1.0
	if sfx != null:
		sfx.play_kick()
	kick_particles.global_position = ball.global_position + Vector3(0.0, -0.08, 0.0)
	kick_particles.restart()
	kick_particles.emitting = true

	previous_ball_position = ball.global_position
	ball.kick(aim_dir, captured_power, captured_hit)
	goalkeeper.on_ball_kicked(ball)

	if level_config["wall_jumps"]:
		var standing: int = level_config["wall_count"]
		for i in range(mini(standing, wall_nodes.size())):
			var d: Node3D = wall_nodes[i]
			PlayerVisuals.trigger_wall_jump(d)
			var tw := create_tween()
			tw.tween_property(d, "position:y", 0.52, 0.24)
			tw.tween_property(d, "position:y", 0.0, 0.26)

	_wait_for_shot_end()

func _on_goal_zone_entered(body: Node3D) -> void:
	if body != ball or not is_shot_in_progress or shot_resolved:
		return
	var active_attempt := attempt_id
	shot_resolved = true
	if sfx != null:
		sfx.play_goal_cheer()
	net_material.set_shader_parameter("impact", Vector2(ball.position.x, ball.position.y))
	net_recoil = create_tween()
	net_recoil.tween_property(net_material, "shader_parameter/displacement", 0.44, 0.10)
	net_recoil.tween_property(net_material, "shader_parameter/displacement", 0.0, 0.65).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	var top_corner: bool = absf(ball.global_position.x) > 2.2 and ball.global_position.y > 1.55
	result_panel.visible = true
	if top_corner:
		result_label.text = "ГОЛ В ДЕВЯТКУ! ★★★"
		result_label.modulate = Color(1.0, 0.88, 0.2)
		Engine.time_scale = 0.38
		await get_tree().create_timer(0.65, true, false, true).timeout
		if active_attempt != attempt_id:
			return
		Engine.time_scale = 1.0
	else:
		result_label.text = "ГОЛ! ★★"
		result_label.modulate = Color(0.3, 1.0, 0.45)

	await get_tree().create_timer(1.8).timeout
	if active_attempt != attempt_id:
		return
	load_level(current_level + 1 if current_level < 30 else 1)

func _wait_for_shot_end() -> void:
	var active_attempt := attempt_id
	await get_tree().create_timer(3.4).timeout
	if active_attempt == attempt_id and not shot_resolved and is_shot_in_progress:
		shot_resolved = true
		if sfx != null:
			sfx.play_miss()
		result_panel.visible = true
		result_label.text = "МИМО!"
		if keeper_touched:
			result_label.text = "СЕЙВ!"
		elif crossed_high:
			result_label.text = "ВЫШЕ ВОРОТ!"
		result_label.modulate = Color(1.0, 0.45, 0.35)
		await get_tree().create_timer(1.5).timeout
		if active_attempt != attempt_id:
			return
		load_level(current_level)
