extends "res://scripts/kick_motion.gd"

func _leg(side: String, target: Vector3, toe_pitch: float) -> void:
	super._leg(side, target + Vector3(0, 0.041, 0), toe_pitch)

func _pose_upper_body(t: float) -> void:
	var spine: int = bones["spine_01"]
	if spine < 0:
		return
	var plant := smoothstep(0.40, 0.72, t) * (1.0 - smoothstep(0.90, 1.23, t))
	var release := smoothstep(0.84, 1.15, t) * (1.0 - smoothstep(1.21, 1.57, t))
	var step := sin(t * 9.0) * (1.0 - smoothstep(0.55, 0.85, t))
	var lean := Basis.from_euler(Vector3(-0.09 - 0.28 * plant, 0.35 * plant - 0.66 * release, 0.15 * plant - 0.10 * release))
	_turn(spine, frame.basis * lean * frame.basis.inverse() * skeleton.global_basis * skeleton.get_bone_global_rest(spine).basis)
	var left_hand := Vector3(-0.30 - 0.36 * plant + 0.47 * release, 0.88 + 0.40 * plant + 0.41 * release, -0.045 - 0.16 * step - 0.26 * release)
	var right_hand := Vector3(0.29 + 0.11 * plant + 0.28 * release, 0.89 + 0.22 * plant + 0.22 * release, -0.06 + 0.16 * step + 0.34 * plant)
	_solve_chain(bones["upperarm_l"], bones["lowerarm_l"], bones["hand_l"], rig.to_global(left_hand), frame.basis * Vector3(-0.8, 0, 1))
	_solve_chain(bones["upperarm_r"], bones["lowerarm_r"], bones["hand_r"], rig.to_global(right_hand), frame.basis * Vector3(0.8, 0, 1))
