extends CharacterBody3D

const SPECIES := {
	"deer": {"model": "Horse", "scale": 0.8, "tint": Color(0.55, 0.38, 0.22), "hp": 40.0, "speed": 3.0, "run": 9.0, "temper": "skittish", "sight": 22.0, "night": 0.4, "meat": 3},
	"rabbit": {"model": "Pig", "scale": 0.3, "tint": Color(0.7, 0.65, 0.58), "hp": 10.0, "speed": 2.0, "run": 8.0, "temper": "skittish", "sight": 14.0, "night": 0.7, "meat": 1},
	"fox": {"model": "Pug", "scale": 0.9, "tint": Color(0.82, 0.42, 0.15), "hp": 25.0, "speed": 3.0, "run": 8.5, "temper": "wary", "sight": 18.0, "night": 1.0, "meat": 2},
	"boar": {"model": "Pig", "scale": 1.0, "tint": Color(0.3, 0.24, 0.2), "hp": 60.0, "speed": 2.5, "run": 7.5, "temper": "defensive", "sight": 14.0, "night": 0.5, "meat": 4, "dmg": 12.0},
	"wolf": {"model": "Pug", "scale": 1.3, "tint": Color(0.38, 0.38, 0.4), "hp": 55.0, "speed": 3.5, "run": 8.5, "temper": "predator", "sight": 26.0, "night": 1.0, "meat": 3, "dmg": 10.0},
	"bear": {"model": "Cow", "scale": 1.0, "tint": Color(0.22, 0.15, 0.1), "hp": 130.0, "speed": 2.5, "run": 7.0, "temper": "defensive", "sight": 16.0, "night": 0.3, "meat": 8, "dmg": 25.0},
}

var species := "deer"
var animal_id := ""
var chunk_ref: Chunk
var world: SurvivalWorld
var state := "idle"
var hp := 30.0
var cfg: Dictionary
var _t := 0.0
var _dir := Vector3.ZERO
var _home := Vector3.ZERO
var _atk_cd := 0.0
var _home_set := false

@onready var model: MeshInstance3D = $Model
@onready var shape_node: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	cfg = SPECIES.get(species, SPECIES["deer"])
	hp = float(cfg["hp"])
	var s: float = float(cfg["scale"])
	var box := shape_node.shape as BoxShape3D
	box.size = Vector3(0.9, 1.1, 1.6) * s
	shape_node.position.y = box.size.y * 0.5
	var mesh := Chunk.get_mesh("res://assets/animals/%s.obj" % cfg["model"])
	model.mesh = mesh
	model.scale = Vector3.ONE * s
	if mesh != null:
		var tint: Color = cfg["tint"]
		var has_mat := mesh.get_surface_count() > 0 and mesh.surface_get_material(0) != null
		if has_mat:
			var ov := model.material_overlay.duplicate() as StandardMaterial3D
			ov.albedo_color = Color(tint.r, tint.g, tint.b, 0.22)
			model.material_overlay = ov
		else:
			model.material_overlay = null
			var m := StandardMaterial3D.new()
			m.albedo_color = tint
			m.roughness = 1.0
			model.material_override = m
	_t = randf() * 3.0


func _physics_process(delta: float) -> void:
	if world == null or world.player == null:
		return
	if not _home_set:
		_home = global_position
		_home_set = true
	var pl: Node3D = world.player
	var to_p := pl.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var sight: float = float(cfg["sight"])
	var act := 1.0 if Clock.is_night() == (float(cfg["night"]) > 0.5) else 0.6
	if world.weather == "storm":
		act *= 0.5
	var sees := dist < sight * act
	var temper: String = cfg["temper"]
	_atk_cd = maxf(_atk_cd - delta, 0.0)
	_t -= delta
	match state:
		"idle", "rest", "feed":
			if sees:
				_set_state("observe", 1.5)
			elif _t <= 0.0:
				_pick_wander()
		"wander", "return":
			if sees:
				_set_state("observe", 1.2)
			elif _t <= 0.0:
				_set_state("feed" if randf() < 0.3 else "idle", 2.0 + randf() * 4.0)
		"observe":
			if not sees:
				_set_state("idle", 2.0)
			elif _t <= 0.0:
				if temper == "skittish" and dist < sight * 0.6:
					_set_state("flee", 4.0)
				elif temper == "predator" and (Clock.is_night() or Game.stats["hunger"] < 90.0) and dist < sight * 0.7:
					_set_state("chase", 12.0)
				elif temper == "wary" and dist < 6.0:
					_set_state("flee", 4.0)
				else:
					_set_state("alert", 3.0)
		"alert":
			if dist < 7.0 and temper == "defensive":
				_set_state("chase", 8.0)
			elif dist < 8.0 and temper == "skittish":
				_set_state("flee", 4.0)
			elif _t <= 0.0:
				_set_state("idle", 2.0)
		"flee":
			if _t <= 0.0 and dist > sight:
				_set_state("return", 6.0)
			elif _t <= 0.0:
				_t = 2.0
		"chase":
			if dist > sight * 1.4 or _t <= 0.0:
				_set_state("return", 6.0)
			elif dist < 2.0:
				state = "attack"
		"attack":
			if dist > 2.6:
				_set_state("chase", 8.0)
			elif _atk_cd <= 0.0:
				_atk_cd = 1.2
				pl.call("take_damage", float(cfg.get("dmg", 8.0)), self)
	var speed := 0.0
	var move_dir := Vector3.ZERO
	match state:
		"wander":
			speed = float(cfg["speed"])
			move_dir = _dir
		"return":
			speed = float(cfg["speed"])
			move_dir = _home - global_position
			move_dir.y = 0.0
		"flee":
			speed = float(cfg["run"])
			move_dir = -to_p
		"chase":
			speed = float(cfg["run"])
			move_dir = to_p
		"observe", "alert", "attack":
			move_dir = to_p
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw + PI, 8.0 * delta)
	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed
	velocity.y -= 20.0 * delta
	if is_on_floor():
		velocity.y = -1.0
	move_and_slide()
	if global_position.y < -0.3 and state != "flee":
		state = "return"
	if global_position.distance_to(_home) > 60.0:
		_home = global_position


func _set_state(s: String, t: float) -> void:
	state = s
	_t = t


func _pick_wander() -> void:
	_set_state("wander", 2.0 + randf() * 4.0)
	var a := randf() * TAU
	_dir = Vector3(cos(a), 0, sin(a))
	if global_position.distance_to(_home) > 25.0:
		_dir = (_home - global_position).normalized()


func take_damage(amount: float, _from: Node = null) -> void:
	hp -= amount
	if hp <= 0.0:
		var meat := int(cfg.get("meat", 1))
		Game.add_item("raw_meat", meat)
		Game.say("Harvested %d raw meat" % meat)
		if chunk_ref != null and is_instance_valid(chunk_ref):
			chunk_ref.remove_object(animal_id)
		queue_free()
		return
	var temper: String = cfg["temper"]
	if temper == "skittish" or temper == "wary":
		_set_state("flee", 5.0)
	else:
		_set_state("chase", 10.0)
