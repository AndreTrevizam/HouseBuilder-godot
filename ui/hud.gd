class_name Hud
extends Control
## A interface: escolhe o painel aberto e se adapta ao tamanho da tela.

signal photo_mode_changed(is_on: bool)
signal covered_height_changed(pixels: float)

const COMPACT_WIDTH := 768.0
const PANEL_WIDTH := 360.0
const GAP := 12.0
const SHEET_PORTION := 0.45
const COLLAPSED_SHEET := 92.0
const HINT_MOUSE := "Clique na cena para olhar com o mouse · WASD ou setas para andar"
const HINT_CAPTURED := "Mova o mouse para olhar · WASD ou setas para andar · Esc para soltar o mouse"
const HINT_TOUCH := "Arraste para olhar · use o controle para andar"

var _is_compact := false
var _is_collapsed := false
var _open_page := -1
var _last_placing_id := ""

@onready var _tabs: Array[Node] = %Tabs.get_children()
@onready var _pages: Array[Node] = %Pages.get_children()


func _ready() -> void:
	for i in _tabs.size():
		_tabs[i].toggled.connect(func(on: bool) -> void: _show_page(i if on else -1))
	%ClosePanel.pressed.connect(close_panel)
	%Grip.pressed.connect(_toggle_collapsed)
	%Undo.pressed.connect(Room.undo)
	%Redo.pressed.connect(Room.redo)
	%Photo.pressed.connect(photo_mode_changed.emit.bind(true))
	%PhotoBar.closed.connect(photo_mode_changed.emit.bind(false))
	%MemoryWarning.visible = not Saves.can_store
	Room.layout_changed.connect(_refresh_history)
	Builder.changed.connect(_make_room_for_placing)
	resized.connect(_fit_screen)
	_refresh_history()
	_fit_screen()
	_tabs[0].button_pressed = true


func close_panel() -> void:
	for tab: Button in _tabs:
		tab.button_pressed = false


func show_photo_mode(is_on: bool) -> void:
	%Building.visible = not is_on
	%Photographing.visible = is_on
	%PhotoPreview.hide()
	Builder.is_room_panel_open = not is_on and _open_page == 1
	Builder.let_go()
	announce_covered_height()
	if is_on:
		%PhotoBar.reset()
		show_inside_help(false)


func show_inside_help(is_inside: bool, is_captured := false) -> void:
	%InsideHint.visible = is_inside
	%Joystick.visible = is_inside and Settings.is_touch_device()
	if Settings.is_touch_device():
		%InsideHintText.text = HINT_TOUCH
	else:
		%InsideHintText.text = HINT_CAPTURED if is_captured else HINT_MOUSE
	if _is_compact:
		%InsideHintText.text = %InsideHintText.text.replace(" · ", "\n")
	%InsideHint.reset_size()


func _show_page(index: int) -> void:
	_open_page = index
	_is_collapsed = false
	for i in _pages.size():
		_pages[i].visible = i == index
	if index >= 0:
		%PanelTitle.text = _pages[index].name
	Builder.is_room_panel_open = index == 1
	if index != 1 and Builder.selected_wall >= 0:
		Builder.select("")
	Builder.changed.emit()
	_place_panel()


# Na tela pequena o painel cobre o cômodo, então fecha quando o jogador pega um item do catálogo.
func _make_room_for_placing() -> void:
	var id := Builder.placing.id if Builder.placing else ""
	var has_new_item := not id.is_empty() and id != _last_placing_id
	_last_placing_id = id
	if _is_compact and has_new_item:
		close_panel()


func _toggle_collapsed() -> void:
	_is_collapsed = not _is_collapsed
	_place_panel()


func _fit_screen() -> void:
	_is_compact = size.x <= COMPACT_WIDTH
	for tab: Button in _tabs:
		tab.text = "" if _is_compact else tab.tooltip_text
	%Photo.text = "" if _is_compact else "Foto"
	%Brand.visible = not _is_compact
	for row: HBoxContainer in [%Row, %Tabs]:
		row.add_theme_constant_override("separation", 0 if _is_compact else 8)
	%Toast.is_at_top = _is_compact
	%Grip.visible = _is_compact
	%PhotoBar.set_compact(_is_compact)
	_place_panel()


func _place_panel() -> void:
	%Panel.visible = _open_page >= 0
	if _is_compact:
		var height := COLLAPSED_SHEET if _is_collapsed else size.y * SHEET_PORTION
		%Panel.position = Vector2(0, size.y - height)
		%Panel.size = Vector2(size.x, height)
	else:
		var top: float = %TopBar.offset_bottom + GAP
		%Panel.position = Vector2(size.x - PANEL_WIDTH - GAP, top)
		%Panel.size = Vector2(PANEL_WIDTH, size.y - top - GAP)
	%Toolbar.free_width = size.x if _is_compact or _open_page < 0 else %Panel.position.x
	%Toolbar.is_covered = _is_compact and _open_page >= 0
	%Pages.visible = not (_is_compact and _is_collapsed)
	announce_covered_height()


## Diz quanto da parte de baixo da tela está coberto pelo painel.
func announce_covered_height() -> void:
	var is_covered: bool = _is_compact and %Panel.visible and %Building.visible
	covered_height_changed.emit(%Panel.size.y - %TopBar.offset_bottom if is_covered else 0.0)


func _refresh_history() -> void:
	%Undo.disabled = not Room.can_undo()
	%Redo.disabled = not Room.can_redo()
