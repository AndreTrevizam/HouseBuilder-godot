shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Cada gota calcula sua posição a partir do próprio número e do tempo, sem código no processador.

uniform vec4 color : source_color = vec4(0.78, 0.85, 0.94, 0.38);
uniform float fall_speed = 9.0;
uniform float slant = 0.18;
uniform float sway = 0.0;
uniform float top = 7.0;
uniform vec2 room_start;
uniform vec2 room_end;
uniform float margin = 3.0;

float random(float seed) {
	return fract(sin(seed * 78.233) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	float fallen = TIME * fall_speed + random(id) * top;
	float lap = floor(fallen / top);
	float height = top - mod(fallen, top);
	vec2 start = room_start - margin;
	vec2 size = room_end - room_start + margin * 2.0;
	vec2 place = start + size * vec2(random(id + lap * 0.37), random(id * 1.7 + lap * 0.73));
	place.x += (top - height) * slant + sin(TIME * 0.8 + id) * sway;
	bool is_inside = all(greaterThan(place, room_start)) && all(lessThan(place, room_end));
	VERTEX.x += VERTEX.y * -slant;
	VERTEX = is_inside ? vec3(0.0) : VERTEX + vec3(place.x, height, place.y);
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
