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
