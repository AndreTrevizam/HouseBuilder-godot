class_name HourSlider
extends HSlider
## Escolhe a hora do dia sobre as cores que o céu terá.

const DAY_CYCLE: DayCycle = preload("res://environment/day_cycle.tres")
const TRACK_HEIGHT := 5.0


func _ready() -> void:
	max_value = 23.75
	step = 0.25
	scrollable = false
	add_theme_stylebox_override("slider", _sky_track())
	add_theme_stylebox_override("grabber_area", StyleBoxEmpty.new())
	add_theme_stylebox_override("grabber_area_highlight", StyleBoxEmpty.new())
	value_changed.connect(func(hour: float) -> void: Room.set_ambience(hour, Room.weather))
	Room.ambience_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	set_value_no_signal(Room.hour)


func _sky_track() -> StyleBoxTexture:
	var colors := GradientTexture1D.new()
	colors.gradient = DAY_CYCLE.sky_horizon
	var track := StyleBoxTexture.new()
	track.texture = colors
	track.content_margin_top = TRACK_HEIGHT
	track.content_margin_bottom = TRACK_HEIGHT
	return track
