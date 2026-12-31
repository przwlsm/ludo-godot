// The wooden board and the cast bedplate, with the soft shadows of what stands
// on them. Centimetres, seen from above.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/studio_mirror.gdshaderinc"
#include "res://src/presentation/draw/block_shade.gdshaderinc"

uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform bool is_wood = false;
uniform vec3 colour = vec3(0.5);

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec2 p = spot.xz;
	float shade = 1.0;
	vec3 tone = colour;
	float gloss = 0.05;
	float metal = 0.0;
	if (is_wood) {
		vec3 grain = texture(wood, p.yx * vec2(0.085, 0.085) + vec2(0.13, 0.41)).rgb;
		tone = colour * (0.35 + 1.5 * grain.r) * mix(vec3(1.0), grain / max(grain.r, 0.05), 0.35);
		shade = shade_of(p, vec2(0.02, 0.0), vec2(2.45, 2.12), 0.6, 0.55);
		shade *= shade_of(p, vec2(-1.25, -1.05), vec2(1.24), 1.24, 1.9);
	} else {
		metal = 0.75;
		float cast = hash(floor(p * 46.0)) - 0.5;
		float patches = hash(floor(p * 9.0)) - 0.5;
		n = normalize(n + vec3(cast * 0.10, patches * 0.03, -cast * 0.08));
		tone = colour * (1.0 + 0.10 * cast);
		shade = shade_of(p, vec2(-1.25, -1.05), vec2(1.24), 1.24, 1.3);
		shade *= shade_of(p, vec2(-1.28, 0.35), vec2(0.64, 1.1), 0.6, 0.9);
		shade *= shade_of(p, vec2(1.02, -0.96), vec2(0.95, 0.66), 0.1, 0.55);
		shade *= shade_of(p, vec2(1.03, 0.85), vec2(0.82, 1.16), 0.05, 0.42);
	}
	vec3 view_n = normalize((VIEW_MATRIX * vec4(mat3(INV_VIEW_MATRIX) * n, 0.0)).xyz);
	vec3 way = reflect(-VIEW, view_n);
	vec3 light = surface(tone, metal, view_n, VIEW, painted_room(way, 1.0), shade);
	light *= mix(shade, 1.0, 0.35) * mix(1.0, 0.45, dark);
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
