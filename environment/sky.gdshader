shader_type sky;
render_mode use_debanding;

uniform vec3 top_color : source_color;
uniform vec3 horizon_color : source_color;
uniform float stars = 0.0;
uniform float flash = 0.0;

float random(vec3 cell) {
	cell = fract(cell * 0.3183099 + 0.1) * 17.0;
	return fract(cell.x * cell.y * cell.z * (cell.x + cell.y + cell.z));
}

void sky() {
	float height = clamp((EYEDIR.y + 0.55) / 1.55, 0.0, 1.0);
	COLOR = mix(horizon_color, top_color, pow(height, 0.8));
	COLOR += step(0.993, random(floor(EYEDIR * 140.0))) * smoothstep(0.2, 0.5, height) * stars;
	COLOR = mix(COLOR, vec3(0.91, 0.92, 1.0), flash * 0.85);
}
