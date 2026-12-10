extends CharacterBody3D

@export var walk_speed := 4.5
@export var sprint_speed := 8.0
@export var gravity := 22.0
@export var jump_velocity := 7.0
@export var camera_distance := 3.4
const FIRST_PERSON_HIDDEN := ["HeadMesh", "Hair", "Neck", "Torso", "Chest", "Pack", "Hips", "Collar", "Belt", "Buckle", "ArmL", "ArmR"]

var world: SurvivalWorld
var driving: CharacterBody3D = null
var placing: String = ""
var touch_move := Vector2.ZERO

var _pitch := 0.0
var _vel_y := 0.0
var _attack_cd := 0.0
var _dodge_t := 0.0
var _dodge_dir := Vector3.ZERO
var _block := false
var _crosshair_target := ""
var _water_ok := false
var _stat_tick := 0.0
var _dead := false
var _stuck_t := 0.0
var _step_dist := 0.0
var _shake := 0.0
var _was_wet := false
var _land_vel := 0.0
var _swing := 0.0
var _bob_t := 0.0
var _anim_t := 0.0
var _third_person := false
var _fov_base := 75.0
var _fov_cur := 75.0
var _cam_z := camera_distance
var _tp_shoulder := Vector3(0.45, 0.30, 0.0)
var _touch_held := {}
var _touch_just := {}
var _vm_pos := Vector3.ZERO
var _vm_rot := Vector3.ZERO
var _torso_y := 1.21

@onready var head: Node3D = $Head
@onready var cam: Camera3D = $Head/Camera3D
@onready var ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var torch_light: SpotLight3D = $Head/Camera3D/TorchLight
@onready var viewmodel: Node3D = $Head/Camera3D/Viewmodel
@onready var body: Node3D = $Body
@onready var torso: Node3D = $Body/Torso
@onready var arm_l: Node3D = $Body/ArmL
@onready var arm_r: Node3D = $Body/ArmR
@onready var elbow_l: Node3D = $Body/ArmL/ElbowL
@onready var elbow_r: Node3D = $Body/ArmR/ElbowR
@onready var leg_l: Node3D = $Body/LegL
@onready var leg_r: Node3D = $Body/LegR
@onready var knee_l: Node3D = $Body/LegL/KneeL
@onready var knee_r: Node3D = $Body/LegR/KneeR


func _ready() -> void:
	cam.fov = float(Game.settings.get("fov", 75.0))
	_fov_base = cam.fov
	_fov_cur = cam.fov
	_vm_pos = viewmodel.position
	_vm_rot = viewmodel.rotation
	_torso_y = torso.position.y
	_set_body_visibility()
	Game.settings_changed.connect(_on_settings_changed)
	_on_settings_changed()


func _on_settings_changed() -> void:
	if Game.touch_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		touch_move = Vector2.ZERO
		_touch_held.clear()
		if not get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_touch_action(action: String, down: bool) -> void:
	if down and not bool(_touch_held.get(action, false)):
		_touch_just[action] = true
	_touch_held[action] = down


func _touch_only(action: String) -> bool:
	return Game.touch_enabled() and (action == "attack" or action == "block")


func _held(action: String) -> bool:
	var t := bool(_touch_held.get(action, false))
	if _touch_only(action):
		return t
	return t or Input.is_action_pressed(action)


func _just(action: String) -> bool:
	var t := bool(_touch_just.get(action, false))
	if _touch_only(action):
		return t
	return t or Input.is_action_just_pressed(action)


func _set_body_visibility() -> void:
	for n in FIRST_PERSON_HIDDEN:
		var part := body.get_node_or_null(n) as Node3D
		if part != null:
			part.visible = _third_person


func toggle_view() -> void:
	_third_person = not _third_person
	if _third_person:
		_cam_z = camera_distance
		Game.say("Third person (V / CAM to switch back)")
	else:
		Game.say("First person")
	_set_body_visibility()
	viewmodel.visible = not _third_person
	_apply_cam()
	Audio.play("ui_click", 1.0, -8.0)


func _apply_cam() -> void:
	var base := Vector3.ZERO
	if _third_person:
		base = _tp_shoulder + Vector3(0, 0, _cam_z)
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _shake * 0.35
	cam.position = base + sh


func _animate_body(delta: float, speed: float, moving: bool) -> void:
	var run := speed > 5.5
	var amp := clampf(speed / 4.5, 0.0, 1.6)
	if not moving:
		amp = 0.0
	_anim_t += delta * (3.4 + speed * 0.85)
	var sw := sin(_anim_t)
	var sw2 := sin(_anim_t * 2.0)
	var lean := 0.06 + (0.14 if run else 0.0)
	body.rotation.x = -lean * (1.0 if moving else 0.4)
	body.position.y = absf(sw2) * 0.035 * amp
	leg_l.rotation.x = -0.10 + sw * 0.62 * amp
	leg_r.rotation.x = -0.10 - sw * 0.62 * amp
	knee_l.rotation.x = 0.10 + maxf(0.0, -sw) * 0.85 * amp
	knee_r.rotation.x = 0.10 + maxf(0.0, sw) * 0.85 * amp
	var atk := 0.0
	if _swing > 0.0:
		atk = sin((1.0 - _swing / 0.32) * PI)
	arm_l.rotation.x = -sw * 0.5 * amp
	arm_r.rotation.x = sw * 0.5 * amp - atk * 1.5
	elbow_l.rotation.x = -0.25 - maxf(0.0, sw) * 0.5 * amp
	elbow_r.rotation.x = -0.25 - maxf(0.0, -sw) * 0.5 * amp - atk * 0.6
	if not moving:
		torso.position.y = _torso_y + sin(_anim_t * 0.6) * 0.008


func _update_camera(delta: float, sprint: bool) -> void:
	var want := _fov_base + (7.0 if sprint else 0.0)
	_fov_cur = move_toward(_fov_cur, want, delta * 26.0)
	cam.fov = _fov_cur
	if _third_person:
		var space := get_world_3d().direct_space_state
		var from := head.global_position
		var to := head.global_transform * (_tp_shoulder + Vector3(0, 0, camera_distance))
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		var want_z := camera_distance
		if not hit.is_empty():
			want_z = clampf(from.distance_to(hit["position"]) - 0.40, 0.85, camera_distance)
		_cam_z = move_toward(_cam_z, want_z, delta * 14.0)


func _update_viewmodel(delta: float, moving: bool, sprint: bool) -> void:
	viewmodel.visible = driving == null and not _dead and not _third_person
	if not viewmodel.visible:
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	_bob_t += delta * (6.0 + spd * 0.9)
	var amp := 0.012 if moving else 0.003
	var bob := Vector2(sin(_bob_t) * amp, absf(cos(_bob_t)) * amp * 0.8)
	_swing = maxf(_swing - delta * 3.2, 0.0)
	var sw := sin((1.0 - _swing / 0.32) * PI) if _swing > 0.0 else 0.0
	viewmodel.position = _vm_pos + Vector3(bob.x, bob.y - sw * 0.05, sw * 0.07)
	viewmodel.rotation = _vm_rot + Vector3(-sw * 0.95, sw * 0.28, sw * 0.30)
	if sprint:
		viewmodel.rotation.z -= 0.10


func _unhandled_input(event: InputEvent) -> void:
	if _dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := float(Game.settings.get("mouse_sens", 0.003))
		rotate_y(-event.relative.x * s)
		_pitch = clampf(_pitch - event.relative.y * s, -1.45, 1.45)
		head.rotation.x = _pitch
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused and not Game.touch_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("toggle_view"):
		toggle_view()
	elif event.is_action_pressed("quick_save"):
		world.save_world(false)


func _physics_process(delta: float) -> void:
	if not _dead:
		_step(delta)
	_touch_just.clear()


func _step(delta: float) -> void:
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_update_target()
	_block = _held("block") and Game.stats["stamina"] > 3.0 and driving == null
	torch_light.visible = Game.equipped == "torch"
	if driving != null:
		_drive(delta)
		_survival(delta)
		_update_viewmodel(delta, false, false)
		body.visible = false
		return
	body.visible = true
	var inp := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_move.length() > 0.01:
		inp = touch_move
	var dir := (global_transform.basis * Vector3(inp.x, 0, inp.y)).normalized()
	var moving := inp.length() > 0.1
	var sprint: bool = _held("sprint") and Game.stats["stamina"] > 5.0 and moving
	var speed := sprint_speed if sprint else walk_speed
	if _block:
		speed *= 0.5
	if Game.stats["thirst"] < 10.0 or Game.stats["hunger"] < 10.0:
		speed *= 0.8
	if _dodge_t > 0.0:
		_dodge_t -= delta
		velocity.x = _dodge_dir.x * 11.0
		velocity.z = _dodge_dir.z * 11.0
	else:
		velocity.x = move_toward(velocity.x, dir.x * speed, 40.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, 40.0 * delta)
	if is_on_floor():
		_vel_y = -1.0
		if _just("jump") and Game.stats["stamina"] > 8.0:
			_vel_y = jump_velocity
			Game.stats["stamina"] -= 6.0
	else:
		_vel_y -= gravity * delta
	velocity.y = _vel_y
	var was_air := not is_on_floor()
	_land_vel = velocity.y
	move_and_slide()
	_vel_y = velocity.y
	_footsteps(delta, moving)
	_update_viewmodel(delta, moving, sprint)
	_animate_body(delta, Vector2(velocity.x, velocity.z).length(), moving)
	_update_camera(delta, sprint)
	if was_air and is_on_floor() and _land_vel < -9.0:
		Audio.play("step_dirt", randf_range(0.8, 0.95), -4.0)
		FX.dust(world, global_position + Vector3(0, 0.1, 0))
		_shake = maxf(_shake, 0.06)
	_shake = maxf(_shake - delta * 0.9, 0.0)
	_apply_cam()
	if sprint:
		Game.stats["stamina"] = maxf(Game.stats["stamina"] - 14.0 * delta, 0.0)
	elif not _block:
		var regen: float = 16.0 * (0.4 + 0.6 * Game.stats["fatigue"] / 100.0)
		Game.stats["stamina"] = minf(Game.stats["stamina"] + regen * delta, 100.0)
	if Input.is_action_just_pressed("dodge") and Game.stats["stamina"] > 20.0 and _dodge_t <= 0.0:
		Game.stats["stamina"] -= 20.0
		_dodge_t = 0.22
		_dodge_dir = dir if dir.length() > 0.1 else -global_transform.basis.z
	if _just("attack"):
		_attack()
	_survival(delta)
	if moving and Vector2(velocity.x, velocity.z).length() < 0.25:
		_stuck_t += delta
		if _stuck_t > 2.0:
			_stuck_t = 0.0
			_unstick()
	else:
		_stuck_t = 0.0
	if global_position.y < -80.0:
		var gh: float = world.gen.height(global_position.x, global_position.z)
		global_position.y = maxf(gh, 0.0) + 4.0
		_vel_y = 0.0


func _footsteps(delta: float, moving: bool) -> void:
	if not is_on_floor() or not moving:
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	if spd < 0.6:
		return
	_step_dist += spd * delta
	if _step_dist < 2.1:
		return
	_step_dist = 0.0
	var wet := global_position.y < TerrainGen.WATER_LEVEL + 0.35
	var b: String = world.gen.biome(global_position.x, global_position.z, global_position.y)
	var surf := "grass"
	if wet:
		surf = "water"
	elif b == "snow" or b == "mountain":
		surf = "snow"
	elif b == "desert" or b == "beach":
		surf = "dirt"
	Audio.step(surf)
	if not wet and randf() < 0.35:
		FX.dust(world, global_position + Vector3(0, 0.05, 0), Color(0.62, 0.58, 0.5, 0.32))
	if wet and not _was_wet:
		FX.splash(world, global_position + Vector3(0, 0.05, 0))
		Audio.play("splash", randf_range(0.9, 1.1), -6.0)
	_was_wet = wet


func add_shake(a: float) -> void:
	_shake = maxf(_shake, a)


func add_look(rel_px: Vector2) -> void:
	if _dead:
		return
	var s := float(Game.settings.get("mouse_sens", 0.003)) * 1.2
	rotate_y(-rel_px.x * s)
	_pitch = clampf(_pitch - rel_px.y * s, -1.45, 1.45)
	head.rotation.x = _pitch


func interact() -> void:
	if not _dead:
		_interact()


func _unstick() -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.45
	q.shape = sph
	q.collision_mask = 1
	q.exclude = [get_rid()]
	for i in range(30):
		q.transform = Transform3D(Basis(), global_position + Vector3(0, 0.95, 0))
		if space.intersect_shape(q, 1).is_empty():
			return
		global_position.y += 0.5
		_vel_y = 0.0
		velocity = Vector3.ZERO


func _update_target() -> void:
	_crosshair_target = ""
	_water_ok = false
	if ray.is_colliding():
		var c: Node = ray.get_collider() as Node
		if c is Node and c.has_meta("kind"):
			_crosshair_target = str(c.get_meta("kind"))
		elif c is CharacterBody3D and c.is_in_group("animal"):
			_crosshair_target = "animal:" + str(c.get("species"))
		elif c is CharacterBody3D and c.is_in_group("vehicle"):
			_crosshair_target = "vehicle"
		elif ray.get_collision_point().y < 0.8:
			_crosshair_target = "water"
			_water_ok = true
	elif global_position.y < 1.5:
		_crosshair_target = "water"
		_water_ok = true
	if _crosshair_target == "" and cam.global_position.y > 0.5:
		var look := -cam.global_transform.basis.z
		if look.y < -0.2:
			var t := (0.0 - cam.global_position.y) / look.y
			if t > 0.0 and t < 5.0:
				var hit := cam.global_position + look * t
				if world.gen.height(hit.x, hit.z) < -0.2:
					_crosshair_target = "water"
					_water_ok = true
	if world.hud:
		world.hud.set_target_text(_target_text())


func _target_text() -> String:
	var use := "[USE]" if Game.touch_enabled() else "[E]"
	var hit := "[HIT]" if Game.touch_enabled() else "[LMB]"
	match _crosshair_target:
		"water": return use + " Collect water"
		"bush", "plant": return use + " Gather fibre"
		"berry": return use + " Pick berries"
		"cactus": return use + " Cut cactus"
		"log": return use + " Take wood"
		"tree": return hit + " Chop tree"
		"rock": return hit + " Mine rock"
		"vehicle": return use + " Enter vehicle"
		"building": return "Abandoned building"
	if _crosshair_target.begins_with("animal:"):
		return _crosshair_target.substr(7).capitalize()
	if _crosshair_target.begins_with("station_"):
		return _crosshair_target.substr(8).capitalize()
	return ""


func _interact() -> void:
	if driving != null:
		_exit_vehicle()
		return
	if placing != "":
		_place()
		return
	if _crosshair_target == "water" and _water_ok:
		Game.add_item("dirty_water", 1)
		Audio.play("splash", randf_range(0.9, 1.1), -5.0)
		FX.splash(world, ray.get_collision_point())
		Game.say("Collected water (unsafe, boil it at a campfire)")
		return
	if not ray.is_colliding():
		return
	var c: Node = ray.get_collider() as Node
	if c is CharacterBody3D and c.is_in_group("vehicle"):
		_enter_vehicle(c)
		return
	if c is Node and c.has_meta("kind"):
		var kind := str(c.get_meta("kind"))
		var ch := _chunk_for(c)
		match kind:
			"bush", "plant":
				Game.add_item("fiber", 2)
				_pickup_fx(c)
				_remove(c, ch)
			"berry":
				Game.add_item("berries", 3)
				Game.add_item("fiber", 1)
				_pickup_fx(c)
				_remove(c, ch)
			"cactus":
				Game.add_item("fiber", 1)
				Game.add_item("dirty_water", 1)
				_pickup_fx(c)
				_remove(c, ch)
			"log":
				Game.add_item("wood", 2)
				Audio.play("chop_wood", randf_range(0.95, 1.05), -4.0)
				FX.wood(world, c.global_position + Vector3(0, 0.4, 0))
				_remove(c, ch)


func _pickup_fx(c: Node) -> void:
	Audio.play("pickup", randf_range(0.95, 1.1), -3.0)
	FX.pickup(world, c.global_position + Vector3(0, 0.5, 0))


func _chunk_for(n: Node) -> Chunk:
	var p := n
	while p != null and not (p is Chunk):
		p = p.get_parent()
	return p as Chunk


func _remove(c: Node, ch: Chunk) -> void:
	if ch != null and c.has_meta("id"):
		ch.remove_object(str(c.get_meta("id")))
	else:
		c.queue_free()


func _attack() -> void:
	if _attack_cd > 0.0 or placing != "":
		return
	var tool: Dictionary = Game.ITEMS.get(Game.equipped, {})
	var dmg := float(tool.get("dmg", 4.0))
	var cost := 10.0
	var bow := Game.equipped == "bow"
	if bow:
		if Game.count("arrow") <= 0:
			Game.say("No arrows")
			return
		Game.remove_item("arrow", 1)
		cost = 14.0
	if Game.stats["stamina"] < cost:
		return
	Game.stats["stamina"] -= cost
	_attack_cd = 0.9 if bow else (0.55 if Game.equipped != "" else 0.45)
	_swing = 0.32
	var space := get_world_3d().direct_space_state
	var from := cam.global_position
	var to := from + (-cam.global_transform.basis.z) * (60.0 if bow else 2.8)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | 8)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if world.hud:
		world.hud.flash_attack()
	if bow:
		Audio.play("bow", randf_range(0.95, 1.05), -2.0)
	if hit.is_empty():
		return
	var col: Node = hit["collider"] as Node
	if col == null:
		return
	if col.is_in_group("animal"):
		col.call("take_damage", dmg, self)
		Audio.play("hit_flesh", randf_range(0.9, 1.15), 0.0)
		FX.hit(world, hit["position"])
		add_shake(0.08)
		Game.damage_equipped(1)
	elif col.has_meta("kind"):
		var kind := str(col.get_meta("kind"))
		if kind != "tree" and kind != "rock":
			return
		var hp: float = float(col.get_meta("hp", 40.0 if kind == "tree" else 30.0))
		var eff := dmg
		if kind == "tree" and Game.equipped.ends_with("axe"):
			eff *= 1.6
		if kind == "rock" and Game.equipped == "hammer":
			eff *= 1.6
		hp -= eff
		col.set_meta("hp", hp)
		if kind == "tree":
			Audio.play("chop_wood", randf_range(0.9, 1.1), 0.0)
			FX.wood(world, hit["position"])
			if randf() < 0.6:
				FX.leaves(world, hit["position"])
		else:
			Audio.play("mine_rock", randf_range(0.9, 1.1), 0.0)
			FX.stone(world, hit["position"])
		add_shake(0.05)
		Game.damage_equipped(1)
		if hp <= 0.0:
			var ch := _chunk_for(col)
			if kind == "tree":
				Game.add_item("wood", 4)
				if randf() < 0.4:
					Game.add_item("fiber", 1)
			else:
				Game.add_item("stone", 3)
			_remove(col, ch)


func take_damage(amount: float, _from: Node = null) -> void:
	if _dodge_t > 0.0 or _dead:
		return
	if _block:
		amount *= 0.3
		Game.stats["stamina"] = maxf(Game.stats["stamina"] - amount, 0.0)
	Game.stats["health"] = maxf(Game.stats["health"] - amount, 0.0)
	Audio.play("hit_flesh", randf_range(0.8, 1.0), 2.0)
	add_shake(0.25)
	if world.hud:
		world.hud.flash_damage()


func begin_place(item: String) -> void:
	placing = Game.ITEMS[item]["place"]
	Game.say("Aim and press %s to place the %s" % ["USE" if Game.touch_enabled() else "E", placing])


func _place() -> void:
	var from := cam.global_position
	var to := from + (-cam.global_transform.basis.z) * 6.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var pos: Vector3
	if hit.is_empty():
		pos = global_position + (-global_transform.basis.z) * 3.0
		pos.y = world.gen.height(pos.x, pos.z)
	else:
		pos = hit["position"]
	var item := ""
	for k in Game.ITEMS:
		if Game.ITEMS[k].get("place", "") == placing and Game.count(k) > 0:
			item = k
	if item == "" or pos.y < 0.3:
		placing = ""
		return
	Game.remove_item(item, 1)
	world.place_structure(placing, pos, rotation.y)
	Audio.play("build_place", randf_range(0.95, 1.05), 0.0)
	FX.dust(world, pos, Color(0.55, 0.48, 0.38, 0.6))
	Game.say("Placed " + placing)
	placing = ""


func _enter_vehicle(v: CharacterBody3D) -> void:
	driving = v
	v.call("set_driver", self)
	collision_layer = 0
	collision_mask = 0
	visible = false
	if Game.touch_enabled():
		Game.say("Driving. Joystick to steer, JUMP to brake, USE to get out")
	else:
		Game.say("Driving. W/S throttle, A/D steer, Space brake, E to get out")


func _exit_vehicle() -> void:
	var v := driving
	driving = null
	collision_layer = 2
	collision_mask = 1 | 8
	visible = true
	v.call("set_driver", null)
	global_position = v.global_position + v.global_transform.basis.x * 2.5 + Vector3(0, 1.0, 0)
	velocity = Vector3.ZERO
	_unstick()
	world.park_vehicle(v)


func _drive(delta: float) -> void:
	var thr := Input.get_axis("move_back", "move_forward")
	var steer := Input.get_axis("move_right", "move_left")
	if touch_move.length() > 0.01:
		thr = -touch_move.y
		steer = -touch_move.x
	driving.call("drive", thr, steer, _held("jump"), delta)
	global_position = driving.global_position + Vector3(0, 1.2, 0)
	rotation.y = driving.rotation.y + PI


func _env_temp() -> float:
	var t := world.gen.temperature(global_position.x, global_position.z, global_position.y)
	var temp := 16.0 + t * 12.0
	temp += [0.0, 6.0, -2.0, -12.0][Clock.season_index()]
	temp += -9.0 if Clock.is_night() else 2.0
	if world.weather == "rain" or world.weather == "storm":
		temp -= 4.0
	if world.weather == "snow":
		temp -= 6.0
	if world.nearby_stations(global_position).has("campfire"):
		temp += 14.0
	if global_position.y > 40.0:
		temp -= (global_position.y - 40.0) * 0.1
	return temp


func _survival(delta: float) -> void:
	var s: Dictionary = Game.stats
	var diff := 1.0
	var d := str(Game.world_info.get("difficulty", "Normal"))
	if d == "Easy":
		diff = 0.6
	elif d == "Hard":
		diff = 1.5
	s["hunger"] = maxf(s["hunger"] - 0.07 * diff * delta, 0.0)
	s["thirst"] = maxf(s["thirst"] - 0.10 * diff * delta, 0.0)
	s["fatigue"] = maxf(s["fatigue"] - 0.02 * diff * delta, 0.0)
	var et := _env_temp()
	s["env"] = et
	var target := 37.0
	if et < 4.0:
		target = 37.0 - (4.0 - et) * 0.25
	elif et > 32.0:
		target = 37.0 + (et - 32.0) * 0.2
	s["temp"] = move_toward(s["temp"], target, 0.4 * delta)
	_stat_tick += delta
	if _stat_tick < 1.0:
		return
	_stat_tick = 0.0
	var hp_change := 0.0
	if s["hunger"] <= 0.0:
		hp_change -= 0.8
	if s["thirst"] <= 0.0:
		hp_change -= 1.2
	if s["temp"] < 34.5 or s["temp"] > 39.5:
		hp_change -= 1.0
	if s["sick"] > 0.0:
		hp_change -= 0.5
		s["sick"] = maxf(s["sick"] - 0.5, 0.0)
	if hp_change == 0.0 and s["hunger"] > 40.0 and s["thirst"] > 40.0:
		hp_change = 0.4
	s["health"] = clampf(s["health"] + hp_change, 0.0, 100.0)
	if s["health"] <= 0.0 and not _dead:
		_die()


func eat(item: String) -> void:
	var d: Dictionary = Game.ITEMS.get(item, {})
	if not (d.has("food") or d.has("thirst")):
		return
	if not Game.remove_item(item, 1):
		return
	Game.stats["hunger"] = minf(Game.stats["hunger"] + float(d.get("food", 0.0)), 100.0)
	Game.stats["thirst"] = minf(Game.stats["thirst"] + float(d.get("thirst", 0.0)), 100.0)
	if d.has("thirst") and not d.has("food"):
		Audio.play("drink", randf_range(0.95, 1.05), -2.0)
	else:
		Audio.play("eat", randf_range(0.95, 1.05), -2.0)
	if d.has("sick") and randf() < float(d["sick"]):
		Game.stats["sick"] += 12.0
		Game.say("You feel sick...")


func _die() -> void:
	_dead = true
	Audio.play("hit_flesh", 0.7, 2.0)
	Game.say("You died. Respawning...")
	await get_tree().create_timer(2.0).timeout
	var st := Game.stats
	st["health"] = 60.0
	st["hunger"] = 50.0
	st["thirst"] = 50.0
	st["stamina"] = 100.0
	st["temp"] = 37.0
	st["sick"] = 0.0
	global_position = world.respawn_point()
	_vel_y = 0.0
	velocity = Vector3.ZERO
	_dead = false
