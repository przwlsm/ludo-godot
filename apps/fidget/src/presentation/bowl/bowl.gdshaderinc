// A singing bowl on its cushion, seen from above, with water in it. When it
// sings, its rim bends into a turning ellipse and the water next to the four
// strongest places ripples, as in the photographs of Terwagne and Bush. One
// unit is the bowl's radius.

#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/tray.gdshaderinc"

const float LIP = 0.075;      // how thick the rim is
const float WATER = 0.80;     // where the water meets the wall
const float CUSHION = 1.30;
const float STICK = 0.215;    // the mallet's radius

uniform sampler2D hammered : filter_linear_mipmap, repeat_enable;
uniform float sings = 0.0;
uniform float rings = 0.0;
uniform float points = 0.0;
uniform float ripple = 0.062;
uniform float time = 0.0;
uniform vec3 mallet = vec3(1.0, 0.0, 0.0);  // which way it is, and how much it shows

uniform vec3 body = vec3(0.7, 0.35, 0.1);
uniform vec3 worn = vec3(0.2, 0.07, 0.02);
uniform vec3 glow = vec3(1.0, 0.7, 0.35);
uniform vec3 cloth = vec3(0.25, 0.01, 0.02);
uniform float clear = 0.0;

// Beaten metal, or frosted crystal. `out_of` points away from the middle and
// `wall` says how far the surface leans that way.
vec3 metal_at(vec2 along, vec2 out_of, float wall, float polish, float shade) {
	vec3 dents = texture(hammered, along).rgb;
	vec2 lean = (dents.rg - 0.5) * mix(0.75, 0.12, max(polish, clear));
	vec2 across = vec2(-out_of.y, out_of.x);
	vec3 n = normalize(vec3(out_of * (wall + lean.x) + across * lean.y, 1.0));
	vec3 tone = mix(body, worn, (1.0 - polish) * (0.35 + 0.65 * dents.b));
	vec3 beaten = lit(tone, 1.0, n, vec3(0.0, 0.0, 1.0), across, mix(0.22, 0.05, polish), 0.35 * (1.0 - polish), shade);
	vec3 frosted = lit(tone, 0.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.30, 0.0, mix(shade, 1.0, 0.45)) + body * 0.10;
	return mix(beaten, frosted, clear);
}

vec3 cushion_at(vec2 p, float far) {
	float across = clamp((far - 0.86) / (CUSHION - 0.86), 0.0, 1.0);
	vec2 out_of = p / max(far, 0.001);
	float round_at = atan(p.y, p.x);
	// Eight buttoned folds, and silk that shines along its threads.
	float fold = abs(sin(round_at * 8.0));
	float bulge = (across - 0.45) * 2.0;
	float puff = smoothstep(0.0, 0.35, fold);
	vec3 n = normalize(vec3(out_of * bulge * 1.1 + vec2(-out_of.y, out_of.x) * (1.0 - puff) * sign(sin(round_at * 16.0)) * 0.6, 0.9));
	float weave = 0.88 + 0.12 * sin(far * 420.0) * sin(round_at * 380.0);
	vec3 key = normalize(vec3(-0.45 + tilt.x, 0.62 + tilt.y, 0.95));
	float facing = clamp(dot(n, key) * 0.7 + 0.3, 0.0, 1.0);
	float sheen = pow(1.0 - abs(dot(normalize(vec3(out_of, 0.4)), normalize(key + vec3(0.0, 0.0, 1.0)))), 3.0);
	vec3 colour = cloth * (0.10 + 1.05 * facing * facing) * weave * mix(0.55, 1.0, puff) + cloth * sheen * 0.35 + vec3(0.02) * sheen;
	// The bowl's shadow, and gold cord round the edge.
	float under = length(p - vec2(0.055, -0.080));
	colour *= mix(0.22, 1.0, smoothstep(0.96, 1.16, under));
	float cord = abs(far - CUSHION + 0.022);
	if (cord < 0.022) {
		float twist = sin(round_at * 90.0 + (far - CUSHION) * 90.0);
		vec3 gold_n = normalize(vec3(out_of * (far - CUSHION + 0.022) / 0.022 * 0.9 + twist * 0.25, 0.7));
		colour = lit(vec3(0.75, 0.48, 0.16) * (0.75 + 0.25 * twist), 1.0, gold_n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.25, 0.0, 0.9);
	}
	return colour;
}

// What lies under the water: beaten metal with a lotus cut into it.
vec3 bottom_at(vec2 p) {
	float far = length(p);
	vec2 out_of = p / max(far, 0.001);
	float shade = mix(0.55, 0.85, smoothstep(WATER, 0.25, far)) * mix(0.55, 1.0, smoothstep(-0.55, 0.45, dot(out_of, vec2(0.588, -0.809)) * far + 0.1));
	vec3 colour = metal_at(p * 0.62, out_of, -far * 0.42, 0.25, shade);
	float round_at = atan(p.y, p.x);
	float petal = 0.20 + 0.15 * abs(cos(round_at * 4.0));
	float inner = 0.11 + 0.07 * abs(sin(round_at * 4.0));
	float cut = min(min(abs(far - petal), abs(far - inner)), min(abs(far - 0.42), abs(far - 0.455)));
	float line = 1.0 - smoothstep(0.004, 0.010 + pixel_size, cut);
	return mix(colour, worn * 0.25, line * mix(0.75, 0.25, clear));
}

// Slope of the water. Ripples run in from the wall where the rim swings most; a
// strong note breaks them up into a net of standing waves twice as slow.
vec2 water_slope(vec2 p, float far, vec2 out_of) {
	float from_wall = WATER - far;
	float turn = 2.0 * (atan(p.y, p.x) - points);
	float strong = cos(turn) * cos(turn);
	float near = fades(from_wall * mix(5.5, 2.2, clamp(sings, 0.0, 1.0)));
	float k = 6.2832 / ripple;
	float swell = sings * (0.25 + 0.75 * strong) + rings * 0.35;
	vec2 slope = -out_of * cos(from_wall * k - time * 9.0) * near * swell * 0.34;
	float net = smoothstep(0.45, 0.95, sings) * strong * fades(from_wall * 3.4);
	if (net > 0.01) {
		float half_k = k * 0.63;
		vec2 across = vec2(-out_of.y, out_of.x);
		float a = from_wall * half_k;
		float b = atan(p.y, p.x) * floor(WATER * half_k);
		slope += (out_of * cos(a) * cos(b) + across * sin(a) * sin(b)) * net * 0.34 * cos(time * 7.0);
	}
	slope += vec2(soft_noise(p * 3.0 + time * 0.12) - 0.5, soft_noise(p * 3.0 + 9.0 - time * 0.10) - 0.5) * 0.05;
	return slope;
}

vec3 water_at(vec2 p, float far) {
	vec2 out_of = p / max(far, 0.001);
	vec2 slope = water_slope(p, far, out_of);
	// It climbs the wall a little.
	slope += out_of * 0.9 * smoothstep(0.035, 0.0, WATER - far);
	vec3 n = normalize(vec3(-slope, 1.0));
	vec3 under = bottom_at(p * 0.97 - slope * 0.075);
	// Ripples gather the light on the bottom.
	under *= 1.0 + clamp((slope.x - slope.y) * 1.3, -0.45, 0.8);
	vec3 way = reflect(vec3(0.0, 0.0, -1.0), n);
	vec3 shine = room(way + vec3(p * 0.30, 0.0), 0.015);
	float mirrors = 0.055 + 0.6 * pow(1.0 - n.z, 2.0);
	vec3 key = normalize(vec3(-0.45 + tilt.x, 0.62 + tilt.y, 0.95));
	float spark = pow(max(dot(n, normalize(key + vec3(0.0, 0.0, 1.0))), 0.0), 260.0);
	return under * vec3(0.86, 0.93, 0.95) + shine * mirrors + vec3(1.2) * spark;
}

vec3 bowl_at(vec2 p, float far) {
	vec2 out_of = p / max(far, 0.001);
	float round_at = atan(p.y, p.x) / 6.2832;
	if (far > 1.0 - LIP) {  // the rim, polished by many hands
		float across = (far - 1.0 + LIP * 0.5) / (LIP * 0.5);
		return metal_at(vec2(round_at * 9.0, far * 2.0), out_of, across * abs(across) * 1.5 + across * 0.25, 0.85, 1.0);
	}
	if (far > WATER) {  // the inner wall goes down to the water
		float down = (1.0 - LIP - far) / (1.0 - LIP - WATER);
		float sun_side = dot(out_of, vec2(-0.588, 0.809));
		float shade = mix(1.0, mix(0.85, 0.30, smoothstep(-0.2, 0.9, sun_side)), smoothstep(0.0, 0.6, down));
		return metal_at(vec2(round_at * 7.0, far * 1.4), out_of, -1.25, 0.30, shade);
	}
	return water_at(p, far);
}

// The mallet stands against the rim, seen from its upper end.
vec4 mallet_at(vec2 p) {
	vec2 foot = mallet.xy * (1.0 + STICK * 0.80);
	vec2 top = foot + mallet.xy * 0.03 + vec2(0.0, 0.10);
	vec2 along = top - foot;
	float t = clamp(dot(p - foot, along) / dot(along, along), 0.0, 1.0);
	vec2 off = p - foot - along * t;
	float side = length(off) - STICK;
	vec2 q = p - top;
	float cap = length(q) - STICK;
	float cover = clamp(0.5 - min(side, cap) / pixel_size, 0.0, 1.0);
	if (cover <= 0.0) {
		return vec4(0.0);
	}
	vec3 colour;
	if (cap < 0.0) {
		// Turned wood inside a sleeve of suede.
		float far = length(q);
		float sleeve = smoothstep(STICK * 0.74, STICK * 0.78, far);
		float year = 0.5 + 0.5 * sin(far * 210.0 + soft_noise(q * 24.0) * 5.0);
		vec3 wood = mix(vec3(0.42, 0.21, 0.085), vec3(0.22, 0.095, 0.035), year * 0.7);
		vec3 suede = vec3(0.30, 0.17, 0.10) * (0.75 + 0.5 * hash(floor(p * 150.0)));
		vec3 n = normalize(vec3(q / STICK * mix(0.25, 1.1, sleeve), 1.0));
		colour = lit(mix(wood, suede, sleeve), 0.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), mix(0.25, 0.8, sleeve), 0.0, 1.0 - 0.35 * smoothstep(0.02, 0.0, abs(far - STICK * 0.76)));
	} else {
		vec3 n = normalize(vec3(off / STICK, 0.35));
		colour = lit(vec3(0.26, 0.145, 0.085), 0.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.8, 0.0, 0.7);
	}
	return vec4(colour, cover * mallet.z);
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, centre.y - place.y) / half_size;
	float far = length(p);
	// The rim swings too fast to be seen: it only looks a little wider and softer.
	float turn = 2.0 * (atan(p.y, p.x) - points);
	float blur = abs(cos(turn)) * min(sings, 1.0) * 0.012;
	vec3 colour = vec3(0.0);
	float cloth_edge = clamp(0.5 - (far - CUSHION) / pixel_size, 0.0, 1.0);
	float bowl_edge = clamp(0.5 - (far - 1.0) / (pixel_size + 2.0 * blur), 0.0, 1.0);
	if (cloth_edge < 1.0) {
		float under = length(p - vec2(0.06, -0.09)) - CUSHION;
		colour = backdrop(place) * (1.0 - 0.8 * (1.0 - smoothstep(-0.08, 0.12, under)));
	}
	if (cloth_edge > 0.0 && bowl_edge < 1.0) {
		colour = mix(colour, cushion_at(p, far) * mix(1.0, 0.45, dark), cloth_edge);
	}
	if (bowl_edge > 0.0) {
		colour = mix(colour, bowl_at(p, min(far, 0.9999)) * mix(1.0, 0.45, dark), bowl_edge);
	}
	if (mallet.z > 0.0) {
		vec2 cast = p - mallet.xy * (1.0 + STICK * 0.8) - vec2(0.09, -0.10);
		colour *= 1.0 - 0.55 * mallet.z * (1.0 - smoothstep(STICK * 0.7, STICK * 1.5, length(cast)));
		vec4 stick = mallet_at(p);
		colour = mix(colour, stick.rgb * mix(1.0, 0.45, dark), stick.a);
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
