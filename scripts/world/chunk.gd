class_name Chunk
extends Node3D

signal harvested(chunk: Chunk)

const NATURE := "res://assets/nature/"
const BUILD := "res://assets/buildings/"
const VEH := "res://assets/vehicles/"
const BOAT := "res://assets/boats/"


const TABLE := {
	"forest": [[NATURE, "CommonTree_", 5, "tree", 7, 1.0], [NATURE, "PineTree_", 5, "tree", 4, 1.0], [NATURE, "BirchTree_", 5, "tree", 3, 1.0], [NATURE, "Bush_", 2, "bush", 3, 1.0], [NATURE, "BushBerries_", 2, "berry", 2, 1.0], [NATURE, "Rock_", 7, "rock", 2, 1.0], [NATURE, "WoodLog", 0, "log", 1, 1.0], [NATURE, "Plant_", 5, "plant", 3, 1.0], [NATURE, "TreeStump", 0, "log", 1, 1.0]],
	"plains": [[NATURE, "CommonTree_", 5, "tree", 1, 1.0], [NATURE, "Bush_", 2, "bush", 2, 1.0], [NATURE, "BushBerries_", 2, "berry", 1, 1.0], [NATURE, "Rock_", 7, "rock", 1, 1.0], [NATURE, "Grass", 0, "plant", 6, 1.3], [NATURE, "Flowers", 0, "plant", 3, 1.0], [NATURE, "Wheat", 0, "plant", 2, 1.0]],
	"desert": [[NATURE, "Cactus_", 5, "cactus", 4, 1.0], [NATURE, "CactusFlower_", 1, "cactus", 1, 1.0], [NATURE, "Rock_Moss_", 7, "rock", 4, 1.6], [NATURE, "Rock_", 7, "rock", 1, 1.0]],
	"swamp": [[NATURE, "Willow_", 5, "tree", 5, 1.0], [NATURE, "Willow_Dead_", 5, "tree", 2, 1.0], [NATURE, "Bush_", 2, "bush", 3, 1.0], [NATURE, "Rock_Moss_", 7, "rock", 2, 1.0], [NATURE, "Plant_", 5, "plant", 3, 1.0], [NATURE, "WoodLog_Moss", 0, "log", 1, 1.0]],
	"snow": [[NATURE, "PineTree_Snow_", 5, "tree", 5, 1.0], [NATURE, "CommonTree_Dead_Snow_", 5, "tree", 2, 1.0], [NATURE, "Rock_Snow_", 7, "rock", 4, 1.0], [NATURE, "Bush_Snow_", 2, "bush", 1, 1.0]],
	"mountain": [[NATURE, "Rock_", 7, "rock", 6, 1.8], [NATURE, "Rock_Snow_", 7, "rock", 3, 1.5], [NATURE, "PineTree_", 5, "tree", 2, 1.0]],
	"beach": [[NATURE, "PalmTree_", 4, "tree", 2, 1.0], [NATURE, "Rock_", 7, "rock", 1, 0.8], [NATURE, "Plant_", 5, "plant", 1, 1.0]],
}
const DENSITY := {"forest": 70, "plains": 26, "desert": 22, "swamp": 50, "snow": 34, "mountain": 28, "beach": 8, "ocean": 0}

const HOUSES := ["house_type01", "house_type02", "house_type03", "house_type04", "house_type05", "house_type06", "house_type07", "house_type08", "house_type09", "house_type10", "house_type11"]
const CARS := ["sedan", "hatchback-sports", "suv", "truck", "van", "delivery", "taxi", "ambulance", "police"]
const BOATS := ["boat-row-small", "boat-fishing-small", "boat-speed-a"]

static var _mesh_cache: Dictionary = {}
static var _scene_cache: Dictionary = {}
static var _terrain_mat: StandardMaterial3D
static var _blade_mesh: ArrayMesh
static var _grass_mat: StandardMaterial3D

var cx: int
var cz: int
var gen: TerrainGen
var world_seed: int
var mods: Dictionary = {"removed": [], "built": [], "vehicles": {}, "last_sim": 0.0}
var dirty := false
var main_biome := "plains"
var vehicle_nodes: Dictionary = {}
var object_nodes: Dictionary = {}
var build_ref

func key() -> String:
	return "%d_%d" % [cx, cz]

static func get_mesh(path: String) -> Mesh:
	if _mesh_cache.has(path):
		return _mesh_cache[path]
	var m: Mesh = null
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is Mesh:
			m = r
			_fix_obj_colors(m)
	_mesh_cache[path] = m
	return m

static func _fix_obj_colors(m: Mesh) -> void:
	for i in range(m.get_surface_count()):
		var mat = m.surface_get_material(i)
		if mat is StandardMaterial3D:
			var sm: StandardMaterial3D = mat
			if sm.has_meta("srgb_fixed") or sm.albedo_texture != null:
				continue
			sm.set_meta("srgb_fixed", true)
			var c := sm.albedo_color
			sm.albedo_color = Color(pow(c.r, 1.0 / 2.2), pow(c.g, 1.0 / 2.2), pow(c.b, 1.0 / 2.2), c.a)
			sm.roughness = 0.95
			sm.metallic = 0.0

static func get_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path]
	var s: PackedScene = null
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is PackedScene:
			s = r
	_scene_cache[path] = s
	return s

func setup(p_cx: int, p_cz: int, p_gen: TerrainGen, saved: Dictionary) -> void:
	cx = p_cx
	cz = p_cz
	gen = p_gen
	world_seed = gen.seed_value
	name = "Chunk_" + key()
	position = Vector3(cx * TerrainGen.CHUNK_SIZE, 0, cz * TerrainGen.CHUNK_SIZE)
	if saved.size() > 0:
		for k in saved:
			mods[k] = saved[k]
	_build_terrain()
	_populate()
	_restore_built()
	_restore_vehicles()

func _build_terrain() -> void:
	var size := TerrainGen.CHUNK_SIZE
	var res := TerrainGen.RES
	var cell := size / res
	var x0 := cx * size
	var z0 := cz * size
	var hs := PackedFloat32Array()
	hs.resize((res + 1) * (res + 1))
	var colors := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array = []
	var cols: Array = []
	var counts := {}
	for j in range(res + 1):
		for i in range(res + 1):
			var wx := x0 + i * cell
			var wz := z0 + j * cell
			var h := gen.height(wx, wz)
			hs[j * (res + 1) + i] = h
			var b := gen.biome(wx, wz, h)
			counts[b] = int(counts.get(b, 0)) + 1
			var c := gen.biome_color(b)
			var v := gen.n_hill.get_noise_2d(wx * 3.1, wz * 3.1) * 0.055
			v += gen.n_moist.get_noise_2d(wx * 0.6, wz * 0.6) * 0.055
			c = Color(clampf(c.r + v, 0, 1), clampf(c.g + v * 0.9, 0, 1), clampf(c.b + v * 0.7, 0, 1))
			if h > 30.0 and b != "snow":
				c = c.lerp(Color(0.45, 0.44, 0.42), clampf((h - 30.0) / 20.0, 0.0, 0.8))
			verts.append(Vector3(i * cell, h, j * cell))
			cols.append(c)
	var best := 0
	for b in counts:
		if counts[b] > best:
			best = counts[b]
			main_biome = b
	for j in range(res):
		for i in range(res):
			var a := j * (res + 1) + i
			var b2 := a + 1
			var c2 := a + res + 1
			var d := c2 + 1
			for idx in [a, b2, c2, b2, d, c2]:
				st.set_color(cols[idx])
				st.add_vertex(verts[idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	if _terrain_mat == null:
		_terrain_mat = StandardMaterial3D.new()
		_terrain_mat.vertex_color_use_as_albedo = true
		_terrain_mat.roughness = 1.0
	mi.material_override = _terrain_mat
	mi.name = "TerrainMesh"
	add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := mi.mesh.create_trimesh_shape()
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

func _populate() -> void:
	var size := TerrainGen.CHUNK_SIZE
	var rng := RandomNumberGenerator.new()
	rng.seed = TerrainGen.chunk_seed(world_seed, cx, cz)
	var removed: Array = mods["removed"]
	var age := Clock.age_years_float()
	var attempts := int(DENSITY.get(main_biome, 20))
	attempts = int(attempts * (1.0 + minf(age / 400.0, 0.6)))
	for n in range(attempts + 8):
		var lx := rng.randf() * size
		var lz := rng.randf() * size
		var r1 := rng.randf()
		var r2 := rng.randf()
		var r3 := rng.randf()
		var id := "o%d" % n
		if removed.has(id):
			continue
		var wx := cx * size + lx
		var wz := cz * size + lz
		var h := gen.height(wx, wz)
		var b := gen.biome(wx, wz, h)
		if h < 0.4 or not TABLE.has(b):
			continue
		if n >= attempts:
			continue
		_spawn_nature(id, TABLE[b], r1, r2, r3, Vector3(lx, h, lz))
	_add_ground_cover(rng)
	_populate_settlements(rng)
	_populate_wildlife(rng)
	_populate_water_vehicles(rng)

func _add_ground_cover(rng: RandomNumberGenerator) -> void:
	var count := 0
	match main_biome:
		"forest": count = 2000
		"plains": count = 1900
		"swamp": count = 1300
		"desert": count = 300
		"snow": count = 260
		"beach": count = 0
		_: return
	if _blade_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(3):
			var ang := float(k) * TAU / 3.0 + 0.4
			var ca := cos(ang)
			var sa := sin(ang)
			var px := ca * 0.055
			var pz := sa * 0.055
			var lx := ca * 0.09
			var lz := sa * 0.09
			st.set_normal(Vector3(0, 0.3, 1))
			st.add_vertex(Vector3(px - sa * 0.045, 0, pz + ca * 0.045))
			st.add_vertex(Vector3(px + sa * 0.045, 0, pz - ca * 0.045))
			st.add_vertex(Vector3(px + lx - sa * 0.012, 0.24, pz + lz + ca * 0.012))
			st.add_vertex(Vector3(px + sa * 0.045, 0, pz - ca * 0.045))
			st.add_vertex(Vector3(px + lx + sa * 0.012, 0.24, pz + lz - ca * 0.012))
			st.add_vertex(Vector3(px + lx - sa * 0.012, 0.24, pz + lz + ca * 0.012))
		_blade_mesh = st.commit()
		_grass_mat = StandardMaterial3D.new()
		_grass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_grass_mat.vertex_color_use_as_albedo = true
		_grass_mat.roughness = 0.92
		_grass_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _blade_mesh
	mm.instance_count = count
	var size := TerrainGen.CHUNK_SIZE
	for i in range(count):
		var lx := rng.randf() * size
		var lz := rng.randf() * size
		var h := gen.height(cx * size + lx, cz * size + lz)
		if h < 0.5:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(lx, -999.0, lz)))
			continue
		var yaw := rng.randf() * TAU
		var sc := rng.randf_range(0.45, 0.85)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc * rng.randf_range(0.70, 1.15), sc))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(lx, h, lz)))
		var c := gen.biome_color(main_biome)
		c = Color(c.r * 0.85, c.g * 1.12 + 0.05, c.b * 0.80)
		c = c.lightened(rng.randf_range(0.02, 0.22))
		if main_biome == "desert":
			c = Color(0.62, 0.56, 0.32).lightened(rng.randf_range(-0.06, 0.14))
		elif main_biome == "snow":
			c = Color(0.74, 0.80, 0.82).lightened(rng.randf_range(-0.05, 0.08))
		mm.set_instance_color(i, c)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _grass_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.name = "GroundCover"
	add_child(mmi)

func _pick(entries: Array, r: float) -> Array:
	var total := 0
	for e in entries:
		total += int(e[4])
	var t := r * total
	for e in entries:
		t -= int(e[4])
		if t <= 0.0:
			return e
	return entries[0]

func _spawn_nature(id: String, entries: Array, r1: float, r2: float, r3: float, pos: Vector3) -> void:
	var e := _pick(entries, r1)
	var path: String = e[0] + e[1]
	if int(e[2]) > 0:
		path += "%d" % (1 + int(r2 * int(e[2])) % int(e[2]))
	path += ".obj"
	var mesh := get_mesh(path)
	if mesh == null:
		return
	var kind: String = e[3]
	var sc: float = float(e[5]) * (0.8 + r3 * 0.5)
	if kind == "plant" or kind == "berry":
		sc *= 0.5
	var node: Node3D
	if kind == "plant":
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		node = mi
	else:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var aabb := mesh.get_aabb()
		var cyl := CylinderShape3D.new()
		var rad := maxf(minf(aabb.size.x, aabb.size.z) * 0.25, 0.25)
		if kind == "tree":
			rad = 0.35
		cyl.radius = rad
		cyl.height = maxf(aabb.size.y, 0.8)
		cs.shape = cyl
		cs.position.y = cyl.height * 0.5
		body.add_child(cs)
		body.set_meta("kind", kind)
		body.set_meta("id", id)
		body.set_meta("chunk", key())
		node = body
	node.scale = Vector3.ONE * sc
	node.rotation.y = r2 * TAU
	node.position = pos
	add_child(node)
	object_nodes[id] = node

func _populate_settlements(rng: RandomNumberGenerator) -> void:
	var size := TerrainGen.CHUNK_SIZE
	var cell := Vector2i(int(floor((cx * size + size * 0.5) / 128.0)), int(floor((cz * size + size * 0.5) / 128.0)))
	var kind := gen.settlement_kind(cell)
	if kind < 0:
		return
	var srng := RandomNumberGenerator.new()
	srng.seed = hash([world_seed, cell.x, cell.y, 9])
	var center := Vector2((cell.x + 0.5) * 128.0, (cell.y + 0.5) * 128.0)
	var count := 8 if kind == 1 else 18
	var spacing := 22.0
	var age := Clock.age_years_float()
	for n in range(count):
		var ang := srng.randf() * TAU
		var rad := sqrt(srng.randf()) * (30.0 if kind == 1 else 52.0)
		var wx := center.x + cos(ang) * rad
		var wz := center.y + sin(ang) * rad
		wx = round(wx / spacing) * spacing
		wz = round(wz / spacing) * spacing
		var hs := srng.randi() % HOUSES.size()
		var yaw := float(srng.randi() % 4) * PI * 0.5
		var cr := srng.randf()
		var carr := srng.randf()
		var lx := wx - cx * size
		var lz := wz - cz * size
		if lx < 0.0 or lx >= size or lz < 0.0 or lz >= size:
			continue
		var id := "h%d_%d_%d" % [cell.x, cell.y, n]
		if mods["removed"].has(id):
			continue
		var h := gen.height(wx, wz)
		if h < 1.0:
			continue
		var scene := get_scene(BUILD + HOUSES[hs] + ".glb")
		if scene == null:
			continue
		var node := scene.instantiate() as Node3D
		node.position = Vector3(lx, h, lz)
		node.rotation.y = yaw
		node.scale = Vector3.ONE * 3.0
		var life := 80.0 + cr * 700.0
		var decay := clampf(age / life, 0.0, 1.6)
		if decay > 1.0:
			node.scale = Vector3(3.0, 3.0 * 0.35, 3.0)
			node.rotation.z = (cr - 0.5) * 0.5
		elif decay > 0.5:
			node.rotation.z = (cr - 0.5) * 0.12 * decay
		add_child(node)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(7.0, 6.0 if decay < 1.0 else 2.0, 7.0)
		cs.shape = box
		cs.position = Vector3(lx, h + box.size.y * 0.5, lz)
		body.add_child(cs)
		body.set_meta("kind", "building")
		body.set_meta("id", id)
		body.set_meta("chunk", key())
		add_child(body)
		if carr < 0.5:
			_spawn_vehicle("car_" + id, CARS[int(carr * 100.0) % CARS.size()], Vector3(lx + 6.0, gen.height(wx + 6.0, wz), lz), "land")

func _populate_wildlife(rng: RandomNumberGenerator) -> void:
	if build_ref == null or not build_ref.has_method("spawn_animal"):
		return
	var size := TerrainGen.CHUNK_SIZE
	var arng := RandomNumberGenerator.new()
	arng.seed = hash([world_seed, cx, cz, 31])
	var species: Array = []
	match main_biome:
		"forest": species = ["deer", "boar", "wolf", "rabbit"]
		"plains": species = ["deer", "rabbit", "fox"]
		"mountain": species = ["wolf", "bear"]
		"snow": species = ["wolf", "rabbit"]
		"swamp": species = ["boar", "fox"]
		"desert": species = ["fox"]
	if species.is_empty():
		return
	var n := arng.randi() % 3
	for i in range(n):
		var sp: String = species[arng.randi() % species.size()]
		var lx := arng.randf() * size
		var lz := arng.randf() * size
		var id := "a%d" % i
		if mods["removed"].has(id):
			continue
		var h := gen.height(cx * size + lx, cz * size + lz)
		if h < 0.6:
			continue
		build_ref.spawn_animal(self, id, sp, Vector3(cx * size + lx, h + 0.3, cz * size + lz))

func _populate_water_vehicles(rng: RandomNumberGenerator) -> void:
	if main_biome != "ocean" and main_biome != "beach":
		return
	var brng := RandomNumberGenerator.new()
	brng.seed = hash([world_seed, cx, cz, 77])
	if brng.randf() > 0.06:
		return
	var size := TerrainGen.CHUNK_SIZE
	for t in range(10):
		var lx := brng.randf() * size
		var lz := brng.randf() * size
		var h := gen.height(cx * size + lx, cz * size + lz)
		if h < -1.5 and h > -6.0:
			_spawn_vehicle("boat_0", BOATS[brng.randi() % BOATS.size()], Vector3(lx, 0.0, lz), "boat")
			return

func _spawn_vehicle(vid: String, model: String, local_pos: Vector3, mode: String) -> void:
	if mods["removed"].has("v_" + vid):
		return
	if build_ref == null or not build_ref.has_method("spawn_vehicle"):
		return
	if mods["vehicles"].has(vid):
		return
	var v = build_ref.spawn_vehicle(self, vid, model, mode, local_pos + position, 0.0, {})
	if v:
		vehicle_nodes[vid] = v

func _restore_vehicles() -> void:
	if build_ref == null or not build_ref.has_method("spawn_vehicle"):
		return
	for vid in mods["vehicles"]:
		var d: Dictionary = mods["vehicles"][vid]
		var p: Array = d["pos"]
		var v = build_ref.spawn_vehicle(self, vid, d["model"], d["mode"], Vector3(p[0], p[1], p[2]), float(d.get("yaw", 0.0)), d)
		if v:
			vehicle_nodes[vid] = v

func record_vehicle(vid: String, model: String, mode: String, pos: Vector3, yaw: float, fuel: float, cond: float, origin_here: bool) -> void:
	mods["vehicles"][vid] = {"model": model, "mode": mode, "pos": [pos.x, pos.y, pos.z], "yaw": yaw, "fuel": fuel, "cond": cond}
	if origin_here:
		pass
	dirty = true

func forget_vehicle(vid: String, origin_hint: bool) -> void:
	if mods["vehicles"].has(vid):
		mods["vehicles"].erase(vid)
	elif origin_hint and not mods["removed"].has("v_" + vid):
		mods["removed"].append("v_" + vid)
	vehicle_nodes.erase(vid)
	dirty = true

func _restore_built() -> void:
	if build_ref == null or not build_ref.has_method("make_structure"):
		return
	for b in mods["built"]:
		var p: Array = b["pos"]
		build_ref.make_structure(self, b["type"], Vector3(p[0], p[1], p[2]), float(b.get("yaw", 0.0)), float(b.get("t", 0.0)))

func add_built(type: String, gpos: Vector3, yaw: float) -> void:
	mods["built"].append({"type": type, "pos": [gpos.x, gpos.y, gpos.z], "yaw": yaw, "t": Clock.age_seconds})
	dirty = true

func remove_object(id: String) -> void:
	if not mods["removed"].has(id):
		mods["removed"].append(id)
	if object_nodes.has(id):
		var n: Node = object_nodes[id]
		if is_instance_valid(n):
			n.queue_free()
		object_nodes.erase(id)
	dirty = true
	harvested.emit(self)

func export_mods() -> Dictionary:
	mods["last_sim"] = Clock.age_seconds
	return mods
