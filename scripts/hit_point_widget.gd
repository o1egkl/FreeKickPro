extends Control

signal hit_offset_changed(offset: Vector2)

@export var radius: float = 54.0
var hit_offset: Vector2 = Vector2.ZERO
var is_dragging: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0 + 28.0, radius * 2.0 + 28.0)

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
	var outer_r: float = radius + 8.0

	# Outer broadcast ring + active golden spin arc
	draw_arc(center, outer_r, 0.0, TAU, 48, Color(0.08, 0.12, 0.18, 0.65), 4.0)
	if hit_offset != Vector2.ZERO:
		var ang: float = atan2(-hit_offset.y, hit_offset.x)
		var span: float = clampf(hit_offset.length() * 1.4, 0.25, 1.4)
		draw_arc(center, outer_r, ang - span * 0.5, ang + span * 0.5, 24, Color(0.96, 0.82, 0.42, 0.95), 4.5)

	# 3D-shaded soccer ball base
	draw_circle(center + Vector2(0, 4), radius + 1.0, Color(0, 0, 0, 0.42))
	draw_circle(center, radius, Color(0.76, 0.78, 0.8))
	draw_circle(center + Vector2(-radius * 0.14, -radius * 0.14), radius * 0.86, Color(0.92, 0.94, 0.96))
	draw_circle(center + Vector2(-radius * 0.24, -radius * 0.24), radius * 0.52, Color(0.99, 0.99, 1.0, 0.65))

	# Classic soccer pentagons
	_draw_pentagon(center, radius * 0.24, Color(0.16, 0.18, 0.22, 0.92))
	for i in range(5):
		var a: float = -PI * 0.5 + float(i) * TAU / 5.0
		var dir := Vector2(cos(a), sin(a))
		var p_in: Vector2 = center + dir * (radius * 0.23)
		var p_out: Vector2 = center + dir * (radius * 0.66)
		draw_line(p_in, p_out, Color(0.22, 0.24, 0.28, 0.5), 1.6)
		_draw_pentagon(center + dir * (radius * 0.77), radius * 0.16, Color(0.16, 0.18, 0.22, 0.72))

	draw_arc(center, radius, 0.0, TAU, 48, Color(0.14, 0.16, 0.2, 0.85), 2.2)
	draw_arc(center, radius * 0.08, 0.0, TAU, 20, Color(0.2, 0.85, 0.4, 0.45), 1.4)

	# Active hit point dot
	var dot_pos := center + Vector2(hit_offset.x * radius, -hit_offset.y * radius)
	var is_center: bool = hit_offset == Vector2.ZERO
	var dot_color := Color(0.25, 0.88, 0.42) if is_center else Color(0.95, 0.78, 0.35)
	draw_circle(dot_pos, 9.0, Color(dot_color.r, dot_color.g, dot_color.b, 0.35))
	draw_circle(dot_pos, 6.5, dot_color)
	draw_arc(dot_pos, 6.5, 0.0, TAU, 24, Color(0.1, 0.12, 0.16), 2.0)

func _draw_pentagon(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(5):
		var a: float = -PI * 0.5 + float(i) * TAU / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)
