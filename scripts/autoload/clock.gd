extends Node

signal year_changed(year: int)
signal decade_reached(year: int)

const SECONDS_PER_YEAR := 720.0
const SECONDS_PER_DAY := 240.0
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]

var age_seconds: float = 0.0
var running: bool = false
var _last_year: int = 0

func reset(age: float = 0.0) -> void:
	age_seconds = age
	_last_year = year()
	running = false

func _process(delta: float) -> void:
	if not running:
		return
	age_seconds += delta
	var y := year()
	if y != _last_year:
		_last_year = y
		year_changed.emit(y)
		if y % 10 == 0:
			decade_reached.emit(y)

func year() -> int:
	return int(floor(age_seconds / SECONDS_PER_YEAR))

func year_progress() -> float:
	return fposmod(age_seconds, SECONDS_PER_YEAR) / SECONDS_PER_YEAR

func season_index() -> int:
	return int(year_progress() * 4.0) % 4

func season_name() -> String:
	return SEASONS[season_index()]

func day_fraction() -> float:
	return fposmod(age_seconds / SECONDS_PER_DAY + 0.3, 1.0)

func hour_string() -> String:
	var f := day_fraction() * 24.0
	return "%02d:%02d" % [int(f), int((f - floor(f)) * 60.0)]

func is_night() -> bool:
	var f := day_fraction()
	return f < 0.22 or f > 0.8

func age_years_float() -> float:
	return age_seconds / SECONDS_PER_YEAR
