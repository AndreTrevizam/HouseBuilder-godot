extends ScrollContainer
## Hora, clima, som e qualidade gráfica.

const CATALOG: Catalog = preload("res://furniture/catalog.tres")
const CARD := preload("res://ui/card.tscn")
const SOUND_ON := preload("res://ui/icons/sound_on.svg")
const SOUND_OFF := preload("res://ui/icons/sound_off.svg")
const MOMENTS := {"Manhã": 8.0, "Meio-dia": 12.0, "Pôr do sol": 18.5, "Noite": 22.0}

var _weather_cards: Dictionary[WeatherData, Card] = {}


func _ready() -> void:
	for label: String in MOMENTS:
		var chip := Chip.create(label)
		chip.pressed.connect(func() -> void: Room.set_ambience(MOMENTS[label], Room.weather))
		%Moments.add_child(chip)
	for weather in CATALOG.weathers:
		var card: Card = CARD.instantiate()
		card.custom_minimum_size = Vector2(100, 84)
		card.set_content(weather.name, weather.icon, Color("7a6c74"))
		card.pressed.connect(func() -> void: Room.set_ambience(Room.hour, weather))
		%Weathers.add_child(card)
		_weather_cards[weather] = card
	%Volume.value_changed.connect(func(volume: float) -> void: Settings.set_sound(volume, false, Settings.is_radio_on))
	%Mute.toggled.connect(func(muted: bool) -> void: Settings.set_sound(Settings.volume, muted, Settings.is_radio_on))
	%Radio.toggled.connect(func(on: bool) -> void: Settings.set_sound(Settings.volume, Settings.is_muted, on))
	%Radio.visible = Sound.has_radio()
	Room.ambience_changed.connect(_refresh)
	Settings.sound_changed.connect(_refresh)
	_refresh()


	var names := {Settings.AUTO: "Automática"}
	for level in Settings.LEVELS:
		names[level.id] = level.name
	var group := ButtonGroup.new()
	for id: String in names:
		var chip := Chip.create(names[id], id == Settings.quality_choice, group)
		chip.pressed.connect(Settings.set_quality.bind(id))
		%Qualities.add_child(chip)


func _refresh() -> void:
	%HourValue.text = ClockText.hour(Room.hour)
	for weather in _weather_cards:
		_weather_cards[weather].set_pressed_no_signal(weather == Room.weather)
	%Volume.set_value_no_signal(Settings.volume)
	%Mute.set_pressed_no_signal(Settings.is_muted)
	%Mute.icon = SOUND_OFF if Settings.is_muted else SOUND_ON
	%Radio.set_pressed_no_signal(Settings.is_radio_on)
