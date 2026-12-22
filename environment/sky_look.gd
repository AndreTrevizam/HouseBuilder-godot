class_name SkyLook
extends RefCounted
## A aparência do céu e da luz em um instante.

var sun_direction := Vector3.UP
var sun_color := Color.WHITE
var sun_energy := 0.0
var ambient_color := Color.WHITE
var ambient_energy := 0.0
var sky_top := Color.WHITE
var sky_horizon := Color.WHITE
var stars := 0.0
var night := 0.0
var fog_begin := 0.0
var fog_end := 0.0


## Aproxima esta aparência de [param goal]; peso 1 chega lá de uma vez.
func approach(goal: SkyLook, weight: float) -> void:
	sun_direction = sun_direction.slerp(goal.sun_direction, weight)
	sun_color = sun_color.lerp(goal.sun_color, weight)
	sun_energy = lerpf(sun_energy, goal.sun_energy, weight)
	ambient_color = ambient_color.lerp(goal.ambient_color, weight)
	ambient_energy = lerpf(ambient_energy, goal.ambient_energy, weight)
	sky_top = sky_top.lerp(goal.sky_top, weight)
	sky_horizon = sky_horizon.lerp(goal.sky_horizon, weight)
	stars = lerpf(stars, goal.stars, weight)
	night = lerpf(night, goal.night, weight)
	fog_begin = lerpf(fog_begin, goal.fog_begin, weight)
	fog_end = lerpf(fog_end, goal.fog_end, weight)
