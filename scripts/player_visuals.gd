class_name PlayerVisuals

static func create_player_rig(jersey_color: Color, shorts_color: Color, is_goalkeeper: bool = false, variant_idx: int = 0) -> Node3D:
	var custom := AssetLoader.load_first_scene("res://assets/characters")
	if custom != null:
		return custom

	var rig := Node3D.new()
	rig.name = "VisualRig"

	var skin_tones: Array[Color] = [
		Color(0.92, 0.75, 0.62),
		Color(0.82, 0.62, 0.47),
		Color(0.58, 0.39, 0.27),
		Color(0.96, 0.83, 0.72),
	]
	var hair_tones: Array[Color] = [
		Color(0.14, 0.1, 0.08),
		Color(0.35, 0.22, 0.12),
		Color(0.68, 0.52, 0.25),
		Color(0.08, 0.08, 0.09),
	]
	var skin_mat := _mat(skin_tones[variant_idx % skin_tones.size()], 0.65)
	var hair_mat := _mat(hair_tones[(variant_idx + 1) % hair_tones.size()], 0.75)
	var jersey_mat := _mat(jersey_color, 0.55)
	var accent_mat := _mat(Color(0.96, 0.97, 0.99), 0.45)
	var shorts_mat := _mat(shorts_color, 0.6)
	var boot_mat := _mat(Color(0.1, 0.1, 0.12), 0.35)
	var glove_mat := _mat(Color(0.2, 0.95, 0.45), 0.4) if is_goalkeeper else skin_mat

	# Legs (boots, socks, thighs)
	for side in [-1.0, 1.0]:
		var x: float = side * 0.12
		_add_box(rig, Vector3(x, 0.06, 0.04), Vector3(0.12, 0.11, 0.24), boot_mat)
		_add_cyl(rig, Vector3(x, 0.31, 0.0), 0.065, 0.4, jersey_mat)
		_add_cyl(rig, Vector3(x, 0.66, 0.0), 0.085, 0.34, shorts_mat)

	# Shorts hip block
	_add_box(rig, Vector3(0.0, 0.84, 0.0), Vector3(0.38, 0.18, 0.24), shorts_mat)

	# Torso / Jersey
	_add_box(rig, Vector3(0.0, 1.18, 0.0), Vector3(0.42, 0.54, 0.25), jersey_mat)
	# Chest stripe / collar accent
	_add_box(rig, Vector3(0.0, 1.44, 0.0), Vector3(0.22, 0.06, 0.22), accent_mat)
	_add_box(rig, Vector3(0.0, 1.24, 0.13), Vector3(0.14, 0.18, 0.015), accent_mat)

	# Arms
	var arm_pivot_l := Node3D.new()
	arm_pivot_l.name = "ArmL"
	arm_pivot_l.position = Vector3(-0.27, 1.4, 0.0)
	var arm_pivot_r := Node3D.new()
	arm_pivot_r.name = "ArmR"
	arm_pivot_r.position = Vector3(0.27, 1.4, 0.0)

	for arm_info in [[arm_pivot_l, -1.0], [arm_pivot_r, 1.0]]:
		var p: Node3D = arm_info[0]
		var s: float = arm_info[1]
		_add_cyl(p, Vector3(0.0, -0.1, 0.0), 0.065, 0.22, jersey_mat)
		_add_cyl(p, Vector3(0.0, -0.32, 0.0), 0.052, 0.24, skin_mat)
		var hand_size := Vector3(0.11, 0.13, 0.11) if is_goalkeeper else Vector3(0.08, 0.09, 0.08)
		_add_box(p, Vector3(0.0, -0.47, 0.0), hand_size, glove_mat)
		if is_goalkeeper:
			p.rotation_degrees = Vector3(-35.0, 0.0, s * -28.0)
		else:
			# Wall defenders shield torso slightly
			p.rotation_degrees = Vector3(-42.0, s * -22.0, s * 14.0)
		rig.add_child(p)

	# Neck & Head
	_add_cyl(rig, Vector3(0.0, 1.49, 0.0), 0.065, 0.1, skin_mat)
	_add_sphere(rig, Vector3(0.0, 1.66, 0.0), 0.145, skin_mat)
	_add_sphere(rig, Vector3(0.0, 1.71, -0.02), 0.148, hair_mat, Vector3(1.0, 0.82, 1.02))

	return rig

static func _mat(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

static func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	mi.position = pos
	parent.add_child(mi)

static func _add_cyl(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r * 0.9
	cyl.height = h
	cyl.material = mat
	mi.mesh = cyl
	mi.position = pos
	parent.add_child(mi)

static func _add_sphere(parent: Node3D, pos: Vector3, r: float, mat: Material, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = r
	sph.height = r * 2.0
	sph.material = mat
	mi.mesh = sph
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
