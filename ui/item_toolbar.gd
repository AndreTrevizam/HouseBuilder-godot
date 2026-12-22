extends VBoxContainer
## Ações do item que está na mão ou selecionado.

const SWATCH := preload("res://ui/icons/swatch.svg")
const HINT_PLACE := "Toque onde quer colocar ou arraste o móvel"
const HINT_PLACE_ON_WALL := "Toque na parede onde quer colocar"
const HINT_SLIDE := "Arraste para deslizar na parede"

const SPACING := 8.0
const SCREEN_MARGIN := 40.0

## Largura livre à esquerda do painel; a barra fica no meio dela.
var free_width := 1280.0:
	set(value):
		free_width = value
		_fit_width()

## Na tela pequena o painel aberto fica no lugar da barra.
var is_covered := false:
	set(value):
		is_covered = value
		refresh()

var _shown_palette: Palette


func _ready() -> void:
	%TurnLeft.pressed.connect(Builder.rotate_item.bind(-1))
	%TurnRight.pressed.connect(Builder.rotate_item.bind(1))
	%Light.pressed.connect(Builder.toggle_light)
	%Fine.pressed.connect(Builder.toggle_fine)
	%Duplicate.pressed.connect(Builder.duplicate_selected)
	%Remove.pressed.connect(Builder.remove_selected)
	%Cancel.pressed.connect(Builder.let_go)
	%Confirm.pressed.connect(_confirm)
	Builder.changed.connect(refresh)
	Room.layout_changed.connect(refresh)
	refresh()


func refresh() -> void:
	var is_placing := Builder.placing != null
	var item := Builder.placing if is_placing else Builder.selected()
	visible = item != null and not is_covered
	if item == null:
		return
	var data := item.data
	var is_opening := data.attachment == ItemData.Attachment.OPENING
	%Title.text = data.name
	%Text.text = _hint(data, is_placing)
	%Hint.visible = not %Text.text.is_empty()
	%TurnLeft.visible = not data.is_on_wall()
	%TurnRight.visible = not data.is_on_wall()
	%Swatches.visible = not is_opening
	%Light.visible = data.has_light() and not is_placing
	%Light.set_pressed_no_signal(item.light_on)
	%Light.tooltip_text = "Apagar luz" if item.light_on else "Acender luz"
	%Fine.set_pressed_no_signal(Builder.is_fine)
	%Duplicate.visible = not is_placing and not is_opening
	%Remove.visible = not is_placing
	%Cancel.visible = is_placing
	%Confirm.visible = is_placing
	_show_swatches(data.palette, item.color)
	_fit_width()


func _hint(data: ItemData, is_placing: bool) -> String:
	if not is_placing:
		return HINT_SLIDE if data.attachment == ItemData.Attachment.OPENING else ""
	if not Settings.is_touch_device():
		return ""
	return HINT_PLACE_ON_WALL if data.is_on_wall() else HINT_PLACE


func _show_swatches(palette: Palette, chosen: int) -> void:
	if palette != _shown_palette:
		_shown_palette = palette
		for swatch in %Swatches.get_children():
			swatch.free()
		for i in palette.colors.size():
			var swatch := Button.new()
			swatch.theme_type_variation = &"IconButton"
			swatch.custom_minimum_size = Vector2(40, 44)
			swatch.toggle_mode = true
			swatch.icon = SWATCH
			swatch.tooltip_text = "Cor %s" % palette.names[i]
			for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
				swatch.add_theme_color_override("icon_%s_color" % state, palette.colors[i])
			swatch.pressed.connect(Builder.paint.bind(i))
			%Swatches.add_child(swatch)
	for i in %Swatches.get_child_count():
		%Swatches.get_child(i).set_pressed_no_signal(i == chosen)


# Uma linha só quando cabe na tela; senão os botões quebram para a linha de baixo.
func _fit_width() -> void:
	var needed := 0.0
	for tool: Control in %Tools.get_children():
		if tool.visible:
			needed += tool.get_combined_minimum_size().x + SPACING
	%Tools.custom_minimum_size.x = minf(needed, free_width - SCREEN_MARGIN)
	offset_left = free_width / 2.0
	offset_right = offset_left
	reset_size()


func _confirm() -> void:
	if Settings.is_touch_device():
		Builder.confirm_placing_and_select()
	else:
		Builder.confirm_placing()
