class_name FX
extends RefCounted

const BURST_PATH := "res://scenes/fx/burst.tscn"

static var _burst_scene: PackedScene


static func burst(parent: Node3D, pos: Vector3, color: Color, count := 14, speed := 4.0, size := 0.07, life := 0.7, gravity := -9.0, spread := 180.0) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	if _burst_scene == null:
		_burst_scene = load(BURST_PATH)
	var p := _burst_scene.instantiate() as CPUParticles3D
	p.amount = maxi(count, 1)
	p.lifetime = maxf(life, 0.05)
	p.spread = spread
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, gravity, 0.0)
	p.scale_amount_min = size * 0.45
	p.scale_amount_max = size
	p.color = color
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true


static func wood(parent: Node3D, pos: Vector3) -> void:
	burst(parent, pos, Color(0.45, 0.30, 0.16, 0.95), 16, 4.5, 0.10, 0.85, -14.0, 70.0)


static func stone(parent: Node3D, pos: Vector3) -> void:
	burst(parent, pos, Color(0.72, 0.70, 0.66, 0.9), 18, 5.0, 0.08, 0.6, -16.0, 80.0)
	burst(parent, pos, Color(1.0, 0.85, 0.45, 0.9), 6, 7.0, 0.04, 0.28, -12.0, 120.0)


static func hit(parent: Node3D, pos: Vector3) -> void:
	burst(parent, pos, Color(0.55, 0.08, 0.08, 0.85), 14, 3.5, 0.09, 0.55, -12.0, 120.0)


static func dust(parent: Node3D, pos: Vector3, color := Color(0.62, 0.58, 0.50, 0.5)) -> void:
	burst(parent, pos, color, 7, 1.6, 0.16, 0.7, -1.2, 70.0)


static func splash(parent: Node3D, pos: Vector3) -> void:
	burst(parent, pos, Color(0.75, 0.88, 0.95, 0.8), 20, 4.0, 0.07, 0.7, -14.0, 60.0)


static func leaves(parent: Node3D, pos: Vector3) -> void:
	burst(parent, pos + Vector3(0, 1.5, 0), Color(0.30, 0.55, 0.22, 0.9), 10, 1.8, 0.14, 1.6, -2.0, 90.0)


static func embers(parent: Node3D, pos: Vector3) -> void:
	burst(parent, pos, Color(1.0, 0.55, 0.15, 0.9), 4, 1.4, 0.05, 1.1, 1.2, 35.0)


static func pickup(parent: Node3D, pos: Vector3) -> void:
	burst(parent, pos, Color(0.95, 0.92, 0.55, 0.95), 10, 2.2, 0.06, 0.6, 0.4, 180.0)
