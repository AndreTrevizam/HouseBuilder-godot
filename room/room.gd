extends Node
## O cômodo aberto agora, com desfazer e refazer.

signal layout_changed
signal ambience_changed
signal loaded
signal notice(message: String)

const CATALOG: Catalog = preload("res://furniture/catalog.tres")
const HISTORY_LIMIT := 100
const DEFAULT_TITLE := "Meu cantinho"
const DEFAULT_HOUR := 10.0

var id := PlacedItem.new_id()
var title := DEFAULT_TITLE
var layout := RoomLayout.new()
var hour := DEFAULT_HOUR
var weather := CATALOG.weathers[0]

var _past: Array[RoomLayout] = []
var _future: Array[RoomLayout] = []
var _before_drag: RoomLayout


## Aplica uma mudança de [RoomEdits] em uma cópia; se for recusada, nada muda.
func edit(change: Callable) -> bool:
	var next := layout.copy()
	var problem: String = change.call(next)
	if problem:
		notice.emit(problem)
		return false
	if not next.is_same_as(layout):
		_remember(layout)
		_show(next)
	return true


func begin_drag() -> void:
	_before_drag = layout


## Como [method edit], mas o arrasto inteiro conta como um passo só no desfazer.
func drag(change: Callable) -> String:
	var next := layout.copy()
	var problem: String = change.call(next)
	if problem.is_empty() and not next.is_same_as(layout):
		_show(next)
	return problem


func end_drag() -> void:
	if not is_dragging():
		return
	var before := _before_drag
	_before_drag = null
	if not before.is_same_as(layout):
		_remember(before)
	_show(layout)


func cancel_drag() -> void:
	if is_dragging():
		var before := _before_drag
		_before_drag = null
		_show(before)


func is_dragging() -> bool:
	return _before_drag != null


func undo() -> void:
	if can_undo():
		_future.append(layout)
		_show(_past.pop_back())


func redo() -> void:
	if can_redo():
		_past.append(layout)
		_show(_future.pop_back())


func can_undo() -> bool:
	return not _past.is_empty() and not is_dragging()


func can_redo() -> bool:
	return not _future.is_empty() and not is_dragging()


func set_ambience(new_hour: float, new_weather: WeatherData) -> void:
	hour = new_hour
	weather = new_weather
	ambience_changed.emit()


func rename(new_title: String) -> void:
	title = new_title
	layout_changed.emit()


## Substitui o cômodo inteiro e esquece o histórico.
func open(
	room_id: String,
	room_title: String,
	room_layout := RoomLayout.new(),
	room_hour := DEFAULT_HOUR,
	room_weather := CATALOG.weathers[0],
) -> void:
	id = room_id
	title = room_title
	layout = room_layout
	_past.clear()
	_future.clear()
	_before_drag = null
	loaded.emit()
	layout_changed.emit()
	set_ambience(room_hour, room_weather)


func _remember(before: RoomLayout) -> void:
	_past.append(before)
	if _past.size() > HISTORY_LIMIT:
		_past.pop_front()
	_future.clear()


func _show(new_layout: RoomLayout) -> void:
	layout = new_layout
	layout_changed.emit()
