// Two metal plates seen from above: the lower one with its eight magnets, the
// upper one with thumb ridges, screws and two glowing tubes. One unit here is
// 5 cm; x right, y up, z towards the eye.

#include "res://src/presentation/draw/studio.gdshaderinc"

const float CORNER = 0.085;
const float BEVEL = 0.030;
const float RIDGE = 0.046;  // from one thumb ridge to the next
const vec2 GRIP = vec2(0.205, 0.205);
const vec2 TUBE = vec2(0.115, 0.334);  // half its length, and how far from the middle
const float TUBE_SIZE = 0.021;
const vec2 SCREW = vec2(0.225, 0.385);
const vec2 FALLS = vec2(0.035, -0.055);  // where shadows go

uniform vec2 plate = vec2(0.295, 0.455);
uniform vec2 magnets = vec2(0.26, 0.20);
uniform vec2 shift = vec2(0.0);
uniform float angle = 0.0;

uniform vec3 body = vec3(0.5);
uniform vec3 middle = vec3(0.5);
uniform vec3 low = vec3(0.5);
uniform vec3 base = vec3(0.3);
uniform vec3 glow = vec3(0.3, 0.8, 0.65);
uniform float rough = 0.28;

float covers(float edge) {
	return clamp(0.5 - edge / pixel_size, 0.0, 1.0);
}

// Slope of a plate's bevelled edge.
vec2 bevel(vec2 q, float edge) {
	vec2 d = abs(q) - plate + CORNER;
	vec2 rim = min(d.x, d.y) > 0.0 ? normalize(d) : (d.x > d.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
	return rim * sign(q) * smoothstep(-BEVEL, -BEVEL * 0.75, edge) * 0.85;
}

vec3 lower_plate(vec2 p, float edge) {
	vec2 slope = bevel(p, edge);
	float shade = 1.0;
	vec3 colour = base;
	float soft = 0.42;
	// The nearest magnet: a nickel disc in a pocket a little too big for it.
	vec2 cell = vec2(p.x > 0.0 ? 0.5 : -0.5, clamp(floor(p.y / magnets.y), -2.0, 1.0) + 0.5);
	vec2 q = p - cell * magnets;
	float far = length(q);
	float disc = covers(far - 0.0585);
	float pocket = covers(far - 0.066);
	shade *= 1.0 - 0.85 * (pocket - disc);
	colour = mix(colour, vec3(0.72, 0.70, 0.66), disc);
	soft = mix(soft, 0.10, disc);
	slope = mix(slope, q * 3.0 * smoothstep(0.044, 0.058, far) * 4.0, disc);
	vec3 n = normalize(vec3(slope, 1.0));
	vec3 eye = normalize(vec3(-p * vec2(0.45, 0.70), 1.0));
	return lit(colour, 1.0, n, eye, vec2(0.0, 1.0), soft, 0.0, shade);
}

vec3 upper_plate(vec2 q, float edge, float spun) {
	vec2 slope = bevel(q, edge);
	float shade = 1.0;
	float high = clamp(q.y / plate.y * 0.5 + 0.5 + 0.05 * sin(q.x * 11.0 + q.y * 5.0), 0.0, 1.0);
	vec3 colour = mix(mix(low, middle, smoothstep(0.02, 0.48, high)), body, smoothstep(0.52, 0.98, high));
	float marks = 0.55;

	// The hollow for the thumb, with ridges across it to push against.
	float grip = rounded(q, GRIP, 0.075);
	float in_grip = smoothstep(0.004, -0.010, grip);
	if (in_grip > 0.0) {
		float wave = fract(q.y / RIDGE) - 0.5;
		// Flat-topped ridges with steep sides, as a mill leaves them.
		float side = smoothstep(0.16, 0.24, abs(wave)) * smoothstep(0.46, 0.38, abs(wave));
		slope += vec2(-q.x * 0.9, -q.y * 1.1 + sign(wave) * side * 1.15) * in_grip;
		shade *= 1.0 - in_grip * (0.62 * smoothstep(0.30, 0.44, abs(wave)) + 0.10);
	}
	float lip = smoothstep(0.012, 0.0, abs(grip));
	slope += normalize(q + 1e-4) * lip * -0.35;

	// Screws in the corners.
	vec2 s = abs(q) - SCREW;
	float far = length(s);
	if (far < 0.05) {
		float head = covers(far - 0.026);
		vec2 h = abs(s);
		float hex = max(h.x * 0.866 + h.y * 0.5, h.y) - 0.0115;
		shade *= 1.0 - 0.75 * (covers(far - 0.031) - head) - 0.88 * covers(hex);
		colour = mix(colour, vec3(0.34, 0.34, 0.36), head);
		slope = mix(slope, s * sign(q) * 14.0 * smoothstep(0.016, 0.026, far), head);
		marks *= 1.0 - head;
	}

	// The tubes that glow in the dark, in their slots.
	vec2 t = vec2(max(abs(q.x) - TUBE.x, 0.0), abs(q.y) - TUBE.y);
	float tube = length(t);
	float slot = covers(tube - TUBE_SIZE - 0.007);
	float glass = covers(tube - TUBE_SIZE);
	shade *= 1.0 - 0.8 * (slot - glass);

	float grain = hash(vec2(floor(q.y * 900.0), 3.0)) - 0.5;
	slope.y += grain * 0.035 * marks;
	vec3 n = normalize(vec3(slope, 1.0));
	float c = cos(spun);
	float sn = sin(spun);
	n.xy = vec2(n.x * c - n.y * sn, n.x * sn + n.y * c);
	vec3 eye = normalize(vec3(-(q + shift * 1.6) * vec2(0.55, 0.85), 1.0));
	vec3 light = lit(colour, 1.0, n, eye, vec2(-sn, c), rough, marks * 0.40, shade);
	light += glow * colour * fades(max(tube - TUBE_SIZE, 0.0) * 22.0) * mix(0.05, 1.5, dark) * (1.0 - glass);
	if (glass > 0.0) {
		float across = clamp(t.y / TUBE_SIZE, -1.0, 1.0);
		vec3 round_n = normalize(vec3(0.0, across * sign(q.y), sqrt(max(1.0 - across * across, 0.02))));
		vec3 inside = glow * mix(0.42, 2.6, dark) * (0.55 + 0.45 * round_n.z);
		light = mix(light, inside + room(reflect(-eye, round_n), 0.05) * 0.10, glass);
	}
	return light;
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, centre.y - place.y) / half_size;
	// The upper plate is nearer to the eye, so a leaning phone moves it more.
	vec2 q = (p - shift - tilt * 0.035) * turned(angle);
	float top = rounded(q, plate, CORNER);
	float top_cover = covers(top);
	vec3 colour = vec3(0.0);
	if (top_cover < 1.0) {
		// The same plate's shadow, close below it on the metal, farther on the table.
		vec2 near_q = (p - shift - FALLS * 0.75) * turned(angle);
		float near_shadow = 1.0 - smoothstep(-0.035, 0.040, rounded(near_q, plate, CORNER));
		float under = rounded(p, plate, CORNER);
		float under_cover = covers(under);
		if (under_cover < 1.0) {
			vec2 far_q = (p - shift - FALLS * 1.7) * turned(angle);
			float far_shadow = 1.0 - smoothstep(-0.080, 0.110, rounded(far_q, plate, CORNER));
			float base_shadow = 1.0 - smoothstep(-0.050, 0.070, rounded(p - FALLS * 0.8, plate, CORNER));
			colour = backdrop(place) * (1.0 - 0.80 * max(far_shadow * 0.85, base_shadow));
		}
		if (under_cover > 0.0) {
			vec3 metal = lower_plate(p, under) * (1.0 - 0.78 * near_shadow);
			colour = mix(colour, metal * mix(1.0, 0.55, dark), under_cover);
		}
		vec2 t = vec2(max(abs(q.x) - TUBE.x, 0.0), abs(q.y) - TUBE.y);
		colour += glow * dark * 0.07 * fades(length(t) * 7.0);
	}
	if (top_cover > 0.0) {
		colour = mix(colour, upper_plate(q, top, angle) * mix(1.0, 0.62, dark), top_cover);
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
