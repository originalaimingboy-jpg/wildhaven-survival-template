extends Control

@export var joystick_travel := 68.0
@export var joystick_deadzone := 0.14
@export var look_sensitivity := 1.15
@export_range(0.2, 0.7) var joystick_area := 0.45

var _paused := false
var _joy_id := -1
var _joy_origin := Vector2.ZERO
var _joy_vec := Vector2.ZERO
var _look_id := -1
var _look_last := Vector2.ZERO
var _held := {}

@onready var gameplay: Control = $Gameplay
@onready var joystick: Control = $Gameplay/Joystick
@onready var joy_base: Control = $Gameplay/Joystick/Base
@onready var joy_knob: Control = $Gameplay/Joystick/Knob


func _ready() -> void:
	Game.settings_changed.connect(_apply_setting)
	resized.connect(_reset_joystick)
	_apply_setting()


func _apply_setting() -> void:
	var on := Game.touch_enabled()
	if not on:
		release_all()
	visible = on
	gameplay.visible = not _paused
	_reset_joystick()


func set_paused(p: bool) -> void:
	_paused = p
	if p:
		release_all()
	gameplay.visible = not p


func release_all() -> void:
	for id in _held.keys():
		var b = _held[id]
		if is_instance_valid(b):
			b.set_down(false)
			_send(b.action, false)
	_held.clear()
	_joy_id = -1
	_look_id = -1
	_joy_vec = Vector2.ZERO
	_apply_move()
	_reset_joystick()


func _player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _hud() -> Node:
	return get_tree().get_first_node_in_group("hud")


func _button_at(pos: Vector2) -> Node:
	for b in get_tree().get_nodes_in_group("touch_button"):
		if b.is_visible_in_tree() and b.get_global_rect().grow(8.0).has_point(pos):
			return b
	return null


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_down(event.index, event.position)
		else:
			_up(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif _mouse_as_touch(event) and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down(-2, event.position)
		else:
			_up(-2)
	elif _mouse_as_touch(event) and event is InputEventMouseMotion and (_joy_id == -2 or _look_id == -2):
		_drag(-2, event.position)


func _mouse_as_touch(event: InputEvent) -> bool:
	return not Game.is_touch_device() and event.device != InputEvent.DEVICE_ID_EMULATION


func _down(id: int, pos: Vector2) -> void:
	var b = _button_at(pos)
	if b != null:
		_held[id] = b
		b.set_down(true)
		_send(b.action, true)
		get_viewport().set_input_as_handled()
		return
	if _paused:
		return
	if pos.x < size.x * joystick_area:
		if _joy_id == -1:
			_joy_id = id
			_joy_origin = pos
			_joy_vec = Vector2.ZERO
			_update_joystick()
	elif _look_id == -1:
		_look_id = id
		_look_last = pos
	get_viewport().set_input_as_handled()


func _drag(id: int, pos: Vector2) -> void:
	if id == _joy_id:
		var d := pos - _joy_origin
		if d.length() > joystick_travel:
			_joy_origin = pos - d.normalized() * joystick_travel
			d = pos - _joy_origin
		var v := d / joystick_travel
		_joy_vec = v if v.length() > joystick_deadzone else Vector2.ZERO
		_update_joystick()
	elif id == _look_id:
		var rel := pos - _look_last
		_look_last = pos
		var p = _player()
		if p != null:
			p.add_look(rel * look_sensitivity)


func _up(id: int) -> void:
	if _held.has(id):
		var b = _held[id]
		_held.erase(id)
		if is_instance_valid(b):
			b.set_down(false)
			_send(b.action, false)
	if id == _joy_id:
		_joy_id = -1
		_joy_vec = Vector2.ZERO
		_apply_move()
		_reset_joystick()
	if id == _look_id:
		_look_id = -1


func _send(action: String, down: bool) -> void:
	var p = _player()
	match action:
		"attack", "jump", "sprint", "block":
			if p != null:
				p.set_touch_action(action, down)
		"interact":
			if down and p != null:
				p.interact()
		"toggle_view":
			if down and p != null:
				p.toggle_view()
		"pause", "inventory", "crafting", "map", "journal":
			var h = _hud()
			if down and h != null:
				h.toggle_screen(action)


func _apply_move() -> void:
	var p = _player()
	if p != null:
		p.touch_move = _joy_vec


func _update_joystick() -> void:
	_apply_move()
	joy_base.global_position = _joy_origin - joy_base.size * 0.5
	joy_knob.global_position = _joy_origin + _joy_vec * joystick_travel - joy_knob.size * 0.5
	joystick.modulate.a = 1.0


func _reset_joystick() -> void:
	if joystick == null:
		return
	var c := joystick.size * 0.5
	joy_base.position = c - joy_base.size * 0.5
	joy_knob.position = c - joy_knob.size * 0.5
	joystick.modulate.a = 0.6
