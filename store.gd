extends RefCounted
## Guardado de récords y ajustes en user:// (formato ConfigFile).

const DEFAULT_PATH := "user://serpiente.cfg"


static func default_data() -> Dictionary:
	return {"best": {"clasico": 0, "sinparedes": 0, "contrarreloj": 0}, "sound": true, "vibration": true}


static func load_data(path: String = DEFAULT_PATH) -> Dictionary:
	var data := default_data()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return data
	for id in data.best.keys():
		data.best[id] = maxi(0, int(cfg.get_value("best", id, 0)))
	data.sound = bool(cfg.get_value("settings", "sound", true))
	data.vibration = bool(cfg.get_value("settings", "vibration", true))
	return data


static func save_data(data: Dictionary, path: String = DEFAULT_PATH) -> bool:
	var cfg := ConfigFile.new()
	for id in data.best.keys():
		cfg.set_value("best", id, int(data.best[id]))
	cfg.set_value("settings", "sound", bool(data.sound))
	cfg.set_value("settings", "vibration", bool(data.vibration))
	return cfg.save(path) == OK
