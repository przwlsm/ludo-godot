// The panel: brushed metal or enamel, the soft shadows of what stands on it, and
// the glow of its lamps. Both are soft, so they are worked out at the points of a
// fine net, not for every pixel. Centimetres, seen from above.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/studio_mirror.gdshaderinc"
#include "res://src/presentation/draw/block_shade.gdshaderinc"

uniform sampler2D brushed : filter_linear_mipmap, repeat_enable;
uniform vec3 colour = vec3(0.5);
uniform float is_metal = 1.0;
uniform vec2 tips[2];  // where the two levers' ends are
uniform float cover = 0.0;  // 0 shut, 1 open
uniform vec3 glow = vec3(1.0, 0.5, 0.2);
uniform vec4 lamps[3];  // where, how wide, how bright

varying vec3 spot;
varying vec3 up;
varying float shade;
varying float lamp_light;

float lever_shade(vec2 p, vec2 foot, vec2 tip) {
	vec2 end = tip + vec2(0.80, 0.95);
	vec2 along = end - foot;
	float t = clamp(dot(p - foot, along) / dot(along, along), 0.0, 1.0);
	return 1.0 - 0.60 * (1.0 - 0.45 * t) * (1.0 - smoothstep(0.10, 0.36 + 0.22 * t, length(p - foot - along * t)));
}

void vertex() {
	spot = VERTEX;
	up = NORMAL;
	vec2 p = VERTEX.xz;
	shade = shade_of(p, vec2(1.4, 0.2), vec2(0.85), 0.2, 0.75);
	shade *= shade_of(p, vec2(0.0, 3.45), vec2(1.95), 1.95, 0.70);
	shade *= shade_of(p, vec2(1.4, -4.1), vec2(1.08), 1.08, 0.16);
	shade *= shade_of(p, vec2(1.4, -1.8), vec2(1.04, 0.72), 0.15, 0.32);
	shade *= shade_of(p, vec2(-1.7, 0.2), vec2(0.70), 0.70, 0.30);
	shade *= mix(shade_of(p, vec2(-1.7, -3.1), vec2(0.80, 1.80), 0.15, 1.35), shade_of(p, vec2(-1.7, -3.05), vec2(0.84, 2.0), 0.1, 0.12), cover);
	shade *= lever_shade(p, vec2(-1.7, 0.2), tips[0]);
	lamp_light = 0.0;
	for (int i = 0; i < 3; i++) {
		float far = max(length(p - lamps[i].xy) - lamps[i].z, 0.0);
		lamp_light += lamps[i].w * 0.55 * fades(far * 3.2) * shade;
	}
}

void fragment() {
	vec2 p = spot.xz;
	float grain = texture(brushed, p * vec2(0.035, 0.16)).r - 0.5;
	vec3 n = normalize(up);
	vec3 tone = colour * (1.0 + mix(0.05, 0.22, is_metal) * grain);
	n = normalize(n + vec3(0.0, 0.0, grain * 0.10 * is_metal));
	vec3 view_n = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 light = surface(tone, is_metal, view_n, VIEW, painted_room(reflect(-VIEW, view_n), 1.0), shade);
	light *= mix(shade, 1.0, 0.30) * mix(1.0, 0.40, dark);
	light += (tone * 0.8 + 0.02) * glow * lamp_light;
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
