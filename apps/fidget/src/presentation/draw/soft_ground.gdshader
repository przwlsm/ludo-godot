// The soft shadow of something with round corners on the table. Centimetres.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

uniform vec2 half_shape = vec2(6.4, 10.6);
uniform float corner = 4.8;
uniform vec2 aside = vec2(0.45, 0.55);
uniform float soft = 1.9;
uniform vec2 ends = vec2(9.4, 12.8);  // gone by here, inside the window

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec2 q = abs(at - aside) - half_shape + corner;
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
	ALBEDO = vec3(0.0);
	ALPHA = 0.85 * (1.0 - smoothstep(-0.42 * soft, soft, edge)) * (1.0 - smoothstep(ends.y * 0.83, ends.y, abs(at.y))) * (1.0 - smoothstep(ends.x * 0.87, ends.x, abs(at.x)));
}
