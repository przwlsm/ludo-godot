// The wheel, seen through the opening.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/studio_mirror.gdshaderinc"
#include "res://src/presentation/gyroball/gyroball_wheel.gdshaderinc"

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	// The rim of the opening shades what lies deeper.
	float deep = mix(0.18, 1.0, smoothstep(1.05, 1.75, at.y));
	vec3 light = wheel_look(at, normalize(NORMAL), VIEW) * deep * mix(1.0, 0.75, dark);
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
