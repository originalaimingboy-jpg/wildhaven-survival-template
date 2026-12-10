class_name SurvivalWorld
extends Node3D

@export var animal_scene: PackedScene
@export var vehicle_scene: PackedScene
@export var workbench_scene: PackedScene
@export var campfire_scene: PackedScene
@export var cabin_scene: PackedScene
@export var starter_camp_scene: PackedScene
@export var autosave_seconds := 90.0
@export var cloud_height := 165.0

var gen: TerrainGen
var chunks: Dictionary = {}
var view_chunks := 3
var weather := "clear"
var save_busy := false

var _audio_t := 0.0
var _chunk_timer := 0.0
var _autosave_timer := 0.0
var _build_queue: Array = []
var _last_center := Vector2i(1 << 30, 1 << 30)
var _weather_slot := -1
var _last_checkpoint_year := -1
var _fresh_world := false

@onready var player = $Player
@onready var hud = $HUD
@onready var chunks_root: Node3D = $Chunks
@onready var env: Environment = $WorldEnvironment.environment
@onready var sun: DirectionalLight3D = $Sun
@onready var moon: DirectionalLight3D = $Moon
@onready var water: MeshInstance3D = $Water
@onready var water_mat: ShaderMaterial = $Water.material_override
@onready var clouds: MeshInstance3D = $Clouds
@onready var cloud_mat: ShaderMaterial = $Clouds.material_override
@onready var rain: GPUParticles3D = $Player/Atmosphere/Rain
@onready var stars_node: MultiMeshInstance3D = $Player/Atmosphere/Stars
@onready var motes: GPUParticles3D = $Player/Atmosphere/Motes
@onready var fireflies: GPUParticles3D = $Player/Atmosphere/Fireflies
@onready var stars_mat: StandardMaterial3D = stars_node.multimesh.mesh.surface_get_material(0)


func _ready() -> void:
	var default_view := 2 if Game.is_touch_device() else 3
	view_chunks = int(Game.settings.get("view_chunks", default_view))
	gen = TerrainGen.new(int(Game.world_info.get("seed", 1)))
	player.world = self
	hud.world = self
	_place_player()
	Clock.decade_reached.connect(_on_decade)
	Clock.running = true
	_last_checkpoint_year = Clock.year() - (Clock.year() % 10)
	_fresh_world = Game.discoveries.is_empty()
	_update_chunks(true)
	_finish_spawn()
	if Game.discoveries.is_empty():
		Game.add_discovery("intro", "You are alone. Where did everyone go?")


func _place_player() -> void:
	var pd: Dictionary = Saves.load_state(Game.world_id).get("player_data", {})
	var start := Vector3.ZERO
	if pd.has("pos"):
		start = Vector3(pd["pos"][0], pd["pos"][1] + 1.0, pd["pos"][2])
		player.rotation.y = float(pd.get("yaw", 0.0))
	else:
		start = _find_spawn()
	player.global_position = start
	player.set_physics_process(false)


func _finish_spawn() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	_ensure_player_position()
	player.set_physics_process(true)
	_last_center = Vector2i(1 << 30, 1 << 30)
	_update_chunks(false)
	if _fresh_world:
		_fresh_world = false
		await get_tree().create_timer(2.0).timeout
		_place_starter_camp()


func _place_starter_camp() -> void:
	var base: Vector3 = player.global_position
	var fwd := Vector3.FORWARD
	var best_h := -1000.0
	for i in range(8):
		var a := i * TAU / 8.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var q := base + d * 3.0
		var hh := gen.height(q.x, q.z)
		if hh > best_h:
			best_h = hh
			fwd = d
	var right := fwd.cross(Vector3.UP).normalized()
	var spots := [
		["campfire", base + fwd * 2.3, 0.0],
		["workbench", base + right * 2.3 + fwd * 1.6, 0.6],
	]
	for sp in spots:
		var p: Vector3 = sp[1]
		p.y = gen.height(p.x, p.z)
		var ck := _chunk_of(p)
		if not chunks.has(ck):
			_load_chunk(ck)
		if _blocked_at(p + Vector3(0, 0.6, 0)):
			continue
		place_structure(sp[0], p, float(sp[2]))
	var ch := chunk_at(base)
	if ch == null or starter_camp_scene == null:
		return
	var camp := starter_camp_scene.instantiate() as Node3D
	ch.add_child(camp)
	camp.global_position = base
	camp.look_at(base + fwd, Vector3.UP)
	for prop in camp.get_children():
		if prop is Node3D:
			var pp: Vector3 = prop.global_position
			pp.y = gen.height(pp.x, pp.z) + float(prop.get_meta("ground_offset", 0.0))
			prop.global_position = pp


func _find_spawn() -> Vector3:
	for r in range(0, 1200, 12):
		var steps := 1 if r == 0 else 16
		for a in range(steps):
			var ang := a * TAU / steps
			var x := cos(ang) * r
			var z := sin(ang) * r
			var h := gen.height(x, z)
			if h < 3.0 or h > 26.0:
				continue
			var b := gen.biome(x, z, h)
			if b == "ocean" or b == "swamp":
				continue
			var ok := true
			for k in range(8):
				var aa := k * TAU / 8.0
				var hh := gen.height(x + cos(aa) * 9.0, z + sin(aa) * 9.0)
				if hh < 1.5 or absf(hh - h) > 3.5:
					ok = false
					break
			if ok:
				return Vector3(x, h + 0.4, z)
	var oh := gen.height(0.0, 0.0)
	return Vector3(0.0, maxf(oh, 2.0) + 0.4, 0.0)


func _blocked_at(pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.45
	q.shape = sph
	q.transform = Transform3D(Basis(), pos)
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	return not space.intersect_shape(q, 1).is_empty()


func _search_clear_spot(from: Vector3) -> Vector3:
	for ring in range(0, 17):
		var steps := 1 if ring == 0 else 12
		for a in range(steps):
			var ang := a * TAU / steps
			var x := from.x + cos(ang) * ring * 2.0
			var z := from.z + sin(ang) * ring * 2.0
			var h := gen.height(x, z)
			if h < 1.2 or gen.biome(x, z, h) == "ocean":
				continue
			if chunk_at(Vector3(x, h, z)) == null:
				continue
			if _blocked_at(Vector3(x, h + 1.0, z)) or _blocked_at(Vector3(x, h + 1.9, z)):
				continue
			return Vector3(x, h + 0.4, z)
	return _find_spawn()


func respawn_point() -> Vector3:
	return _search_clear_spot(player.global_position)


func _ensure_player_position() -> void:
	var p: Vector3 = player.global_position
	var h: float = gen.height(p.x, p.z)
	var bad := h < 1.2
	if not bad:
		bad = _blocked_at(Vector3(p.x, h + 1.0, p.z)) or _blocked_at(Vector3(p.x, h + 1.9, p.z))
	if bad:
		player.global_position = _search_clear_spot(p)
		player.velocity = Vector3.ZERO
		player._vel_y = 0.0
		Game.say("Spawn point cleared")
		return
	if p.y < h - 1.0 or p.y > h + 8.0:
		player.global_position = Vector3(p.x, h + 0.4, p.z)
		player.velocity = Vector3.ZERO
		player._vel_y = 0.0


func _process(delta: float) -> void:
	var pp: Vector3 = player.global_position
	water.global_position = Vector3(pp.x, TerrainGen.WATER_LEVEL, pp.z)
	clouds.global_position = Vector3(pp.x, cloud_height, pp.z)
	_chunk_timer += delta
	if _chunk_timer > 0.25:
		_chunk_timer = 0.0
		_update_chunks(false)
	_process_build_queue()
	_update_sky()
	_update_weather()
	_audio_t += delta
	if _audio_t > 0.4:
		_audio_t = 0.0
		var b: String = gen.biome(pp.x, pp.z, pp.y)
		var fire: bool = nearby_stations(pp).has("campfire")
		var ocean: bool = b == "ocean" or b == "beach"
		Audio.set_environment(weather, Clock.is_night(), b, fire, ocean)
		if weather == "storm" and randf() < 0.12:
			Audio.thunder()
		if fire and randf() < 0.5:
			var st: Node = get_tree().get_first_node_in_group("station_campfire")
			if st is Node3D:
				FX.embers(self, (st as Node3D).global_position + Vector3(0, 0.8, 0))
	if Clock.running:
		_autosave_timer += delta
		if _autosave_timer > autosave_seconds:
			_autosave_timer = 0.0
			save_world(false)


func _chunk_of(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / TerrainGen.CHUNK_SIZE)), int(floor(p.z / TerrainGen.CHUNK_SIZE)))


func _update_chunks(immediate: bool) -> void:
	var c := _chunk_of(player.global_position)
	if c == _last_center and not immediate:
		return
	_last_center = c
	var wanted := {}
	for dx in range(-view_chunks, view_chunks + 1):
		for dz in range(-view_chunks, view_chunks + 1):
			if dx * dx + dz * dz <= view_chunks * view_chunks + 1:
				wanted[Vector2i(c.x + dx, c.y + dz)] = true
	for k in chunks.keys():
		if not wanted.has(k):
			_unload_chunk(k)
	_build_queue.clear()
	for k in wanted:
		if not chunks.has(k):
			_build_queue.append(k)
	_build_queue.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	if immediate:
		_build_queue.erase(c)
		if not chunks.has(c):
			_load_chunk(c)


func _process_build_queue() -> void:
	var t0 := Time.get_ticks_usec()
	while not _build_queue.is_empty() and Time.get_ticks_usec() - t0 < 8000:
		var k: Vector2i = _build_queue.pop_front()
		if not chunks.has(k):
			_load_chunk(k)


func _load_chunk(k: Vector2i) -> void:
	var ch := Chunk.new()
	ch.name = "Chunk_%d_%d" % [k.x, k.y]
	ch.build_ref = self
	var saved := Saves.load_chunk(Game.world_id, ch_key(k))
	chunks_root.add_child(ch)
	ch.setup(k.x, k.y, gen, saved)
	chunks[k] = ch


func ch_key(k: Vector2i) -> String:
	return "%d_%d" % [k.x, k.y]


func _unload_chunk(k: Vector2i) -> void:
	var ch: Chunk = chunks[k]
	if is_instance_valid(ch):
		if ch.dirty:
			Saves.save_chunk(Game.world_id, ch.key(), ch.export_mods())
			ch.dirty = false
		ch.queue_free()
	chunks.erase(k)


func chunk_at(p: Vector3) -> Chunk:
	return chunks.get(_chunk_of(p))


func spawn_animal(ch: Chunk, id: String, species: String, pos: Vector3) -> void:
	var a = animal_scene.instantiate()
	a.species = species
	a.animal_id = id
	a.chunk_ref = ch
	a.world = self
	ch.add_child(a)
	a.global_position = pos


func spawn_vehicle(ch: Chunk, vid: String, model: String, mode: String, gpos: Vector3, yaw: float, state: Dictionary) -> Node:
	var v = vehicle_scene.instantiate()
	v.vid = vid
	v.model_name = model
	v.mode = mode
	v.origin_chunk_key = ch.key()
	v.world = self
	if state.has("fuel"):
		v.fuel = float(state["fuel"])
		v.condition = float(state.get("cond", 100.0))
	ch.add_child(v)
	v.global_position = gpos
	v.rotation.y = yaw
	return v


func _structure_scene(type: String) -> PackedScene:
	match type:
		"workbench": return workbench_scene
		"campfire": return campfire_scene
		"cabin": return cabin_scene
	return null


func make_structure(ch: Chunk, type: String, gpos: Vector3, yaw: float, built_at: float) -> void:
	var scene := _structure_scene(type)
	if scene == null:
		return
	var s := scene.instantiate() as Node3D
	ch.add_child(s)
	s.global_position = gpos
	s.rotation.y = yaw
	var age_years := maxf((Clock.age_seconds - built_at) / Clock.SECONDS_PER_YEAR, 0.0)
	var decay := clampf(age_years / 120.0, 0.0, 1.0)
	if decay > 0.01:
		_weather_structure(s, decay)
	if decay > 0.8:
		s.scale = Vector3(1, 1.0 - (decay - 0.8), 1)


func _weather_structure(root: Node, decay: float) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		if m == null or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			continue
		var aged := m.duplicate() as StandardMaterial3D
		aged.albedo_color = m.albedo_color.lerp(Color(0.23, 0.23, 0.21), decay)
		mi.material_override = aged


func place_structure(type: String, gpos: Vector3, yaw: float) -> void:
	var ch := chunk_at(gpos)
	if ch == null:
		return
	ch.add_built(type, gpos, yaw)
	make_structure(ch, type, gpos, yaw, Clock.age_seconds)


func nearby_stations(p: Vector3) -> Array:
	var out: Array = []
	for t in ["workbench", "campfire"]:
		for n in get_tree().get_nodes_in_group("station_" + t):
			if n is Node3D and (n as Node3D).global_position.distance_to(p) < 6.0:
				out.append(t)
				break
	return out


func _update_sky() -> void:
	var f := Clock.day_fraction()
	var sun_angle := (f - 0.25) * TAU
	sun.rotation = Vector3(-sun_angle, 0.6, 0.0)
	var h := sin((f - 0.25) * TAU)
	var day := clampf(h * 1.7 + 0.38, 0.0, 1.0)
	var dusk := clampf(1.0 - absf(h) * 3.2, 0.0, 1.0)
	sun.light_color = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.55, 0.26), dusk)
	sun.light_energy = lerpf(0.0, 1.25, day) * (0.5 if weather != "clear" else 1.0)
	sun.visible = day > 0.01
	moon.rotation = Vector3(-(sun_angle + PI), 0.6, 0.0)
	moon.light_energy = (1.0 - day) * 0.32
	moon.visible = day < 0.6
	env.ambient_light_energy = lerpf(0.055, 0.62, day)
	env.ambient_light_color = Color(0.34, 0.42, 0.62).lerp(Color(0.66, 0.72, 0.84), day)
	water_mat.set_shader_parameter("daylight", clampf(day * 1.15 + 0.02, 0.0, 1.0))
	env.glow_intensity = lerpf(0.30, 0.60, day)
	var psm := env.sky.sky_material as ProceduralSkyMaterial
	var top_day := Color(0.24, 0.45, 0.76)
	var hor_day := Color(0.60, 0.72, 0.84)
	if weather != "clear":
		top_day = Color(0.38, 0.42, 0.48)
		hor_day = Color(0.50, 0.54, 0.58)
	top_day = top_day.lerp(Color(0.42, 0.28, 0.36), dusk * 0.55)
	hor_day = hor_day.lerp(Color(0.95, 0.55, 0.30), dusk * 0.8)
	psm.sky_top_color = Color(0.01, 0.02, 0.05).lerp(top_day, day)
	psm.sky_horizon_color = Color(0.03, 0.04, 0.08).lerp(hor_day, day)
	psm.ground_horizon_color = psm.sky_horizon_color
	psm.ground_bottom_color = psm.sky_horizon_color.darkened(0.35)
	env.fog_light_color = psm.sky_horizon_color
	env.fog_density = 0.004 + (0.006 if weather != "clear" else 0.0)
	var ct := Color(0.72, 0.76, 0.82).lerp(Color(1.0, 0.86, 0.70), dusk)
	ct = ct.lerp(Color(0.35, 0.37, 0.42), 1.0 - day)
	if weather != "clear":
		ct = ct.darkened(0.22)
	cloud_mat.set_shader_parameter("tint", Vector3(ct.r, ct.g, ct.b))
	cloud_mat.set_shader_parameter("coverage", 0.30 if weather == "clear" else 0.18)
	stars_mat.albedo_color = Color(1.0, 1.0, 1.0, clampf(1.0 - day * 1.4, 0.0, 0.9))
	stars_node.visible = day < 0.55
	motes.visible = day > 0.35
	fireflies.visible = day < 0.25


func _update_weather() -> void:
	var slot := int(floor(Clock.age_seconds / 150.0))
	if slot != _weather_slot:
		_weather_slot = slot
		var r := float(hash([gen.seed_value, slot, 3]) % 1000) / 1000.0
		var pp: Vector3 = player.global_position
		var cold: bool = Clock.season_index() == 3 or gen.temperature(pp.x, pp.z, pp.y) < -0.3
		if r < 0.55:
			weather = "clear"
		elif r < 0.75:
			weather = "cloudy"
		elif r < 0.95:
			weather = "snow" if cold else "rain"
		else:
			weather = "snow" if cold else "storm"
	rain.emitting = weather == "rain" or weather == "storm" or weather == "snow"


func _on_decade(year: int) -> void:
	if year == _last_checkpoint_year:
		return
	_last_checkpoint_year = year
	save_world(true)


func _save_dirty_chunks() -> void:
	for k in chunks:
		var ch: Chunk = chunks[k]
		if ch.dirty:
			Saves.save_chunk(Game.world_id, ch.key(), ch.export_mods())
			ch.dirty = false


func save_world(checkpoint: bool) -> void:
	_save_dirty_chunks()
	if player.driving != null:
		record_vehicle_state(player.driving)
		_save_dirty_chunks()
	var st := Game.collect_state(player.global_position, player.rotation.y)
	Saves.save_state(Game.world_id, st)
	if checkpoint:
		Saves.write_checkpoint(Game.world_id, st, Clock.year())
	Game.last_save_text = "Saved (year %d)" % Clock.year()
	hud.show_save_indicator(checkpoint)


func quit_to_menu() -> void:
	save_world(true)
	Clock.running = false
	for k in chunks.keys():
		_unload_chunk(k)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		save_world(false)


func record_vehicle_state(v) -> void:
	var nc := chunk_at(v.global_position)
	if nc == null:
		return
	if v.rec_chunk != null and is_instance_valid(v.rec_chunk) and v.rec_chunk != nc:
		v.rec_chunk.forget_vehicle(v.vid, false)
	nc.record_vehicle(v.vid, v.model_name, v.mode, v.global_position, v.rotation.y, v.fuel, v.condition, false)
	v.rec_chunk = nc


func park_vehicle(v) -> void:
	record_vehicle_state(v)
	var nc := chunk_at(v.global_position)
	if nc != null:
		var gt: Transform3D = v.global_transform
		v.get_parent().remove_child(v)
		nc.add_child(v)
		v.global_transform = gt
		nc.vehicle_nodes[v.vid] = v
	hud.set_vehicle_text("")
