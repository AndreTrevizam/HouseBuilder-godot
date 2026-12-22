extends TestSuite


func test_moving_furniture_checks_what_is_on_it() -> void:
	var table := item("mesa-centro")
	var shelf := on_wall("prateleira-parede", 0, Vector2(2, 1.3))
	var layout := room_with([table, on_top("livros", table), shelf, on_top("suculenta", shelf)])
	equal(RoomEdits.change(layout, table.id, {"position": Vector2(0.5, 0)}), "")
	equal(RoomEdits.change(layout, "nada", {}), RoomEdits.MISSING)


func test_removing_furniture_removes_what_is_on_it() -> void:
	var table := item("mesa-centro")
	var layout := room_with([table, on_top("livros", table), item("cadeira", Vector2(1.5, 1.5))])
	equal(RoomEdits.remove(layout, table.id), "")
	equal(layout.items.size(), 1)


func test_duplicate_finds_the_nearest_free_place() -> void:
	var table := item("mesa-lateral")
	var layout := room_with([table, on_top("suculenta", table)])
	equal(RoomEdits.clone(layout, table.id, "copia"), "")
	equal(layout.find("copia").position, Vector2(0, 0.5))
	equal(layout.items.size(), 4)
	equal(layout.items_on("copia").size(), 1)
	equal(PlacementRules.everything_fits(layout), true)


func test_duplicate_gives_up_when_there_is_no_room() -> void:
	var layout := RoomLayout.new()
	layout.area = Rect2(-1, -1.5, 2, 3)
	var bed := item("cama-solteiro")
	equal(RoomEdits.add(layout, bed), "")
	equal(RoomEdits.clone(layout, bed.id, "copia"), PlacementRules.OCCUPIED)


func test_moving_a_wall_keeps_doors_and_pictures_in_place() -> void:
	var door := on_wall("porta", 0, Vector2(1, 0))
	var picture := on_wall("quadro", 2, Vector2(1, 1.4))
	var layout := room_with([door, picture])
	var before := [layout.transform_of(door).origin, layout.transform_of(picture).origin]
	equal(RoomEdits.move_wall(layout, 3, 1.1), "")
	equal(layout.area, Rect2(-3, -2, 5, 4))
	equal(layout.transform_of(layout.find(door.id)).origin, before[0])
	equal(layout.transform_of(layout.find(picture.id)).origin, before[1])


func test_walls_stop_at_furniture_and_limits() -> void:
	var layout := room_with([item("sofa", Vector2(0.75, 0))])
	equal(RoomEdits.move_wall(layout.copy(), 1, -0.5), RoomEdits.BLOCKED)
	equal(RoomEdits.move_wall(layout.copy(), 3, -2.5), RoomEdits.WRONG_SIZE)
	equal(RoomEdits.move_wall(layout.copy(), 3, 8), "")
	equal(RoomEdits.move_wall(layout.copy(), 3, 8.5), RoomEdits.WRONG_SIZE)


func test_ceiling_height() -> void:
	var layout := room_with([on_wall("porta", 0, Vector2(1, 0)), on_wall("luminaria-parede", 1, Vector2(2, 2.25))])
	equal(RoomEdits.set_ceiling_height(layout.copy(), 2.4), RoomEdits.BLOCKED)
	equal(RoomEdits.set_ceiling_height(layout, 3.04), "")
	near(layout.ceiling_height, 3.0)
