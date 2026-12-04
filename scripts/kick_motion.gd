extends RefCounted

# Coordinates are metres in the shot frame: the ball is at the origin and -Z is forward.
# One timeline drives the centre of mass, both ankles, shoulders and contact event.
const CONTACT := 0.88
const END := 1.57
const TIMES := [0.0, 0.21, 0.40, 0.59, 0.73, CONTACT, 1.04, 1.23, END]
const ROOT := [
	Vector3(-0.87,-0.035,1.55), Vector3(-0.75,-0.09,1.36), Vector3(-0.55,-0.075,1.03),
	Vector3(-0.38,-0.14,0.65), Vector3(-0.28,-0.16,0.41), Vector3(-0.17,-0.12,0.18),
	Vector3(-0.12,-0.12,-0.02), Vector3(-0.07,-0.13,-0.26), Vector3(-0.03,-0.055,-0.55)]
const LEFT := [
	Vector3(-1.03,0.077,1.40), Vector3(-1.03,0.077,1.40), Vector3(-0.93,0.23,1.17),
	Vector3(-0.43,0.26,0.52), Vector3(-0.23,0.078,0.06), Vector3(-0.23,0.078,0.06),
	Vector3(-0.23,0.078,0.06), Vector3(-0.23,0.078,0.06), Vector3(-0.24,0.078,-0.53)]
const RIGHT := [
	Vector3(-0.67,0.077,1.70), Vector3(-0.51,0.22,1.25), Vector3(-0.39,0.078,0.82),
	Vector3(-0.39,0.078,0.82), Vector3(-0.07,0.46,0.91), Vector3(0.0,0.12,0.22),
	Vector3(-0.12,0.38,-0.44), Vector3(0.04,0.24,-0.56), Vector3(0.14,0.078,-0.71)]
const BONE_ALIASES := {
	"spine_01": "spine",
	"thigh_l": "leftupleg", "calf_l": "leftleg", "foot_l": "leftfoot",
	"thigh_r": "rightupleg", "calf_r": "rightleg", "foot_r": "rightfoot",
	"upperarm_l": "leftarm", "lowerarm_l": "leftforearm", "hand_l": "lefthand",
	"upperarm_r": "rightarm", "lowerarm_r": "rightforearm", "hand_r": "righthand",
}

var rig: Node3D
var skeleton: Skeleton3D
var frame: Transform3D
var bones := {}

func _init(player: Node3D) -> void:
	rig = player
	var skeletons := rig.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		skeleton = skeletons[0] as Skeleton3D
		var ap := rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			ap.stop()
		skeleton.reset_bone_poses()
		var normalized := {}
		for i in skeleton.get_bone_count():
			var key := _bone_key(skeleton.get_bone_name(i))
			normalized[key] = -1 if normalized.has(key) else i
		for canonical: String in BONE_ALIASES:
			var index := skeleton.find_bone(canonical)
			if index < 0:
				index = normalized.get(_bone_key(canonical), -1)
			if index < 0:
				index = normalized.get(BONE_ALIASES[canonical], -1)
			bones[canonical] = index

func _bone_key(name: String) -> String:
	return name.to_lower().replace("_", "").replace("-", "").replace(".", "").replace(" ", "").trim_prefix("mixamorig")

func set_direction(ball: Vector3, direction: Vector3) -> void:
	frame = Transform3D(Basis.looking_at(direction, Vector3.UP), Vector3(ball.x, 0, ball.z))
	pose(0.0)

func _sample(track: Array, t: float) -> Vector3:
	var i := 0
	while i < TIMES.size() - 2 and t > TIMES[i+1]:
		i += 1
	var start: Vector3 = track[i]
	var end: Vector3 = track[i+1]
	if start == end:
		return start
	var duration: float = TIMES[i+1] - TIMES[i]
	var u := clampf((t - TIMES[i]) / duration, 0, 1)
	var m0 := Vector3.ZERO
	var m1 := Vector3.ZERO
	if i > 0 and track[i-1] != start:
		m0 = (end - track[i-1]) * duration / (TIMES[i+1] - TIMES[i-1])
	if i+2 < track.size() and track[i+2] != end:
		m1 = (track[i+2] - start) * duration / (TIMES[i+2] - TIMES[i])
	return start.lerp(end, u*u*(3-2*u)) + m0*u*(1-u)*(1-u) - m1*u*u*(1-u)

func _turn(bone: int, world_rotation: Basis) -> void:
	var parent := skeleton.get_bone_parent(bone)
	var parent_basis := skeleton.global_basis
	if parent >= 0:
		parent_basis *= skeleton.get_bone_global_pose(parent).basis
	skeleton.set_bone_pose_rotation(bone, (parent_basis.inverse() * world_rotation).orthonormalized().get_rotation_quaternion())

func _aim_bone(bone: int, child: int, end: Vector3) -> void:
	var pose_world := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
	var axis := skeleton.to_global(skeleton.get_bone_global_pose(child).origin) - pose_world.origin
	var target_axis := end - pose_world.origin
	if axis.is_zero_approx() or target_axis.is_zero_approx():
		return
	var turn := Quaternion(axis.normalized(), target_axis.normalized())
	_turn(bone, Basis(turn) * pose_world.basis)

# Analytic two-link IK in world space; pole selects the bend plane.
func _solve_chain(hip: int, knee: int, ankle: int, end: Vector3, pole: Vector3) -> void:
	if hip < 0 or knee < 0 or ankle < 0:
		return
	if skeleton.get_bone_parent(knee) != hip or skeleton.get_bone_parent(ankle) != knee:
		return
	var h := skeleton.to_global(skeleton.get_bone_global_pose(hip).origin)
	var k := skeleton.to_global(skeleton.get_bone_global_pose(knee).origin)
	var a := skeleton.to_global(skeleton.get_bone_global_pose(ankle).origin)
	var axis := (end-h).normalized()
	var upper := h.distance_to(k)
	var lower := k.distance_to(a)
	if minf(upper, lower) < 0.001 or axis.is_zero_approx():
		return
	var distance := clampf(h.distance_to(end), absf(upper-lower)+0.001, upper+lower-0.0001)
	var along := (upper*upper - lower*lower + distance*distance) / (2.0*distance)
	var bend := (pole-axis*pole.dot(axis)).normalized()
	_aim_bone(hip, knee, h + along*axis + bend*sqrt(maxf(0,upper*upper-along*along)))
	_aim_bone(knee, ankle, end)


func _leg(side: String, target: Vector3, toe_pitch: float) -> void:
	var ankle: int = bones["foot_" + side]
	if ankle < 0:
		return
	var pole := frame.basis * Vector3(-0.18 if side == "l" else 0.18,0,-1)
	_solve_chain(bones["thigh_"+side], bones["calf_"+side], ankle, frame*target, pole)
	var foot_rest := skeleton.global_basis * skeleton.get_bone_global_rest(ankle).basis
	_turn(ankle, Basis(frame.basis.x, toe_pitch) * foot_rest)

func pose(t: float) -> void:
	rig.global_transform = Transform3D(frame.basis, frame * _sample(ROOT,t))
	if not skeleton:
		return
	# The IK solve starts from the bind pose. Reusing last frame's basis
	# accumulates axial roll as the end effector moves around a joint.
	skeleton.reset_bone_poses()
	_pose_upper_body(t)
	var load_phase := sin(PI * clampf((t-0.39)/0.49,0,1))
	var follow := sin(PI * clampf((t-0.75)/0.82,0,1))
	_leg("l", _sample(LEFT,t), 0.0)
	_leg("r", _sample(RIGHT,t), -0.45*load_phase + 0.12*follow)

func _pose_upper_body(t: float) -> void:
	var load_phase := sin(PI * clampf((t-0.39)/0.49,0,1))
	var follow := sin(PI * clampf((t-0.75)/0.82,0,1))
	var stride := sin(t * 9.0) * (1.0-smoothstep(0.55,0.85,t))
	var spine: int = bones["spine_01"]
	# Keep weight above the planted left boot through contact, then release it
	# into the recovery step. The spine should still be inclined at impact.
	var plant := smoothstep(0.50, 0.79, t) * (1.0 - smoothstep(CONTACT + 0.06, 1.37, t))
	var lean := Basis.from_euler(Vector3(
		-0.12 - 0.23 * load_phase - 0.28 * plant,
		0.42 * load_phase - 0.48 * follow,
		0.20 * plant - 0.07 * follow))
	if spine >= 0:
		_turn(spine, frame.basis * lean * frame.basis.inverse() * skeleton.global_basis * skeleton.get_bone_global_rest(spine).basis)
	# Bring hands alongside the hips at rest. Open the opposite arm for balance
	# on the plant, then let it cross the chest as the striking leg follows.
	var left_hand := Vector3(-0.29-0.40*load_phase, 0.97+0.34*load_phase+0.14*follow, -0.12-0.16*stride-0.25*follow)
	var right_hand := Vector3(0.30+0.16*load_phase, 0.98+0.12*load_phase+0.13*follow, -0.10+0.19*stride+0.28*load_phase-0.21*follow)
	_solve_chain(bones["upperarm_l"], bones["lowerarm_l"], bones["hand_l"], rig.to_global(left_hand), frame.basis*Vector3(-0.8,0,1))
	_solve_chain(bones["upperarm_r"], bones["lowerarm_r"], bones["hand_r"], rig.to_global(right_hand), frame.basis*Vector3(0.8,0,1))
