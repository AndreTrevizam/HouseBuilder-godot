class_name DayCycle
extends Resource
## As cores e a força da luz ao longo das 24 horas.

const LOWEST_SUN := 0.12
const CLEAR_FOG := Vector2(12, 60)
const THICK_FOG := Vector2(-1, 9)

@export var sun_color: Gradient
@export var sun_energy: Curve
@export var ambient_color: Gradient
@export var ambient_energy: Curve
@export var sky_top: Gradient
@export var sky_horizon: Gradient
@export var stars: Curve


func look_at_hour(hour: float, weather: WeatherData) -> SkyLook:
	var moment := hour / 24.0
	var look := SkyLook.new()
	look.sun_color = sun_color.sample(moment)
	look.sun_energy = sun_energy.sample(hour) * weather.sunlight
	look.ambient_color = ambient_color.sample(moment)
	look.ambient_energy = ambient_energy.sample(hour) * lerpf(1.25, 1.0, weather.sunlight)
	look.sky_top = _faded(sky_top.sample(moment), weather.sunlight)
	look.sky_horizon = _faded(sky_horizon.sample(moment), weather.sunlight)
	look.stars = stars.sample(hour) * (1.0 if weather.sunlight == 1.0 else weather.sunlight * 0.5)
	look.sun_direction = _sun_direction(hour, look.sun_energy > 0.0)
	look.night = 1.0 if is_night(hour) else 0.0
	var fog := THICK_FOG if weather.has_fog else CLEAR_FOG
	look.fog_begin = fog.x
	look.fog_end = fog.y
	return look


static func is_night(hour: float) -> bool:
	return _sun_direction(hour, false).y < -0.05


static func _sun_direction(hour: float, is_shining: bool) -> Vector3:
	var angle := (hour - 6.0) / 12.0 * PI
	var height := maxf(sin(angle), LOWEST_SUN) if is_shining else sin(angle)
	return Vector3(cos(angle), height, -0.3).normalized()


static func _faded(color: Color, saturation: float) -> Color:
	color.s *= saturation
	return color
