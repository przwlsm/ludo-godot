// A cushion of moss: tufts, light on their tips and dark between them.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 lamps[30];  // where glowing flowers stand, and how brightly
uniform vec3 lamp_colours[30];
uniform int lamp_count = 0;

varying vec3 at;
varying vec3 lamp_light;

void vertex() {
	at = VERTEX;
	lamp_light = vec3(0.0);
	for (int i = 0; i < lamp_count; i++) {
		vec3 off = lamps[i].xyz - at;
		lamp_light += lamp_colours[i] * lamps[i].w / (1.0 + dot(off, off) * 0.55);
	}
}

void fragment() {
	float big = texture(grain, at.xz * 0.045).r;
	float small = texture(grain, at.xz * 0.20 + 0.37).r;
	float fine = texture(grain, at.xz * 0.62).r;
	float tuft = big * 0.45 + small * 0.35 + fine * 0.35;
	// How the height changes towards the lamp makes the tufts stand out.
	float beside = texture(grain, (at.xz + vec2(0.05, 0.06)) * 0.20 + 0.37).r * 0.6 + texture(grain, (at.xz + vec2(0.02, 0.025)) * 0.62).r * 0.5;
	float lit_side = clamp(0.5 + (small * 0.6 + fine * 0.5 - beside) * 2.8, 0.0, 1.4);
	vec3 colour = mix(vec3(0.012, 0.030, 0.008), vec3(0.11, 0.19, 0.035), smoothstep(0.35, 0.85, tuft));
	colour = mix(colour, vec3(0.20, 0.22, 0.05), smoothstep(0.62, 0.85, big) * 0.35);
	vec3 n = normalize(NORMAL);
	float towards = clamp(dot(n, normalize(vec3(-0.45, 0.75, 0.70))), 0.0, 1.0);
	vec3 light = colour * (0.25 + 1.15 * towards * lit_side);
	light *= smoothstep(5.0, 4.1, length(at.xz)) * 0.8 + 0.2;
	light *= mix(1.0, 0.4, dark);
	light += (colour * 2.2 + 0.012) * lamp_light * (0.5 + 0.5 * lit_side);
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
