class_name AssetLoader

static func _list_resource_files(dir_path: String) -> PackedStringArray:
	var seen := {}
	var out := PackedStringArray()
	if ResourceLoader.has_method("list_directory"):
		for fname in ResourceLoader.list_directory(dir_path):
			var clean := _strip_export_suffix(fname)
			if not seen.has(clean):
				seen[clean] = true
				out.append(clean)
	var dir := DirAccess.open(dir_path)
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir():
				var clean := _strip_export_suffix(fname)
				if not seen.has(clean):
					seen[clean] = true
					out.append(clean)
			fname = dir.get_next()
		dir.list_dir_end()
	return out

static func _strip_export_suffix(fname: String) -> String:
	if fname.ends_with(".import"):
		return fname.trim_suffix(".import")
	if fname.ends_with(".remap"):
		return fname.trim_suffix(".remap")
	return fname

static func load_first_scene(dir_path: String) -> Node3D:
	for fname in _list_resource_files(dir_path):
		var lower := fname.to_lower()
		if lower.ends_with(".glb") or lower.ends_with(".gltf") or lower.ends_with(".fbx") or lower.ends_with(".tscn"):
			var full := dir_path.path_join(fname)
			if ResourceLoader.exists(full):
				var res := load(full)
				if res is PackedScene:
					var inst := (res as PackedScene).instantiate()
					if inst is Node3D:
						return inst
	return null

static func load_first_texture(dir_path: String) -> Texture2D:
	for fname in _list_resource_files(dir_path):
		var lower := fname.to_lower()
		if lower.ends_with(".hdr") or lower.ends_with(".exr") or lower.ends_with(".png") or lower.ends_with(".jpg") or lower.ends_with(".jpeg"):
			var full := dir_path.path_join(fname)
			if ResourceLoader.exists(full):
				var res := load(full)
				if res is Texture2D:
					return res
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
