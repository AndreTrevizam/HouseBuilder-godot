class_name TabSync
extends RefCounted
## Conta às outras abas do navegador o que foi salvo ou apagado nesta.
##
## Fora do navegador não faz nada.

## [param text] vem vazio quando o cômodo foi apagado.
signal received(id: String, text: String)

var _channel: JavaScriptObject
# O JavaScript só guarda uma referência fraca, então a função precisa continuar viva aqui.
var _on_message: JavaScriptObject


func _init() -> void:
	if not OS.has_feature("web"):
		return
	_on_message = JavaScriptBridge.create_callback(func(args: Array) -> void:
		received.emit(args[0].data.id, args[0].data.text)
	)
	_channel = JavaScriptBridge.create_object("BroadcastChannel", "cantinho")
	_channel.onmessage = _on_message


func announce(id: String, text: String) -> void:
	if _channel:
		var message: JavaScriptObject = JavaScriptBridge.create_object("Object")
		message.id = id
		message.text = text
		_channel.postMessage(message)
