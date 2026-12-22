extends Node
## Roda todas as funções "test_" desta pasta: godot --headless res://tests/run_tests.tscn

var _failures := 0
var _errors := ErrorCounter.new()


func _ready() -> void:
	OS.add_logger(_errors)
	for file in ResourceLoader.list_directory("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd"):
			_run(load("res://tests/" + file).new(), file)
	print("Falhas: %d" % _failures)
	get_tree().quit(1 if _failures else 0)


func _run(suite: TestSuite, file: String) -> void:
	for method in suite.get_method_list():
		if method.name.begins_with("test_"):
			suite.problems.clear()
			_errors.messages.clear()
			suite.call(method.name)
			suite.problems.append_array(_errors.messages)
			_failures += suite.problems.size()
			print("%s %s: %s" % ["ok   " if suite.problems.is_empty() else "FALHA", file, method.name])
			for problem in suite.problems:
				print("      " + problem)


## Um erro de script interrompe o teste sem avisar; aqui ele vira uma falha.
class ErrorCounter extends Logger:
	var messages: Array[String] = []

	func _log_error(function: String, _file: String, _line: int, code: String, reason: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		messages.append("%s: %s" % [function, reason if reason else code])
