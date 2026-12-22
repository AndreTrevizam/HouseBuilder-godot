extends VBoxContainer
## Lista os itens do catálogo com busca e filtros.

const CATALOG: Catalog = preload("res://furniture/catalog.tres")
const CARD := preload("res://ui/card.tscn")
const ALL := "Tudo"
const ROOMS := {
	"quarto": "Quarto", "sala": "Sala", "cozinha": "Cozinha",
	"banheiro": "Banheiro", "escritorio": "Escritório", "externo": "Externo",
}
const FUNCTIONS := {
	"assentos": "Assentos", "superficies": "Superfícies", "iluminacao": "Iluminação",
	"decoracao": "Decoração", "plantas": "Plantas", "armazenamento": "Armazenamento",
	"parede": "Parede", "tapetes": "Tapetes", "portas-janelas": "Portas e janelas",
}

var _room := ""
var _function := ""
var _cards: Dictionary[ItemData, Card] = {}


func _ready() -> void:
	for data in CATALOG.items:
		var card: Card = CARD.instantiate()
		card.set_content(data.name, data.thumbnail)
		card.pressed.connect(Builder.start_placing.bind(data))
		%Items.add_child(card)
		_cards[data] = card
	%Search.text_changed.connect(func(_text: String) -> void: _filter())
	%ByRoom.pressed.connect(_show_chips)
	%ByFunction.pressed.connect(_show_chips)
	Builder.changed.connect(_mark_placing)
	_show_chips()


func _show_chips() -> void:
	for chip in %Chips.get_children():
		chip.free()
	var by_room: bool = %ByRoom.button_pressed
	var names := ROOMS if by_room else FUNCTIONS
	var chosen := _room if by_room else _function
	var group := ButtonGroup.new()
	for id: String in [""] + names.keys():
		var chip := Chip.create(names.get(id, ALL), id == chosen, group)
		chip.pressed.connect(_choose.bind(id))
		%Chips.add_child(chip)
	_filter()


func _choose(id: String) -> void:
	if %ByRoom.button_pressed:
		_room = id
	else:
		_function = id
	_filter()


func _filter() -> void:
	var by_room: bool = %ByRoom.button_pressed
	var found := CATALOG.search(%Search.text, _room if by_room else "", "" if by_room else _function)
	for data in _cards:
		_cards[data].visible = data in found
	%ItemScroll.visible = not found.is_empty()
	%Empty.visible = found.is_empty()


func _mark_placing() -> void:
	for data in _cards:
		_cards[data].set_pressed_no_signal(Builder.placing != null and Builder.placing.data == data)
