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
	await process_frame
	game.queue_free()
	await process_frame
	print("PASS: planted boot, locked guide and predicted crossing")
	print("PASS: cancelled run-up, fresh shot and cancelled goal transition")
	print("PASS: paused and resumed the same run-up")
	quit(0)
