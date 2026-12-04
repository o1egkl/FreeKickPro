extends CharacterBody3D

var max_dive_speed: float = 6.0
var setup_id := 0
var reaction_delay: float = 0.25
var max_reach_x: float = 3.25
var goal_line_z: float = 0.4
var is_diving: bool = false
var target_pos: Vector3 = Vector3.ZERO
var start_pos: Vector3 = Vector3.ZERO
const AthletePose = preload("res://scripts/athlete_pose.gd")
var visual_pose: AthletePose
var dive_dir_x: float = 0.0
const CENTER_DIVE_DISTANCE := 0.45

func setup(pos: Vector3, skill_level: float) -> void:
	setup_id += 1
	start_pos = pos
	global_position = pos
	goal_line_z = pos.z
	is_diving = false
	dive_dir_x = 0.0
	velocity = Vector3.ZERO
	reaction_delay = lerpf(0.38, 0.11, skill_level)
	max_dive_speed = lerpf(4.0, 8.2, skill_level)
	if visual_pose != null:
		visual_pose.reset()

func on_ball_kicked(ball: RigidBody3D) -> void:
	var active_setup := setup_id
	await get_tree().create_timer(reaction_delay, false).timeout
	if active_setup != setup_id or not is_instance_valid(ball) or not ball.is_kicked:
		return

	var v: Vector3 = ball.linear_velocity
	if absf(v.z) < 0.5:
		return

	var time_to_goal: float = (goal_line_z - ball.global_position.z) / v.z
	if time_to_goal <= 0.0:
		return

	var predicted_x: float = clampf(ball.global_position.x + v.x * time_to_goal, -max_reach_x, max_reach_x)
	if is_equal_approx(predicted_x, global_position.x):
		var side := -1.0 if randf() < 0.5 else 1.0
		if absf(predicted_x + side * CENTER_DIVE_DISTANCE) > max_reach_x:
			side = -side
		predicted_x += side * CENTER_DIVE_DISTANCE
	target_pos = Vector3(predicted_x, start_pos.y, goal_line_z)
	dive_dir_x = signf(predicted_x - global_position.x)
	is_diving = true

	if visual_pose != null:
		visual_pose.react(dive_dir_x, absf(predicted_x - global_position.x))

func _physics_process(delta: float) -> void:
	if not is_diving:
		return
	var diff := target_pos - global_position
	diff.y = 0.0
	if diff.length() > 0.1:
		velocity = diff.normalized() * minf(max_dive_speed, diff.length() / delta)
		move_and_slide()
	else:
		velocity = Vector3.ZERO
