extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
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
	await create_timer(0.65).timeout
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
	print("PASS: cancelled run-up, fresh shot and cancelled goal transition")
	quit(0)
