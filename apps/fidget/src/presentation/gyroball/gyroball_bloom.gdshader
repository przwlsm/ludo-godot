// The shine an eye sees round bright lamps.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled;

uniform vec3 lamp_colour = vec3(1.0, 0.1, 0.05);
uniform float glow = 0.0;
uniform float axle = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec2 way = vec2(cos(axle), sin(axle));
	vec2 q = vec2(dot(at, way), dot(at, vec2(-way.y, way.x)));
	float near = exp(-(q.x * q.x * 0.42 + q.y * q.y * 0.20));
	float edge = 1.0 - smoothstep(2.2, 3.4, length(at));
	ALBEDO = lamp_colour * glow * glow * near * edge * 0.34;
	ALPHA = 0.0;
}
