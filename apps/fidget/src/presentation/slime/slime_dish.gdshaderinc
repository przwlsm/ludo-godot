// The table and the glazed dish the slime lies in. Millimetres.

#include "res://src/presentation/draw/studio.gdshaderinc"

const float MM = 30.0;
const float RIM = 2.6;

uniform vec2 bed = vec2(30.0, 51.0);
uniform float corner = 10.0;

void fragment() {
	vec2 q = vec2(place.x - centre.x, centre.y - place.y) / half_size * MM;
	float px = pixel_size * MM;
	float edge = rounded(q, bed, corner);
	if (edge < -1.5) {
		COLOR = vec4(vec3(0.0), COLOR.a);  // the slime lies over it
	} else {
		vec3 colour = backdrop(place);
		float under = rounded(q - vec2(1.6, -2.4), bed + RIM, corner + RIM);
		colour *= 1.0 - 0.8 * (1.0 - smoothstep(-1.5, 3.5, under));
		float cover = clamp(0.5 - (edge - RIM) / px, 0.0, 1.0);
		if (cover > 0.0) {
			vec2 d = abs(q) - bed + corner;
			vec2 out_of = (min(d.x, d.y) > 0.0 ? normalize(d) : (d.x > d.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0))) * sign(q);
			float across = clamp(edge / RIM, 0.0, 1.0) * 2.0 - 1.0;
			vec3 n = normalize(vec3(out_of * across * 1.25, sqrt(max(1.0 - across * across * 0.8, 0.05))));
			vec3 glaze = lit(vec3(0.70, 0.69, 0.66), 0.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.06, 0.0, 1.0);
			colour = mix(colour, glaze * mix(1.0, 0.45, dark), cover);
		}
		COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
	}
}
