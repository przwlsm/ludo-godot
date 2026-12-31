// See-through red plastic: thin where it is looked through, glowing at its edges.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"

uniform vec3 colour = vec3(0.6, 0.02, 0.01);

void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = 1.0 - abs(dot(n, VIEW));
	vec3 shine = room(reflect(-VIEW, n), 0.05);
	vec3 light = colour * (0.42 + 0.35 * clamp(n.y * 0.7 + 0.3, 0.0, 1.0)) * mix(1.0, 0.4, dark);
	light += (colour + vec3(0.10, 0.03, 0.0)) * edge * edge * 0.7 * mix(1.0, 0.4, dark);
	light += shine * (0.022 + 0.5 * pow(edge, 5.0)) * mix(1.0, 0.5, dark);
	ALPHA = FRONT_FACING ? 0.74 + 0.24 * edge : 0.90;
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
