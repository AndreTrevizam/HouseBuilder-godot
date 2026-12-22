extends PanelContainer
## Controles do modo foto.

signal camera_chosen(is_inside: bool)
signal filter_chosen(filter: PhotoFilter)
signal capture_requested
signal closed

const CATALOG: Catalog = preload("res://furniture/catalog.tres")
const FILTERS: Array[PhotoFilter] = [
	preload("res://photo/filters/nenhum.tres"),
	preload("res://photo/filters/quente.tres"),
	preload("res://photo/filters/frio.tres"),
	preload("res://photo/filters/filme.tres"),
]

var _is_compact := false


func _ready() -> void:
	%Outside.pressed.connect(camera_chosen.emit.bind(false))
	%Inside.pressed.connect(camera_chosen.emit.bind(true))
	%Capture.pressed.connect(capture_requested.emit)
	%Leave.pressed.connect(closed.emit)
	%Adjust.toggled.connect(func(_on: bool) -> void: set_compact(_is_compact))
	for weather in CATALOG.weathers:
		%Weather.add_item(weather.name)
	%Weather.item_selected.connect(func(index: int) -> void: Room.set_ambience(Room.hour, CATALOG.weathers[index]))
	var group := ButtonGroup.new()
	for filter in FILTERS:
		var chip := Chip.create(filter.name, filter == FILTERS[0], group)
		chip.pressed.connect(filter_chosen.emit.bind(filter))
		%Filters.add_child(chip)
	Room.ambience_changed.connect(_refresh)
	_refresh()


## Volta às escolhas iniciais ao entrar no modo foto.
func reset() -> void:
	%Outside.button_pressed = true
	%Adjust.button_pressed = false
	%Filters.get_child(0).button_pressed = true
	filter_chosen.emit(FILTERS[0])


## Na tela pequena os ajustes ficam escondidos atrás de um botão.
func set_compact(is_compact: bool) -> void:
	_is_compact = is_compact
	%Groups.vertical = is_compact
	%Adjustments.vertical = is_compact
	%Adjust.visible = is_compact
	%Adjustments.visible = not is_compact or %Adjust.button_pressed
	reset_size()


func _refresh() -> void:
	%HourValue.text = "Hora %s" % ClockText.hour(Room.hour)
	%Weather.select(CATALOG.weathers.find(Room.weather))
