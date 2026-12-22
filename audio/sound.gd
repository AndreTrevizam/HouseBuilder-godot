extends Node
## Toca os sons do ambiente conforme a hora e o clima, e a rádio quando houver músicas.

const FADE_SECONDS := 1.0
const RADIO_VOLUME := 0.6

## Coloque músicas aqui para a rádio aparecer no painel Ambiente.
@export var radio_tracks: Array[AudioStream] = []

var _track := 0
var _fades: Dictionary[AudioStreamPlayer, Tween] = {}


func _ready() -> void:
	Room.ambience_changed.connect(_mix)
	Settings.sound_changed.connect(_apply_settings)
	$Radio.finished.connect(_play_next_track)
	_apply_settings()
	_mix()


func has_radio() -> bool:
	return not radio_tracks.is_empty()


func play_thunder() -> void:
	await get_tree().create_timer(randf_range(0.5, 2.0)).timeout
	$Thunder.play()


func _mix() -> void:
	var weather := Room.weather
	var is_day := Room.hour >= 6.0 and Room.hour < 17.0
	_fade($Rain, weather.rain_volume)
	_fade($Wind, weather.wind_volume)
	_fade($Birds, 0.4 if weather.birds_sing and is_day else 0.0)
	_fade($Crickets, 0.5 if weather.crickets_sing and DayCycle.is_night(Room.hour) else 0.0)


func _fade(player: AudioStreamPlayer, volume: float) -> void:
	if volume > 0.0 and not player.playing:
		player.volume_linear = 0.0
		player.play()
	if player in _fades:
		_fades[player].kill()
	var fade := create_tween()
	_fades[player] = fade
	fade.tween_property(player, "volume_linear", volume, FADE_SECONDS)
	if volume == 0.0:
		fade.tween_callback(player.stop)


func _apply_settings() -> void:
	AudioServer.set_bus_volume_linear(0, Settings.volume)
	AudioServer.set_bus_mute(0, Settings.is_muted)
	var should_play := has_radio() and Settings.is_radio_on
	if should_play and not $Radio.playing:
		_play_next_track()
	elif not should_play:
		$Radio.stop()


func _play_next_track() -> void:
	$Radio.stream = radio_tracks[_track % radio_tracks.size()]
	$Radio.volume_linear = RADIO_VOLUME
	$Radio.play()
	_track += 1
