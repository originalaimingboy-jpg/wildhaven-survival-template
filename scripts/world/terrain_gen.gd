class_name TerrainGen
extends RefCounted

const CHUNK_SIZE := 32.0
const RES := 24
const WATER_LEVEL := 0.0

var seed_value: int
var n_cont := FastNoiseLite.new()
var n_hill := FastNoiseLite.new()
var n_temp := FastNoiseLite.new()
var n_moist := FastNoiseLite.new()
var n_river := FastNoiseLite.new()
var n_settle := FastNoiseLite.new()

func _init(s: int) -> void:
	seed_value = s
	_cfg(n_cont, s, 0.0016, 4)
	_cfg(n_hill, s + 11, 0.012, 3)
	_cfg(n_temp, s + 23, 0.0009, 2)
	_cfg(n_moist, s + 37, 0.0011, 2)
	_cfg(n_river, s + 51, 0.0028, 2)
	_cfg(n_settle, s + 77, 0.0014, 1)

func _cfg(n: FastNoiseLite, s: int, f: float, oct: int) -> void:
	n.seed = s
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = f
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = oct

func height(x: float, z: float) -> float:
	var c := n_cont.get_noise_2d(x, z)
	var h := c * 42.0 + n_hill.get_noise_2d(x, z) * 7.0
	if c > 0.28:
		h += (c - 0.28) * 150.0
	var r: float = absf(n_river.get_noise_2d(x, z))
	if r < 0.025 and c > -0.05 and c < 0.35:
		h = lerpf(h, -2.5, (1.0 - r / 0.025) * 0.85)
	return h

func temperature(x: float, z: float, h: float) -> float:
	return n_temp.get_noise_2d(x, z) * 1.6 - maxf(h - 20.0, 0.0) * 0.012

func moisture(x: float, z: float) -> float:
	return n_moist.get_noise_2d(x, z) * 1.6

func biome(x: float, z: float, h: float) -> String:
	if h < -1.0:
		return "ocean"
	if h < 1.6:
		return "beach"
	var t := temperature(x, z, h)
	var m := moisture(x, z)
	if h > 62.0 or t < -0.55:
		return "snow"
	if h > 38.0:
		return "mountain"
	if t > 0.4 and m < 0.1:
		return "desert"
	if m > 0.5 and h < 9.0:
		return "swamp"
	if m > 0.05:
		return "forest"
	return "plains"

func biome_color(b: String) -> Color:
	match b:
		"ocean": return Color(0.18, 0.28, 0.32)
		"beach": return Color(0.76, 0.70, 0.52)
		"snow": return Color(0.90, 0.93, 0.96)
		"mountain": return Color(0.42, 0.41, 0.40)
		"desert": return Color(0.78, 0.65, 0.40)
		"swamp": return Color(0.25, 0.32, 0.20)
		"forest": return Color(0.20, 0.36, 0.17)
	return Color(0.35, 0.50, 0.24)

func settlement_kind(cell: Vector2i) -> int:
	var cx := (cell.x + 0.5) * 128.0
	var cz := (cell.y + 0.5) * 128.0
	var h := height(cx, cz)
	if h < 3.0 or h > 28.0:
		return -1
	var v := n_settle.get_noise_2d(cell.x * 91.0, cell.y * 91.0)
	if v > 0.28:
		return 2
	if v > 0.0:
		var hh := hash([seed_value, cell.x, cell.y, 5]) % 100
		if hh < 45:
			return 1
	return -1

static func chunk_seed(world_seed: int, cx: int, cz: int) -> int:
	return hash([world_seed, cx, cz])
