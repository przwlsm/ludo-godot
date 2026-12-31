// A combination lock from the front, in millimetres from the middle of its
// dial, with a paper tag that tells its numbers. Sizes in docs/lock-plan.md.

#include "res://src/presentation/draw/studio.gdshaderinc"

const float MM = 30.0;
const float BODY = 24.0;
const float DIAL = 18.5;
const float KNOB = 8.6;
const float LEG = 14.0;   // each leg of the shackle, from the middle
const float THICK = 3.5;  // half the shackle's thickness
const float ARC = 32.5;   // where its round part begins
const vec2 TAG = vec2(0.5, -35.5);
const float TAG_TURN = 0.07;

uniform sampler2D dial_ink : filter_linear_mipmap, repeat_disable;
uniform sampler2D digits : filter_linear_mipmap, repeat_disable;
uniform vec2 looks_at = vec2(0.0);
uniform float dial = 0.0;
uniform float out_by = 0.0;
uniform ivec3 code = ivec3(12, 28, 7);
uniform vec3 found = vec3(0.0);

uniform vec3 body_colour = vec3(0.65);
uniform vec3 dial_colour = vec3(0.004);
uniform vec3 ink_colour = vec3(0.9);
uniform vec3 pointer_colour = vec3(0.6, 0.02, 0.02);

float cover_of(float edge, float px) {
	return clamp(0.5 - edge / px, 0.0, 1.0);
}

// How far off the shackle's middle line, to the right or outwards: x. How far
// to its outline: y.
vec2 shackle_at(vec2 q) {
	vec2 s = q - vec2(0.0, out_by);
	float side;
	if (s.y > ARC) {
		side = length(s - vec2(0.0, ARC)) - LEG;
	} else {
		side = abs(s.x) - LEG;
		// The free leg ends; the other goes deep into the body.
		float ends = s.x > 0.0 ? 11.0 - s.y : -99.0;
		return vec2(side, max(abs(side) - THICK, ends));
	}
	return vec2(side, abs(side) - THICK);
}

vec3 shackle_colour(vec2 q, vec2 found_at) {
	vec2 s = q - vec2(0.0, out_by);
	vec2 out_of = s.y > ARC ? normalize(s - vec2(0.0, ARC)) : vec2(sign(s.x), 0.0);
	float across = found_at.x / THICK;
	vec3 n = normalize(vec3(out_of * across * 0.98, sqrt(max(1.0 - across * across * 0.96, 0.02))));
	float shade = mix(0.35, 1.0, smoothstep(17.0, 25.0, length(q)));
	float worn = 0.94 + 0.10 * hash(floor(vec2(s.x * 3.0, s.y * 0.6)));
	vec3 colour = lit(vec3(0.66, 0.65, 0.64) * worn, 1.0, n, vec3(0.0, 0.0, 1.0), out_of, 0.10, 0.0, shade);
	// The notch the bolt goes into, on the free leg.
	if (s.x > 0.0 && s.y < 17.0) {
		float notch = length(vec2(s.x - LEG + THICK + 0.6, (s.y - 14.2) * 0.9)) - 2.0;
		colour *= mix(0.12, 1.0, smoothstep(-0.25, 0.25, notch));
	}
	return colour;
}

float glyph(vec2 at, int which) {
	// `at` in the glyph's square, 0..1, y up.
	if (at.x < 0.04 || at.x > 0.96 || at.y < 0.0 || at.y > 1.0) {
		return 0.0;
	}
	return textureLod(digits, vec2((float(which) + at.x) / 12.0, 1.0 - at.y), max(log2(pixel_size * MM * 64.0 / 4.6), 0.0)).r;
}

// One number of the tag with its arrow.
float number_at(vec2 at, int number, int arrow) {
	float ink = glyph((at - vec2(-5.1, -1.7)) / 3.4, arrow);
	int tens = number / 10;
	float left = tens > 0 ? -2.0 : -0.9;
	if (tens > 0) {
		ink = max(ink, glyph((at - vec2(left, -2.3)) / 4.6, tens));
		left += 2.65;
	}
	return max(ink, glyph((at - vec2(left, -2.3)) / 4.6, number - tens * 10));
}

vec4 tag_at(vec2 q, float px) {
	vec2 t = turned(TAG_TURN) * (q - TAG);
	float edge = rounded(t, vec2(20.0, 4.3), 1.2);
	float hole = length(t - vec2(-17.6, 0.0)) - 0.85;
	float cover = cover_of(max(edge, -hole), px);
	if (cover <= 0.0) {
		return vec4(0.0);
	}
	float fibre = hash(floor(t * 5.0)) * 0.05 + hash(floor(t * vec2(1.2, 9.0))) * 0.05;
	vec3 colour = vec3(0.70, 0.60, 0.44) * (0.90 + fibre);
	colour *= mix(0.80, 1.0, smoothstep(0.0, 1.0, -edge));
	// A brass eyelet round the hole.
	if (hole < 0.75) {
		float ring = (hole - 0.37) / 0.38;
		vec3 n = normalize(vec3(normalize(t - vec2(-17.6, 0.0)) * ring, 0.8));
		colour = mix(colour, lit(vec3(0.75, 0.50, 0.2), 1.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.2, 0.0, 1.0), cover_of(hole - 0.75, px));
	}
	int which = t.x < -4.4 ? 0 : (t.x < 7.4 ? 1 : 2);
	vec2 at = t - vec2(-9.6 + 11.8 * float(which), 0.0);
	float ink = number_at(at, code[which], which == 1 ? 11 : 10);
	float good = found[which];
	colour = mix(colour, mix(vec3(0.035, 0.03, 0.04), vec3(0.01, 0.16, 0.05), good), ink * 0.94);
	// A number that is right gets underlined, as by a pencil.
	float line = max(abs(at.y + 2.9 + 0.12 * sin(at.x * 1.7)) - 0.16, abs(at.x + 0.2) - 4.4 * good);
	colour = mix(colour, vec3(0.02, 0.22, 0.07), cover_of(line, px) * step(0.02, good) * 0.9);
	vec3 key = vec3(0.92 + tilt.x * 0.2 + t.y * 0.012);
	return vec4(colour * key * 0.75, cover);
}

vec3 body_at(vec2 q, float far, float px) {
	vec2 out_of = q / max(far, 0.001);
	vec3 up = vec3(0.0, 0.0, 1.0);
	if (far > DIAL + 0.45) {
		// Pressed steel: it curves down to its edge and into the dial's seat.
		float across = (far - 20.6) / (BODY - 20.6);
		float lean = across > 0.0 ? across * across * 1.9 + across * 0.5 : (far - 20.6) * 0.45;
		vec3 n = normalize(vec3(out_of * lean, 1.0));
		float fine = 0.97 + 0.05 * hash(vec2(floor(far * 9.0), 1.0));
		vec3 colour = lit(body_colour * fine, 1.0, n, up, vec2(0.0), 0.03, 0.0, 1.0);
		// The pointer, painted into a small dent.
		vec2 p = q - vec2(0.0, DIAL + 0.75);
		float point = max(p.y - 2.2, max(-p.y, abs(p.x) - p.y * 0.62));
		colour = mix(colour, pointer_colour * (0.55 + 0.6 * smoothstep(0.0, 2.2, p.y)) + 0.02, cover_of(point, px));
		return colour * mix(0.06, 1.0, smoothstep(0.40, 0.95, far - DIAL));
	}
	float gap = cover_of(DIAL - far + px * 0.5, px);  // the dark ring round the dial
	mat2 back = turned(-dial);
	vec2 d = back * q;
	if (far > KNOB + 1.1) {
		float edge = smoothstep(DIAL - 0.8, DIAL, far);
		vec3 n = normalize(vec3(out_of * (edge * 0.9 - 0.10 * (1.0 - edge)), 1.0));
		float grooves = 0.92 + 0.12 * hash(vec2(floor(far * 11.0), 7.0));
		float ink = texture(dial_ink, vec2(d.x, -d.y) / DIAL * 0.5 + 0.5).r;
		vec3 tone = mix(dial_colour * grooves, ink_colour * 0.85, ink);
		// Turned grooves catch the window in a fan.
		vec3 colour = lit(tone, 0.0, n, up, out_of, 0.22, 0.65 * (1.0 - ink), 1.0);
		vec2 s = q - vec2(1.6, -2.3);  // the knob's shadow
		return mix(colour * mix(0.35, 1.0, smoothstep(KNOB - 0.8, KNOB + 3.4, length(s))), vec3(0.004), gap);
	}
	float round_at = atan(d.y, d.x);
	float grip = sin(round_at * 48.0);
	if (far > KNOB - 0.9 + grip * 0.12) {
		float down = clamp((far - KNOB + 0.9) / 2.0, 0.0, 1.0);
		vec3 n = normalize(vec3(out_of * (0.7 + down) + vec2(-out_of.y, out_of.x) * grip * 0.6, 0.8));
		return lit(dial_colour * 1.1 + 0.006, 0.0, n, up, vec2(0.0), 0.22, 0.0, mix(1.0, 0.5, down));
	}
	// A shallow cap with a turned shine and a fine ring.
	float dish = far / KNOB;
	vec3 n = normalize(vec3(out_of * (smoothstep(0.80, 0.90, dish) * 0.55 - dish * 0.10), 1.0));
	vec3 colour = lit(dial_colour * 1.05 + 0.004, 0.0, n, up, out_of, 0.12, 0.35, 1.0);
	float star = abs(length(d) - 5.4) - 0.11;
	float dot_at = length(d - vec2(0.0, 5.4)) - 0.6;  // turns with the dial, so its turning shows
	return mix(colour, ink_colour * 0.7, max(cover_of(star, px) * 0.55, cover_of(dot_at, px)));
}

void fragment() {
	vec2 q = vec2(place.x - centre.x, centre.y - place.y) / half_size * MM + looks_at;
	float px = pixel_size * MM;
	float far = length(q);
	float room_dims = mix(1.0, 0.45, dark);
	vec3 colour = vec3(0.0);
	if (far > BODY - px) {
		colour = backdrop(place);
		// Shadows on the table.
		vec2 s = q - vec2(2.4, -3.6);
		float under = min(length(s) - BODY, s.y > 0.0 ? shackle_at(s).y : 99.0);
		under = min(under, rounded(turned(TAG_TURN) * (q - vec2(0.5, -0.7) - TAG), vec2(20.0, 4.3), 1.2) + 2.2);
		colour *= 1.0 - 0.80 * (1.0 - smoothstep(-2.5, 4.0, under));
	}
	if (q.y > 0.0) {
		vec2 shackle = shackle_at(q);
		float cover = cover_of(shackle.y, px);
		if (cover > 0.0) {
			colour = mix(colour, shackle_colour(q, shackle) * room_dims, cover);
		}
	} else if (q.y < -20.0) {
		vec4 tag = tag_at(q, px);
		colour = mix(colour, tag.rgb * room_dims, tag.a);
		// The string from the tag to the lock.
		float t = clamp((q.y + 34.2) / 16.0, 0.0, 1.0);
		float string_at = abs(q.x - (-17.1 + 3.2 * t + 1.6 * sin(t * 3.1416))) - 0.24;
		float cover = cover_of(max(string_at, -34.2 - q.y), px);
		colour = mix(colour, vec3(0.42, 0.33, 0.22) * (0.7 + 0.3 * sin(q.y * 9.0 + q.x * 6.0)) * room_dims, cover);
	}
	float cover = cover_of(far - BODY, px);
	if (cover > 0.0) {
		colour = mix(colour, body_at(q, far, px) * room_dims, cover);
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
