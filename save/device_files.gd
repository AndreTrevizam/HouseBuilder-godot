class_name DeviceFiles
extends RefCounted
## Entrega arquivos ao jogador e lê arquivos dele, no navegador ou no computador.

const READ_FILE_SCRIPT := """
(callback) => {
	const input = document.createElement('input');
	input.type = 'file';
	input.accept = '.json,application/json';
	input.onchange = async () => input.files[0] && callback(await input.files[0].text());
	input.click();
}
"""

# O JavaScript só guarda uma referência fraca, então a função precisa continuar viva aqui.
static var _browser_callback: JavaScriptObject


static func save(bytes: PackedByteArray, filename: String, mime_type: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, filename, mime_type)
		return
	var folder := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	var filters := PackedStringArray(["*." + filename.get_extension()])
	var write := func(chosen: bool, paths: PackedStringArray, _filter: int) -> void:
		if chosen:
			var file := FileAccess.open(paths[0], FileAccess.WRITE)
			if file == null or not file.store_buffer(bytes):
				Room.notice.emit("Não foi possível guardar o arquivo aí.")
	DisplayServer.file_dialog_show("Salvar", folder, filename, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, filters, write)


## Pede um arquivo ao jogador e entrega o texto dele para [param use].
static func pick_text(use: Callable) -> void:
	if OS.has_feature("web"):
		_browser_callback = JavaScriptBridge.create_callback(func(args: Array) -> void: use.call(args[0]))
		JavaScriptBridge.get_interface("window").set("readCantinhoFile", _browser_callback)
		JavaScriptBridge.eval("(%s)(window.readCantinhoFile)" % READ_FILE_SCRIPT, true)
		return
	var read := func(chosen: bool, paths: PackedStringArray, _filter: int) -> void:
		if chosen:
			use.call(FileAccess.get_file_as_string(paths[0]))
	DisplayServer.file_dialog_show("Importar", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*.json"], read)
