extends CanvasLayer

const TITLES := {
	"pause": "Paused",
	"inventory": "Inventory",
	"crafting": "Crafting",
	"map": "World Map",
	"journal": "Discovery Journal",
}

var world: SurvivalWorld
var panel_kind := ""
var map_zoom := 8.0
var _msgs: Array = []
var _msg_t := 0.0
var _refresh_t := 0.0
var _cross_t := 0.0

@onready var bars := {
	"health": %HealthBar,
	"hunger": %HungerBar,
	"thirst": %ThirstBar,
	"stamina": %StaminaBar,
}
@onready var pages := {
	"pause": %PausePage,
	"inventory": %InventoryPage,
	"crafting": %CraftingPage,
	"map": %MapPage,
	"journal": %JournalPage,
}
@onready var crosshair: Label = %Crosshair
@onready var damage_flash: ColorRect = %DamageFlash
@onready var info_label: Label = %InfoLabel
@onready var target_label: Label = %TargetLabel
@onready var message_label: Label = %MessageLabel
@onready var vehicle_label: Label = %VehicleLabel
@onready var save_label: Label = %SaveLabel
@onready var key_hint: Label = %KeyHint
@onready var panel: PanelContainer = %Panel
@onready var panel_title: Label = %PanelTitle
@onready var inventory_list: VBoxContainer = %InventoryList
@onready var repair_button: Button = %RepairButton
@onready var stations_label: Label = %StationsLabel
@onready var recipe_list: VBoxContainer = %RecipeList
@onready var map_image: TextureRect = %MapImage
@onready var journal_info: Label = %JournalInfo
@onready var journal_list: VBoxContainer = %JournalList
@onready var pause_touch_toggle: CheckButton = %PauseTouchToggle
@onready var touch = %TouchControls


func _ready() -> void:
	panel.visible = false
	save_label.visible = false
	Game.message.connect(_on_message)
	Game.inventory_changed.connect(_on_inventory_changed)
	Game.settings_changed.connect(_on_settings_changed)
	_on_settings_changed()


func _on_settings_changed() -> void:
	key_hint.visible = not Game.touch_enabled()
	pause_touch_toggle.set_pressed_no_signal(Game.touch_enabled())


func _on_inventory_changed() -> void:
	if panel.visible:
		_rebuild()


func _on_message(t: String) -> void:
	_msgs.append(t)
	if _msgs.size() > 4:
		_msgs.pop_front()
	_msg_t = 5.0


func set_target_text(t: String) -> void:
	target_label.text = t


func set_vehicle_text(t: String) -> void:
	vehicle_label.text = t


func flash_attack() -> void:
	_cross_t = 0.18


func flash_damage() -> void:
	damage_flash.color.a = 0.35


func show_save_indicator(checkpoint: bool) -> void:
	save_label.text = "Checkpoint saved" if checkpoint else "Game saved"
	save_label.visible = true
	await get_tree().create_timer(2.0, true).timeout
	save_label.visible = false


func _process(delta: float) -> void:
	damage_flash.color.a = maxf(damage_flash.color.a - delta * 1.6, 0.0)
	_cross_t = maxf(_cross_t - delta, 0.0)
	crosshair.modulate = Color(1, 1, 1, 0.85).lerp(Color(1.0, 0.75, 0.35, 1.0), _cross_t / 0.18)
	for k in bars:
		bars[k].value = Game.stats[k]
	if world == null or world.player == null:
		return
	var day := int(Clock.age_seconds / Clock.SECONDS_PER_DAY) + 1
	var temp := "Body %.1f C  Env %.0f C" % [Game.stats["temp"], Game.stats.get("env", 20.0)]
	info_label.text = "Year %d - %s  %s\nWeather: %s\nDay %d\n%s\nEquipped: %s" % [Clock.year(), Clock.season_name(), Clock.hour_string(), world.weather, day, temp, _equip_text()]
	_msg_t -= delta
	if _msg_t <= 0.0:
		_msgs.clear()
	message_label.text = "\n".join(_msgs)
	if panel.visible and panel_kind == "map":
		_refresh_t -= delta
		if _refresh_t <= 0.0:
			_refresh_t = 0.5
			_draw_map()


func _equip_text() -> String:
	if Game.equipped == "":
		return "bare hands"
	return "%s (%d)" % [Game.ITEMS[Game.equipped]["name"], int(Game.durability.get(Game.equipped, 0))]


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if panel.visible:
			close_screen()
		else:
			open_screen("pause")
	elif e.is_action_pressed("inventory"):
		toggle_screen("inventory")
	elif e.is_action_pressed("crafting"):
		toggle_screen("crafting")
	elif e.is_action_pressed("map"):
		toggle_screen("map")
	elif e.is_action_pressed("journal"):
		toggle_screen("journal")
	elif panel.visible and panel_kind == "map" and e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_on_zoom_in_pressed()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_on_zoom_out_pressed()


func toggle_screen(kind: String) -> void:
	if panel.visible and panel_kind == kind:
		close_screen()
	else:
		open_screen(kind)


func open_screen(kind: String) -> void:
	if not pages.has(kind):
		return
	if not panel.visible:
		Audio.play("ui_open", randf_range(0.97, 1.03), -6.0)
	panel_kind = kind
	panel.visible = true
	panel_title.text = TITLES[kind]
	for k in pages:
		pages[k].visible = k == kind
	get_tree().paused = true
	Clock.running = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	touch.set_paused(true)
	_rebuild()


func close_screen() -> void:
	if not panel.visible:
		return
	Audio.play("ui_close", randf_range(0.97, 1.03), -6.0)
	panel.visible = false
	panel_kind = ""
	map_image.texture = null
	get_tree().paused = false
	Clock.running = true
	if not Game.touch_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	touch.set_paused(false)


func _click() -> void:
	Audio.play("ui_click", randf_range(0.97, 1.05), -5.0)


func _on_close_pressed() -> void:
	_click()
	close_screen()


func _on_save_pressed() -> void:
	_click()
	world.save_world(true)
	Game.say("World saved")


func _on_quit_pressed() -> void:
	_click()
	world.quit_to_menu()


func _on_touch_toggled(on: bool) -> void:
	_click()
	Game.set_touch_enabled(on)


func _on_repair_pressed() -> void:
	_click()
	Game.repair_equipped()
	_rebuild()


func _on_zoom_in_pressed() -> void:
	map_zoom = maxf(map_zoom / 1.3, 1.5)
	_draw_map()


func _on_zoom_out_pressed() -> void:
	map_zoom = minf(map_zoom * 1.3, 64.0)
	_draw_map()


func _rebuild() -> void:
	match panel_kind:
		"inventory": _fill_inventory()
		"crafting": _fill_crafting()
		"map": _draw_map()
		"journal": _fill_journal()


func _clear(box: Container) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _list_button(box: Container, text: String, cb: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(func():
		_click()
		cb.call())
	box.add_child(b)
	return b


func _list_label(box: Container, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)


func _fill_inventory() -> void:
	_clear(inventory_list)
	if Game.inventory.is_empty():
		_list_label(inventory_list, "Empty. Gather fibre from plants, chop trees and mine rocks.")
	for item in Game.inventory:
		var d: Dictionary = Game.ITEMS.get(item, {"name": item})
		var text := "%s x%d" % [d["name"], Game.inventory[item]]
		if d.has("dur"):
			text += "  [dur %d/%d]" % [int(Game.durability.get(item, 0)), int(d["dur"])]
			if Game.equipped == item:
				text += "  (equipped)"
		_list_button(inventory_list, text, _use_item.bind(item))
	repair_button.visible = Game.equipped != ""


func _use_item(item: String) -> void:
	var d: Dictionary = Game.ITEMS.get(item, {})
	if d.has("tool"):
		Game.equipped = "" if Game.equipped == item else item
		_rebuild()
	elif d.has("food") or d.has("thirst"):
		world.player.eat(item)
		_rebuild()
	elif d.has("place"):
		close_screen()
		world.player.begin_place(item)


func _fill_crafting() -> void:
	_clear(recipe_list)
	var near: Array = world.nearby_stations(world.player.global_position)
	stations_label.text = "Nearby stations: %s" % (", ".join(near) if near.size() > 0 else "none")
	for r in Game.RECIPES:
		var cost: Array = []
		for k in r["cost"]:
			cost.append("%d %s" % [r["cost"][k], Game.ITEMS[k]["name"]])
		var txt := "%s  <-  %s" % [Game.ITEMS[r["id"]]["name"], ", ".join(cost)]
		if r["station"] != "":
			txt += "   [needs %s]" % r["station"]
		_list_button(recipe_list, txt, _craft.bind(r, near), not Game.can_craft(r, near))


func _craft(rec: Dictionary, near: Array) -> void:
	if Game.craft(rec, near):
		_rebuild()


func _fill_journal() -> void:
	_clear(journal_list)
	journal_info.text = "World: %s   Seed: %s   Age: %d years" % [Game.world_info.get("name", "?"), str(Game.world_info.get("seed", "?")), Clock.year()]
	for d in Game.discoveries:
		_list_label(journal_list, "Year %d: %s" % [d["year"], d["title"]])


func _draw_map() -> void:
	if world == null or world.player == null:
		return
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var p: Vector3 = world.player.global_position
	for j in range(n):
		for i in range(n):
			var wx := p.x + (i - n / 2) * map_zoom
			var wz := p.z + (j - n / 2) * map_zoom
			var h: float = world.gen.height(wx, wz)
			var c: Color = world.gen.biome_color(world.gen.biome(wx, wz, h))
			if h < 0.0:
				c = Color(0.1, 0.25, 0.45).lerp(Color(0.2, 0.4, 0.6), clampf((h + 40.0) / 40.0, 0.0, 1.0))
			img.set_pixel(i, j, c)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			img.set_pixel(n / 2 + dx, n / 2 + dz, Color.WHITE)
	map_image.texture = ImageTexture.create_from_image(img)
