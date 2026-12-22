extends ScrollContainer
## Os cômodos salvos e a troca de arquivos com o computador.

const SAVE_ROW := preload("res://ui/save_row.tscn")

var _after_warning: Callable


func _ready() -> void:
	%New.pressed.connect(func() -> void: _replace_room(Saves.create))
	%Import.pressed.connect(func() -> void: _replace_room(DeviceFiles.pick_text.bind(Saves.import_text)))
	%Export.pressed.connect(_export)
	%ExportFirst.pressed.connect(_export)
	%KeepRoom.pressed.connect(%ReplaceWarning.hide)
	%ReplaceAnyway.pressed.connect(func() -> void:
		%ReplaceWarning.hide()
		_after_warning.call()
	)
	%MemoryHint.visible = not Saves.can_store
	Saves.list_changed.connect(_refresh)
	visibility_changed.connect(_refresh)


# Sem onde guardar, trocar de cômodo perde o atual; por isso pergunta antes.
func _replace_room(action: Callable) -> void:
	if Saves.can_store:
		action.call()
	else:
		_after_warning = action
		%ReplaceWarning.show()


func _export() -> void:
	var name := Catalog.without_accents(Room.title).validate_filename().replace(" ", "-")
	DeviceFiles.save(Saves.export_text().to_utf8_buffer(), "cantinho-%s.json" % name, "application/json")


func _refresh() -> void:
	if not is_visible_in_tree():
		return
	for row in %Rows.get_children():
		row.queue_free()
	for file in Saves.list():
		var row: SaveRow = SAVE_ROW.instantiate()
		%Rows.add_child(row)
		row.show_file(file)
