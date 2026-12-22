extends PanelContainer
## Mostra um aviso curto por alguns segundos.


func _ready() -> void:
	Room.notice.connect(_show_message)
	$Hide.timeout.connect(hide)


func _show_message(message: String) -> void:
	$Text.text = message
	reset_size()
	show()
	$Hide.start()
