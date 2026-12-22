class_name SaveRow
extends PanelContainer
## Um cômodo salvo, com as ações de abrir, renomear, duplicar e apagar.

var _file: RoomFile


func _ready() -> void:
	%Open.pressed.connect(func() -> void: Saves.open(_file.id))
	%Duplicate.pressed.connect(func() -> void: Saves.duplicate_room(_file.id))
	%Rename.pressed.connect(_start_renaming)
	%SaveTitle.pressed.connect(_finish_renaming)
	%NewTitle.text_submitted.connect(func(_text: String) -> void: _finish_renaming())
	%Remove.pressed.connect(_show_only.bind(%Confirming))
	%KeepSave.pressed.connect(_show_only.bind(%Actions))
	%ConfirmRemove.pressed.connect(func() -> void: Saves.remove(_file.id))


func show_file(file: RoomFile) -> void:
	_file = file
	var is_open := file.id == Room.id
	theme_type_variation = &"CurrentRowPanel" if is_open else &"RowPanel"
	%Title.text = file.title
	%Date.text = "Aberto agora" if is_open else ClockText.date(file.saved_at)
	%Open.visible = not is_open


func _show_only(line: Control) -> void:
	for other: Control in [%Actions, %Renaming, %Confirming]:
		other.visible = other == line


func _start_renaming() -> void:
	_show_only(%Renaming)
	%NewTitle.text = _file.title
	%NewTitle.grab_focus()
	%NewTitle.select_all()


func _finish_renaming() -> void:
	_show_only(%Actions)
	var title: String = %NewTitle.text.strip_edges()
	if title:
		Saves.rename(_file.id, title)
