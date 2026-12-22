extends PanelContainer
## Mostra um aviso curto por alguns segundos.

const TOP := 88.0
const BOTTOM := -100.0

## Na tela pequena o aviso fica em cima, para não cobrir os botões.
var is_at_top := false


func _ready() -> void:
	Room.notice.connect(_show_message)
	$Hide.timeout.connect(hide)


func _show_message(message: String) -> void:
	$Text.text = message
	var edge := PRESET_CENTER_TOP if is_at_top else PRESET_CENTER_BOTTOM
	set_anchors_and_offsets_preset(edge, PRESET_MODE_MINSIZE)
	position.y += TOP if is_at_top else BOTTOM
	show()
	$Hide.start()
