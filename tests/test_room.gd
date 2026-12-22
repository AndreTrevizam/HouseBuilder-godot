extends TestSuite


func test_undo_and_redo() -> void:
	Room.open(PlacedItem.new_id(), "Teste")
	var empty := Room.layout.to_dict()
	Room.edit(func(layout: RoomLayout) -> String: return RoomEdits.add(layout, item("sofa")))
	var furnished := Room.layout.to_dict()
	Room.undo()
	equal(Room.layout.to_dict(), empty)
	Room.redo()
	equal(Room.layout.to_dict(), furnished)
	equal(Room.can_redo(), false)


func test_refused_change_does_nothing() -> void:
	Room.open(PlacedItem.new_id(), "Teste")
	var reasons: Array[String] = []
	var listen := func(reason: String) -> void: reasons.append(reason)
	Room.notice.connect(listen)
	equal(Room.edit(func(layout: RoomLayout) -> String: return RoomEdits.add(layout, item("sofa", Vector2(9, 9)))), false)
	Room.notice.disconnect(listen)
	equal(reasons, [PlacementRules.OUTSIDE] as Array[String])
	equal(Room.layout.items.size(), 0)
	equal(Room.can_undo(), false)


func test_a_drag_is_one_step() -> void:
	Room.open(PlacedItem.new_id(), "Teste")
	var sofa := item("sofa")
	Room.edit(func(layout: RoomLayout) -> String: return RoomEdits.add(layout, sofa))
	Room.begin_drag()
	for x: float in [0.25, 0.5, 0.75]:
		Room.drag(func(layout: RoomLayout) -> String: return RoomEdits.change(layout, sofa.id, {"position": Vector2(x, 0)}))
	Room.end_drag()
	equal(Room.layout.items[0].position.x, 0.75)
	Room.undo()
	equal(Room.layout.items[0].position.x, 0.0)
	Room.undo()
	equal(Room.layout.items.size(), 0)


func test_history_remembers_100_steps() -> void:
	Room.open(PlacedItem.new_id(), "Teste")
	for i in 120:
		Room.edit(func(layout: RoomLayout) -> String:
			layout.floor_finish = "piso-%d" % i
			return ""
		)
	var steps := 0
	while Room.can_undo():
		Room.undo()
		steps += 1
	equal(steps, 100)
