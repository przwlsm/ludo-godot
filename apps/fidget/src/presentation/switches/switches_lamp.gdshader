// Coloured glass with a small lamp behind it.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"

uniform vec3 glow = vec3(1.0, 0.5, 0.2);
uniform float lit_up = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(n.z, 0.0, 1.0);
	vec3 glass = glow * glow * 0.06 + room(reflect(-VIEW, n), 0.06) * 0.07;
	vec3 lamp = mix(glow * glow, vec3(1.0, 0.95, 0.9), 0.65 * pow(facing, 14.0)) * (0.55 + 1.3 * facing * facing);
	ALBEDO = finished(glass + lamp * lit_up, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
