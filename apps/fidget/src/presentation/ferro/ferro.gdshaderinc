// Magnetic liquid in a shallow dish, seen from above and a little from the front,
// so its spikes stand up. Its heights come from ferro_field.gd; here they become
// one smooth mirror. One unit is 5 cm.

#include "res://src/presentation/draw/studio.gdshaderinc"

const float RIM = 0.085;
const float RANGE = 0.24;  // the most height, 12 mm
const float SLANT = 0.68;  // how far up the screen a height is drawn
const int LOOKS = 14;

uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D heights_soft : filter_linear, repeat_disable;
uniform vec2 bed = vec2(0.56, 0.94);
uniform float corner = 0.24;
uniform float highest = 0.2;  // nothing stands higher now

uniform vec3 body = vec3(0.004);
uniform vec3 thin = vec3(0.2, 0.05, 0.01);
uniform vec3 dish = vec3(0.85);
uniform vec3 glow = vec3(1.0);
uniform float metal = 0.0;
uniform float lamp = 0.0;

float height_in(ivec2 cell) {
	vec2 code = texelFetch(heights, cell, 0).rg;
	return (floor(code.r * 255.0 + 0.5) * 256.0 + code.g * 255.0) / 65535.0 * RANGE;
}

// Height and its slopes, smooth between the points (quadratic B-spline).
vec3 surface_at(vec2 p) {
	ivec2 cells = textureSize(heights, 0);
	vec2 at = (vec2(p.x, -p.y) / bed * 0.5 + 0.5) * vec2(cells);
	vec2 cell = floor(at);
	vec2 f = at - cell;
	vec2 w[3] = {0.5 * (1.0 - f) * (1.0 - f), 0.75 - (f - 0.5) * (f - 0.5), 0.5 * f * f};
	vec2 d[3] = {f - 1.0, 1.0 - 2.0 * f, f};
	vec3 sum = vec3(0.0);
	for (int y = 0; y < 3; y++) {
		for (int x = 0; x < 3; x++) {
			float h = height_in(clamp(ivec2(cell) + ivec2(x - 1, y - 1), ivec2(0), cells - 1));
			sum += h * vec3(w[x].x * w[y].y, d[x].x * w[y].y, w[x].x * d[y].y);
		}
	}
	vec2 per_unit = vec2(cells) / (2.0 * bed);
	return vec3(sum.x, sum.y * per_unit.x, -sum.z * per_unit.y);
}

float near_height(vec2 p) {
	return texture(heights_soft, vec2(p.x, -p.y) / bed * 0.5 + 0.5).r * RANGE;
}

vec3 floor_at(vec2 p, float edge) {
	float towards = rounded(p - vec2(-0.040, 0.055), bed, corner);
	float wall = mix(0.45, 1.0, smoothstep(0.015, -0.075, towards)) * mix(0.70, 1.0, smoothstep(0.0, -0.05, edge));
	// The liquid's own shadow, long where a spike stands.
	float shadow = 0.0;
	for (int i = 1; i <= 4; i++) {
		float far = float(i) * 0.022;
		shadow = max(shadow, smoothstep(-0.004, 0.022, near_height(p + vec2(-0.50, 0.68) * far) - far * 0.62) * (1.0 - float(i) * 0.14));
	}
	float close = smoothstep(0.0, 0.03, near_height(p + vec2(-0.012, 0.016)));
	vec2 q = p - vec2(-0.15, 0.30);
	float pool = 0.42 + 0.62 * fades(dot(q, q) * 1.1);
	vec3 plain = dish * pool * wall * (1.0 - 0.62 * max(shadow, close * 0.8));
	// A lit dish glows from below: nothing throws a shadow on it.
	vec2 c = p / bed;
	vec3 lit_up = mix(dish, glow, 0.55 * fades(dot(c, c) * 1.6)) * (0.50 + 0.75 * fades(dot(c, c) * 0.9)) * (1.0 - 0.25 * close);
	return mix(plain, lit_up, lamp);
}

// Follows the eye down to the liquid. The height where it lands, below 0 if it
// reaches the dish.
float meets(vec2 p) {
	float step_down = highest / float(LOOKS);
	float high = highest;
	float over = high - near_height(p - vec2(0.0, SLANT * high));
	for (int i = 0; i < LOOKS; i++) {
		float next = high - step_down;
		float left = next - near_height(p - vec2(0.0, SLANT * next));
		if (left <= 0.0) {
			// Between the last two looks, twice closer.
			float low = next;
			for (int k = 0; k < 3; k++) {
				float mid = low + (high - low) * clamp(-left / max(over - left, 1e-5), 0.05, 0.95);
				float at_mid = mid - near_height(p - vec2(0.0, SLANT * mid));
				if (at_mid > 0.0) {
					high = mid;
					over = at_mid;
				} else {
					low = mid;
					left = at_mid;
				}
			}
			return low;
		}
		high = next;
		over = left;
	}
	return -1.0;
}

vec3 liquid_at(vec2 p, vec3 s, vec3 under) {
	vec3 n = normalize(vec3(-s.yz, 1.0));
	vec3 eye = normalize(vec3(0.0, -SLANT, 1.0));
	vec3 way = reflect(-eye, n);
	// The room is near, so even a level pool mirrors different parts of it.
	way = normalize(way + vec3(p * vec2(0.55, 0.45) + vec2(0.0, -0.34), 0.0));
	vec3 shine = room(way, 0.012);
	// A black mirror keeps the lamps and loses the dim rest.
	shine = mix(max(shine - 0.42, 0.0) * 1.9, shine, metal * 0.7);
	// Bright walls stand to the left and right; every cone gets a white edge.
	float side = smoothstep(0.46, 0.66, abs(way.x)) * smoothstep(-0.85, -0.35, way.z) * smoothstep(0.80, 0.45, way.z);
	// Black shows only a slim window there, or it would look grey.
	float slim = smoothstep(0.60, 0.68, abs(way.x)) * smoothstep(0.86, 0.76, abs(way.x)) * smoothstep(-0.62, -0.45, way.z);
	side *= mix(slim * 1.5, 1.0, metal);
	// Just above the ground it shows the dish round it.
	vec3 round_it = mix(dish * 0.75, glow * dish * 1.3, lamp);
	float low = smoothstep(-0.42, -0.12, way.z) * smoothstep(0.30, 0.05, way.z) * 0.8;
	// But deep between the spikes it mostly shows the next spike.
	float around = 0.25 * (near_height(p + vec2(0.055, 0.0)) + near_height(p - vec2(0.055, 0.0)) + near_height(p + vec2(0.0, 0.055)) + near_height(p - vec2(0.0, 0.055)));
	float open_to = clamp(1.0 - (around - s.x) * 9.0, 0.12, 1.0);
	low *= mix(0.35, 1.0, smoothstep(-0.2, 0.3, way.y));
	shine = mix(shine, round_it, low * open_to);
	shine += vec3(1.7, 1.66, 1.6) * side * (way.x < 0.0 ? 1.0 : 0.5) * mix(0.25, 1.0, open_to);
	float facing = clamp(dot(n, eye), 0.0, 1.0);
	float edge_on = pow(1.0 - facing, 3.0);
	vec3 key = normalize(vec3(-0.45 + tilt.x, 0.62 + tilt.y, 0.95));
	float spark = pow(max(dot(n, normalize(key + eye)), 0.0), 220.0);
	vec3 deep = body * (0.35 + 0.65 * max(dot(n, key), 0.0)) + shine * mix(0.22, 1.0, edge_on) + vec3(2.0) * spark;
	vec3 mirror_like = shine * mix(body, vec3(1.0), edge_on * 0.5) * 1.1 + glow * spark * 1.6;
	vec3 colour = mix(deep, mirror_like, metal) * mix(0.45, 1.0, open_to);
	// Where the film is thin the light comes through, rust brown.
	float film = smoothstep(0.024, 0.004, s.x);
	return mix(colour, under * mix(thin, vec3(1.0), 0.15) + shine * 0.05, film * 0.85);
}

vec3 rim_part(vec2 p, float edge) {
	vec2 d = abs(p) - bed + corner;
	vec2 out_of = (min(d.x, d.y) > 0.0 ? normalize(d) : (d.x > d.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0))) * sign(p);
	float across = clamp(edge / RIM, 0.0, 1.0) * 2.0 - 1.0;
	vec3 n = normalize(vec3(out_of * across * 1.25, sqrt(max(1.0 - across * across * 0.8, 0.05))));
	vec3 glaze = mix(dish, vec3(0.045, 0.047, 0.055), lamp);
	return lit(glaze * 0.9, 0.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.06, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, centre.y - place.y) / half_size;
	float edge = rounded(p, bed, corner);
	float whole = rounded(p, bed + RIM, corner + RIM);
	float cover = clamp(0.5 - whole / pixel_size, 0.0, 1.0);
	vec3 colour = vec3(0.0);
	if (cover < 1.0) {
		float under = rounded(p - vec2(0.035, -0.055), bed + RIM, corner + RIM);
		colour = backdrop(place) * (1.0 - 0.8 * (1.0 - smoothstep(-0.06, 0.10, under)));
		colour += glow * dish * lamp * 0.10 * fades(max(whole, 0.0) * 9.0);
	}
	if (cover > 0.0) {
		float inside = clamp(0.5 - edge / pixel_size, 0.0, 1.0);
		vec3 made = vec3(0.0);
		if (inside < 1.0) {
			made = rim_part(p, edge);
		}
		if (inside > 0.0) {
			vec3 bottom = floor_at(p, edge);
			if (texture(heights_soft, vec2(p.x, -p.y) / bed * 0.5 + 0.5).b > 0.0) {
				float high = meets(p);
				if (high > 0.0) {
					vec2 q = p - vec2(0.0, SLANT * high);
					vec3 s = surface_at(q);
					bottom = mix(bottom, liquid_at(q, s, bottom), smoothstep(0.001, 0.006, s.x));
				}
			}
			made = mix(made, bottom, inside);
		}
		colour = mix(colour, made * mix(1.0, mix(0.5, 0.9, lamp), dark), cover);
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
