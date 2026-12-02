class_name PlayerVisuals

const PLAYER_SCENE_PATH := "res://assets/characters/player-01-match.glb"

class WallPoseModifier extends SkeletonModifier3D:
	func _process_modification() -> void:
		if not active:
			return
		var skel := get_skeleton()
		if skel == null:
			return
		# Natural relaxed hands-in-front free-kick wall stance
		var l_up: int = skel.find_bone("upperarm_l")
		var r_up: int = skel.find_bone("upperarm_r")
		var l_lo: int = skel.find_bone("lowerarm_l")
		var r_lo: int = skel.find_bone("lowerarm_r")
		if l_up >= 0:
			var q_lu := Quaternion.from_euler(Vector3(deg_to_rad(32.0), deg_to_rad(-10.0), deg_to_rad(-36.0)))
			skel.set_bone_pose_rotation(l_up, skel.get_bone_rest(l_up).basis.get_rotation_quaternion() * q_lu)
		if r_up >= 0:
			var q_ru := Quaternion.from_euler(Vector3(deg_to_rad(32.0), deg_to_rad(10.0), deg_to_rad(36.0)))
			skel.set_bone_pose_rotation(r_up, skel.get_bone_rest(r_up).basis.get_rotation_quaternion() * q_ru)
		if l_lo >= 0:
			var q_ll := Quaternion.from_euler(Vector3(deg_to_rad(64.0), deg_to_rad(0.0), deg_to_rad(-22.0)))
			skel.set_bone_pose_rotation(l_lo, skel.get_bone_rest(l_lo).basis.get_rotation_quaternion() * q_ll)
		if r_lo >= 0:
			var q_rl := Quaternion.from_euler(Vector3(deg_to_rad(64.0), deg_to_rad(0.0), deg_to_rad(22.0)))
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

static func create_player_rig(jersey_color: Color, shorts_color: Color, is_goalkeeper: bool = false, variant_idx: int = 0, is_striker: bool = false) -> Node3D:
	var rig := Node3D.new()
	rig.name = "VisualRig"

	var ps: Resource = load(PLAYER_SCENE_PATH) if ResourceLoader.exists(PLAYER_SCENE_PATH) else null
	if ps is PackedScene:
		var model: Node3D = (ps as PackedScene).instantiate()
		if not is_goalkeeper:
			model.rotation.y = PI
		rig.add_child(model)
		_customize_glb_player(model, jersey_color, shorts_color, is_goalkeeper, variant_idx, is_striker)
		return rig

	var custom := AssetLoader.load_first_scene("res://assets/characters")
	if custom != null:
		rig.add_child(custom)
	return rig

static func _customize_glb_player(model: Node3D, jersey_color: Color, shorts_color: Color, is_goalkeeper: bool, variant_idx: int, is_striker: bool) -> void:
	var skin_tints: Array[Color] = [
		Color(0.72, 0.53, 0.41),
		Color(0.72, 0.60, 0.51),
		Color(0.48, 0.37, 0.30),
		Color(0.79, 0.69, 0.61),
		Color(0.65, 0.52, 0.43),
	]
	var hair_cols: Array[Color] = [
		Color(0.09, 0.07, 0.06),
		Color(0.28, 0.19, 0.11),
		Color(0.06, 0.06, 0.07),
		Color(0.45, 0.33, 0.17),
		Color(0.14, 0.09, 0.07),
	]
	var skin_tint: Color = skin_tints[variant_idx % skin_tints.size()]
	var hair_col: Color = hair_cols[variant_idx % hair_cols.size()]

	# Keep striped/numbered shirt texture on shirt mesh for authentic match look
	if is_striker:
		_recolor_mesh(model, "kit_shirt", Color.WHITE, true, preload("res://assets/training_ground/training_shirt.webp"))
	else:
		_recolor_mesh(model, "kit_shirt", jersey_color, true)
	_recolor_mesh(model, "kit_shorts", shorts_color, false, preload("res://assets/training_ground/ivory_shorts.webp"))
	_recolor_mesh(model, "kit_socks", jersey_color.darkened(0.28), false)
	_recolor_mesh(model, "kit_collar", Color(0.92, 0.94, 0.98) if not is_goalkeeper else Color(0.14, 0.14, 0.16), false)
	_apply_body_hair_shader(model, skin_tint, hair_col)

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
		elif not is_striker:
			var wall_mod := WallPoseModifier.new()
			wall_mod.name = "PoseModifier"
			skel.add_child(wall_mod)

static func _apply_body_hair_shader(model: Node3D, skin_tint: Color, hair_col: Color) -> void:
	var mi := model.find_child("player-01-body", true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var orig := mi.mesh.surface_get_material(0) as StandardMaterial3D
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
uniform sampler2D pores_norm : hint_normal, filter_linear_mipmap;
uniform bool has_skin_tex = false;
uniform bool has_norm_tex = false;
uniform vec3 skin_tint : source_color = vec3(0.8, 0.7, 0.64);
uniform vec3 hair_col : source_color = vec3(0.1, 0.08, 0.06);
varying vec3 bind_pos;
void vertex() {
	bind_pos = VERTEX;
}
void fragment() {
	vec3 base = has_skin_tex ? texture(skin_tex, UV).rgb * skin_tint : skin_tint;
	// Paint natural cropped fade hairline on upper/back skull in bind-pose space
	float top_mask = smoothstep(1.70, 1.73, bind_pos.y);
	float back_mask = smoothstep(1.59, 1.63, bind_pos.y) * (1.0 - smoothstep(0.02, 0.065, bind_pos.z));
	float hair_mask = clamp(max(top_mask, back_mask), 0.0, 1.0);
	ALBEDO = mix(base * 0.86, hair_col, hair_mask * 0.99);
	if (has_norm_tex) {
		NORMAL_MAP = texture(pores_norm, UV).rgb;
		NORMAL_MAP_DEPTH = 0.55;
	}
	ROUGHNESS = mix(0.8, 0.92, hair_mask);
	SPECULAR = mix(0.22, 0.08, hair_mask);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = shader
	sm.set_shader_parameter("skin_tint", skin_tint)
	sm.set_shader_parameter("hair_col", hair_col)
	if orig != null:
		if orig.albedo_texture != null:
			sm.set_shader_parameter("has_skin_tex", true)
			sm.set_shader_parameter("skin_tex", orig.albedo_texture)
		if orig.normal_texture != null:
			sm.set_shader_parameter("has_norm_tex", true)
			sm.set_shader_parameter("pores_norm", orig.normal_texture)
	mi.set_surface_override_material(0, sm)

static func _recolor_mesh(model: Node3D, node_name: String, col: Color, keep_albedo_tex: bool, fabric: Texture2D = null) -> void:
	var mi := model.find_child(node_name, true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	for surf in range(mi.mesh.get_surface_count()):
		var orig := mi.mesh.surface_get_material(surf)
		if orig is StandardMaterial3D:
			var dup := (orig as StandardMaterial3D).duplicate() as StandardMaterial3D
			if fabric != null:
				dup.albedo_texture = fabric
			elif not keep_albedo_tex:
				dup.albedo_texture = null
			dup.albedo_color = col
			dup.roughness = 0.92
			dup.metallic = 0.0
			mi.set_surface_override_material(surf, dup)

static func _attach_keeper_gloves(skel: Skeleton3D) -> void:
	var glove_mat := StandardMaterial3D.new()
	glove_mat.albedo_color = Color(0.92, 0.96, 0.94)
	glove_mat.roughness = 0.45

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
	var ap: AnimationPlayer = def_node.find_child("AnimationPlayer", true, false)
	if ap != null:
		ap.speed_scale = 1.4

static func set_lying_pose(def_node: Node3D) -> void:
	var mod := def_node.find_child("PoseModifier", true, false)
	if mod is WallPoseModifier:
		(mod as WallPoseModifier).active = false
	var ap: AnimationPlayer = def_node.find_child("AnimationPlayer", true, false)
	if ap != null and ap.has_animation("injured"):
		ap.play("injured")
		ap.seek(0.45, true)
		ap.pause()
