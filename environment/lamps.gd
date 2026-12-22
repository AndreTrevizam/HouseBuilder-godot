extends Node3D
## Acende só as luminárias mais próximas da câmera, porque cada luz custa desempenho.

const STRENGTH := 1.27
const DAYTIME_STRENGTH := 0.3
## A partir daqui as luzes dividem a força, para o cômodo não estourar de claro.
const FULL_STRENGTH_LAMPS := 3.0
const NOON_SUN := 0.19

const DAY_CYCLE: DayCycle = preload("res://environment/day_cycle.tres")


func _ready() -> void:
	$Choose.timeout.connect(_choose)
	Room.layout_changed.connect(_choose)
	Room.ambience_changed.connect(_choose)
	Settings.quality_changed.connect(_choose)


func _choose() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var layout := Room.layout
	var lit := layout.items.filter(func(item: PlacedItem) -> bool: return item.data.has_light() and item.light_on)
	var distance := func(item: PlacedItem) -> float:
		return layout.transform_of(item).origin.distance_squared_to(camera.global_position)
	lit.sort_custom(func(a: PlacedItem, b: PlacedItem) -> bool: return distance.call(a) < distance.call(b))
	var daylight := DAY_CYCLE.look_at_hour(Room.hour, Room.weather).sun_energy / NOON_SUN
	var shown := mini(lit.size(), Settings.quality.lamps)
	var share := minf(1.0, FULL_STRENGTH_LAMPS / maxi(1, shown))
	for i in get_child_count() - 1:
		var light: OmniLight3D = get_child(i)
		light.visible = i < shown
		if not light.visible:
			continue
		var data: ItemData = lit[i].data
		light.position = layout.transform_of(lit[i]).origin + Vector3.UP * data.light_height
		light.light_color = data.light_color
		light.light_energy = data.light_energy * STRENGTH * share * lerpf(1.0, DAYTIME_STRENGTH, daylight)
		light.omni_range = data.light_range
