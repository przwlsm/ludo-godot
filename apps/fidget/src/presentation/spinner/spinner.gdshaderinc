// The whole picture: the table, the spinner's shadow and glow on it, and the
// spinner. The sharp spinner is worked out exactly (same formulas as
// SpinnerShape), so it is crisp at any size. A moving one is read from the
// baked blur, as wide as the angle it turned while the frame was shown, and lit
// here, so highlights stay still while the metal moves, as on a real one.

#include "res://src/presentation/draw/studio.gdshaderinc"

const float LOBE_AT = 0.58;
const float LOBE_RADIUS = 0.34;
const float HUB_RADIUS = 0.40;
const float NECK_BLEND = 0.16;
const float THICK = 0.12;
const float EDGE = 0.075;
const float RING_OUTER = 0.205;
const float RING_INNER = 0.128;
const float RING_HIGH = 0.045;
const float INLAY_DOME = 0.035;
const float RACE_OUTER = 0.345;
const float RACE_INNER = 0.300;
const float RACE_HIGH = 0.022;
const float SEAM = 0.018;
const float SEAM_DEEP = 0.02;
const float CAP = 0.250;
const float THIRD = 2.0943951;
const float WIDTHS[10] = {2.0, 4.0, 7.0, 11.0, 17.0, 26.0, 39.0, 58.0, 84.0, 120.0};

uniform sampler2D swept_parts : filter_linear, repeat_disable;
uniform sampler2D swept_slope : filter_linear, repeat_disable;

uniform float angle = 0.0;
uniform float cage = 0.0;   // the balls' own angle
uniform float smear = 0.0;  // degrees turned during this frame
uniform vec2 wobble = vec2(0.0);
uniform float pressed = 0.0; // a finger on the cap

uniform vec3 body = vec3(0.6);
uniform vec3 ring = vec3(0.8);
uniform vec3 glow = vec3(1.0, 0.6, 0.3);
uniform float metal = 1.0;
uniform float rough = 0.2;
uniform float brushed = 0.3;

// Slope of a half circle of height `high` over a width, at 0..1 across it.
float bump_slope(float t, float high, float wide) {
	float u = t * 2.0 - 1.0;
	return -high * 2.0 / wide * u / sqrt(max(1.0 - u * u, 0.06));
}

struct Look {
	float cover;
	float ringed;
	float glowing;
	vec2 slope;   // as a share of the normal, pointing uphill
	float steep;  // how much the slopes under one pixel differ
	float shade;
};

float outline(vec2 p, out vec2 arm, out vec2 uphill) {
	float turn = atan(p.y, p.x) - PI * 0.5;
	float nearest = PI * 0.5 + round(turn / THIRD) * THIRD;
	arm = vec2(cos(nearest), sin(nearest)) * LOBE_AT;
	vec2 from_arm = p - arm;
	float a = length(p) - HUB_RADIUS;
	float b = length(from_arm) - LOBE_RADIUS;
	float h = max(NECK_BLEND - abs(a - b), 0.0) / NECK_BLEND;
	float share = a < b ? h * 0.5 : 1.0 - h * 0.5;
	uphill = -normalize(mix(normalize(p), normalize(from_arm), share) + vec2(1e-5));
	return min(a, b) - h * h * NECK_BLEND * 0.25;
}

// The still spinner at `p` in its own frame.
Look sharp(vec2 p, float pixel) {
	Look look;
	vec2 arm;
	vec2 uphill;
	float edge = outline(p, arm, uphill);
	look.cover = clamp(0.5 - edge / pixel, 0.0, 1.0);
	look.ringed = 0.0;
	look.glowing = 0.0;
	look.steep = 0.0;
	look.shade = 1.0;
	look.slope = vec2(0.0);
	float middle = length(p);
	vec2 from_arm = p - arm;
	float far = length(from_arm);
	vec2 out_arm = from_arm / max(far, 1e-4);
	vec2 out_mid = p / max(middle, 1e-4);
	vec2 slope;
	if (middle < RACE_OUTER) {
		slope = out_mid * bump_slope(clamp((middle - RACE_INNER) / (RACE_OUTER - RACE_INNER), 0.0, 1.0), RACE_HIGH, RACE_OUTER - RACE_INNER);
		look.ringed = 1.0;
	} else {
		float u = 1.0 - clamp(-edge / EDGE, 0.0, 1.0);
		slope = uphill * THICK / EDGE * u / sqrt(max(1.0 - u * u, 0.02));
		float seam_arm = (far - RING_OUTER) / SEAM;
		float seam_race = (middle - RACE_OUTER) / SEAM;
		if (seam_arm < 1.0) {
			slope -= out_arm * bump_slope(clamp(seam_arm, 0.0, 1.0), SEAM_DEEP, SEAM);
			look.shade = 0.45 + 0.55 * abs(seam_arm * 2.0 - 1.0);
		}
		if (seam_race < 1.0) {
			slope -= out_mid * bump_slope(seam_race, SEAM_DEEP, SEAM);
			look.shade = min(look.shade, 0.45 + 0.55 * abs(seam_race * 2.0 - 1.0));
		}
		if (far < RING_OUTER) {
			slope = out_arm * bump_slope(clamp((far - RING_INNER) / (RING_OUTER - RING_INNER), 0.0, 1.0), RING_HIGH, RING_OUTER - RING_INNER);
			look.shade = 1.0;
			look.ringed = clamp((far - RING_INNER) / pixel + 0.5, 0.0, 1.0);
			look.glowing = 1.0 - look.ringed;
			slope = mix(-out_arm * INLAY_DOME * 2.0 * far / (RING_INNER * RING_INNER), slope, look.ringed);
			look.shade = mix(smoothstep(0.0, 0.025, RING_INNER - far) * 0.5 + 0.5, 1.0, look.ringed);
		}
	}
	look.slope = slope / sqrt(1.0 + dot(slope, slope));
	return look;
}

Look one_band(float across, float far, int band) {
	vec2 uv = vec2((float(band) * 122.0 + 1.0 + across * 120.0) / 1220.0, far);
	vec4 parts = texture(swept_parts, uv);
	vec4 slope = texture(swept_slope, uv);
	Look look;
	look.cover = parts.r;
	look.ringed = parts.g;
	look.glowing = parts.b;
	look.slope = slope.rg * 2.0 - 1.0;
	look.steep = max(slope.b - length(look.slope), 0.0);
	look.shade = slope.a;
	return look;
}

Look between(Look a, Look b, float t) {
	Look look;
	look.cover = mix(a.cover, b.cover, t);
	// What is seen of each part follows how much of it covers the pixel.
	float share = look.cover > 0.001 ? clamp(b.cover * t / look.cover, 0.0, 1.0) : t;
	look.ringed = mix(a.ringed, b.ringed, share);
	look.glowing = mix(a.glowing, b.glowing, share);
	look.slope = mix(a.slope, b.slope, share);
	look.steep = mix(a.steep, b.steep, share);
	look.shade = mix(a.shade, b.shade, share);
	return look;
}

Look swept(vec2 p, float far, float width) {
	float across = fract((atan(p.y, p.x) - angle) / THIRD + 3.0);
	int band = 0;
	for (int i = 1; i < 9; i++) {
		band = width >= WIDTHS[i] ? i : band;
	}
	float t = clamp((width - WIDTHS[band]) / (WIDTHS[band + 1] - WIDTHS[band]), 0.0, 1.0);
	Look look = between(one_band(across, far, band), one_band(across, far, band + 1), t);
	// Baked as outwards / along: turn it to this place.
	vec2 out_mid = p / max(far, 1e-4);
	look.slope = out_mid * look.slope.x + vec2(-out_mid.y, out_mid.x) * look.slope.y;
	return look;
}

// The balls between the races, smeared by their own turning.
vec3 bearing(vec2 p, float far, vec3 eye, float pixel) {
	const float CELL = 0.6981317;  // nine balls
	const float AT = 0.276;
	const float SIZE = 0.0215;
	float along = (fract((atan(p.y, p.x) - cage) / CELL) - 0.5) * CELL * AT;
	float up = far - AT;
	float wide = sqrt(max(SIZE * SIZE - up * up, 0.0));
	float blur = max(radians(smear) * 0.6 * AT, pixel);
	float seen = clamp((min(along + blur * 0.5, wide) - max(along - blur * 0.5, -wide)) / blur, 0.0, 1.0);
	float even = 2.0 * wide / (CELL * AT);
	seen = mix(seen, even, smoothstep(0.5, 1.0, blur / (CELL * AT)));
	float still = 1.0 - smoothstep(0.0, 0.02, blur - pixel);
	vec2 out_mid = p / far;
	vec2 lean = (out_mid * up + vec2(-out_mid.y, out_mid.x) * along * still) / SIZE;
	vec3 n = normalize(vec3(lean, sqrt(max(1.0 - dot(lean, lean), 0.05))));
	vec3 ball = room(reflect(-eye, n), 0.08) * vec3(0.86, 0.88, 0.92);
	float deep = smoothstep(0.0, 0.02, min(RACE_INNER - far, far - CAP + 0.012));
	return mix(vec3(0.012, 0.011, 0.012), ball * 0.8, seen) * mix(0.35, 1.0, deep);
}

// The cap stays still, held by the bearing's inner race.
vec3 cap(vec2 p, float far, vec3 eye, vec3 lean) {
	vec2 out_mid = p / max(far, 1e-4);
	float t = far / CAP;
	float u = clamp((t - 0.86) / 0.14, 0.0, 1.0);
	float slope = 0.20 * t * (1.0 - u) - 1.1 * u / sqrt(max(1.0 - u * u, 0.05));
	float groove = smoothstep(0.03, 0.0, abs(t - 0.80));
	slope -= groove * 0.5 * sign(t - 0.80);
	slope += (hash(vec2(floor(far * 900.0), 7.0)) - 0.5) * 0.05 * brushed * (1.0 - u);
	vec3 n = normalize(vec3(-out_mid * slope, 1.0) + lean);
	vec3 colour = lit(body, metal, n, eye, out_mid, rough * 0.8, brushed * (1.0 - u), 1.0 - groove * 0.4);
	return colour * (1.0 - 0.18 * pressed);
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, centre.y - place.y) / half_size;
	float pixel = pixel_size;
	float reach = length(p);
	vec3 colour = backdrop(place);
	float lamp = mix(0.30, 1.25, dark);
	float moving = smoothstep(0.0, 25.0, smear);

	if (reach < 1.9 && reach > CAP) {
		// Shadow on the table, falling away from the window; round once it spins.
		vec2 low = p - vec2(0.07, -0.11) - tilt * 0.12;
		float round_edge = length(low) - 0.80;
		float edge = round_edge;
		if (moving < 1.0) {
			vec2 arm;
			vec2 uphill;
			edge = mix(outline(transpose(turned(angle)) * low, arm, uphill), round_edge, moving);
		}
		float under = 1.0 - smoothstep(-0.22, 0.26, edge);
		colour *= 1.0 - under * mix(0.82, 0.62, moving);
		float out_there = max(reach - 0.35, 0.0) * 1.9;
		float halo = fades(out_there * out_there) * (1.0 - under * 0.4);
		colour += glow * halo * lamp * 0.075;
	}

	if (reach < 1.08) {
		// Leaning towards or away from the eye, seen from about 30 cm.
		float up = dot(p, wobble);
		vec2 at = p * (1.0 - up * 0.16) + wobble * up * 0.5;
		float far = length(at);
		vec3 eye = normalize(vec3(-at * 0.30, 1.0));
		vec3 lean = vec3(-wobble * 1.6, 0.0);
		vec2 out_mid = at / max(far, 1e-4);
		if (far < CAP) {
			colour = cap(at, far, eye, lean);
		} else if (far < RACE_INNER) {
			colour = bearing(at, far, eye, pixel);
			colour = mix(cap(at, CAP * 0.999, eye, lean), colour, clamp((far - CAP) / pixel, 0.0, 1.0));
		} else if (far < 1.0) {
			Look look;
			float blend = smoothstep(0.6, 2.0, smear);
			if (blend < 1.0) {
				mat2 frame = turned(angle);
				look = sharp(transpose(frame) * at, pixel);
				look.slope = frame * look.slope;
			}
			if (blend > 0.0) {
				Look fast = swept(at, far, max(smear, 2.0));
				if (blend < 1.0) {
					look = between(look, fast, blend);
				} else {
					look = fast;
				}
			}
			if (look.cover > 0.003) {
				float flat_part = sqrt(max(1.0 - dot(look.slope, look.slope), 0.04));
				vec3 n = normalize(vec3(-look.slope, flat_part) + lean);
				// Turning marks: a hair of random slope from ring to ring.
				float mark = (hash(vec2(floor(far * 700.0), 3.0)) - 0.5) * 0.06 * brushed;
				n = normalize(n + vec3(out_mid * mark, 0.0));
				float soft = rough + look.steep * 0.9;
				// Most of the toy is one part only: light just what is there.
				vec3 toy = vec3(0.0);
				float skin = 1.0 - look.ringed - look.glowing;
				if (skin > 0.004) {
					toy += skin * lit(body, metal, n, eye, out_mid, soft, brushed, look.shade);
				}
				if (look.ringed > 0.004) {
					toy += look.ringed * lit(ring, 1.0, n, eye, out_mid, 0.06 + look.steep * 0.9, 0.0, look.shade);
				}
				if (look.glowing > 0.004) {
					toy += look.glowing * (glow * (0.30 + lamp * 1.6 * look.shade) + room(reflect(-eye, n), 0.05) * 0.06);
				}
				toy *= mix(1.0, 0.62, dark);
				toy += glow * look.glowing * dark * 0.5;
				colour = mix(colour, toy, look.cover);
			}
		}
	}

	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
