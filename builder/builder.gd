extends Node
## O que o jogador está fazendo agora: o que está na mão, o que está selecionado e as ações possíveis.

signal changed

const GRID := 0.25
const FINE_GRID := 0.05
const TURN := PI / 2.0
const FINE_TURN := PI / 12.0

const HINT_TOP := "Escolha um móvel com tampo para apoiar."
const HINT_WALL := "Aponte para uma parede."
const HINT_FLOOR := "Aponte para um lugar livre."

## O item que ainda não foi colocado, ou null.
var placing: PlacedItem
## Se o item na mão já tem um lugar para mostrar.
var has_spot := false
var selected_id := ""
var selected_wall := -1
var is_room_panel_open := false
var is_fine := false
## Item que está sendo arrastado para um lugar onde não cabe.
var refused_drag: PlacedItem

var _is_alt_held := false


func _ready() -> void:
	Room.loaded.connect(let_go)
	Room.layout_changed.connect(_forget_missing_selection)


func start_placing(data: ItemData) -> void:
	select("")
	placing = PlacedItem.create(data)
	has_spot = false
	if not data.is_on_wall():
		move_placing(PointerHit.on_floor(Vector3(Room.layout.area.get_center().x, 0, Room.layout.area.get_center().y)))
	changed.emit()


func move_placing(hit: PointerHit) -> void:
	var moved := placing.copy()
	has_spot = hit.place(Room.layout, moved, grid())
	placing = moved
	changed.emit()


## Coloca o item que está na mão e continua com outro igual.
func confirm_placing() -> bool:
	if not has_spot:
		Room.notice.emit(_missing_spot_hint(placing.data))
		return false
	var item := placing
	placing = null
	var was_added := Room.edit(func(layout: RoomLayout) -> String: return RoomEdits.add(layout, item))
	placing = item.copy()
	if was_added:
		placing.id = PlacedItem.new_id()
	changed.emit()
	return was_added


func confirm_placing_and_select() -> void:
	var id := placing.id
	if confirm_placing():
		placing = null
		select(id)


func let_go() -> void:
	placing = null
	refused_drag = null
	select("")


func select(id: String) -> void:
	selected_id = id
	selected_wall = -1
	changed.emit()


func select_wall(wall: int) -> void:
	selected_id = ""
	selected_wall = wall
	changed.emit()


func selected() -> PlacedItem:
	return Room.layout.find(selected_id)


func grid() -> float:
	return FINE_GRID if is_fine or _is_alt_held else GRID


func toggle_fine() -> void:
	is_fine = not is_fine
	changed.emit()


func rotate_item(direction: int) -> void:
	var turn := direction * (FINE_TURN if is_fine or _is_alt_held else TURN)
	var item := placing if placing else selected()
	if item and not item.data.is_on_wall():
		_change_item({"rotation": snappedf(wrapf(item.rotation + turn, 0.0, TAU), 0.0001)})


func paint(color: int) -> void:
	_change_item({"color": color})


func toggle_light() -> void:
	if selected():
		_change_item({"light_on": not selected().light_on})


func remove_selected() -> void:
	if selected():
		Room.edit(func(layout: RoomLayout) -> String: return RoomEdits.remove(layout, selected_id))


func duplicate_selected() -> void:
	if selected() == null or selected().data.attachment == ItemData.Attachment.OPENING:
		return
	var copy_id := PlacedItem.new_id()
	if Room.edit(func(layout: RoomLayout) -> String: return RoomEdits.clone(layout, selected_id, copy_id)):
		select(copy_id)


func _change_item(values: Dictionary[String, Variant]) -> void:
	if placing:
		placing = placing.copy()
		for property in values:
			placing.set(property, values[property])
		changed.emit()
	elif selected():
		Room.edit(func(layout: RoomLayout) -> String: return RoomEdits.change(layout, selected_id, values))


func _missing_spot_hint(data: ItemData) -> String:
	if data.is_on_wall():
		return HINT_WALL
	return HINT_TOP if data.attachment == ItemData.Attachment.SURFACE else HINT_FLOOR


func _forget_missing_selection() -> void:
	if selected_id and selected() == null:
		select("")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_is_alt_held = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event.keycode == KEY_ALT:
		_is_alt_held = event.pressed
	if not event.pressed:
		return
	if event.is_action("undo", true):
		Room.undo()
	elif event.is_action("redo", true):
		Room.redo()
	elif event.is_echo():
		return
	elif event.is_action("duplicate", true):
		duplicate_selected()
	elif event.is_action("turn_left", true):
		rotate_item(-1)
	elif event.is_action("turn_right"):
		rotate_item(1)
	elif event.is_action("remove"):
		remove_selected()
	elif event.is_action("ui_cancel"):
		let_go()
	else:
		return
	get_viewport().set_input_as_handled()
