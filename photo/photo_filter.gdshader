shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float hue = 0.0;
uniform float saturation = 0.0;
uniform float brightness = 0.0;
uniform float contrast = 0.0;
uniform float noise = 0.0;
uniform float vignette = 0.0;

float random(vec2 point) {
	return fract(sin(dot(point, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 turn_hue(vec3 color, float angle) {
	vec3 gray_axis = vec3(0.57735);
	return color * cos(angle) + cross(gray_axis, color) * sin(angle) + gray_axis * dot(gray_axis, color) * (1.0 - cos(angle));
}

void fragment() {
	vec3 color = turn_hue(texture(screen, SCREEN_UV).rgb, hue * PI);
	float gray = dot(color, vec3(0.2126, 0.7152, 0.0722));
	color = mix(vec3(gray), color, 1.0 + saturation);
	color = (color + brightness - 0.5) * (1.0 + contrast) + 0.5;
	color += (random(FRAGCOORD.xy) - 0.5) * noise * 0.35;
	color *= 1.0 - vignette * smoothstep(0.3, 0.85, distance(SCREEN_UV, vec2(0.5)));
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
