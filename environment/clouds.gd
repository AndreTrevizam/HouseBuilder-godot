extends Node3D
## Nuvens que giram devagar em volta do cômodo.

const PUFF: Mesh = preload("res://environment/cloud_puff.res")
const DISTANCE := 7.0
const SPREAD := 7.0
const TURN_SPEED := 0.012

var _material := StandardMaterial3D.new()


func _ready() -> void:
	Room.ambience_changed.connect(_update)
	Room.loaded.connect(_update)
	$Drift.timeout.connect(_drift)
	_material.emission_enabled = true
	_update()


func _update() -> void:
	var count := Room.weather.clouds
	var look := Ambience.DAY_CYCLE.look_at_hour(Room.hour, Room.weather)
	var color := Color.WHITE.lerp(look.ambient_color, 0.35) * lerpf(0.5, 1.0, Room.weather.sunlight)
	_material.albedo_color = Color(color, 1.0)
	_material.emission = color * 0.4
	if count != $Ring.get_child_count():
		_scatter(count)


func _scatter(count: int) -> void:
	for cloud in $Ring.get_children():
		cloud.free()
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var radius := Room.layout.area.size.length() / 2.0
	for i in count:
		var cloud := Node3D.new()
		var angle := TAU * i / count + random.randf() * 0.6
		var distance := radius + DISTANCE + random.randf() * SPREAD
		cloud.position = Vector3(cos(angle) * distance, random.randf_range(-2.5, 1.0), sin(angle) * distance)
		$Ring.add_child(cloud)
		for j in random.randi_range(3, 5):
			var puff := MeshInstance3D.new()
			puff.mesh = PUFF
			puff.material_override = _material
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			puff.position = Vector3(j * 0.9 - 1.0 + random.randf() * 0.4, random.randf() * 0.4, random.randf_range(-0.3, 0.3))
			puff.scale = Vector3(random.randf_range(0.9, 1.5), random.randf_range(0.55, 0.8), random.randf_range(0.8, 1.2))
			cloud.add_child(puff)


# Dez vezes por segundo basta para nuvens e evita redesenhar a tela o tempo todo.
func _drift() -> void:
	$Ring.rotate_y(-TURN_SPEED * $Drift.wait_time)
