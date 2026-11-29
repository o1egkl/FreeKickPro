class_name AssetLoader

static func load_first_scene(dir_path: String) -> Node3D:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return null
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var lower := fname.to_lower()
			if lower.ends_with(".glb") or lower.ends_with(".gltf") or lower.ends_with(".fbx") or lower.ends_with(".tscn"):
				var res := load(dir_path.path_join(fname))
				if res is PackedScene:
					var inst := (res as PackedScene).instantiate()
					if inst is Node3D:
						dir.list_dir_end()
						return inst
		fname = dir.get_next()
	dir.list_dir_end()
	return null

static func load_first_texture(dir_path: String) -> Texture2D:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return null
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var lower := fname.to_lower()
			if lower.ends_with(".hdr") or lower.ends_with(".exr") or lower.ends_with(".png") or lower.ends_with(".jpg") or lower.ends_with(".jpeg"):
				var res := load(dir_path.path_join(fname))
				if res is Texture2D:
					dir.list_dir_end()
					return res
		fname = dir.get_next()
	dir.list_dir_end()
	return null

static func normalize_ball_scene(root_node: Node3D, target_radius: float = 0.14) -> Node3D:
	# Poly Haven football_1k.gltf bundles both deflated and inflated meshes side by side.
	var inflated := root_node.find_child("*inflated*", true, false)
	var deflated := root_node.find_child("*deflated*", true, false)
	if deflated != null:
		deflated.visible = false
		deflated.queue_free()
	var target_node: Node3D = inflated if inflated is Node3D else root_node
	if target_node != root_node and target_node.get_parent() != null:
		target_node.get_parent().remove_child(target_node)
		root_node.queue_free()
	target_node.owner = null
	target_node.position = Vector3.ZERO
	var max_extent: float = _compute_max_half_extent(target_node)
	if max_extent > 0.001:
		var s: float = target_radius / max_extent
		target_node.scale = Vector3.ONE * s
	return target_node

static func _compute_max_half_extent(node: Node) -> float:
	var max_r: float = 0.0
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var aabb: AABB = (node as MeshInstance3D).mesh.get_aabb()
		var half: Vector3 = aabb.size * 0.5
		max_r = maxf(max_r, maxf(half.x, maxf(half.y, half.z)))
	for child in node.get_children():
		max_r = maxf(max_r, _compute_max_half_extent(child))
	return max_r
