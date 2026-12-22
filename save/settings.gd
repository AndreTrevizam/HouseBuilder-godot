extends Node
## Preferências do jogador neste aparelho: qualidade gráfica, som e o último cômodo aberto.

signal quality_changed
signal sound_changed

const FILE := "user://settings.cfg"
const LEVELS: Array[Quality] = [
	preload("res://save/qualities/low.tres"),
	preload("res://save/qualities/medium.tres"),
	preload("res://save/qualities/high.tres"),
]
const AUTO := "auto"
const SLOW_SECONDS := 6.0

var quality := LEVELS[2]
## "auto" ou o id de um dos níveis.
var quality_choice := AUTO
var volume := 0.7
var is_muted := false
var is_radio_on := false
var last_room := ""

var _file := ConfigFile.new()
var _slow_for := 0.0


func _ready() -> void:
	_file.load(FILE)
	volume = _file.get_value("sound", "volume", volume)
	is_muted = _file.get_value("sound", "muted", is_muted)
	is_radio_on = _file.get_value("sound", "radio", is_radio_on)
	last_room = _file.get_value("room", "last", last_room)
	get_window().size_changed.connect(_fit_screen)
	set_quality(_file.get_value("graphics", "quality", AUTO))


func save() -> void:
	_file.set_value("sound", "volume", volume)
	_file.set_value("sound", "muted", is_muted)
	_file.set_value("sound", "radio", is_radio_on)
	_file.set_value("room", "last", last_room)
	_file.set_value("graphics", "quality", quality_choice)
	_file.save(FILE)


func set_quality(choice: String) -> void:
	quality_choice = choice
	quality = LEVELS[1] if is_touch_device() else LEVELS[2]
	for level in LEVELS:
		if level.id == choice:
			quality = level
	_apply_quality()
	save()


func set_sound(new_volume: float, muted: bool, radio: bool) -> void:
	volume = new_volume
	is_muted = muted
	is_radio_on = radio
	sound_changed.emit()
	save()


func is_touch_device() -> bool:
	return DisplayServer.is_touchscreen_available()


func _apply_quality() -> void:
	_slow_for = 0.0
	Engine.max_fps = mini(quality.max_fps, 30) if is_touch_device() else quality.max_fps
	get_viewport().msaa_3d = quality.msaa
	RenderingServer.directional_shadow_atlas_set_size(quality.shadow_size, true)
	_fit_screen()
	quality_changed.emit()


# A interface usa a resolução cheia da tela; só o 3D é reduzido.
func _fit_screen() -> void:
	var pixel_ratio := maxf(1.0, DisplayServer.screen_get_scale())
	get_window().content_scale_factor = pixel_ratio
	get_viewport().scaling_3d_scale = minf(1.0, quality.max_pixel_ratio / pixel_ratio)


# No automático, baixa um nível quando o jogo fica lento por vários segundos seguidos.
func _process(delta: float) -> void:
	if quality_choice != AUTO or quality == LEVELS[0]:
		return
	var is_slow := delta < 0.2 and delta > 1.25 / Engine.max_fps
	_slow_for = maxf(0.0, _slow_for + (delta if is_slow else -delta))
	if _slow_for > SLOW_SECONDS:
		quality = LEVELS[LEVELS.find(quality) - 1]
		_apply_quality()
