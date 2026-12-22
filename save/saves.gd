extends Node
## Guarda os cômodos do jogador em arquivos e salva sozinho a cada mudança.

signal list_changed

const FOLDER := "user://saves"
const FAILED := "Não foi possível salvar agora. Use Exportar para garantir."
const NOT_FOUND := "Esse cantinho não foi encontrado."
const CHANGED_ELSEWHERE := "Este cantinho foi alterado em outra aba."
const NEW_TITLE := "Novo cantinho"

## Falso quando o navegador não deixa guardar nada, como em algumas janelas anônimas.
var can_store := true

var _has_changes := false
var _tabs := TabSync.new()

@onready var _autosave := Timer.new()


func _ready() -> void:
	_autosave.wait_time = 0.5
	_autosave.one_shot = true
	_autosave.timeout.connect(save_now)
	add_child(_autosave)
	can_store = OS.is_userfs_persistent() and DirAccess.make_dir_recursive_absolute(FOLDER) == OK
	Room.layout_changed.connect(_save_soon)
	Room.ambience_changed.connect(_save_soon)
	_tabs.received.connect(_follow_other_tab)
	_open_last_room()


func _open_last_room() -> void:
	if open(Settings.last_room, false):
		return
	for file in list():
		if open(file.id, false):
			return
	create(Room.DEFAULT_TITLE)


## Do mais recente para o mais antigo.
func list() -> Array[RoomFile]:
	var files: Array[RoomFile] = []
	if can_store:
		for name in DirAccess.get_files_at(FOLDER):
			var file := RoomFile.read(FileAccess.get_file_as_string(FOLDER.path_join(name)))
			if file:
				files.append(file)
	files.sort_custom(func(a: RoomFile, b: RoomFile) -> bool: return a.saved_at > b.saved_at)
	return files


func create(title := NEW_TITLE) -> void:
	save_now()
	Room.open(PlacedItem.new_id(), title)
	_remember_open_room()
	save_now()


func open(id: String, warn := true) -> bool:
	save_now()
	var file := _read(id)
	if file == null:
		if warn:
			Room.notice.emit(NOT_FOUND)
		return false
	_show(file)
	return true


## Abre uma cópia do cômodo descrito em [param text] e avisa o que aconteceu.
func import_text(text: String) -> void:
	var file := RoomFile.read(text)
	if file == null:
		Room.notice.emit(RoomFile.INVALID)
		return
	save_now()
	file.id = PlacedItem.new_id()
	_write(file)
	_show(file)
	match file.removed:
		0: Room.notice.emit("Cantinho importado!")
		1: Room.notice.emit("1 item não existe mais e foi retirado.")
		_: Room.notice.emit("%d itens não existem mais e foram retirados." % file.removed)


func export_text() -> String:
	return RoomFile.write(Room.id, Room.title, Room.layout, Room.hour, Room.weather)


func rename(id: String, title: String) -> void:
	if id == Room.id:
		Room.rename(title)
		save_now()
		return
	var file := _read(id)
	if file:
		file.title = title
		_write(file)
	list_changed.emit()


func duplicate_room(id: String) -> void:
	save_now()
	var file := _read(id)
	if file:
		file.id = PlacedItem.new_id()
		file.title = "%s (cópia)" % file.title
		_write(file)
	list_changed.emit()


func remove(id: String) -> void:
	if id == Room.id:
		_has_changes = false
	DirAccess.remove_absolute(_path(id))
	_tabs.announce(id, "")
	if id == Room.id:
		Room.id = ""
		_open_last_room()
	list_changed.emit()


func save_now() -> void:
	if not _has_changes:
		return
	_has_changes = false
	_store(Room.id, export_text())
	list_changed.emit()


func _save_soon() -> void:
	if can_store and not Room.is_dragging():
		_has_changes = true
		_autosave.start()


func _show(file: RoomFile) -> void:
	Room.open(file.id, file.title, file.layout, file.hour, file.weather)
	_has_changes = false
	_remember_open_room()


func _remember_open_room() -> void:
	Settings.last_room = Room.id
	Settings.save()
	list_changed.emit()


func _follow_other_tab(id: String, text: String) -> void:
	if text.is_empty():
		DirAccess.remove_absolute(_path(id))
	else:
		_write_text(id, text)
		if id == Room.id and not Room.is_dragging():
			_show(RoomFile.read(text))
			Room.notice.emit(CHANGED_ELSEWHERE)
	list_changed.emit()


func _read(id: String) -> RoomFile:
	return RoomFile.read(FileAccess.get_file_as_string(_path(id))) if FileAccess.file_exists(_path(id)) else null


func _write(file: RoomFile) -> void:
	_store(file.id, RoomFile.write(file.id, file.title, file.layout, file.hour, file.weather))


func _store(id: String, text: String) -> void:
	if can_store:
		_write_text(id, text)
		_tabs.announce(id, text)


func _write_text(id: String, text: String) -> void:
	var file := FileAccess.open(_path(id), FileAccess.WRITE)
	if file == null or not file.store_string(text):
		Room.notice.emit(FAILED)


func _path(id: String) -> String:
	return FOLDER.path_join(id + ".json")


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_node_ready():
		save_now()
