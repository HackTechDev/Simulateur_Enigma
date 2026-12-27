shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D frame_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool monochrome;
uniform bool grain;
uniform bool dust;
uniform bool depth_blur;
uniform bool still;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float noise_at(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float distance_at(vec2 uv, mat4 inverse_projection) {
	float z = textureLod(depth_tex, uv, 0.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		z = z * 2.0 - 1.0;
	#endif
	vec4 p = inverse_projection * vec4(uv * 2.0 - 1.0, z, 1.0);
	return -p.z / p.w;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 color = textureLod(frame_tex, uv, 0.0).rgb;
	if (depth_blur) {
		float focus = distance_at(vec2(0.5), INV_PROJECTION_MATRIX);
		float z = distance_at(uv, INV_PROJECTION_MATRIX);
		float radius = smoothstep(0.035, 0.42, abs(focus / max(z, 0.01) - 1.0));
		if (radius > 0.01) {
			vec2 step_uv = vec2(radius * 0.006) * VIEWPORT_SIZE.y / VIEWPORT_SIZE;
			for (int i = 1; i <= 12; i++) {
				float a = float(i) * 2.39996;
				vec2 offset = vec2(cos(a), sin(a)) * sqrt(float(i) / 12.0);
				color += textureLod(frame_tex, uv + offset * step_uv, 0.0).rgb;
			}
			color /= 13.0;
		}
	}
	if (monochrome) {
		color = vec3(dot(color, vec3(0.2126, 0.7152, 0.0722)));
	}
	float frame = still ? 0.0 : floor(TIME * 18.0);
	if (grain) {
		float n = noise_at(floor(FRAGCOORD.xy) + frame * vec2(23.0, 57.0)) - 0.5;
		color += n * (0.005 + 0.09 * sqrt(max(color.g, 0.0)));
	}
	if (dust) {
		vec2 grid = FRAGCOORD.xy / 48.0;
		vec2 id = floor(grid) + frame;
		float speck = noise_at(id);
		vec2 center = vec2(noise_at(id + 19.0), noise_at(id + 47.0));
		float mask = (1.0 - smoothstep(0.012, 0.046, length(fract(grid) - center))) * step(0.966, speck);
		color = mix(color, vec3(step(0.983, speck)), mask * 0.52);
	}
	ALBEDO = max(color, vec3(0.0));
	ALPHA = 1.0;
}
