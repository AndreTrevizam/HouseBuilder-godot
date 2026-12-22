class_name Chip
extends Button
## Um botão arredondado que fica marcado quando escolhido.


static func create(label: String, is_chosen := false, chip_group: ButtonGroup = null) -> Chip:
	var chip := Chip.new()
	chip.text = label
	chip.theme_type_variation = &"Chip"
	chip.custom_minimum_size.y = 44
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	chip.toggle_mode = chip_group != null
	chip.button_group = chip_group
	chip.button_pressed = is_chosen
	return chip
