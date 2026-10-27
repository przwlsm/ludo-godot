// Open water around an island: rolling waves that shift between deep and
// shallow colours, glinting where the sun catches them, with soft foam bands
// where the water meets the shore.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 deep : source_color = vec4(0.05, 0.35, 0.6, 1.0);
uniform vec4 shallow : source_color = vec4(0.25, 0.8, 0.85, 1.0);
uniform float shore = 14.0;

float wave(vec2 p, float t) {
	return sin(p.x * 0.35 + t) * 0.5 + sin(p.y * 0.42 - t * 1.3) * 0.5 + sin((p.x + p.y) * 0.21 + t * 0.7) * 0.6;
}

void vertex() {
	VERTEX.y += wave(VERTEX.xz, TIME * 1.1) * 0.12;
}

void fragment() {
	vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float d = length(p);
	float near = smoothstep(shore + 9.0, shore, d);
	float w = wave(p * 1.7, TIME * 1.6) * 0.5 + 0.5;
	vec3 color = mix(deep.rgb, shallow.rgb, near * 0.8 + w * 0.15);
	float foam = smoothstep(0.82, 1.0, sin(d * 2.2 - TIME * 1.8) * 0.5 + 0.5) * smoothstep(shore + 3.0, shore, d);
	ALBEDO = mix(color, vec3(1.0), foam * 0.7);
	ROUGHNESS = 0.18;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
