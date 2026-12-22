extends ScrollContainer
## Tamanho do cômodo e acabamentos de paredes, piso e teto.

const CATALOG: Catalog = preload("res://furniture/catalog.tres")
const CARD := preload("res://ui/card.tscn")
const CARD_SIZE := Vector2(73, 92)

var _cards: Dictionary[SurfaceFinish, Card] = {}


func _ready() -> void:
	_add_cards(%WallFinishes, SurfaceFinish.Place.WALL, _paint_walls)
	_add_cards(%FloorFinishes, SurfaceFinish.Place.FLOOR, func(layout: RoomLayout, id: String) -> void: layout.floor_finish = id)
	_add_cards(%CeilingFinishes, SurfaceFinish.Place.CEILING, func(layout: RoomLayout, id: String) -> void: layout.ceiling_finish = id)
	%Inner.pressed.connect(_refresh)
	%Outer.pressed.connect(_refresh)
	%EveryWall.toggled.connect(func(_on: bool) -> void: _refresh())
	%CeilingHeight.drag_started.connect(Room.begin_drag)
	%CeilingHeight.drag_ended.connect(func(_changed: bool) -> void: Room.end_drag())
	%CeilingHeight.value_changed.connect(_change_ceiling)
	Room.layout_changed.connect(_refresh)
	Builder.changed.connect(_refresh)
	_refresh()


func _add_cards(into: Container, place: SurfaceFinish.Place, paint: Callable) -> void:
	for finish in CATALOG.finishes_for(place):
		var card: Card = CARD.instantiate()
		card.custom_minimum_size = CARD_SIZE
		card.show_finish(finish)
		card.pressed.connect(func() -> void:
			Room.edit(func(layout: RoomLayout) -> String:
				paint.call(layout, finish.id)
				return ""
			)
			_refresh()
		)
		into.add_child(card)
		_cards[finish] = card


func _paint_walls(layout: RoomLayout, id: String) -> void:
	var finishes := layout.inner_finishes if %Inner.button_pressed else layout.outer_finishes
	if _paints_every_wall():
		finishes.fill(id)
	else:
		finishes[Builder.selected_wall] = id


func _paints_every_wall() -> bool:
	return Builder.selected_wall < 0 or %EveryWall.button_pressed


func _change_ceiling(height: float) -> void:
	if is_equal_approx(height, Room.layout.ceiling_height):
		return
	var change := func(layout: RoomLayout) -> String: return RoomEdits.set_ceiling_height(layout, height)
	if Room.is_dragging():
		var problem := Room.drag(change)
		if problem:
			Room.notice.emit(problem)
	else:
		Room.edit(change)
	_refresh()


func _refresh() -> void:
	var layout := Room.layout
	%Size.text = "%s × %s m" % [_meters(layout.area.size.x), _meters(layout.area.size.y)]
	%CeilingValue.text = "%s m" % ("%.1f" % layout.ceiling_height).replace(".", ",")
	%CeilingHeight.set_value_no_signal(layout.ceiling_height)
	%Target.text = "Pintando todas as paredes" if _paints_every_wall() else "Pintando a parede selecionada"
	var wall := maxi(0, Builder.selected_wall)
	var wall_finish := layout.inner_finishes[wall] if %Inner.button_pressed else layout.outer_finishes[wall]
	for finish in _cards:
		_cards[finish].set_pressed_no_signal(finish.id in [wall_finish, layout.floor_finish, layout.ceiling_finish])


func _meters(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0").replace(".", ",")
