// Dark water at night. The rings are looked up for every point of the net; each
// pixel then only sees where its ray goes once the water has thrown it back.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"

const int MOST = 20;
const float FLAMES_AT = 1.35;  // cm above the water, where the bright things are

uniform sampler2D ripple : filter_linear, repeat_disable;  // tools/make_ripple.py
uniform sampler2D mirrored : filter_linear, repeat_disable;
uniform vec4 waves[MOST];  // where (cm), age (s), strength (mm)
uniform int many = 0;
uniform vec2 slosh = vec2(0.0);
uniform vec3 lights[7];
uniform vec3 glow = vec3(1.0, 0.5, 0.2);
uniform vec3 mirror_eye;
uniform vec3 mirror_way;
uniform vec3 mirror_up;
uniform float mirror_wide = 0.15;

varying vec2 slope;
varying vec3 spot;
varying float warmth;

void vertex() {
	float high = dot(slosh, VERTEX.xz);
	vec2 steep = slosh;
	for (int i = 0; i < many; i++) {
		vec2 way = VERTEX.xz - waves[i].xy;
		float far = max(length(way), 0.01);
		float along = far / 16.0;
		if (along < 1.0) {
			vec3 ring = textureLod(ripple, vec2(along, (waves[i].z / 1.6 * 255.0 + 0.5) / 256.0), 0.0).rgb;
			float much = waves[i].w * pow(10.0, (ring.b - 1.0) * 3.0) * smoothstep(1.0, 0.8, along);
			vec2 now = (ring.rg * 255.0 - 128.0) / 127.0 * much;
			high += now.x * 0.1;
			steep += way / far * now.y * 0.6;
		}
	}
	VERTEX.y += high;
	slope = steep;
	spot = VERTEX;
	warmth = 0.0;
	for (int i = 0; i < 7; i++) {
		vec3 to = lights[i] - spot;
		warmth += 1.0 / (2.5 + dot(to, to));
	}
}

void fragment() {
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - spot);
	vec3 way = reflect(-eye, n);
	way.y = max(way.y, 0.12);
	vec3 seen = spot + way * (FLAMES_AT / way.y) - mirror_eye;
	vec2 at = vec2(seen.x, -dot(seen, mirror_up)) / (dot(seen, mirror_way) * mirror_wide);
	vec3 above = textureLod(mirrored, at * 0.5 + 0.5, 0.0).rgb;
	above *= above;
	// Water gives back a few hundredths; only a flame is bright enough to stay bright.
	float mirrors = 0.028 + 0.9 * pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 4.0);
	float flame = smoothstep(0.55, 0.95, above.g);
	vec3 light = above * vec3(1.0, 0.80, 0.60) * (mirrors * 3.2 + flame * 0.85);
	// The night sky, brighter to the upper left: slopes turned that way catch it.
	float sky = clamp(0.20 + dot(slope, vec2(6.0, 9.0)) - spot.x * 0.012 - spot.z * 0.010, 0.0, 1.9);
	light += vec3(0.20, 0.27, 0.46) * sky * sky * mirrors * 4.5 * mix(1.0, 0.5, dark);
	// What little light goes in comes back from the bottom.
	light += vec3(0.0015, 0.0013, 0.0032) + glow * vec3(1.0, 0.50, 0.25) * warmth * 0.036;
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
