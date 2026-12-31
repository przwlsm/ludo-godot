// Its shadow on the table, the coloured light the glass lets through, and the glow
// of the lamps, which goes round with the axle.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never;

uniform vec3 through = vec3(0.0);
uniform vec3 lamp_colour = vec3(1.0, 0.1, 0.05);
uniform float glow = 0.0;
uniform float axle = 0.0;
uniform float ends = 6.4;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float r = length(at);
	float gone = 1.0 - smoothstep(ends * 0.45, ends, r);
	vec2 q = at - vec2(0.55, 0.65);
	float shadow = 0.85 * (1.0 - smoothstep(2.2, 4.9, length(q)));
	vec2 g = at - vec2(2.1, 2.6);
	vec3 light = through * 0.34 * exp(-dot(g, g) * 0.42);
	vec2 way = vec2(cos(axle), sin(axle));
	float along = dot(at, way) / max(r, 0.1);
	light += lamp_colour * glow * (0.34 + 0.55 * (1.0 - along * along)) * exp(-r * r * 0.085);
	ALBEDO = sqrt(max(light, vec3(0.0))) * 0.62 * gone * gone;
	ALPHA = shadow * gone;
}
