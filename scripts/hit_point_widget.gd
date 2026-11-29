extends Control

signal hit_offset_changed(offset: Vector2)

@export var radius: float = 62.0
var hit_offset: Vector2 = Vector2.ZERO
var is_dragging: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0 + 18.0, radius * 2.0 + 18.0)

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
	# Soft drop shadow + soccer ball base
	draw_circle(center + Vector2(0, 3), radius + 2.0, Color(0, 0, 0, 0.35))
	draw_circle(center, radius, Color(0.95, 0.96, 0.97, 0.98))
	draw_arc(center, radius * 0.96, 0.0, TAU, 48, Color(0.8, 0.83, 0.86, 0.6), 4.0)

	# Stylized soccer pentagons
	_draw_pentagon(center, radius * 0.24, Color(0.14, 0.16, 0.2, 0.85))
	for i in range(5):
		var a: float = -PI * 0.5 + float(i) * TAU / 5.0
		var dir := Vector2(cos(a), sin(a))
		var p_in: Vector2 = center + dir * (radius * 0.23)
		var p_out: Vector2 = center + dir * (radius * 0.68)
		draw_line(p_in, p_out, Color(0.18, 0.2, 0.25, 0.5), 1.8)
		_draw_pentagon(center + dir * (radius * 0.78), radius * 0.16, Color(0.14, 0.16, 0.2, 0.65))

	# Outer rim + crosshairs + center deadzone
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.12, 0.15, 0.2), 3.0)
	draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), Color(0.1, 0.4, 0.7, 0.22), 1.2)
	draw_line(center - Vector2(0, radius), center + Vector2(0, radius), Color(0.1, 0.4, 0.7, 0.22), 1.2)
	draw_arc(center, radius * 0.08, 0.0, TAU, 20, Color(0.15, 0.75, 0.3, 0.55), 1.5)

	# Hit marker
	var dot_pos := center + Vector2(hit_offset.x * radius, -hit_offset.y * radius)
	var is_center: bool = hit_offset == Vector2.ZERO
	var dot_color := Color(0.12, 0.82, 0.35) if is_center else Color(0.96, 0.24, 0.16)
	draw_circle(dot_pos, 10.0, Color(dot_color.r, dot_color.g, dot_color.b, 0.35))
	draw_circle(dot_pos, 7.5, dot_color)
	draw_arc(dot_pos, 7.5, 0.0, TAU, 24, Color.WHITE, 2.0)

func _draw_pentagon(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(5):
		var a: float = -PI * 0.5 + float(i) * TAU / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)
