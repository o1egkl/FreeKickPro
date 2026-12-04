extends "res://scripts/kick_motion.gd"

# Wrist, elbow and torso targets sampled from CMU Graphics Lab trial 10_01.
# The legs use the gameplay foot tracks so the plant and ball contact stay locked.
const LEFT_WRIST := [
	Vector3(-0.015, 0.898, -0.424), Vector3(-0.124, 0.924, -0.492), Vector3(-0.342, 1.058, -0.541),
	Vector3(-0.546, 1.259, -0.358), Vector3(-0.620, 1.370, -0.192), Vector3(-0.451, 1.181, -0.275),
	Vector3(-0.007, 1.014, -0.297), Vector3(0.222, 1.093, -0.120), Vector3(0.192, 1.151, -0.090),
]
const RIGHT_WRIST := [
	Vector3(0.165, 0.916, 0.152), Vector3(0.232, 0.924, 0.125), Vector3(0.426, 0.994, -0.020),
	Vector3(0.468, 1.147, -0.127), Vector3(0.446, 1.122, -0.034), Vector3(0.294, 0.919, 0.130),
	Vector3(0.024, 0.879, 0.281), Vector3(-0.060, 0.894, 0.324), Vector3(0.212, 0.863, 0.249),
]
const LEFT_ELBOW := [
	Vector3(0.041, -0.980, -0.194), Vector3(-0.162, -0.935, -0.314), Vector3(-0.548, -0.686, -0.479),
	Vector3(-0.875, -0.403, -0.268), Vector3(-0.956, -0.245, -0.164), Vector3(-0.620, -0.716, -0.322),
	Vector3(0.060, -0.965, -0.255), Vector3(0.477, -0.862, -0.169), Vector3(0.505, -0.756, -0.417),
]
const RIGHT_ELBOW := [
	Vector3(-0.229, -0.905, 0.358), Vector3(-0.114, -0.914, 0.389), Vector3(0.283, -0.903, 0.323),
	Vector3(0.608, -0.793, 0.039), Vector3(0.530, -0.848, -0.004), Vector3(-0.020, -0.987, 0.159),
	Vector3(-0.464, -0.855, 0.232), Vector3(-0.503, -0.835, 0.223), Vector3(-0.101, -0.935, 0.340),
]
const CHEST := [
	Vector3(-0.213, -0.540, 0.082), Vector3(-0.230, -0.540, 0.087), Vector3(-0.273, -0.540, 0.062),
	Vector3(-0.144, -0.437, -0.035), Vector3(0.052, -0.340, -0.081), Vector3(0.072, -0.419, -0.118),
	Vector3(0.017, -0.540, -0.166), Vector3(0.032, -0.540, -0.172), Vector3(0.086, -0.260, -0.144),
]
var ready_chest := Quaternion.IDENTITY

func breathe(elapsed: float) -> void:
	var spine: int = bones.get("spine_01", -1)
	if spine >= 0:
		var breath := Quaternion(Vector3.RIGHT, sin(elapsed * 2.5) * 0.012)
		skeleton.set_bone_pose_rotation(spine, ready_chest * breath)

func _leg(side: String, target: Vector3, toe_pitch: float) -> void:
	super._leg(side, target + Vector3(0, 0.041, 0), toe_pitch)

func _pose_upper_body(t: float) -> void:
	var spine: int = bones["spine_01"]
	if spine < 0:
		return
	var swing := smoothstep(0.04, 0.48, t)
	var plant := smoothstep(0.62, 0.81, t) * (1.0 - smoothstep(CONTACT, 1.15, t))
	var angles := _sample(CHEST, t)
	angles.y += 0.47
	angles.x -= 0.24 * plant
	var lean := Basis.from_euler(Vector3(-0.05, 0.08, -0.035).lerp(angles, swing))
	var spine_rest := skeleton.global_basis * skeleton.get_bone_global_rest(spine).basis
	_turn(spine, frame.basis * lean * frame.basis.inverse() * spine_rest)
	if t == 0.0:
		ready_chest = skeleton.get_bone_pose_rotation(spine)

	_place_wrist("l", LEFT_WRIST, LEFT_ELBOW, Vector3(-0.27, 0.92, -0.12), t, swing)
	_place_wrist("r", RIGHT_WRIST, RIGHT_ELBOW, Vector3(0.28, 0.87, 0.10), t, swing)

func _place_wrist(side: String, wrists: Array, elbows: Array, ready: Vector3, t: float, swing: float) -> void:
	var target := ready.lerp(_sample(wrists, t), swing)
	var pole := frame.basis * _sample(elbows, t)
	_solve_chain(bones["upperarm_" + side], bones["lowerarm_" + side], bones["hand_" + side],
		rig.to_global(target), pole)
