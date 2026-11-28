# ТЕХНИЧЕСКОЕ ЗАДАНИЕ (ТЗ): FreeKickPro (Godot 4.7.2-stable)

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
