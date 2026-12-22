extends TestSuite


func test_every_item_is_complete() -> void:
	equal(CATALOG.items.size(), 43)
	equal(CATALOG.finishes.size(), 27)
	for data in CATALOG.items:
		equal(data.scene != null and data.thumbnail != null and data.palette != null, true, data.id)
		equal(CATALOG.find_item(data.id), data, data.id)


func test_every_color_paints_something() -> void:
	for data in CATALOG.items:
		var model := data.scene.instantiate()
		var materials: Array[String] = []
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				materials.append(mesh.mesh.surface_get_material(surface).resource_name)
		equal(Array(data.painted_materials).any(func(name: String) -> bool: return name in materials), true, "%s %s:" % [data.id, materials])
		model.free()


func test_search_ignores_accents_and_combines_filters() -> void:
	equal(CATALOG.search("SOFA").map(func(data: ItemData) -> String: return data.id), ["sofa"])
	equal(CATALOG.search("maquina").size(), 0)
	equal(CATALOG.search("", "banheiro", "plantas").size(), 2)
	equal(CATALOG.search("mesa", "", "iluminacao").size(), 1)


func test_night_and_day() -> void:
	var cycle: DayCycle = load("res://environment/day_cycle.tres")
	var noon := cycle.look_at_hour(12, CATALOG.find_weather("clear"))
	var midnight := cycle.look_at_hour(0, CATALOG.find_weather("clear"))
	var morning := cycle.look_at_hour(8, CATALOG.find_weather("clear"))
	equal(noon.sun_energy > morning.sun_energy, true)
	near(noon.sun_direction.y, 0.958)
	near(midnight.sun_energy, 0.0)
	equal([noon.night, midnight.night, midnight.stars], [0.0, 1.0, 1.0])
