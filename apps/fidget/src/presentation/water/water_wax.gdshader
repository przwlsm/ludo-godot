// Wax with a flame above it: light goes in near the wick and comes out all over.
shader_type spatial;
render_mode unshaded, cull_disabled;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"

uniform vec3 colour = vec3(1.0, 0.8, 0.5);
uniform vec3 glow = vec3(1.0, 0.5, 0.2);

varying vec3 at;
varying vec3 up;
varying float above;

void vertex() {
	at = VERTEX;
	up = NORMAL;
	above = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	// The eye under the water must not see it from below, so there it is flat.
	VERTEX.y += max(-0.15 - above, 0.0);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 to = vec3(0.0, 1.35, 0.0) - at;
	float far = dot(to, to);
	float facing = abs(dot(normalize(up), to)) * inversesqrt(far);
	float lights = (0.45 + 0.75 * facing) * 2.6 / (1.0 + far * 0.88);
	float wick = smoothstep(0.10, 0.06, length(at.xz)) * smoothstep(0.31, 0.36, at.y);
	// Deeper in the wax the light turns redder.
	vec3 tone = mix(colour * colour * glow, colour, clamp(lights * 0.75, 0.0, 1.0));
	vec3 light = tone * mix(vec3(1.0), glow, 0.35) * lights * 1.15;
	// Round the wick it is molten: clear, wet, with a bright shore.
	float shore = length(at.xz) + 0.03 * sin(atan(at.z, at.x) * 3.0 + 1.0);
	float molten = smoothstep(0.86, 0.80, shore) * step(at.y, 0.42);
	light *= 1.0 - 0.22 * molten + 0.30 * smoothstep(0.08, 0.0, abs(shore - 0.86)) * step(at.y, 0.42);
	// Only the studio's window: wax is drawn twice, and shows no more than that.
	vec3 way = reflect(-VIEW, n);
	vec2 q = way.xy / (1.0 + max(way.z, -0.6)) + tilt;
	vec3 shine = vec3(0.25) + vec3(2.4, 2.2, 1.9) * softbox(q, vec2(-0.26, 0.34), vec2(0.24, 0.13), mix(0.24, 0.08, molten));
	light += shine * (0.015 + 0.09 * molten) + colour * 0.03 * mix(1.0, 0.4, dark);
	light = mix(light, mix(vec3(0.010), vec3(1.2, 0.35, 0.08), smoothstep(0.78, 0.86, at.y)), wick);
	light *= mix(0.45, 1.0, smoothstep(-0.20, 0.12, above));
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
