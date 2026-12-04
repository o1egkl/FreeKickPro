extends Node

const KickMotion = preload("res://scripts/kick_motion.gd")
enum Role { WALL, KEEPER, LYING }

var role := Role.WALL
var model: Node3D
var rig: Node3D
var motion: KickMotion
var time := 0.0
var reaction_time := INF
var dive_direction := 0.0
var dive_extent := 0.0
var variation := 0.0
var idle_pose_interval := 0.0
var next_idle_pose := 0.0

func _ready() -> void:
	motion = KickMotion.new(rig)
	time = variation * 1.2
	_pose()

func _process(delta: float) -> void:
	time += delta
	reaction_time += delta
	var reaction_duration := 0.72 if role == Role.KEEPER else 0.65
	if reaction_time >= reaction_duration and idle_pose_interval > 0.0:
		if time < next_idle_pose:
			return
		next_idle_pose = time + idle_pose_interval
	_pose()

func reset() -> void:
	reaction_time = INF
	dive_direction = 0.0
	dive_extent = 0.0
	rig.position.y = 0.0
	rig.rotation.z = 0.0
	_pose()

func react(direction: float = 0.0, reach: float = 0.0) -> void:
	reaction_time = 0.0
	dive_direction = direction
	dive_extent = clampf(reach / 1.8, 0.28, 1.0)

func lie_down() -> void:
	role = Role.LYING
	_pose()
	set_process(false)

func _pose() -> void:
	if motion == null or motion.skeleton == null:
		return
	var skel := motion.skeleton
	skel.reset_bone_poses()
	var breathing := sin(time * 2.7)
	match role:
		Role.KEEPER:
			_keeper_pose(breathing)
		Role.LYING:
			_set_body(0.08, 0.06, 0.0, -0.075)
			_place_hands(Vector3(0.15, 0.96, 0.21), Vector3(-0.13, 0.88, 0.24))
		_:
			var delayed_reaction := reaction_time - fmod(variation * 0.039, 0.13)
			var brace := sin(PI * clampf(delayed_reaction / 0.52, 0.0, 1.0))
			var bias := (fmod(variation, 3.0) - 1.0) * 0.05
			_set_body(0.023 + 0.009 * breathing + 0.05 * brace, 0.09 + 0.09 * brace, bias, 0.025)
			var cover := sin(variation * 2.2) * 0.12
			_place_hands(Vector3(0.08 + bias + cover, 0.91 + cover + 0.032 * breathing + 0.14 * brace, 0.22),
				Vector3(-0.04 + bias - cover, 0.97 - cover + 0.025 * breathing + 0.14 * brace, 0.23))

func _keeper_pose(breathing: float) -> void:
	var push := sin(PI * clampf(reaction_time / 0.23, 0.0, 1.0))
	var reach := smoothstep(0.05, 0.24, reaction_time) * (1.0 - smoothstep(0.30, 0.72, reaction_time))
	var extension := reach * dive_extent
	rig.position.y = extension * 0.27
	rig.rotation.z = -dive_direction * extension * 0.47
	_set_body(0.115 + 0.012 * breathing + 0.06 * push - 0.10 * extension,
		0.26 + 0.07 * push - 0.15 * extension, -dive_direction * 0.20 * reach, 0.075)
	var shift := dive_direction * extension * 0.60
	_place_hands(Vector3(0.32 + shift, 1.04 + 0.53 * extension, 0.33),
		Vector3(-0.32 + shift, 1.04 + 0.53 * extension, 0.33))

func _set_body(drop: float, tilt: float, yaw: float, stance: float) -> void:
	var skel := motion.skeleton
	var pelvis := skel.find_bone("pelvis")
	var spine: int = motion.bones["spine_01"]
	skel.set_bone_pose_position(pelvis, skel.get_bone_rest(pelvis).origin + Vector3(0, -drop, 0))
	skel.set_bone_pose_rotation(spine, Quaternion.from_euler(Vector3(tilt, yaw, 0.0)))
	var head := skel.find_bone("head")
	skel.set_bone_pose_rotation(head, Quaternion.from_euler(Vector3(-tilt * 0.55, variation * 0.035 - yaw * 0.35, 0)))
	var head_width := 1.0 + sin(variation * 2.9) * 0.045
	skel.set_bone_pose_scale(head, Vector3(head_width, 1.0 / head_width, 1.0))
	for side in ["l", "r"]:
		var foot: int = motion.bones["foot_" + side]
		var foot_offset := Vector3(stance if side == "l" else -stance, 0, 0)
		var target := skel.to_global(skel.get_bone_global_rest(foot).origin) + model.global_basis * foot_offset
		motion._solve_chain(motion.bones["thigh_" + side], motion.bones["calf_" + side], foot,
			target, model.global_basis.z.normalized())
		motion._turn(foot, skel.global_basis * skel.get_bone_global_rest(foot).basis)

func _place_hands(left: Vector3, right: Vector3) -> void:
	motion._solve_chain(motion.bones["upperarm_l"], motion.bones["lowerarm_l"], motion.bones["hand_l"],
		model.to_global(left), (model.global_basis * Vector3(0.52, -0.75, -0.28)).normalized())
	motion._solve_chain(motion.bones["upperarm_r"], motion.bones["lowerarm_r"], motion.bones["hand_r"],
		model.to_global(right), (model.global_basis * Vector3(-0.52, -0.75, -0.28)).normalized())
