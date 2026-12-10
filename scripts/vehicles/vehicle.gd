extends CharacterBody3D

const TARGET_LEN := {"truck": 6.5, "delivery": 6.0, "van": 5.2, "ambulance": 5.5, "suv": 4.8, "sedan": 4.5, "taxi": 4.5, "police": 4.6, "hatchback-sports": 4.2, "boat-speed-a": 5.0, "boat-row-small": 3.5, "boat-fishing-small": 5.5}

@export var land_max_speed := 22.0
@export var boat_max_speed := 14.0
@export var acceleration := 9.0
@export var steer_speed := 1.4

var vid := ""
var model_name := "sedan"
var mode := "land"
var origin_chunk_key := ""
var world: SurvivalWorld
var fuel := 30.0
var condition := 100.0
var rec_chunk: Chunk
var driver: Node = null
var speed := 0.0
var _vy := 0.0

@onready var model_root: Node3D = $Model
@onready var shape_node: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	if fuel == 30.0:
		fuel = 10.0 + float(hash(vid) % 30)
	var dir := "res://assets/boats/" if mode == "boat" else "res://assets/vehicles/"
	var scene := Chunk.get_scene(dir + model_name + ".glb")
	var size := Vector3(2.0, 1.6, 4.5)
	if scene != null:
		var m := scene.instantiate() as Node3D
		var aabb := _combined_aabb(m)
		var longest := maxf(aabb.size.x, aabb.size.z)
		var target: float = float(TARGET_LEN.get(model_name, 4.5))
		var s := target / maxf(longest, 0.01)
		m.scale = Vector3.ONE * s
		m.rotation.y = PI
		m.position.y = -aabb.position.y * s if mode == "land" else 0.0
		model_root.add_child(m)
		size = aabb.size * s
		if size.x > size.z:
			size = Vector3(size.z, size.y, size.x)
	var box := shape_node.shape as BoxShape3D
	box.size = Vector3(maxf(size.x, 1.5), maxf(size.y, 1.2), maxf(size.z, 3.0))
	shape_node.position.y = box.size.y * 0.5


func _combined_aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var a := (cur as MeshInstance3D).get_aabb()
			var t := Transform3D.IDENTITY
			var p: Node = cur
			while p != null and p != n.get_parent():
				if p is Node3D:
					t = (p as Node3D).transform * t
				p = p.get_parent()
			a = t * a
			if first:
				out = a
				first = false
			else:
				out = out.merge(a)
		for c in cur.get_children():
			stack.append(c)
	return out


func set_driver(p: Node) -> void:
	driver = p
	if p == null:
		speed = 0.0
		return
	var par := get_parent()
	if par is Chunk:
		(par as Chunk).forget_vehicle(vid, true)
		(par as Chunk).vehicle_nodes.erase(vid)
		var gt := global_transform
		par.remove_child(self)
		world.add_child(self)
		global_transform = gt
	if fuel < 15.0 and Game.count("fuel_can") > 0:
		Game.remove_item("fuel_can", 1)
		fuel += 40.0
		Game.say("Refuelled")


func drive(throttle: float, steer: float, brake: bool, delta: float) -> void:
	var has_fuel := fuel > 0.0 and condition > 0.0
	var max_speed := land_max_speed if mode == "land" else boat_max_speed
	if has_fuel and absf(throttle) > 0.01:
		speed = move_toward(speed, throttle * max_speed * (1.0 if throttle > 0.0 else 0.4), acceleration * delta)
		fuel = maxf(fuel - 0.06 * delta * (1.0 + absf(speed) / max_speed), 0.0)
	else:
		speed = move_toward(speed, 0.0, (14.0 if brake else 3.0) * delta)
	if absf(speed) > 0.5:
		rotation.y += steer * steer_speed * delta * clampf(speed / 8.0, -1.0, 1.0)
	var fwd := -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	if mode == "land":
		_vy = -1.0 if is_on_floor() else _vy - 22.0 * delta
		velocity.y = _vy
		move_and_slide()
		if get_slide_collision_count() > 0 and absf(speed) > 8.0:
			condition = maxf(condition - absf(speed) * 0.4, 0.0)
			speed *= 0.3
	else:
		var nxt := global_position + fwd * speed * delta
		if world.gen.height(nxt.x, nxt.z) > -0.4:
			speed = 0.0
			velocity = Vector3.ZERO
		else:
			velocity.y = 0.0
			global_position.y = lerpf(global_position.y, 0.05 + sin(Time.get_ticks_msec() * 0.002) * 0.05, 0.1)
			global_position += fwd * speed * delta
	if driver != null and world.hud:
		world.hud.set_vehicle_text("%s  speed %d  fuel %d  cond %d" % [model_name, int(absf(speed) * 3.6), int(fuel), int(condition)])
