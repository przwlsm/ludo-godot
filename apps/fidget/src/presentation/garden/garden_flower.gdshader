// A flower: thin petals the light shines through, a grainy heart, a stem that
// sways. One that glows is lit from its heart.
shader_type spatial;
render_mode unshaded, cull_disabled;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"

uniform float now = 0.0;

varying vec3 petal;
varying vec2 part;
varying float across;
varying float glows;
varying float high;

void vertex() {
	petal = COLOR.rgb;
	part = UV;
	across = UV2.x;
	float grown = INSTANCE_CUSTOM.x;
	glows = INSTANCE_CUSTOM.y * smoothstep(0.7, 1.0, grown);
	vec2 nods = INSTANCE_CUSTOM.zw;
	float phase = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
	vec3 at = VERTEX;
	// A bud: its petals stand up and close; then the stem rises and they open.
	float open = smoothstep(0.45, 1.0, grown);
	if (part.x > 1.5) {
		vec3 from = at - vec3(0.0, UV2.y, 0.0);
		float out_by = length(from.xz);
		from.y = mix(from.y * 0.55 + out_by * 0.95, from.y, open);
		from.xz *= mix(0.26, 1.0, open);
		at = vec3(0.0, UV2.y, 0.0) + from * mix(0.55, 1.0, smoothstep(0.2, 0.8, grown));
	} else if (part.x > 0.5) {
		at.xz *= smoothstep(0.1, 0.6, grown);
	}
	at.y *= mix(0.12, 1.0, smoothstep(0.0, 0.7, grown));
	high = at.y / 2.6;
	float bends = high * high;
	vec2 sway = nods + vec2(sin(now * 1.1 + phase) + 0.4 * sin(now * 2.3 + phase * 2.0), cos(now * 0.9 + phase * 1.3)) * 0.045;
	VERTEX = at;
	// The bend is in the bowl's directions, whichever way the flower was planted.
	vec3 pushed = vec3(sway.x, 0.0, sway.y) * bends;
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * pushed) / max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.1);
	VERTEX.y -= dot(sway, sway) * bends * 0.45;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float back = dot(n, VIEW) < 0.0 ? 1.0 : 0.0;
	n = back > 0.5 ? -n : n;
	vec3 key = normalize(vec3(-0.45 + tilt.x, 0.75 + tilt.y, 0.70));
	float light_on = clamp(dot(n, key) * 0.6 + 0.4, 0.0, 1.0);
	float through = clamp(-dot(n, key) * 0.6 + 0.35, 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	vec3 light;
	if (part.x > 2.5) {
		// Deep at the foot, pale towards the tip, with fine veins.
		float veins = 0.93 + 0.07 * sin(across * 26.0) * smoothstep(1.0, 0.3, part.y);
		vec3 deep = petal * petal * 0.75;
		vec3 colour = mix(deep, petal, smoothstep(0.0, 0.55, part.y)) * veins;
		colour = mix(colour, mix(petal, vec3(1.0), 0.35), smoothstep(0.65, 1.0, part.y) * 0.45);
		light = colour * (0.16 + 0.95 * light_on * light_on) + colour * petal * through * 0.55;
		light *= 0.55 + 0.45 * smoothstep(0.0, 0.35, part.y);
		light += vec3(0.75, 0.85, 1.0) * rim * 0.10;
		float inner = 1.0 - part.y;
		light += (petal * 0.85 + vec3(0.32, 0.20, 0.08)) * glows * (0.22 + 1.5 * inner * inner);
	} else if (part.x > 1.5) {
		float grain = 0.65 + 0.7 * hash(floor(vec2(atan(n.x, n.y) * 9.0, part.y * 9.0)));
		vec3 colour = mix(vec3(0.62, 0.30, 0.03), vec3(0.95, 0.62, 0.10), part.y) * grain;
		light = colour * (0.2 + 0.9 * light_on) + vec3(1.5, 0.95, 0.40) * glows;
	} else {
		vec3 colour = mix(vec3(0.035, 0.12, 0.030), vec3(0.10, 0.25, 0.055), part.x > 0.5 ? part.y : high);
		light = colour * (0.16 + 0.95 * light_on) + colour * vec3(1.3, 1.5, 0.5) * through * (part.x > 0.5 ? 0.6 : 0.0);
		light *= mix(0.30, 1.0, smoothstep(0.0, 0.55, high));
		light += vec3(0.7, 0.9, 0.9) * rim * 0.05;
	}
	light *= mix(1.0, 0.40 + 0.60 * glows, dark);
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
