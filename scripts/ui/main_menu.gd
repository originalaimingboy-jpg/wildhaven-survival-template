extends Control

var worlds: Array = []

@onready var main_screen: Control = %MainScreen
@onready var worlds_screen: Control = %WorldsScreen
@onready var create_screen: Control = %CreateScreen
@onready var settings_screen: Control = %SettingsScreen
@onready var world_list: ItemList = %WorldList
@onready var world_info: Label = %WorldInfo
@onready var name_edit: LineEdit = %NameEdit
@onready var seed_edit: LineEdit = %SeedEdit
@onready var difficulty: OptionButton = %Difficulty
@onready var fov_slider: HSlider = %FovSlider
@onready var view_slider: HSlider = %ViewSlider
@onready var sens_slider: HSlider = %SensSlider
@onready var volume_slider: HSlider = %VolumeSlider
@onready var touch_toggle: CheckButton = %TouchToggle
@onready var delete_confirm: ConfirmationDialog = %DeleteConfirm


func _ready() -> void:
	Clock.running = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_show(main_screen)


func _show(screen: Control) -> void:
	for s in [main_screen, worlds_screen, create_screen, settings_screen]:
		s.visible = s == screen


func _click() -> void:
	Audio.play("ui_click", randf_range(0.97, 1.05), -5.0)


func _on_play_pressed() -> void:
	_click()
	_refresh_worlds()
	_show(worlds_screen)


func _on_create_pressed() -> void:
	_click()
	name_edit.text = "New World"
	seed_edit.text = ""
	difficulty.select(1)
	_show(create_screen)


func _on_settings_pressed() -> void:
	_click()
	fov_slider.value = float(Game.settings.get("fov", 75.0))
	view_slider.value = int(Game.settings.get("view_chunks", 3))
	sens_slider.value = float(Game.settings.get("mouse_sens", 0.003))
	volume_slider.value = float(Game.settings.get("volume", 0.8))
	touch_toggle.button_pressed = Game.touch_enabled()
	_show(settings_screen)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_back_pressed() -> void:
	_click()
	_show(main_screen)


func _refresh_worlds() -> void:
	worlds = Saves.list_worlds()
	world_list.clear()
	for w in worlds:
		world_list.add_item(str(w.get("name", w["id"])))
	world_info.text = "Pick a world to see its details." if not worlds.is_empty() else "No worlds yet. Make one from Create New World."


func _on_world_selected(i: int) -> void:
	var w: Dictionary = worlds[i]
	var st := Saves.load_state(w["id"])
	var age := float(st.get("world_clock", {}).get("age_seconds", 0.0))
	var disc: int = st.get("discoveries", {}).get("list", []).size()
	world_info.text = "Seed: %s\nDifficulty: %s\nWorld age: %d years\nDiscovered locations: %d" % [str(w.get("seed")), w.get("difficulty", "Normal"), int(age / Clock.SECONDS_PER_YEAR), disc]


func _selected() -> Dictionary:
	var s := world_list.get_selected_items()
	if s.is_empty():
		return {}
	return worlds[s[0]]


func _on_play_selected_pressed() -> void:
	_click()
	var w := _selected()
	if w.is_empty():
		return
	Game.world_id = w["id"]
	Game.world_info = w
	var st := Saves.load_state(w["id"])
	if st.is_empty():
		st = Saves.latest_checkpoint(w["id"])
	Game.apply_state(st)
	get_tree().change_scene_to_file("res://scenes/world.tscn")


func _on_delete_pressed() -> void:
	_click()
	var w := _selected()
	if w.is_empty():
		return
	delete_confirm.dialog_text = "Delete world '%s' for good? This can't be undone." % w.get("name", w["id"])
	delete_confirm.popup_centered()


func _on_delete_confirmed() -> void:
	var w := _selected()
	if not w.is_empty():
		Saves.delete_world(w["id"])
	_refresh_worlds()


func _on_random_seed_pressed() -> void:
	_click()
	seed_edit.text = str(randi() % 1000000000)


func _on_create_world_pressed() -> void:
	_click()
	var s := seed_edit.text.strip_edges()
	var seed_value: int
	if s == "":
		seed_value = randi() % 1000000000
	elif s.is_valid_int():
		seed_value = int(s)
	else:
		seed_value = absi(hash(s)) % 1000000000
	var id := Saves.create_world(name_edit.text, seed_value, difficulty.get_item_text(difficulty.selected))
	var w = Saves.read_json(Saves.world_dir(id) + "/world_info.json")
	if not (w is Dictionary):
		return
	w["id"] = id
	Game.world_id = id
	Game.world_info = w
	Game.reset_player()
	Clock.reset(0.0)
	get_tree().change_scene_to_file("res://scenes/world.tscn")


func _on_volume_changed(v: float) -> void:
	Audio.set_volume(v)


func _on_save_settings_pressed() -> void:
	_click()
	Game.settings["fov"] = fov_slider.value
	Game.settings["view_chunks"] = int(view_slider.value)
	Game.settings["mouse_sens"] = sens_slider.value
	Game.settings["volume"] = volume_slider.value
	Game.set_touch_enabled(touch_toggle.button_pressed)
	_show(main_screen)
