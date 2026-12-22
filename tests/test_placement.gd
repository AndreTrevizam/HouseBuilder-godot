extends TestSuite


func test_furniture_stays_inside_the_walls() -> void:
	var layout := RoomLayout.new()
	equal(PlacementRules.problem(layout, item("cadeira", Vector2(1.7, 0))), "")
	equal(PlacementRules.problem(layout, item("cadeira", Vector2(1.75, 0))), PlacementRules.OUTSIDE)


func test_furniture_does_not_overlap_but_may_touch() -> void:
	var layout := room_with([item("mesa-centro")])
	equal(PlacementRules.problem(layout, item("cadeira", Vector2(0.75, 0))), PlacementRules.OCCUPIED)
	equal(PlacementRules.problem(layout, item("cadeira", Vector2(0.86, 0))), "")


func test_rotated_furniture_uses_its_real_shape() -> void:
	var layout := room_with([item("mesa-centro")])
	equal(PlacementRules.problem(layout, item("cadeira", Vector2(0.87, 0))), "")
	equal(PlacementRules.problem(layout, item("cadeira", Vector2(0.87, 0), PI / 4)), PlacementRules.OCCUPIED)


func test_rugs_go_under_everything() -> void:
	var layout := room_with([item("sofa"), item("tapete-redondo")])
	equal(PlacementRules.problem(layout, item("tapete-retangular")), "")
	equal(PlacementRules.problem(layout, item("tapete-redondo", Vector2(1.5, 0))), PlacementRules.OUTSIDE)


func test_small_things_need_a_table() -> void:
	var table := item("mesa-centro", Vector2(1, 1), PI / 2)
	var layout := room_with([table])
	equal(PlacementRules.problem(layout, item("livros")), PlacementRules.NEEDS_TOP)
	equal(PlacementRules.problem(layout, on_top("livros", table, Vector2(0.45, 0))), "")
	equal(PlacementRules.problem(layout, on_top("livros", table, Vector2(0.5, 0))), PlacementRules.NEEDS_TOP)
	var books := on_top("livros", table)
	RoomEdits.add(layout, books)
	equal(PlacementRules.problem(layout, on_top("notebook", table, Vector2(0.1, 0))), PlacementRules.OCCUPIED)
	var at := layout.transform_of(on_top("livros", table, Vector2(0.4, 0)))
	near(at.origin.x, 1.0, "x")
	near(at.origin.y, 0.46, "altura")
	near(at.origin.z, 0.6, "z")


func test_wall_items_and_doors_share_the_wall() -> void:
	var layout := room_with([on_wall("porta", 0, Vector2(1, 0))])
	equal(PlacementRules.problem(layout, on_wall("quadro", 0, Vector2(1.5, 1.4))), PlacementRules.OUTSIDE)
	equal(PlacementRules.problem(layout, on_wall("quadro", 0, Vector2(2, 1.4))), "")
	equal(PlacementRules.problem(layout, on_wall("quadro", 1, Vector2(1, 1.4))), "")
	equal(PlacementRules.problem(layout, on_wall("janela", 0, Vector2(1.5, 0.9))), PlacementRules.OCCUPIED)
	equal(PlacementRules.problem(layout, on_wall("janela", 0, Vector2(3.5, 0.9))), PlacementRules.OCCUPIED)
	equal(PlacementRules.problem(layout, on_wall("janela", 1, Vector2(2, 1.4))), PlacementRules.OCCUPIED)


func test_wall_items_face_the_room() -> void:
	var layout := RoomLayout.new()
	var expected := [Vector3(0, 1.4, -1.9), Vector3(1.9, 1.4, 0), Vector3(0, 1.4, 1.9), Vector3(-1.9, 1.4, 0)]
	for wall in 4:
		var at := layout.transform_of(on_wall("quadro", wall, Vector2(2, 1.4)))
		equal(at.origin.is_equal_approx(expected[wall]), true, "parede %d em %s" % [wall, at.origin])
		equal((at.basis.z + at.origin).length() < at.origin.length(), true, "parede %d virada para dentro" % wall)


func test_hanging_lamps_follow_the_ceiling() -> void:
	var layout := room_with([item("pendente"), item("mesa-centro")])
	near(layout.transform_of(layout.items[0]).origin.y, 2.6 - 0.46)
	equal(PlacementRules.problem(layout, item("pendente", Vector2(0.1, 0))), PlacementRules.OCCUPIED)
