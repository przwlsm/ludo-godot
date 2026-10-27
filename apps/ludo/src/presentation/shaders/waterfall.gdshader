// A waterfall pouring off the island's edge: bright streaks that race down a
// sheet of water, foaming white at the lip and fading into mist below.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 water : source_color = vec4(0.55, 0.82, 1.0, 1.0);
uniform float speed = 0.9;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float streaks(vec2 uv) {
	float column = floor(uv.x * 26.0);
	float offset = hash(vec2(column, 1.0));
	float flow = fract(uv.y * 2.4 - TIME * speed * (0.8 + offset * 0.6) + offset);
	return smoothstep(0.0, 0.25, flow) * smoothstep(0.8, 0.35, flow);
}

void fragment() {
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	float fade = smoothstep(1.0, 0.55, UV.y);
	float lip = smoothstep(0.12, 0.0, UV.y);
	float s = streaks(UV);
	vec3 color = mix(water.rgb, vec3(1.0), 0.35 * s + 0.6 * lip);
	ALBEDO = color;
	ALPHA = (0.55 + 0.4 * s) * edge * fade + lip * edge * 0.4;
}
