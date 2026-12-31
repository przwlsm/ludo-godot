// Balls on the planed floor of a wooden tray, seen from above. Every ball is a
// true sphere: it mirrors the room, the floor and its neighbours, and its veins
// turn as it rolls. One unit is 5 cm.

#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/tray.gdshaderinc"

const float RIM = 0.105;
const float CORNER = 0.035;
const int COUNT = 8;

uniform vec2 places[8];
uniform vec4 turns[8];  // how each has rolled, as quaternions
uniform vec2 bed = vec2(0.56, 0.94);
uniform float ball = 0.11;

uniform vec3 body = vec3(0.8);
uniform vec3 glow = vec3(0.4);
uniform vec3 wood = vec3(0.2, 0.08, 0.03);
uniform float metal = 1.0;
uniform float clear = 0.0;

vec3 floor_at(vec2 p, float edge, float shade) {
	vec3 plank = wood_at(p, wood * 0.72);
	float towards = rounded(p - vec2(-0.045, 0.060), bed, CORNER);
	shade *= mix(0.35, 1.0, smoothstep(0.012, -0.050, towards)) * mix(0.55, 1.0, smoothstep(0.0, -0.030, edge));
	vec2 q = p - vec2(-0.2, 0.35);
	return plank * (0.40 + 0.75 * fades(dot(q, q) * 0.9)) * shade;
}

vec3 back(vec4 turn, vec3 v) {
	vec3 u = -turn.xyz;
	return v + 2.0 * cross(u, cross(u, v) + turn.w * v);
}

vec3 ball_at(int which, vec2 off, vec2 p) {
	vec2 flat_n = off / ball;
	vec3 n = vec3(flat_n, sqrt(max(1.0 - dot(flat_n, flat_n), 0.0)));
	vec3 eye = vec3(0.0, 0.0, 1.0);
	vec3 way = reflect(-eye, n);
	vec3 seen = room(way, 0.02 + 0.05 * (1.0 - metal));
	// Low on its side a ball mirrors the floor, darker close under it.
	float low = smoothstep(0.12, -0.25, way.z);
	vec3 below = wood * 0.55 * smoothstep(-1.05, -0.05, way.z);
	seen = mix(seen, below, low);
	// Its neighbours are mirrored too.
	for (int i = 0; i < COUNT; i++) {
		if (i == which) {
			continue;
		}
		vec3 to = vec3(places[i] - p, -n.z * ball);
		float along = dot(to, way);
		float miss = dot(to, to) - along * along;
		if (along > 0.0 && miss < ball * ball) {
			float rim = 1.0 - miss / (ball * ball);
			seen = mix(seen, body * mix(0.10, 0.55, rim * rim), smoothstep(0.0, 0.12, rim) * 0.85);
		}
	}
	vec3 own = back(turns[which], n);
	float edge_on = pow(1.0 - n.z, 4.0);
	vec3 light;
	if (metal > 0.5) {
		// Fine marks from years of rolling, so the turning can be seen.
		float marks = soft_noise(own.xy * 9.0 + own.z * 5.0);
		light = seen * mix(body, vec3(1.0), edge_on) * (0.86 + 0.22 * marks);
	} else {
		float vein = sin(own.x * 5.0 + 2.4 * sin(own.y * 3.0 + own.z * 2.0) + own.z * 3.0);
		vec3 sun = normalize(vec3(-0.45 + tilt.x, 0.62 + tilt.y, 0.95));
		float facing = clamp(dot(n, sun) * 0.65 + 0.35, 0.0, 1.0);
		vec3 stone = mix(body, glow, smoothstep(0.35, 0.95, vein) * 0.8) * (0.16 + 0.95 * facing * facing);
		// Light goes in at the top left and gathers at the lower right.
		float gathered = pow(clamp(dot(normalize(vec3(-sun.xy, 0.35)), n), 0.0, 1.0), 3.0);
		vec3 through = wood * 0.55 * (0.35 + 0.65 * n.z) + body * 0.18 + body * gathered * 1.0;
		through = mix(through, glow * (0.30 + 0.9 * facing), smoothstep(0.55, 0.80, vein) * smoothstep(1.0, 0.5, length(own.xy)));
		light = mix(stone + body * gathered * 0.35 * clear, through, step(0.6, clear) * 0.92);
		light += seen * (0.05 + 0.65 * edge_on);
	}
	return light;
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, centre.y - place.y) / half_size;
	float edge = rounded(p, bed, CORNER);
	float whole = rounded(p, bed + RIM, CORNER + RIM * 0.8);
	float cover = clamp(0.5 - whole / pixel_size, 0.0, 1.0);
	vec3 colour = vec3(0.0);
	if (cover < 1.0) {
		float under = rounded(p - vec2(0.035, -0.055), bed + RIM, CORNER + RIM);
		colour = backdrop(place) * (1.0 - 0.8 * (1.0 - smoothstep(-0.06, 0.10, under)));
	}
	if (cover > 0.0) {
		float inside = clamp(0.5 - edge / pixel_size, 0.0, 1.0);
		vec3 tray = vec3(0.0);
		if (inside < 1.0) {
			tray = rim_at(p, bed, edge, RIM, wood);
		}
		if (inside > 0.0) {
			int nearest = 0;
			float least = 1e9;
			float shade = 1.0;
			for (int i = 0; i < COUNT; i++) {
				vec2 off = p - places[i];
				float far = dot(off, off);
				if (far < least) {
					least = far;
					nearest = i;
				}
				if (far > ball * ball * 4.5) {
					continue;  // its shadow ends before here
				}
				// Its shadow, long and soft, and the dark spot where it touches.
				vec2 cast = off - vec2(0.62, -0.80) * ball * 0.75;
				shade *= 1.0 - (0.62 - 0.35 * step(0.6, clear)) * smoothstep(1.35, 0.55, length(cast) / ball);
				shade *= 1.0 - 0.45 * smoothstep(1.15, 0.75, sqrt(far) / ball);
			}
			float round_edge = sqrt(least) - ball;
			float is_ball = clamp(0.5 - round_edge / pixel_size, 0.0, 1.0);
			vec3 bottom = vec3(0.0);
			if (is_ball < 1.0) {
				bottom = floor_at(p, edge, shade);
			}
			if (is_ball > 0.0) {
				bottom = mix(bottom, ball_at(nearest, p - places[nearest], p), is_ball);
			}
			tray = mix(tray, bottom, inside);
		}
		colour = mix(colour, tray * mix(1.0, 0.45, dark), cover);
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
