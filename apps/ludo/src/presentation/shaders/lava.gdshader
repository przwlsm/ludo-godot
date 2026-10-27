// A sea of lava: dark cooled crust broken by thin, glowing cracks of molten
// rock that drift slowly and pulse.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 hot : source_color = vec4(1.0, 0.42, 0.05, 1.0);
uniform vec4 crust : source_color = vec4(0.1, 0.045, 0.035, 1.0);

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Distance to the nearest edge between cells: thin lines like cracks.
float cracks(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float best = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 point = o + 0.5 + 0.4 * sin(t + 6.2831 * hash2(cell + o));
			float d = length(point - f);
			if (d < best) {
				second = best;
				best = d;
			} else if (d < second) {
				second = d;
			}
		}
	}
	return second - best;
}

void fragment() {
	vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz * 0.32;
	float edge = cracks(p, TIME * 0.25);
	float vein = 1.0 - smoothstep(0.0, 0.12, edge);
	float pulse = 0.75 + 0.25 * sin(TIME * 1.3 + p.x * 0.7);
	ALBEDO = mix(crust.rgb, hot.rgb, vein * 0.6);
	EMISSION = hot.rgb * (vein * 2.6 + 0.06) * pulse;
	ROUGHNESS = 0.95;
}
