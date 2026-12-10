extends Node

signal inventory_changed
signal message(text: String)
signal discovery_added(id: String)
signal settings_changed

const ITEMS := {
	"wood": {"name": "Wood", "stack": 99},
	"stone": {"name": "Stone", "stack": 99},
	"fiber": {"name": "Plant Fiber", "stack": 99},
	"berries": {"name": "Wild Berries", "stack": 30, "food": 18.0, "thirst": 2.0},
	"raw_meat": {"name": "Raw Meat", "stack": 20, "food": 22.0, "sick": 0.35},
	"cooked_meat": {"name": "Cooked Meat", "stack": 20, "food": 45.0},
	"canned_food": {"name": "Canned Food", "stack": 20, "food": 40.0},
	"dirty_water": {"name": "Dirty Water", "stack": 10, "thirst": 35.0, "sick": 0.5},
	"clean_water": {"name": "Clean Water", "stack": 10, "thirst": 45.0},
	"stone_axe": {"name": "Stone Axe", "tool": "axe", "tier": 1, "dmg": 14.0, "dur": 60},
	"improved_axe": {"name": "Improved Axe", "tool": "axe", "tier": 2, "dmg": 22.0, "dur": 110},
	"advanced_axe": {"name": "Advanced Axe", "tool": "axe", "tier": 3, "dmg": 32.0, "dur": 180},
	"stone_knife": {"name": "Stone Knife", "tool": "knife", "tier": 1, "dmg": 9.0, "dur": 50},
	"hammer": {"name": "Hammer", "tool": "hammer", "tier": 1, "dmg": 8.0, "dur": 80},
	"torch": {"name": "Torch", "tool": "light", "tier": 1, "dmg": 3.0, "dur": 90},
	"bow": {"name": "Bow", "tool": "bow", "tier": 1, "dmg": 25.0, "dur": 70},
	"arrow": {"name": "Arrow", "stack": 40},
	"backpack": {"name": "Backpack", "stack": 1},
	"workbench": {"name": "Workbench", "place": "workbench"},
	"campfire": {"name": "Campfire", "place": "campfire"},
	"cabin_kit": {"name": "Cabin Kit", "place": "cabin"},
	"fuel_can": {"name": "Fuel Can", "stack": 5, "fuel": 40.0},
}

const RECIPES := [
	{"id": "stone_axe", "out": 1, "cost": {"wood": 3, "stone": 2}, "station": ""},
	{"id": "stone_knife", "out": 1, "cost": {"wood": 1, "stone": 1}, "station": ""},
	{"id": "torch", "out": 1, "cost": {"wood": 1, "fiber": 1}, "station": ""},
	{"id": "campfire", "out": 1, "cost": {"wood": 5, "stone": 3}, "station": ""},
	{"id": "workbench", "out": 1, "cost": {"wood": 10, "stone": 5}, "station": ""},
	{"id": "hammer", "out": 1, "cost": {"wood": 2, "stone": 2}, "station": "workbench"},
	{"id": "bow", "out": 1, "cost": {"wood": 3, "fiber": 4}, "station": "workbench"},
	{"id": "arrow", "out": 3, "cost": {"wood": 1, "stone": 1}, "station": "workbench"},
	{"id": "backpack", "out": 1, "cost": {"fiber": 6, "wood": 2}, "station": "workbench"},
	{"id": "improved_axe", "out": 1, "cost": {"stone_axe": 1, "stone": 4, "fiber": 2}, "station": "workbench"},
	{"id": "advanced_axe", "out": 1, "cost": {"improved_axe": 1, "stone": 8, "fiber": 4, "wood": 4}, "station": "workbench"},
	{"id": "cabin_kit", "out": 1, "cost": {"wood": 30, "stone": 10, "fiber": 8}, "station": "workbench"},
	{"id": "cooked_meat", "out": 1, "cost": {"raw_meat": 1}, "station": "campfire"},
	{"id": "clean_water", "out": 1, "cost": {"dirty_water": 1}, "station": "campfire"},
]

var world_id: String = ""
var world_info: Dictionary = {}
var inventory: Dictionary = {}
var durability: Dictionary = {}
var equipped: String = ""
var discoveries: Array = []
var stats := {"health": 100.0, "hunger": 100.0, "thirst": 100.0, "stamina": 100.0, "temp": 37.0, "fatigue": 100.0, "sick": 0.0}
var settings := {"fov": 75.0, "view_chunks": 3, "mouse_sens": 0.003, "volume": 0.8}
var last_save_text: String = ""

func _ready() -> void:
	_load_settings()
	if settings.has("force_touch"):
		if bool(settings["force_touch"]):
			settings["touch_controls"] = true
		settings.erase("force_touch")
	if not settings.has("touch_controls"):
		settings["touch_controls"] = is_touch_device()


func is_touch_device() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func touch_enabled() -> bool:
	return bool(settings.get("touch_controls", false))


func set_touch_enabled(on: bool) -> void:
	settings["touch_controls"] = on
	save_settings()
	settings_changed.emit()


func count(item: String) -> int:
	return int(inventory.get(item, 0))

func add_item(item: String, n: int = 1) -> void:
	inventory[item] = count(item) + n
	if ITEMS.get(item, {}).has("dur") and not durability.has(item):
		durability[item] = ITEMS[item]["dur"]
	inventory_changed.emit()

func remove_item(item: String, n: int = 1) -> bool:
	if count(item) < n:
		return false
	inventory[item] = count(item) - n
	if inventory[item] <= 0:
		inventory.erase(item)
		if equipped == item:
			equipped = ""
	inventory_changed.emit()
	return true

func can_craft(r: Dictionary, near: Array) -> bool:
	for k in r["cost"]:
		if count(k) < int(r["cost"][k]):
			return false
	var st: String = r["station"]
	return st == "" or near.has(st)

func craft(r: Dictionary, near: Array) -> bool:
	if not can_craft(r, near):
		return false
	for k in r["cost"]:
		remove_item(k, int(r["cost"][k]))
	add_item(r["id"], int(r["out"]))
	if ITEMS[r["id"]].has("dur"):
		durability[r["id"]] = ITEMS[r["id"]]["dur"]
	say("Crafted " + ITEMS[r["id"]]["name"])
	return true

func damage_equipped(amount: int = 1) -> void:
	if equipped == "" or not durability.has(equipped):
		return
	durability[equipped] = int(durability[equipped]) - amount
	if durability[equipped] <= 0:
		say(ITEMS[equipped]["name"] + " broke")
		var e := equipped
		durability.erase(e)
		remove_item(e, 1)

func repair_equipped() -> void:
	if equipped != "" and count("fiber") >= 2 and count("wood") >= 1:
		remove_item("fiber", 2); remove_item("wood", 1)
		durability[equipped] = ITEMS[equipped]["dur"]
		say("Repaired " + ITEMS[equipped]["name"])

func say(t: String) -> void:
	message.emit(t)

func add_discovery(id: String, title: String) -> void:
	for d in discoveries:
		if d["id"] == id:
			return
	discoveries.append({"id": id, "title": title, "year": Clock.year()})
	discovery_added.emit(id)
	say("Discovered: " + title)

func reset_player() -> void:
	inventory = {}
	durability = {}
	equipped = ""
	discoveries = []
	stats = {"health": 100.0, "hunger": 100.0, "thirst": 100.0, "stamina": 100.0, "temp": 37.0, "fatigue": 100.0, "sick": 0.0}

func collect_state(player_pos: Vector3, player_yaw: float) -> Dictionary:
	return {
		"world_clock": {"age_seconds": Clock.age_seconds, "version": Saves.SAVE_VERSION},
		"player_data": {"pos": [player_pos.x, player_pos.y, player_pos.z], "yaw": player_yaw, "stats": stats, "equipped": equipped, "durability": durability},
		"inventory": {"items": inventory},
		"discoveries": {"list": discoveries},
	}

func apply_state(s: Dictionary) -> void:
	reset_player()
	if s.has("world_clock"):
		Clock.reset(float(s["world_clock"].get("age_seconds", 0.0)))
	else:
		Clock.reset(0.0)
	if s.has("player_data"):
		var pd: Dictionary = s["player_data"]
		for k in pd.get("stats", {}):
			stats[k] = float(pd["stats"][k])
		equipped = str(pd.get("equipped", ""))
		for k in pd.get("durability", {}):
			durability[k] = int(pd["durability"][k])
	if s.has("inventory"):
		for k in s["inventory"].get("items", {}):
			inventory[k] = int(s["inventory"]["items"][k])
	if s.has("discoveries"):
		discoveries = s["discoveries"].get("list", [])
	inventory_changed.emit()

func _load_settings() -> void:
	var v = Saves.read_json_raw("user://settings.json")
	if v is Dictionary:
		for k in v:
			settings[k] = v[k]

func save_settings() -> void:
	Saves.write_json_atomic("user://settings.json", settings)
