class_name LevelsData

static func get_level(level_num: int) -> Dictionary:
	var lvl: int = clampi(level_num, 1, 30)
	var t: float = float(lvl - 1) / 29.0

	var dist: float = lerpf(16.5, 30.0, t)
	var gk_skill: float = lerpf(0.08, 0.95, t)
	var angles: Array[float] = [0.0, -3.5, 3.5, -7.0, 7.0, -2.0, 5.0, -8.5, 8.5, 0.0]
	var angle_x: float = angles[(lvl - 1) % angles.size()]

	var wall_count: int = 0
	if lvl >= 10 and lvl <= 12:
		wall_count = 2 + (lvl - 10) / 2
	elif lvl >= 13 and lvl <= 16:
		wall_count = 4
	elif lvl >= 17:
		wall_count = 5

	var wind_x: float = 0.0
	if lvl >= 20:
		var dir: float = 1.0 if lvl % 2 == 0 else -1.0
		wind_x = dir * lerpf(1.2, 3.0, float(lvl - 20) / 10.0)

	return {
		"level": lvl,
		"distance": dist,
		"angle_x": angle_x,
		"gk_skill": gk_skill,
		"wall_count": wall_count,
		"wall_jumps": lvl >= 17,
		"lying_defender": lvl >= 25,
		"wind_x": wind_x,
	}
