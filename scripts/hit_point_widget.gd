extends Control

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
