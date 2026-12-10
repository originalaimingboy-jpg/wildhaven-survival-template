extends Node

const ROOT := "user://wildhaven_saves"
const SAVE_VERSION := 1
const MAX_CHECKPOINTS := 5

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)

func world_dir(id: String) -> String:
	return "%s/%s" % [ROOT, id]

func _sanitize(n: String) -> String:
	var out := ""
	for c in n.strip_edges():
		if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "_" or c == "-":
			out += c
		elif c == " ":
			out += "_"
	if out == "":
		out = "World"
	return out

func list_worlds() -> Array:
	var res: Array = []
	var d := DirAccess.open(ROOT)
	if d == null:
		return res
	for sub in d.get_directories():
		var info = read_json("%s/%s/world_info.json" % [ROOT, sub])
		if info is Dictionary:
			info["id"] = sub
			res.append(info)
	res.sort_custom(func(a, b): return int(a.get("created", 0)) > int(b.get("created", 0)))
	return res

func create_world(display_name: String, seed_value: int, difficulty: String, settings: Dictionary = {}) -> String:
	var base := _sanitize(display_name)
	var id := base
	var n := 2
	while DirAccess.dir_exists_absolute(world_dir(id)):
		id = "%s_%d" % [base, n]
		n += 1
	var dir := world_dir(id)
	DirAccess.make_dir_recursive_absolute(dir + "/chunk_data")
	DirAccess.make_dir_recursive_absolute(dir + "/checkpoint")
	DirAccess.make_dir_recursive_absolute(dir + "/backup")
	var shown := display_name.strip_edges()
	if shown == "":
		shown = id
	var info := {
		"version": SAVE_VERSION, "name": shown, "seed": seed_value,
		"difficulty": difficulty, "settings": settings,
		"created": int(Time.get_unix_time_from_system()),
	}
	write_json_atomic(dir + "/world_info.json", info)
	return id

func delete_world(id: String) -> void:
	_remove_recursive(world_dir(id))

func _remove_recursive(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_remove_recursive(path + "/" + sub)
	DirAccess.remove_absolute(path)

func write_json_atomic(path: String, data: Variant) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed to open " + tmp)
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	if read_json_raw(tmp) == null:
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK

func read_json_raw(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var txt := f.get_as_text()
	f.close()
	return JSON.parse_string(txt)

func read_json(path: String) -> Variant:
	var v = read_json_raw(path)
	if v == null:
		v = read_json_raw(path + ".bak")
		if v != null:
			push_warning("Recovered from backup: " + path)
	return v

func save_chunk(world_id: String, key: String, data: Dictionary) -> void:
	write_json_atomic("%s/chunk_data/%s.json" % [world_dir(world_id), key], data)

func load_chunk(world_id: String, key: String) -> Dictionary:
	var v = read_json("%s/chunk_data/%s.json" % [world_dir(world_id), key])
	return v if v is Dictionary else {}

func save_state(world_id: String, state: Dictionary) -> bool:
	var dir := world_dir(world_id)
	var ok := true
	for k in ["world_clock", "player_data", "inventory", "discoveries"]:
		if state.has(k):
			ok = write_json_atomic("%s/%s.json" % [dir, k], state[k]) and ok
	return ok

func load_state(world_id: String) -> Dictionary:
	var dir := world_dir(world_id)
	var out := {}
	for k in ["world_clock", "player_data", "inventory", "discoveries"]:
		var v = read_json("%s/%s.json" % [dir, k])
		if v != null:
			out[k] = v
	return out

func write_checkpoint(world_id: String, state: Dictionary, year: int) -> void:
	var dir := world_dir(world_id) + "/checkpoint"
	DirAccess.make_dir_recursive_absolute(dir)
	var fname := "cp_year_%09d_%d.json" % [year, int(Time.get_unix_time_from_system())]
	if not write_json_atomic(dir + "/" + fname, state):
		return
	var d := DirAccess.open(dir)
	if d == null:
		return
	var files: Array = []
	for f in d.get_files():
		if f.begins_with("cp_") and f.ends_with(".json"):
			files.append(f)
	files.sort()
	while files.size() > MAX_CHECKPOINTS:
		d.remove(files[0])
		files.remove_at(0)

func latest_checkpoint(world_id: String) -> Dictionary:
	var dir := world_dir(world_id) + "/checkpoint"
	var d := DirAccess.open(dir)
	if d == null:
		return {}
	var files: Array = []
	for f in d.get_files():
		if f.begins_with("cp_") and f.ends_with(".json"):
			files.append(f)
	files.sort()
	files.reverse()
	for f in files:
		var v = read_json_raw(dir + "/" + f)
		if v is Dictionary:
			return v
	return {}
