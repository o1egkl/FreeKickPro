extends RefCounted

const PATH := "user://settings.cfg"

static func read(key: String, fallback: Variant) -> Variant:
	var config := ConfigFile.new()
	config.load(PATH)
	return config.get_value("game", key, fallback)

static func write(key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value("game", key, value)
	var error := config.save(PATH)
	if error != OK:
		push_warning("Could not save %s: %s" % [key, error_string(error)])
