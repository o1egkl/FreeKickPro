extends CharacterBody3D

var max_dive_speed: float = 6.0
var reaction_delay: float = 0.25
var max_reach_x: float = 3.25
var goal_line_z: float = 0.4
var is_diving: bool = false
var target_pos: Vector3 = Vector3.ZERO
var start_pos: Vector3 = Vector3.ZERO
var visual_node: Node3D = null
var idle_time: float = 0.0
var dive_dir_x: float = 0.0

func setup(pos: Vector3, skill_level: float) -> void:
	start_pos = pos
	global_position = pos
	goal_line_z = pos.z
	is_diving = false
	dive_dir_x = 0.0
	velocity = Vector3.ZERO
	reaction_delay = lerpf(0.38, 0.11, skill_level)
	max_dive_speed = lerpf(4.0, 8.2, skill_level)
	if visual_node != null:
		visual_node.position = Vector3.ZERO
		visual_node.rotation = Vector3.ZERO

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
	dive_dir_x = signf(predicted_x - global_position.x)
	is_diving = true

func _physics_process(delta: float) -> void:
	if not is_diving:
		idle_time += delta
		if visual_node != null:
			visual_node.position.y = absf(sin(idle_time * 4.5)) * 0.045
			visual_node.rotation.z = sin(idle_time * 2.2) * 0.03
		return

	var diff: Vector3 = target_pos - global_position
	diff.y = 0.0
	if diff.length() > 0.1:
		velocity = diff.normalized() * max_dive_speed
		move_and_slide()
		if visual_node != null:
			var target_roll: float = -dive_dir_x * deg_to_rad(56.0)
			visual_node.rotation.z = lerpf(visual_node.rotation.z, target_roll, minf(delta * 10.0, 1.0))
			visual_node.position.y = lerpf(visual_node.position.y, 0.35, minf(delta * 8.0, 1.0))
	else:
		velocity = Vector3.ZERO
		if visual_node != null:
			visual_node.position.y = lerpf(visual_node.position.y, 0.08, minf(delta * 6.0, 1.0))
