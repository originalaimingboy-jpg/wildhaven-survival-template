extends Node

const DIR := "res://assets/audio/"
const BED_GAIN := {
	"wind_loop": 0.55,
	"birds_loop": 0.55,
	"night_loop": 0.60,
	"ocean_loop": 0.55,
	"rain_loop": 0.60,
	"fire_loop": 0.65,
}

var _pool: Array = []
var _pool_i := 0
var _beds: Dictionary = {}
var _target: Dictionary = {}
var _streams: Dictionary = {}
var _weather := "clear"
var _night := false
var _biome := "plains"
var _near_fire := false
var _near_ocean := false
var _thunder_cd := 0.0
var _bird_cd := 6.0


func _ready() -> void:
	set_volume(float(Game.settings.get("volume", 0.8)))
	_pool = $Pool.get_children()
	for b in $Beds.get_children():
		var player := b as AudioStreamPlayer
		_beds[str(player.name)] = player
		_target[str(player.name)] = 0.0
		if not player.playing:
			player.play()
	_refresh_targets()


func _load_stream(n: String) -> AudioStream:
	if _streams.has(n):
		return _streams[n]
	var path := DIR + n + ".wav"
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	_streams[n] = s
	return s


func play(n: String, pitch := 1.0, db := 0.0) -> void:
	if _pool.is_empty():
		return
	var s := _load_stream(n)
	if s == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_i]
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stream = s
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.volume_db = db - 4.0
	p.play()


func play_at(n: String, pos: Vector3, listener: Vector3, pitch := 1.0, db := 0.0, max_dist := 45.0) -> void:
	var d := pos.distance_to(listener)
	if d > max_dist:
		return
	play(n, pitch, db + linear_to_db(maxf(1.0 - d / max_dist, 0.02)))


func set_volume(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(clampf(v, 0.0, 1.0), 0.0001)))


func set_environment(weather: String, night: bool, biome: String, near_fire: bool, near_ocean: bool) -> void:
	_weather = weather
	_night = night
	_biome = biome
	_near_fire = near_fire
	_near_ocean = near_ocean
	_refresh_targets()


func _refresh_targets() -> void:
	var rain := _weather == "rain" or _weather == "storm"
	var storm := _weather == "storm"
	var forest := _biome == "forest" or _biome == "swamp"
	_target["wind_loop"] = 0.35 + (0.35 if rain else 0.0) + (0.45 if storm else 0.0)
	_target["rain_loop"] = 0.55 if rain else 0.0
	_target["birds_loop"] = 0.0 if (_night or rain) else (0.55 if forest else 0.28)
	_target["night_loop"] = 0.55 if _night else 0.0
	_target["ocean_loop"] = 0.55 if _near_ocean else 0.0
	_target["fire_loop"] = 0.65 if _near_fire else 0.0


func _process(delta: float) -> void:
	_thunder_cd = maxf(_thunder_cd - delta, 0.0)
	_bird_cd -= delta
	for n in _beds:
		var b: AudioStreamPlayer = _beds[n]
		var want := float(_target.get(n, 0.0)) * float(BED_GAIN.get(n, 0.5))
		var cur := db_to_linear(b.volume_db) if b.volume_db > -79.0 else 0.0
		var nxt := move_toward(cur, want, delta * 0.35)
		b.volume_db = linear_to_db(maxf(nxt, 0.0001)) if nxt > 0.001 else -80.0
	if _bird_cd <= 0.0 and not _night and _weather == "clear":
		_bird_cd = randf_range(7.0, 18.0)
		if randf() < 0.6:
			play("birds_loop", randf_range(0.95, 1.15), -14.0)


func thunder() -> void:
	if _thunder_cd > 0.0:
		return
	_thunder_cd = randf_range(6.0, 14.0)
	play("thunder", randf_range(0.85, 1.05), -2.0)


func step(surface: String) -> void:
	var n := "step_" + surface
	if surface == "grass":
		n = "step_grass_%d" % (1 + int(randf() * 3.0))
	if _load_stream(n) == null:
		n = "step_dirt"
	play(n, randf_range(0.9, 1.12), -8.0)
