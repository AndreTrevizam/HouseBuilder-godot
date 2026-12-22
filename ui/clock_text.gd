class_name ClockText
extends RefCounted
## Escreve horas e datas como se lê em português.

const MONTHS: Array[String] = ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]


static func hour(value: float) -> String:
	var minutes := roundi(value * 60.0) % (24 * 60)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


static func date(unix_time: int) -> String:
	var minutes_from_utc: int = Time.get_time_zone_from_system().bias
	var day := Time.get_datetime_dict_from_unix_time(unix_time + minutes_from_utc * 60)
	return "%d de %s, %02d:%02d" % [day.day, MONTHS[day.month - 1], day.hour, day.minute]
