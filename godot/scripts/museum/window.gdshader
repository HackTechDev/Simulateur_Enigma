shader_type spatial;
render_mode unshaded;
uniform bool night = false;
uniform bool rain = false;
uniform bool still = false;

void fragment() {
	vec3 sky = night ? vec3(0.018, 0.045, 0.108) : vec3(0.29, 0.53, 0.61);
	vec2 p = UV;
	sky *= 1.0 - 0.44 * p.y;
	if (rain) {
		float t = still ? 0.0 : TIME;
		p.x += p.y * 0.11;
		float lane = floor(p.x * 26.0);
		float seed = fract(sin(lane * 35.17) * 973.64);
		float x = abs(fract(p.x * 26.0) - 0.5);
		float y = fract(p.y * 2.5 - t * (0.65 + 1.65 * seed) + seed * 17.0);
		sky += vec3(0.34, 0.43, 0.52) * (1.0 - smoothstep(0.0, 0.10, x)) * smoothstep(0.76, 1.0, y);
	}
	ALBEDO = sky;
}
