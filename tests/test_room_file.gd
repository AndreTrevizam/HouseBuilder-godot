extends TestSuite

const ID := "0123456789abcdef"


func _written(layout: RoomLayout) -> String:
	return RoomFile.write(ID, "Sala", layout, 18.5, CATALOG.find_weather("storm"))


func test_a_saved_room_comes_back_the_same() -> void:
	var table := item("mesa-centro", Vector2(0.1, 0.2), 0.3)
	var lamp := on_top("abajur-mesa", table, Vector2(0.15, 0))
	lamp.light_on = false
	lamp.color = 2
	var layout := room_with([table, lamp, on_wall("janela", 3, Vector2(2, 0.9))])
	layout.inner_finishes[1] = "parede-tijolo"
	var file := RoomFile.read(_written(layout))
	equal(file != null, true, "leu o arquivo:")
	if file:
		equal(file.layout.to_dict(), layout.to_dict())
		equal([file.id, file.title, file.hour, file.weather.id, file.removed], [ID, "Sala", 18.5, "storm", 0])


func test_unknown_items_are_removed_with_what_is_on_them() -> void:
	var table := item("mesa-centro")
	var layout := room_with([table, on_top("livros", table), item("cadeira", Vector2(1.5, 1.5))])
	var file := RoomFile.read(_written(layout).replace("\"mesa-centro\"", "\"mesa-antiga\""))
	equal(file.removed, 2)
	equal(file.layout.items.size(), 1)


func test_broken_files_are_refused() -> void:
	var good := _written(room_with([item("sofa")]))
	var broken := {
		"vazio": "",
		"não é JSON": "{oi",
		"lista": "[]",
		"versão futura": good.replace("\"version\": 1", "\"version\": 99"),
		"id com pasta": good.replace(ID, "../../etc/passwd"),
		"tamanho impossível": good.replace("\"width\": 4", "\"width\": 400"),
		"sem itens": good.replace("\"items\"", "\"coisas\""),
		"item fora do cômodo": good.replace("\"x\": 0", "\"x\": 50"),
	}
	for name: String in broken:
		equal(RoomFile.read(broken[name]), null, name + ":")
