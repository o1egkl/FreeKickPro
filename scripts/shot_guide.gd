extends Control

var camera: Camera3D
var origin: Vector3
var direction: Vector3
var arc := PackedVector3Array()
var crossing := Vector3.ZERO
var has_crossing := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _draw() -> void:
	if not camera or direction.is_zero_approx():
		return
	var side := direction.cross(Vector3.UP)
	var arrow := PackedVector2Array()
	for corner in [Vector2(-0.085,0.62),Vector2(0.085,0.62),Vector2(0.085,1.75),
			Vector2(0.24,1.75),Vector2(0,2.45),Vector2(-0.24,1.75),Vector2(-0.085,1.75)]:
		arrow.append(camera.unproject_position(origin + direction*corner.y + side*corner.x))
	draw_colored_polygon(arrow, Color("#ffd46a"))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color("#302719"), 2.0, true)
	for i in range(1,arc.size(),2):
		var a := camera.unproject_position(arc[i-1])
		var b := camera.unproject_position(arc[i])
		draw_line(a,b,Color("#203034"),4.0,true)
		draw_line(a,b,Color("#ffedb3"),2.2,true)
	if has_crossing:
		var point := camera.unproject_position(crossing)
		draw_arc(point,9,0,TAU,32,Color("#203034"),5,true)
		draw_arc(point,9,0,TAU,32,Color("#ffedb3"),2.4,true)
