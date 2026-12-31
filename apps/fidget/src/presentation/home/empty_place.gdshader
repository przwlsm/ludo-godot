// A place in the case for a toy that isn't here yet: the lining with a deeper
// hollow in the shape of the toy to come.
shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://src/presentation/draw/studio.gdshaderinc"

uniform int shape = 0;

// Distance to the edge of the hollow, in shares of half the well.
float hollow_edge(vec2 p) {
	if (shape == 1) {  // bubble popper: a soft square sheet with its bubbles
		vec2 cell = (fract((p + 0.60) / 0.40) - 0.5) * 0.40;
		float bubble = length(cell) - 0.145;
		float sheet = rounded(p, vec2(0.60), 0.16);
		return max(bubble, sheet);
	}
	if (shape == 2) {  // magnetic slider: two slabs, one pushed along
		float low = rounded(p - vec2(-0.13, -0.18), vec2(0.50, 0.155), 0.10);
		float high = rounded(p - vec2(0.13, 0.18), vec2(0.50, 0.155), 0.10);
		return min(low, high);
	}
	return length(p) - 0.5;
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, place.y - centre.y) / half_size;
	vec3 colour = backdrop(place);
	float edge = hollow_edge(p) * half_size;
	float towards = hollow_edge(p - vec2(3.0, 5.0) / half_size) * half_size;
	float inside = clamp(0.5 - edge / (pixel_size * half_size), 0.0, 1.0);
	colour = mix(colour, hollow(place, edge, towards, 9.0, vec3(0.0135, 0.0125, 0.0145)), inside);
	float lit_lip = smoothstep(0.0, 1.0, edge) * smoothstep(2.4, 1.0, edge) * clamp((towards - edge) * -0.25, 0.0, 1.0);
	colour += vec3(0.055, 0.050, 0.048) * lit_lip;
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
