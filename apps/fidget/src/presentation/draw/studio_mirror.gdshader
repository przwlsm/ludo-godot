// Paints what a mirror sees of the studio, once: a sharp mirror on the left, a
// satin one on the right. See studio_mirror.gdshaderinc.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://src/presentation/draw/studio.gdshaderinc"

uniform float sharp = 0.07;
uniform float satin = 0.42;

void fragment() {
	vec2 q = (vec2(fract(UV.x * 2.0), UV.y) - 0.5) * 4.0;
	// Undo what room() does with a direction, so it looks exactly there.
	vec3 d = vec3(q * 2.0, 1.0 - dot(q, q)) / (1.0 + dot(q, q));
	d = d.z < -0.6 ? vec3(q * 0.4, -0.6) : d;
	COLOR = vec4(sqrt(room(d, UV.x < 0.5 ? sharp : satin) / 4.0), 1.0);
}
