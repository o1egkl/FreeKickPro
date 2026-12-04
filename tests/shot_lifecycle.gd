extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	# Exercise the same GUI dispatch as a pointer click followed by Space.
	var next_button: Button
	for node in game.find_children("*", "Button", true, false):
		if node.icon == preload("res://assets/arrow_right.svg"):
			next_button = node
			break
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = next_button.get_global_rect().get_center()
		click.pressed = pressed
		root.push_input(click, true)
	if game.current_level != 2 or not next_button.has_focus():
		push_error("Level selection did not receive the test click")
		quit(1)
		return
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_SPACE
		key.physical_keycode = KEY_SPACE
		key.pressed = pressed
		root.push_input(key, true)
	if game.current_level != 2 or not game.is_shot_in_progress:
		push_error("Space on a focused level selector must kick on the selected level")
		quit(1)
		return
	game.load_level(1)
	game._start_charge()
	game._release_charge()
	game.load_level(2)
	await create_timer(0.75).timeout
	if game.ball.is_kicked or game.is_shot_in_progress:
		push_error("Cancelled run-up kicked the ball on the next level")
		quit(1)
		return

	game._start_charge()
	game._release_charge()
	game.hud_pause.pressed.emit()
	await create_timer(1.05).timeout
	if not paused or game.ball.is_kicked or not game.is_running_up:
		push_error("Pause must suspend the run-up before contact")
		quit(1)
		return
	game._open_menu("help", "pause")
	game._back_from_menu()
	if not paused or game.menu_page != "pause":
		push_error("Returning from instructions must keep the game paused")
		quit(1)
		return
	game._close_menu()
	await create_timer(1.05).timeout
	if not game.ball.is_kicked:
		push_error("Fresh shot did not launch")
		quit(1)
		return
	game._on_goal_zone_entered(game.ball)
	game.load_level(3)
	await create_timer(2.0).timeout
	if game.current_level != 3 or game.result_panel.visible:
		push_error("Old goal advanced the manually selected level")
		quit(1)
		return
	game.load_level(20)
	game.aim_angle_deg = 12
	game.motion.set_direction(game.ball.position, game._shot_direction())
	var sk: Skeleton3D = game.motion.skeleton
	game.motion.pose(0.75)
	var reference_rotations: Array[Quaternion] = []
	for bone in sk.get_bone_count():
		reference_rotations.append(sk.get_bone_pose_rotation(bone))
	for t: float in [0.0, 0.21, 0.40, 0.59, 0.88, 1.10, 1.42, 0.75]:
		game.motion.pose(t)
	for bone in sk.get_bone_count():
		if absf(sk.get_bone_pose_rotation(bone).dot(reference_rotations[bone])) < 0.9999:
			push_error("Kick pose must be independent of prior frames")
			quit(1)
			return
	var left: int = sk.find_bone("foot_l")
	game.motion.pose(0.73)
	var plant := sk.to_global(sk.get_bone_global_pose(left).origin)
	for i in range(31):
		game.motion.pose(0.73 + i / 60.0)
		if plant.distance_to(sk.to_global(sk.get_bone_global_pose(left).origin)) > 0.01:
			push_error("Support foot slid during the plant")
			quit(1)
			return
	# Compare the preview to an actual clear flight, including wind and spin.
	game.ball.collision_mask = 0
	game._start_charge()
	game.power_value = 0.67
	game.hit_widget.hit_offset = Vector2(0.35, -0.12)
	game._update_aim_preview()
	var predicted: Vector3 = game.guide.crossing
	game._release_charge()
	if not game.guide.visible or not game.guide.has_crossing:
		push_error("The locked guide must remain visible through the approach")
		quit(1)
		return
	var previous: Vector3 = game.ball.position
	var crossed := false
	for tick in range(180):
		await physics_frame
		var pos: Vector3 = game.ball.position
		if pos.z <= 0:
			var actual := previous.lerp(pos, previous.z / (previous.z - pos.z))
			crossed = actual.distance_to(predicted) < 0.03 and not game.guide.visible
			break
		previous = pos
	if not crossed:
		push_error("Free flight missed the predicted goal-plane crossing")
		quit(1)
		return
	game.load_level(1)
	game.ball.wind_vector = Vector3.ZERO
	game.ball.kick(Vector3.FORWARD, 0.3, Vector2.ZERO)
	var keeper_start: Vector3 = game.goalkeeper.position
	await game.goalkeeper.on_ball_kicked(game.ball)
	await create_timer(0.20).timeout
	if absf(game.goalkeeper.position.x - keeper_start.x) < 0.20 or game.goalkeeper.visual_pose.rig.position.y <= 0.0:
		push_error("A centered shot must move the keeper and play the reach pose")
		quit(1)
		return
	game.load_level(1)
	if not is_inf(game.goalkeeper.visual_pose.reaction_time) or game.goalkeeper.visual_pose.rig.position.y != 0.0:
		push_error("A new attempt must restore the keeper's stance")
		quit(1)
		return
	for i in range(70):
		game.ball._append_trail_point(Vector3(i, 0, 0))
	for i in range(26):
		if game.ball._trail_point(i) != Vector3(44 + i, 0, 0):
			push_error("The wrapped trail must retain samples from oldest to newest")
			quit(1)
			return
	game.load_level(1)
	game.ball._append_trail_point(Vector3.ONE)
	if game.ball.trail_points.size() != 1 or game.ball._trail_point(0) != Vector3.ONE:
		push_error("Resetting the ball must also reset the trail buffer")
		quit(1)
		return

	var alternate_player := Node3D.new()
	var alternate_skeleton := Skeleton3D.new()
	alternate_skeleton.name = "CharacterRig"
	alternate_skeleton.add_bone("mixamorig_Spine")
	alternate_skeleton.add_bone("mixamorig_LeftUpLeg")
	alternate_skeleton.add_bone("mixamorig_LeftLeg")
	alternate_skeleton.add_bone("mixamorig_LeftFoot")
	alternate_skeleton.set_bone_parent(2, 1)
	alternate_skeleton.set_bone_parent(3, 2)
	alternate_skeleton.set_bone_rest(2, Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0)))
	alternate_skeleton.set_bone_rest(3, Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0)))
	alternate_player.add_child(alternate_skeleton)
	root.add_child(alternate_player)
	var alternate_motion := preload("res://scripts/kick_motion.gd").new(alternate_player)
	alternate_motion.set_direction(Vector3.ZERO, Vector3.FORWARD)
	alternate_motion.pose(0.76)
	if alternate_motion.bones["foot_l"] != 3 or alternate_motion.bones["foot_r"] != -1:
		push_error("Bone mapping must resolve Mixamo aliases and skip missing limbs")
		quit(1)
		return
	alternate_player.queue_free()
	await process_frame
	game.queue_free()
	await process_frame
	print("PASS: planted boot, locked guide and predicted crossing")
	print("PASS: cancelled run-up, fresh shot and cancelled goal transition")
	print("PASS: paused and resumed the same run-up")
	print("PASS: centered keeper dive, wrapped trail and alternate bone mapping")
	quit(0)
