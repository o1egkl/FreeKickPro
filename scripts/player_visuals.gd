class_name PlayerVisuals

const PLAYER_SCENE_PATH := "res://assets/characters/player-01-match.glb"

class WallPoseModifier extends SkeletonModifier3D:
	var pose_variant: int = 0

	func _process_modification() -> void:
		if not active:
			return
		var skel := get_skeleton()
		if skel == null:
			return
		# Subtle folded-arms / protective wall stance
		var l_up: int = skel.find_bone("upperarm_l")
		var r_up: int = skel.find_bone("upperarm_r")
		var l_lo: int = skel.find_bone("lowerarm_l")
		var r_lo: int = skel.find_bone("lowerarm_r")
		if l_up >= 0:
			var q_lu := Quaternion.from_euler(Vector3(deg_to_rad(52.0), deg_to_rad(-18.0), deg_to_rad(-55.0)))
			skel.set_bone_pose_rotation(l_up, skel.get_bone_rest(l_up).basis.get_rotation_quaternion() * q_lu)
		if r_up >= 0:
			var q_ru := Quaternion.from_euler(Vector3(deg_to_rad(52.0), deg_to_rad(18.0), deg_to_rad(55.0)))
			skel.set_bone_pose_rotation(r_up, skel.get_bone_rest(r_up).basis.get_rotation_quaternion() * q_ru)
		if l_lo >= 0:
			var q_ll := Quaternion.from_euler(Vector3(deg_to_rad(78.0), deg_to_rad(0.0), deg_to_rad(-28.0)))
			skel.set_bone_pose_rotation(l_lo, skel.get_bone_rest(l_lo).basis.get_rotation_quaternion() * q_ll)
		if r_lo >= 0:
			var q_rl := Quaternion.from_euler(Vector3(deg_to_rad(78.0), deg_to_rad(0.0), deg_to_rad(28.0)))
			skel.set_bone_pose_rotation(r_lo, skel.get_bone_rest(r_lo).basis.get_rotation_quaternion() * q_rl)

class KeeperReadyModifier extends SkeletonModifier3D:
	func _process_modification() -> void:
		if not active:
			return
		var skel := get_skeleton()
		if skel == null:
			return
		var spine: int = skel.find_bone("spine_01")
		var l_up: int = skel.find_bone("upperarm_l")
		var r_up: int = skel.find_bone("upperarm_r")
		var l_lo: int = skel.find_bone("lowerarm_l")
		var r_lo: int = skel.find_bone("lowerarm_r")
		if spine >= 0:
			var q_sp := Quaternion.from_euler(Vector3(deg_to_rad(14.0), 0.0, 0.0))
			skel.set_bone_pose_rotation(spine, skel.get_bone_rest(spine).basis.get_rotation_quaternion() * q_sp)
		if l_up >= 0:
			var q_lu := Quaternion.from_euler(Vector3(deg_to_rad(28.0), deg_to_rad(15.0), deg_to_rad(-28.0)))
			skel.set_bone_pose_rotation(l_up, skel.get_bone_rest(l_up).basis.get_rotation_quaternion() * q_lu)
		if r_up >= 0:
			var q_ru := Quaternion.from_euler(Vector3(deg_to_rad(28.0), deg_to_rad(-15.0), deg_to_rad(28.0)))
			skel.set_bone_pose_rotation(r_up, skel.get_bone_rest(r_up).basis.get_rotation_quaternion() * q_ru)
		if l_lo >= 0:
			var q_ll := Quaternion.from_euler(Vector3(deg_to_rad(52.0), 0.0, 0.0))
			skel.set_bone_pose_rotation(l_lo, skel.get_bone_rest(l_lo).basis.get_rotation_quaternion() * q_ll)
		if r_lo >= 0:
			var q_rl := Quaternion.from_euler(Vector3(deg_to_rad(52.0), 0.0, 0.0))
			skel.set_bone_pose_rotation(r_lo, skel.get_bone_rest(r_lo).basis.get_rotation_quaternion() * q_rl)

static func create_player_rig(jersey_color: Color, shorts_color: Color, is_goalkeeper: bool = false, variant_idx: int = 0) -> Node3D:
	var rig := Node3D.new()
	rig.name = "VisualRig"

	var ps: Resource = load(PLAYER_SCENE_PATH) if ResourceLoader.exists(PLAYER_SCENE_PATH) else null
	if ps is PackedScene:
		var model: Node3D = (ps as PackedScene).instantiate()
		if not is_goalkeeper:
			# player-01-match faces +Z; defenders use look_at() (-Z forward), so flip model 180 deg.
			model.rotation.y = PI
		rig.add_child(model)
		_customize_glb_player(model, jersey_color, shorts_color, is_goalkeeper, variant_idx)
		return rig

	# Fallback procedural character if GLB missing
	var custom := AssetLoader.load_first_scene("res://assets/characters")
	if custom != null:
		rig.add_child(custom)
	return rig

static func _customize_glb_player(model: Node3D, jersey_color: Color, shorts_color: Color, is_goalkeeper: bool, variant_idx: int) -> void:
	var skin_tints: Array[Color] = [
		Color(0.78, 0.72, 0.68),
		Color(0.68, 0.58, 0.50),
		Color(0.46, 0.35, 0.28),
		Color(0.75, 0.68, 0.62),
		Color(0.62, 0.51, 0.43),
	]
	var skin_tint: Color = skin_tints[variant_idx % skin_tints.size()]

	_recolor_mesh(model, "kit_shirt", jersey_color, false)
	_recolor_mesh(model, "kit_shorts", shorts_color, false)
	_recolor_mesh(model, "kit_socks", jersey_color, false)
	_recolor_mesh(model, "kit_collar", Color(0.86, 0.88, 0.92) if not is_goalkeeper else Color(0.14, 0.14, 0.16), false)
	_recolor_mesh(model, "player-01-body", skin_tint, true)

	var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	if ap != null and ap.has_animation("idle"):
		var idle_anim := ap.get_animation("idle")
		if idle_anim != null:
			idle_anim.loop_mode = Animation.LOOP_LINEAR
		ap.play("idle")
		ap.seek(fmod(float(variant_idx) * 0.47, idle_anim.length), true)

	var skel: Skeleton3D = model.find_child("Skeleton3D", true, false)
	if skel != null:
		if is_goalkeeper:
			var gk_mod := KeeperReadyModifier.new()
			gk_mod.name = "PoseModifier"
			skel.add_child(gk_mod)
			_attach_keeper_gloves(skel)
		else:
			var wall_mod := WallPoseModifier.new()
			wall_mod.name = "PoseModifier"
			wall_mod.pose_variant = variant_idx
			skel.add_child(wall_mod)

static func _recolor_mesh(model: Node3D, node_name: String, col: Color, keep_albedo_tex: bool) -> void:
	var mi := model.find_child(node_name, true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	for surf in range(mi.mesh.get_surface_count()):
		var orig := mi.mesh.surface_get_material(surf)
		if orig is StandardMaterial3D:
			var dup := (orig as StandardMaterial3D).duplicate() as StandardMaterial3D
			if not keep_albedo_tex:
				dup.albedo_texture = null
			dup.albedo_color = col
			dup.roughness = 0.75 if not keep_albedo_tex else 0.82
			dup.metallic = 0.0
			mi.set_surface_override_material(surf, dup)

static func _attach_keeper_gloves(skel: Skeleton3D) -> void:
	var glove_mat := StandardMaterial3D.new()
	glove_mat.albedo_color = Color(0.92, 0.96, 0.94)
	glove_mat.roughness = 0.42

	var palm_mat := StandardMaterial3D.new()
	palm_mat.albedo_color = Color(0.18, 0.85, 0.42)
	palm_mat.roughness = 0.5

	for bone_name in ["hand_l", "hand_r"]:
		var ba := BoneAttachment3D.new()
		ba.bone_name = bone_name
		var back := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.09, 0.14, 0.05)
		box.material = glove_mat
		back.mesh = box
		back.position = Vector3(0.0, 0.06, -0.01)
		ba.add_child(back)

		var palm := MeshInstance3D.new()
		var pbox := BoxMesh.new()
		pbox.size = Vector3(0.085, 0.13, 0.02)
		pbox.material = palm_mat
		palm.mesh = pbox
		palm.position = Vector3(0.0, 0.06, 0.02)
		ba.add_child(palm)
		skel.add_child(ba)

static func trigger_wall_jump(def_node: Node3D) -> void:
	# Keep protective folded-arm pose while jumping vertically (clean silhouette)
	var ap: AnimationPlayer = def_node.find_child("AnimationPlayer", true, false)
	if ap != null:
		ap.speed_scale = 1.4

static func set_lying_pose(def_node: Node3D) -> void:
	var mod := def_node.find_child("PoseModifier", true, false)
	if mod is WallPoseModifier:
		(mod as WallPoseModifier).active = false
	var ap: AnimationPlayer = def_node.find_child("AnimationPlayer", true, false)
	if ap != null:
		ap.stop()
