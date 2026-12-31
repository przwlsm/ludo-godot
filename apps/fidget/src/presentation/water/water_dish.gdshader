// The glazed dish: the studio's light, dimmed for the night, and the candles'.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"

uniform vec3 colour = vec3(0.05);
uniform vec3 glow = vec3(1.0, 0.5, 0.2);
uniform vec3 lights[7];

varying vec3 spot;
varying vec3 up;
varying float warmth;

void vertex() {
	spot = VERTEX;
	up = NORMAL;
	warmth = 0.0;
	for (int i = 0; i < 7; i++) {
		vec3 to = lights[i] - spot;
		float far = dot(to, to) + 0.6;
		warmth += max(dot(NORMAL, to) / sqrt(far) + 0.15, 0.0) / far;
	}
}

void fragment() {
	vec3 light = lit(colour, 0.0, normalize(NORMAL), VIEW, vec2(0.0), 0.16, 0.0, 1.0) * mix(0.55, 0.22, dark);
	light += (colour + 0.03) * glow * warmth * 5.0;
	// Each flame again, small and bright in the glaze.
	if (warmth > 0.02) {
		vec3 n = normalize(up);
		vec3 way = reflect(-normalize(CAMERA_POSITION_WORLD - spot), n);
		float glints = 0.0;
		for (int i = 0; i < 7; i++) {
			vec3 to = lights[i] - spot;
			float far = dot(to, to);
			glints += pow(max(dot(way, to) * inversesqrt(far), 0.0), 90.0) / (1.0 + far * 0.03);
		}
		light += glow * glints * 0.9;
	}
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
