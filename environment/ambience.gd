class_name Ambience
extends Node3D
## Céu, sol, lua, neblina, nuvens, chuva e raios do cômodo aberto.

signal lightning_struck

const DAY_CYCLE: DayCycle = preload("res://environment/day_cycle.tres")
const RAIN_DROP: Mesh = preload("res://environment/rain_drop.tres")
const SNOW_FLAKE: Mesh = preload("res://environment/snow_flake.tres")
const GROUND_TINT := Color(0.91, 0.85, 0.78)
const CHANGE_SPEED := 3.0
const MOON_ENERGY := 0.14
const FLASH_ENERGY := 1.1
const FLASH_SECONDS := 0.15

var _look: SkyLook
var _goal: SkyLook
var _flash := 0.0:
	set(value):
		_flash = value
		_show_look()

@onready var _environment: Environment = $WorldEnvironment.environment
@onready var _sky: ShaderMaterial = _environment.sky.sky_material
@onready var _sun: DirectionalLight3D = $Sun
@onready var _moon: DirectionalLight3D = $Moon
@onready var _precipitation: MultiMeshInstance3D = $Precipitation
@onready var _storm: Timer = $Storm


func _ready() -> void:
	Room.ambience_changed.connect(_change)
	Room.layout_changed.connect(_fit_room)
	Settings.quality_changed.connect(_fit_quality)
	_storm.timeout.connect(_strike)
	_look = DAY_CYCLE.look_at_hour(Room.hour, Room.weather)
	_change()
	_fit_room()
	_fit_quality()


func _change() -> void:
	_goal = DAY_CYCLE.look_at_hour(Room.hour, Room.weather)
	_precipitation.visible = Room.weather.falling != WeatherData.Falling.NOTHING
	_precipitation.multimesh.mesh = SNOW_FLAKE if Room.weather.falling == WeatherData.Falling.SNOW else RAIN_DROP
	if not Room.weather.has_lightning:
		_storm.stop()
	elif _storm.is_stopped():
		_storm.start(randf_range(6, 15))
	set_process(true)


func _fit_room() -> void:
	for mesh: Mesh in [RAIN_DROP, SNOW_FLAKE]:
		var material: ShaderMaterial = mesh.surface_get_material(0)
		material.set_shader_parameter("room_start", Room.layout.area.position)
		material.set_shader_parameter("room_end", Room.layout.area.end)


func _fit_quality() -> void:
	var drops := _precipitation.multimesh
	drops.instance_count = Settings.quality.particles
	for i in drops.instance_count:
		drops.set_instance_transform(i, Transform3D.IDENTITY)


func _process(delta: float) -> void:
	_look.approach(_goal, 1.0 - exp(-CHANGE_SPEED * minf(delta, 0.1)))
	_show_look()
	_fit_fog()


func _show_look() -> void:
	_sun.basis = Basis.looking_at(-_look.sun_direction)
	_sun.light_color = _look.sun_color
	_sun.light_energy = _look.sun_energy
	_sun.visible = _look.sun_energy > 0.005
	_moon.light_energy = MOON_ENERGY * _look.night
	_moon.visible = _look.night > 0.01
	_environment.ambient_light_color = (_look.ambient_color * GROUND_TINT).lerp(Color.WHITE, _flash)
	_environment.ambient_light_energy = _look.ambient_energy + FLASH_ENERGY * _flash
	_environment.fog_light_color = _look.sky_horizon
	_sky.set_shader_parameter("top_color", _look.sky_top)
	_sky.set_shader_parameter("horizon_color", _look.sky_horizon)
	_sky.set_shader_parameter("stars", _look.stars)
	_sky.set_shader_parameter("flash", _flash)


# A neblina começa atrás do cômodo, para nunca esconder os móveis.
func _fit_fog() -> void:
	var camera := get_viewport().get_camera_3d()
	var center := Room.layout.area.get_center()
	var far_wall := camera.global_position.distance_to(Vector3(center.x, 0, center.y)) + Room.layout.area.size.length() / 2.0
	_environment.fog_depth_begin = maxf(0.0, far_wall + _look.fog_begin)
	_environment.fog_depth_end = far_wall + _look.fog_end


func _strike() -> void:
	lightning_struck.emit()
	Sound.play_thunder()
	var flash := create_tween()
	for i in randi_range(1, 2):
		flash.tween_callback(set.bind("_flash", 1.0))
		flash.tween_interval(FLASH_SECONDS)
		flash.tween_callback(set.bind("_flash", 0.0))
		flash.tween_interval(FLASH_SECONDS * 0.6)
	_storm.start(randf_range(6, 15))
