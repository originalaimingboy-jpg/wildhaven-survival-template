extends Panel

@export var action := ""
@export var idle_alpha := 0.75


func _ready() -> void:
	add_to_group("touch_button")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size * 0.5
	set_down(false)


func set_down(down: bool) -> void:
	self_modulate.a = 1.0 if down else idle_alpha
	scale = Vector2.ONE * (0.92 if down else 1.0)
