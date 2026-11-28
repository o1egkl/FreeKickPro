extends SceneTree

func _init() -> void:
	var levels_cls := load("res://scripts/levels_data.gd")
	for lvl in range(1, 31):
		var cfg: Dictionary = levels_cls.get_level(lvl)
		if lvl < 10 and cfg["wall_count"] != 0:
			push_error("FAIL: level %d must have 0 defenders" % lvl)
			quit(1)
			return
		if lvl >= 10 and cfg["wall_count"] < 2:
			push_error("FAIL: level %d must have >=2 defenders" % lvl)
			quit(1)
			return

	var ball := RigidBody3D.new()
	ball.set_script(load("res://scripts/ball.gd"))
	root.add_child(ball)

	ball.kick(Vector3(0, 0, -1), 0.7, Vector2.ZERO)
	if ball.angular_velocity != Vector3.ZERO:
		push_error("FAIL: center hit must have zero spin")
		quit(1)
		return

	ball.kick(Vector3(0, 0, -1), 0.7, Vector2(0.8, 0.0))
	if ball.angular_velocity.y <= 0.0:
		push_error("FAIL: off-center hit must produce curve spin")
		quit(1)
		return

	print("PASS: All 30 levels & ball physics smoke tests succeeded.")
	quit(0)
