class_name PlayerVisuals

const ATHLETE_SCENE := preload("res://assets/characters/athlete-match.glb")
const AthletePose = preload("res://scripts/athlete_pose.gd")
const WALL_PROFILES := [
	Vector3(0.96, 1.01, 0.98),
	Vector3(1.06, 0.96, 1.04),
	Vector3(0.91, 1.04, 0.94),
	Vector3(1.00, 0.99, 1.00),
	Vector3(1.04, 1.03, 1.02),
]
const WALL_SKIN := [Color.WHITE, Color(1.30, 1.15, 1.08), Color(0.84, 0.78, 0.72), Color(1.14, 1.07, 1.00), Color(1.20, 1.12, 0.92)]
const WALL_HAIR := [Color.WHITE, Color(0.78, 0.67, 0.59), Color(0.62, 0.67, 0.73), Color(1.06, 0.92, 0.79), Color(1.18, 1.01, 0.76)]

static func create_player_rig(jersey_color: Color, shorts_color: Color, is_goalkeeper: bool = false, variant_idx: int = 0, is_striker: bool = false) -> Node3D:
	var rig := Node3D.new()
	rig.name = "VisualRig"
	var model := ATHLETE_SCENE.instantiate() as Node3D
	rig.add_child(model)
	if not is_goalkeeper:
		model.rotation.y = PI
	if is_striker:
		_apply_kit(model, jersey_color, shorts_color, 0, false, true)
		return rig

	var variant := posmod(variant_idx, WALL_PROFILES.size())
	model.scale = Vector3(1.09, 1.02, 1.06) if is_goalkeeper else WALL_PROFILES[variant]
	_apply_kit(model, jersey_color, shorts_color, variant, is_goalkeeper)

	var pose := AthletePose.new()
	pose.name = "AthletePose"
	pose.role = AthletePose.Role.KEEPER if is_goalkeeper else AthletePose.Role.WALL
	pose.variation = float(variant)
	pose.rig = rig
	pose.model = model
	rig.add_child(pose)
	return rig

static func _apply_kit(model: Node3D, jersey: Color, shorts: Color, variant: int, keeper: bool, striker := false) -> void:
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		for i in range(mesh_instance.mesh.get_surface_count()):
			var original := mesh_instance.mesh.surface_get_material(i) as StandardMaterial3D
			if original == null:
				continue
			var tint := Color.WHITE
			var flat_color := false
			match original.resource_name:
				"Micah | top":
					tint = Color.WHITE if striker else jersey
					flat_color = not striker
				"Micah | bottom":
					if striker:
						continue
					tint = shorts
					flat_color = true
				"Athletic socks | ribbed white knit":
					if striker:
						continue
					tint = jersey.darkened(0.26)
				"Micah | hands":
					tint = Color(0.83, 0.94, 0.79) if keeper else WALL_SKIN[variant]
					flat_color = keeper
				"Micah | anatomical body.body":
					tint = WALL_SKIN[variant]
				"Micah | anatomical body.short01", "Micah | fine hair roots":
					tint = WALL_HAIR[variant]
				_:
					continue
			var material := original.duplicate() as StandardMaterial3D
			if original.resource_name == "Micah | top" or original.resource_name == "Micah | bottom":
				material.roughness = 0.87
				material.metallic_specular = 0.22
				material.normal_scale = 0.55
			if striker and original.resource_name == "Micah | top":
				material.albedo_texture = preload("res://assets/characters/striker-jersey.webp")
				material.uv1_offset = Vector3.ZERO
				material.uv1_scale = Vector3.ONE
			if original.resource_name in ["Micah | anatomical body.short01", "Micah | fine hair roots"] and not keeper and variant == 2:
				mesh_instance.visible = false
			if flat_color:
				material.albedo_texture = null
				material.albedo_color = tint
			else:
				material.albedo_color *= tint
			mesh_instance.set_surface_override_material(i, material)

static func trigger_wall_jump(defender: Node3D) -> void:
	var pose := defender.get_node("VisualRig/AthletePose") as AthletePose
	pose.react()

static func set_lying_pose(defender: Node3D) -> void:
	var pose := defender.get_node("VisualRig/AthletePose") as AthletePose
	pose.lie_down()
