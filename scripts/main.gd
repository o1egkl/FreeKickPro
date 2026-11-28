extends Node3D

const BallScript = preload("res://scripts/ball.gd")
const GoalkeeperScript = preload("res://scripts/goalkeeper.gd")
const HitPointWidgetScript = preload("res://scripts/hit_point_widget.gd")

var ball: RigidBody3D
var goalkeeper: CharacterBody3D
var camera_pivot: Node3D
var aim_line: MeshInstance3D
var wall_nodes: Array[Node3D] = []

var current_level: int = 1
var level_config: Dictionary = {}
var aim_angle_deg: float = 0.0
var is_shot_in_progress: bool = false
var shot_resolved: bool = false

var level_label: Label
var info_label: Label
var result_label: Label
var power_bar: ProgressBar
var hit_widget: Control
var kick_btn: Button
var is_charging: bool = false
var power_value: float = 0.0
var power_dir: float = 1.0
var aim_left_held: bool = false
var aim_right_held: bool = false

func _ready() -> void:
	_build_environment()
	_build_pitch_and_goal()
	_build_ball_and_goalkeeper()
	_build_camera()
	_build_ui()
	load_level(1)

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)

	var custom_stadium := AssetLoader.load_first_scene("res://assets/stadiums")
	if custom_stadium != null:
		add_child(custom_stadium)

func _build_pitch_and_goal() -> void:
	var ground := StaticBody3D.new()
	var g_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(80.0, 0.4, 90.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.55, 0.22)
	box.material = mat
	g_mesh.mesh = box
	g_mesh.position = Vector3(0.0, -0.2, 20.0)
	ground.add_child(g_mesh)

	var g_col := CollisionShape3D.new()
	var g_shape := BoxShape3D.new()
	g_shape.size = box.size
	g_col.shape = g_shape
	g_col.position = g_mesh.position
	ground.add_child(g_col)
	add_child(ground)

	# Физические коллайдеры штанг и перекладины (7.32м x 2.44м)
	var goal_body := StaticBody3D.new()
	var custom_goal := AssetLoader.load_first_scene("res://assets/goal")
	var white_mat := StandardMaterial3D.new()
	white_mat.albedo_color = Color.WHITE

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
			cyl.material = white_mat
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
		bar_cyl.material = white_mat
		bar.mesh = bar_cyl
		bar.position = bar_col.position
		bar.rotation_degrees = bar_col.rotation_degrees
		goal_body.add_child(bar)

		var net := MeshInstance3D.new()
		var net_box := BoxMesh.new()
		net_box.size = Vector3(7.32, 2.44, 1.8)
		var net_mat := StandardMaterial3D.new()
		net_mat.albedo_color = Color(0.95, 0.95, 0.95, 0.25)
		net_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		net_box.material = net_mat
		net.mesh = net_box
		net.position = Vector3(0.0, 1.22, -0.95)
		goal_body.add_child(net)
	add_child(goal_body)

	var goal_area := Area3D.new()
	var area_col := CollisionShape3D.new()
	var area_shape := BoxShape3D.new()
	area_shape.size = Vector3(7.1, 2.34, 1.2)
	area_col.shape = area_shape
	area_col.position = Vector3(0.0, 1.18, -0.7)
	goal_area.add_child(area_col)
	goal_area.body_entered.connect(_on_goal_zone_entered)
	add_child(goal_area)

func _build_ball_and_goalkeeper() -> void:
	ball = RigidBody3D.new()
	ball.set_script(BallScript)
	var custom_ball := AssetLoader.load_first_scene("res://assets/ball")
	if custom_ball != null:
		ball.add_child(custom_ball)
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
	var custom_gk := AssetLoader.load_first_scene("res://assets/characters")
	if custom_gk != null:
		goalkeeper.add_child(custom_gk)
	else:
		var gk_mesh := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.32
		cap.height = 1.85
		var gk_mat := StandardMaterial3D.new()
		gk_mat.albedo_color = Color(0.95, 0.65, 0.1)
		cap.material = gk_mat
		gk_mesh.mesh = cap
		gk_mesh.position = Vector3(0.0, 0.92, 0.0)
		goalkeeper.add_child(gk_mesh)

	var gk_col := CollisionShape3D.new()
	var gk_shape := CapsuleShape3D.new()
	gk_shape.radius = 0.38
	gk_shape.height = 1.9
	gk_col.shape = gk_shape
	gk_col.position = Vector3(0.0, 0.92, 0.0)
	goalkeeper.add_child(gk_col)
	add_child(goalkeeper)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	add_child(camera_pivot)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 2.2, 5.2)
	cam.rotation_degrees = Vector3(-11.0, 0.0, 0.0)
	camera_pivot.add_child(cam)

	aim_line = MeshInstance3D.new()
	var line_box := BoxMesh.new()
	line_box.size = Vector3(0.08, 0.02, 6.0)
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(1.0, 0.95, 0.2, 0.8)
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_box.material = line_mat
	aim_line.mesh = line_box
	aim_line.position = Vector3(0.0, 0.05, -3.5)
	camera_pivot.add_child(aim_line)

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(root)

	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(20, 16)
	top_bar.add_theme_constant_override("separation", 12)
	root.add_child(top_bar)

	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.pressed.connect(func(): load_level(current_level - 1))
	top_bar.add_child(prev_btn)

	level_label = Label.new()
	level_label.add_theme_font_size_override("font_size", 24)
	top_bar.add_child(level_label)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.pressed.connect(func(): load_level(current_level + 1))
	top_bar.add_child(next_btn)

	info_label = Label.new()
	info_label.add_theme_font_size_override("font_size", 18)
	top_bar.add_child(info_label)

	result_label = Label.new()
	result_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	result_label.position = Vector2(-240, 72)
	result_label.size = Vector2(480, 56)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 32)
	root.add_child(result_label)

	var left_box := VBoxContainer.new()
	left_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_box.position = Vector2(24, -220)
	left_box.size = Vector2(220, 195)
	left_box.add_theme_constant_override("separation", 10)
	root.add_child(left_box)

	var p_title := Label.new()
	p_title.text = "СИЛА УДАРА"
	left_box.add_child(p_title)

	power_bar = ProgressBar.new()
	power_bar.min_value = 0.0
	power_bar.max_value = 100.0
	power_bar.custom_minimum_size = Vector2(200, 28)
	left_box.add_child(power_bar)

	kick_btn = Button.new()
	kick_btn.text = "ЗАЖАТЬ ДЛЯ УДАРА"
	kick_btn.custom_minimum_size = Vector2(200, 52)
	kick_btn.button_down.connect(_start_charge)
	kick_btn.button_up.connect(_release_charge)
	left_box.add_child(kick_btn)

	var aim_row := HBoxContainer.new()
	aim_row.add_theme_constant_override("separation", 10)
	var btn_l := Button.new()
	btn_l.text = "◀ ПРИЦЕЛ"
	btn_l.custom_minimum_size = Vector2(95, 44)
	btn_l.button_down.connect(func(): aim_left_held = true)
	btn_l.button_up.connect(func(): aim_left_held = false)
	var btn_r := Button.new()
	btn_r.text = "ПРИЦЕЛ ▶"
	btn_r.custom_minimum_size = Vector2(95, 44)
	btn_r.button_down.connect(func(): aim_right_held = true)
	btn_r.button_up.connect(func(): aim_right_held = false)
	aim_row.add_child(btn_l)
	aim_row.add_child(btn_r)
	left_box.add_child(aim_row)

	var right_box := VBoxContainer.new()
	right_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_box.position = Vector2(-180, -210)
	right_box.size = Vector2(160, 190)
	root.add_child(right_box)

	var h_title := Label.new()
	h_title.text = "ТОЧКА УДАРА"
	h_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_box.add_child(h_title)

	hit_widget = Control.new()
	hit_widget.set_script(HitPointWidgetScript)
	right_box.add_child(hit_widget)

func load_level(level_num: int) -> void:
	current_level = clampi(level_num, 1, 30)
	level_config = LevelsData.get_level(current_level)
	is_shot_in_progress = false
	shot_resolved = false
	is_charging = false
	power_value = 0.0
	power_bar.value = 0.0
	aim_angle_deg = 0.0
	aim_line.visible = true
	result_label.text = ""

	var ball_pos := Vector3(level_config["angle_x"], 0.14, level_config["distance"])
	ball.reset_ball(ball_pos)
	ball.wind_vector = Vector3(level_config["wind_x"], 0.0, 0.0)

	camera_pivot.global_position = ball_pos
	camera_pivot.look_at(Vector3(0.0, 1.2, 0.0), Vector3.UP)

	var gk_x: float = 0.0
	if level_config["wall_count"] > 0:
		gk_x = -1.1 if level_config["angle_x"] >= 0.0 else 1.1
	goalkeeper.setup(Vector3(gk_x, 0.0, 0.4), level_config["gk_skill"])

	_spawn_wall(ball_pos)

	level_label.text = "УРОВЕНЬ %d / 30" % current_level
	var wind_txt := "Ветер: %.1f" % level_config["wind_x"] if absf(level_config["wind_x"]) > 0.1 else "Штиль"
	info_label.text = " | Дист: %.0fм | Стенка: %d | %s" % [level_config["distance"], level_config["wall_count"], wind_txt]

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
		var def_node := _create_defender_body(Color(0.15, 0.35, 0.85))
		add_child(def_node)
		var offset_idx: float = float(i) - float(count - 1) / 2.0
		def_node.global_position = wall_center + wall_right * (offset_idx * 0.62)
		def_node.look_at(Vector3(ball_pos.x, 0.0, ball_pos.z), Vector3.UP)
		wall_nodes.append(def_node)

	if level_config["lying_defender"]:
		var lying := _create_defender_body(Color(0.12, 0.25, 0.7))
		add_child(lying)
		lying.global_position = wall_center + dir_to_post * 0.65 + Vector3(0.0, 0.25, 0.0)
		lying.look_at(Vector3(ball_pos.x, 0.25, ball_pos.z), Vector3.UP)
		lying.rotate_object_local(Vector3.FORWARD, deg_to_rad(90.0))
		wall_nodes.append(lying)

func _create_defender_body(color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	var custom_def := AssetLoader.load_first_scene("res://assets/characters")
	if custom_def != null:
		body.add_child(custom_def)
	else:
		var mesh := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.26
		cap.height = 1.82
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		cap.material = mat
		mesh.mesh = cap
		mesh.position = Vector3(0.0, 0.91, 0.0)
		body.add_child(mesh)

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
	aim_line.visible = false

	var aim_dir: Vector3 = -camera_pivot.global_transform.basis.z
	aim_dir.y = 0.0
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
	var top_corner: bool = absf(ball.global_position.x) > 2.2 and ball.global_position.y > 1.55
	if top_corner:
		result_label.text = "ГОЛ В ДЕВЯТКУ! ★★★"
		result_label.modulate = Color(1.0, 0.88, 0.2)
	else:
		result_label.text = "ГОЛ! ★★"
		result_label.modulate = Color(0.3, 1.0, 0.4)

	await get_tree().create_timer(2.2).timeout
	load_level(current_level + 1 if current_level < 30 else 1)

func _wait_for_shot_end() -> void:
	await get_tree().create_timer(3.4).timeout
	if not shot_resolved and is_shot_in_progress:
		shot_resolved = true
		result_label.text = "МИМО / СЕЙВ! ПОПРОБУЙ ЕЩЕ"
		result_label.modulate = Color(1.0, 0.45, 0.35)
		await get_tree().create_timer(1.5).timeout
		load_level(current_level)
