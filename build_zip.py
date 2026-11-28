#!/usr/bin/env python3
"""
Создает готовый архив FreeKickPro_Godot4.zip со всем кодом Godot 4.7.2-stable,
ТЗ (SPEC_TZ.md), манифестом бесплатных ассетов (assets/MANIFEST.json),
автотестом (tests/smoke_test.gd) и GitHub Actions CI/CD для 4 платформ.

Запуск:
    python3 build_zip.py
"""

import json
import zipfile
from pathlib import Path

ZIP_NAME = "FreeKickPro_Godot4.zip"
FILES: dict[str, str] = {}

FILES[".gitignore"] = r"""# Godot 4+
.godot/
*.translation

# Сборки и ключи
builds/
dist/
*.keystore
*.jks
*.apk
*.aab

# Системные файлы
.DS_Store
Thumbs.db
"""

FILES["README.md"] = r"""# FreeKickPro (Godot 4.7.2-stable)

3D-игра про футбольные штрафные удары:
- Удар по центру мяча -> полет строго по прямой.
- Удар не по центру -> дуговой крученый удар (эффект Магнуса).
- 30 уровней, с 10-го уровня появляется стенка защитников (с 17-го прыгает, с 20-го ветер, с 25-го лежачий защитник).
- Автоматическая сборка через GitHub Actions для **Windows, Linux, macOS и Android**.

Полное ТЗ: `SPEC_TZ.md`. Бесплатные 3D-ресурсы: `assets/MANIFEST.json`.
"""

FILES["SPEC_TZ.md"] = r"""# ТЕХНИЧЕСКОЕ ЗАДАНИЕ (ТЗ): FreeKickPro (Godot 4.7.2-stable)

## 1. Цель
Развернуть кроссплатформенную 3D-игру про футбольные штрафные удары на **Godot 4.7.2-stable** (Mobile renderer, GDScript) с автоматической сборкой через **GitHub Actions** для **Windows (.exe), Linux (.x86_64), macOS (.app в .zip) и Android (.apk)**.
Бюджет: строго 0 $ (только бесплатные CC0 / CC-BY / MIT ресурсы).

## 2. Механика и физика
- Ворота ФИФА: ширина 7.32 м (`X ∈ [-3.66, 3.66]`), высота 2.44 м (`Y ∈ [0, 2.44]`) на линии `Z = 0`, поле тянется в `+Z`.
- Прицел: поворот `-28° .. +28°` (клавиши A/D, стрелки, экранные кнопки).
- Точка удара `hit_offset: Vector2 (-1..+1)`:
  - `(0, 0)` (мертвая зона `< 0.08`) -> вращения нет -> полет строго по прямой.
  - `x != 0` -> боковое вращение + эффект Магнуса `angular_velocity.cross(linear_velocity) * magnus_strength` -> дуга (`+X` влево, `-X` вправо).
  - `y < 0` -> навес через стенку (backspin); `y > 0` -> удар низом / топспин.
- Сила удара `power (0..1)` -> скорость `14..34 м/с`.
- Девятка: вход в `GoalZone` при `abs(ball.x) > 2.2` и `ball.y > 1.55`.
- Вратарь: реагирует с задержкой `reaction_delay` (`0.38с -> 0.11с`), прогнозирует по линейному вектору скорости (не знает будущую дугу).

## 3. Прогрессия 30 уровней (`scripts/levels_data.gd`)
- Ур. 1-9: `wall_count = 0` (без стенки).
- Ур. 10-12: стенка 2-3 защитника в 9.15 м от мяча.
- Ур. 13-16: стенка 4 защитника.
- Ур. 17-19: стенка 5 защитников + прыжок при ударе.
- Ур. 20-24: + боковой ветер `wind_x`.
- Ур. 25-30: + лежачий защитник за стенкой, дистанция до 30 м, элитный вратарь.

## 4. Бесплатные ассеты (0 $)
Все ссылки, лицензии и целевые папки описаны в `assets/MANIFEST.json`.
`scripts/asset_loader.gd` автоматически подгружает `.glb`/`.gltf`/`.fbx`/`.tscn` из `res://assets/<category>/`, а при их отсутствии рендерит 3D-примитивы (проект всегда запускается без ошибок).

## 5. Проверка без ошибок (Headless)
1. `godot --headless --path . --import`
2. `for f in scripts/*.gd; do godot --headless --path . --check-only --script "res://$f"; done`
3. `godot --headless --path . --script res://tests/smoke_test.gd`

## 6. Ссылки на Godot 4.7.2-stable и публикацию
- Editor Linux: https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
- Export Templates: https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
- В GitHub включить: Settings -> Actions -> General -> Workflow permissions -> Read and write permissions.
"""

FILES["assets/MANIFEST.json"] = json.dumps(
    {
        "budget_usd": 0,
        "engine_version": "4.7.2-stable",
        "assets": [
            {
                "category": "ball",
                "target_dir": "res://assets/ball/",
                "name": "Poly Haven Football (CC0)",
                "url": "https://polyhaven.com/a/football",
                "license": "CC0",
                "requires_login": False,
                "expected_diameter_m": 0.28,
            },
            {
                "category": "sky",
                "target_dir": "res://assets/sky/",
                "name": "Poly Haven Stadium 01 HDRI (CC0)",
                "url": "https://polyhaven.com/a/stadium_01",
                "license": "CC0",
                "requires_login": False,
            },
            {
                "category": "sky",
                "target_dir": "res://assets/sky/",
                "name": "Poly Haven Suburban Soccer Park HDRI (CC0)",
                "url": "https://polyhaven.com/a/suburban_soccer_park",
                "license": "CC0",
                "requires_login": False,
            },
            {
                "category": "stadiums",
                "target_dir": "res://assets/stadiums/",
                "name": "European Stadium Pack (16 Low-Poly Stadiums, FBX)",
                "url": "https://torftorf1.itch.io/european-stadium-pack",
                "license": "Free",
                "requires_login": False,
            },
            {
                "category": "characters_cc0",
                "target_dir": "res://assets/characters/",
                "name": "Kenney Blocky Characters (18 GLB + 27 Animations, CC0)",
                "url": "https://kenney.nl/assets/blocky-characters",
                "license": "CC0",
                "requires_login": False,
                "expected_height_m": 1.82,
            },
            {
                "category": "characters_mixamo",
                "target_dir": "res://assets/characters/",
                "name": "Adobe Mixamo Characters & Soccer Animations",
                "url": "https://www.mixamo.com/",
                "combiner_url": "https://nilooy.github.io/character-animation-combiner/",
                "animations": ["Soccer Penalty Kick", "Goalkeeper Idle", "Goalkeeper Diving Save", "Idle", "Jumping"],
                "license": "Free",
                "requires_login": True,
                "expected_height_m": 1.82,
            },
            {
                "category": "goal",
                "target_dir": "res://assets/goal/",
                "name": "Soccer Goal 2 (Sketchfab Free)",
                "url": "https://sketchfab.com/3d-models/soccer-goal-2-0fd86c2b41ae458e85acfffce56511ee",
                "alternative_url": "https://sketchfab.com/3d-models/football-goal-bf20be6e423e41d191134ab77c590992",
                "license": "Free / CC-BY",
                "requires_login": True,
                "expected_size_m": {"width": 7.32, "height": 2.44},
            },
        ],
    },
    indent=2,
    ensure_ascii=False,
)

FILES["icon.svg"] = r"""<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
  <rect width="128" height="128" rx="24" fill="#1b5e20"/>
  <circle cx="64" cy="64" r="46" fill="#ffffff" stroke="#111111" stroke-width="5"/>
  <polygon points="64,34 84,48 76,72 52,72 44,48" fill="#111111"/>
</svg>
"""

FILES["project.godot"] = r"""; Engine configuration file.
config_version=5

[application]

config/name="FreeKickPro"
run/main_scene="res://scenes/Main.tscn"
config/features=PackedStringArray("4.7", "Mobile")
config/icon="res://icon.svg"

[display]

window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=0

[input_devices]

pointing/emulate_mouse_from_touch=true

[rendering]

renderer/rendering_method="mobile"
renderer/rendering_method.mobile="mobile"
"""

FILES["export_presets.cfg"] = r"""[preset.0]

name="Windows Desktop"
platform="Windows Desktop"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="builds/windows/FreeKickPro.exe"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.0.options]

binary_format/architecture="x86_64"
binary_format/embed_pck=true

[preset.1]

name="Linux"
platform="Linux"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="builds/linux/FreeKickPro.x86_64"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.1.options]

binary_format/architecture="x86_64"
binary_format/embed_pck=true

[preset.2]

name="macOS"
platform="macOS"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="builds/macos/FreeKickPro-macOS.zip"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.2.options]

application/bundle_identifier="com.freekickpro.game"
codesign/codesign=0

[preset.3]

name="Android"
platform="Android"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="builds/android/FreeKickPro-Android.apk"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.3.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a=true
architectures/arm64-v8a=true
package/unique_name="com.freekickpro.game"
package/name="FreeKickPro"
package/signed=true
"""

FILES["scenes/Main.tscn"] = r"""[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]

[node name="Main" type="Node3D"]
script = ExtResource("1_main")
"""

FILES["scripts/asset_loader.gd"] = r"""class_name AssetLoader

static func load_first_scene(dir_path: String) -> Node3D:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return null
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var lower := fname.to_lower()
			if lower.ends_with(".glb") or lower.ends_with(".gltf") or lower.ends_with(".fbx") or lower.ends_with(".tscn"):
				var res := load(dir_path.path_join(fname))
				if res is PackedScene:
					var inst := (res as PackedScene).instantiate()
					if inst is Node3D:
						dir.list_dir_end()
						return inst
		fname = dir.get_next()
	dir.list_dir_end()
	return null
"""

FILES["scripts/levels_data.gd"] = r"""class_name LevelsData

static func get_level(level_num: int) -> Dictionary:
	var lvl: int = clampi(level_num, 1, 30)
	var t: float = float(lvl - 1) / 29.0

	var dist: float = lerpf(16.5, 30.0, t)
	var gk_skill: float = lerpf(0.08, 0.95, t)
	var angles: Array[float] = [0.0, -3.5, 3.5, -7.0, 7.0, -2.0, 5.0, -8.5, 8.5, 0.0]
	var angle_x: float = angles[(lvl - 1) % angles.size()]

	var wall_count: int = 0
	if lvl >= 10 and lvl <= 12:
		wall_count = 2 + (lvl - 10) / 2
	elif lvl >= 13 and lvl <= 16:
		wall_count = 4
	elif lvl >= 17:
		wall_count = 5

	var wind_x: float = 0.0
	if lvl >= 20:
		var dir: float = 1.0 if lvl % 2 == 0 else -1.0
		wind_x = dir * lerpf(1.2, 3.0, float(lvl - 20) / 10.0)

	return {
		"level": lvl,
		"distance": dist,
		"angle_x": angle_x,
		"gk_skill": gk_skill,
		"wall_count": wall_count,
		"wall_jumps": lvl >= 17,
		"lying_defender": lvl >= 25,
		"wind_x": wind_x,
	}
"""

FILES["scripts/ball.gd"] = r"""extends RigidBody3D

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
"""

FILES["scripts/goalkeeper.gd"] = r"""extends CharacterBody3D

var max_dive_speed: float = 6.0
var reaction_delay: float = 0.25
var max_reach_x: float = 3.25
var goal_line_z: float = 0.4
var is_diving: bool = false
var target_pos: Vector3 = Vector3.ZERO
var start_pos: Vector3 = Vector3.ZERO

func setup(pos: Vector3, skill_level: float) -> void:
	start_pos = pos
	global_position = pos
	goal_line_z = pos.z
	is_diving = false
	velocity = Vector3.ZERO
	reaction_delay = lerpf(0.38, 0.11, skill_level)
	max_dive_speed = lerpf(4.0, 8.2, skill_level)

func on_ball_kicked(ball: RigidBody3D) -> void:
	await get_tree().create_timer(reaction_delay).timeout
	if not is_instance_valid(ball) or not ball.is_kicked:
		return

	var v: Vector3 = ball.linear_velocity
	if absf(v.z) < 0.5:
		return

	var time_to_goal: float = (goal_line_z - ball.global_position.z) / v.z
	if time_to_goal <= 0.0:
		return

	var predicted_x: float = clampf(ball.global_position.x + v.x * time_to_goal, -max_reach_x, max_reach_x)
	target_pos = Vector3(predicted_x, start_pos.y, goal_line_z)
	is_diving = true

func _physics_process(_delta: float) -> void:
	if not is_diving:
		return
	var diff: Vector3 = target_pos - global_position
	diff.y = 0.0
	if diff.length() > 0.1:
		velocity = diff.normalized() * max_dive_speed
		move_and_slide()
	else:
		velocity = Vector3.ZERO
"""

FILES["scripts/hit_point_widget.gd"] = r"""extends Control

signal hit_offset_changed(offset: Vector2)

@export var radius: float = 60.0
var hit_offset: Vector2 = Vector2.ZERO
var is_dragging: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0 + 16.0, radius * 2.0 + 16.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		is_dragging = event.pressed
		if is_dragging:
			_update_point(event.position)
	elif event is InputEventMouseMotion and is_dragging:
		_update_point(event.position)

func _update_point(local_pos: Vector2) -> void:
	var center: Vector2 = size / 2.0
	var delta: Vector2 = local_pos - center
	if delta.length() > radius:
		delta = delta.normalized() * radius

	var normalized := Vector2(delta.x / radius, -(delta.y / radius))
	if normalized.length() < 0.08:
		normalized = Vector2.ZERO

	hit_offset = normalized
	emit_signal("hit_offset_changed", hit_offset)
	queue_redraw()

func reset_to_center() -> void:
	hit_offset = Vector2.ZERO
	emit_signal("hit_offset_changed", hit_offset)
	queue_redraw()

func _draw() -> void:
	var center: Vector2 = size / 2.0
	draw_circle(center, radius, Color(0.96, 0.96, 0.96, 0.92))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.12, 0.12, 0.12), 3.0)
	draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), Color(0, 0, 0, 0.2), 1.5)
	draw_line(center - Vector2(0, radius), center + Vector2(0, radius), Color(0, 0, 0, 0.2), 1.5)

	var dot_pos := center + Vector2(hit_offset.x * radius, -hit_offset.y * radius)
	var dot_color := Color(0.1, 0.75, 0.2) if hit_offset == Vector2.ZERO else Color(0.95, 0.2, 0.15)
	draw_circle(dot_pos, 9.0, dot_color)
	draw_arc(dot_pos, 9.0, 0.0, TAU, 24, Color.WHITE, 2.0)
"""

FILES["scripts/main.gd"] = r"""extends Node3D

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
"""

FILES["tests/smoke_test.gd"] = r"""extends SceneTree

func _init() -> void:
	var levels_cls := load("res://scripts/levels_data.gd")
	for lvl in range(1, 31):
		var cfg: Dictionary = levels_cls.get_level(lvl)
		if lvl < 10 and cfg["wall_count"] != 0:
			push_error("FAIL: level %d must have 0 defenders" % lvl)
			quit(1)
			return
		if lvl >= 10 and cfg["wall_count"] < 2:
			push_error("FAIL: level %d must have >=2 defenders" % lvl)
			quit(1)
			return

	var ball := RigidBody3D.new()
	ball.set_script(load("res://scripts/ball.gd"))
	root.add_child(ball)

	ball.kick(Vector3(0, 0, -1), 0.7, Vector2.ZERO)
	if ball.angular_velocity != Vector3.ZERO:
		push_error("FAIL: center hit must have zero spin")
		quit(1)
		return

	ball.kick(Vector3(0, 0, -1), 0.7, Vector2(0.8, 0.0))
	if ball.angular_velocity.y <= 0.0:
		push_error("FAIL: off-center hit must produce curve spin")
		quit(1)
		return

	print("PASS: All 30 levels & ball physics smoke tests succeeded.")
	quit(0)
"""

FILES[".github/workflows/build.yml"] = r"""name: Build & Update Executables

on:
  push:
    branches: [ main ]
  workflow_dispatch:

permissions:
  contents: write

env:
  GODOT_VERSION: "4.7.2-stable"
  TEMPLATES_DIR: "4.7.2.stable"

jobs:
  build-all-platforms:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Setup Java 17 (for Android APK)
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - name: Cache Godot & Export Templates
        id: cache-godot
        uses: actions/cache@v4
        with:
          path: |
            /tmp/godot-ci
            ~/.local/share/godot/export_templates
          key: godot-${{ env.GODOT_VERSION }}

      - name: Download Godot & Export Templates
        if: steps.cache-godot.outputs.cache-hit != 'true'
        run: |
          mkdir -p /tmp/godot-ci ~/.local/share/godot/export_templates/${{ env.TEMPLATES_DIR }}
          wget -q "https://github.com/godotengine/godot/releases/download/${{ env.GODOT_VERSION }}/Godot_v${{ env.GODOT_VERSION }}_linux.x86_64.zip" -O /tmp/godot.zip
          unzip -q /tmp/godot.zip -d /tmp/godot-ci
          mv /tmp/godot-ci/Godot_v${{ env.GODOT_VERSION }}_linux.x86_64 /tmp/godot-ci/godot
          chmod +x /tmp/godot-ci/godot

          wget -q "https://github.com/godotengine/godot/releases/download/${{ env.GODOT_VERSION }}/Godot_v${{ env.GODOT_VERSION }}_export_templates.tpz" -O /tmp/templates.tpz
          unzip -q /tmp/templates.tpz -d /tmp/templates-unpacked
          mv /tmp/templates-unpacked/templates/* ~/.local/share/godot/export_templates/${{ env.TEMPLATES_DIR }}/
          rm -rf /tmp/godot.zip /tmp/templates.tpz /tmp/templates-unpacked

      - name: Configure Android Keystore & Godot Editor Settings
        run: |
          mkdir -p ~/.android ~/.config/godot
          if [ ! -f ~/.android/debug.keystore ]; then
            keytool -genkeypair -storetype JKS \
              -keystore ~/.android/debug.keystore \
              -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
              -storepass android -keypass android \
              -dname "CN=FreeKickPro, OU=Dev, O=FreeKickPro, L=Local, ST=NA, C=US" \
              -noprompt
          fi
          cat <<EOF > ~/.config/godot/editor_settings-4.tres
          [godot_resource type="EditorSettings" format=3]

          [resource]
          export/android/java_sdk_path = "${JAVA_HOME}"
          export/android/android_sdk_path = "${ANDROID_HOME}"
          export/android/debug_keystore = "${HOME}/.android/debug.keystore"
          export/android/debug_keystore_user = "androiddebugkey"
          export/android/debug_keystore_pass = "android"
          EOF

      - name: Import Assets & Run Smoke Tests
        run: |
          /tmp/godot-ci/godot --headless --path . --import
          for f in scripts/*.gd; do
            /tmp/godot-ci/godot --headless --path . --check-only --script "res://$f"
          done
          /tmp/godot-ci/godot --headless --path . --script res://tests/smoke_test.gd

      - name: Export Windows, Linux, macOS & Android
        run: |
          mkdir -p builds/windows builds/linux builds/macos builds/android dist

          /tmp/godot-ci/godot --headless --export-release "Windows Desktop" builds/windows/FreeKickPro.exe
          (cd builds/windows && zip -r ../../dist/FreeKickPro-Windows.zip .)

          /tmp/godot-ci/godot --headless --export-release "Linux" builds/linux/FreeKickPro.x86_64
          chmod +x builds/linux/FreeKickPro.x86_64
          tar -czf dist/FreeKickPro-Linux.tar.gz -C builds/linux .

          /tmp/godot-ci/godot --headless --export-release "macOS" builds/macos/FreeKickPro-macOS.zip
          cp builds/macos/FreeKickPro-macOS.zip dist/FreeKickPro-macOS.zip

          /tmp/godot-ci/godot --headless --export-debug "Android" builds/android/FreeKickPro-Android.apk
          cp builds/android/FreeKickPro-Android.apk dist/FreeKickPro-Android.apk

      - name: Upload Build Artifacts
        uses: actions/upload-artifact@v4
        with:
          name: FreeKickPro-Builds
          path: dist/

      - name: Move 'latest' tag to current commit
        run: |
          git tag -f latest
          git push origin -f refs/tags/latest

      - name: Update 'latest' GitHub Release
        uses: softprops/action-gh-release@v3
        with:
          tag_name: latest
          name: "Latest Build (Auto-Updated)"
          make_latest: true
          fail_on_unmatched_files: true
          body: |
            Автоматическая сборка из коммита `${{ github.sha }}`.
            - **Windows:** `FreeKickPro-Windows.zip`
            - **Linux:** `FreeKickPro-Linux.tar.gz`
            - **macOS:** `FreeKickPro-macOS.zip`
            - **Android:** `FreeKickPro-Android.apk`
          files: |
            dist/FreeKickPro-Windows.zip
            dist/FreeKickPro-Linux.tar.gz
            dist/FreeKickPro-macOS.zip
            dist/FreeKickPro-Android.apk
"""


def main() -> None:
    out_zip = Path.cwd() / ZIP_NAME
    with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for folder in ["assets/ball", "assets/goal", "assets/stadiums", "assets/characters", "assets/sky"]:
            zf.writestr(f"{folder}/.gitkeep", "")
        for rel_path, content in FILES.items():
            zf.writestr(rel_path, content.lstrip("\n"))

    print(f"Готово! Создан архив: {out_zip} ({out_zip.stat().st_size} байт, файлов: {len(FILES) + 5})")


if __name__ == "__main__":
    main()