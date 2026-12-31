// A flip lighter seen from the front, in millimetres from the middle of the line
// where the lid meets the case. Its parts stand where they do in a photograph
// (docs/lighter-plan.md). The flame lights everything near it.

#include "res://src/presentation/draw/studio.gdshaderinc"

const float MM = 40.0;
const vec2 HINGE = vec2(-19.6, 0.3);
const vec2 WHEEL = vec2(11.9, 11.9);
const vec2 CAM = vec2(-15.4, 7.1);
const vec2 WICK = vec2(-1.0, 19.0);
const vec3 STEEL = vec3(0.60, 0.59, 0.58);
const vec3 FIRE = vec3(1.0, 0.46, 0.13);
const int SPARKS = 14;

uniform vec2 looks_at = vec2(0.0);
uniform sampler2D brushing : filter_linear_mipmap, repeat_enable;
uniform float lid = 0.0;
uniform vec2 lid_way = vec2(1.0, 0.0);  // its cosine and sine
uniform float wheel = 0.0;
uniform float flame = 0.0;  // mm above the chimney
uniform vec2 lean = vec2(0.0);
uniform float flicker = 0.4;
uniform float beat = 0.0;    // where the flame is in its puffing
uniform float restless = 0.0;  // -1..1, how much taller just now
uniform float time = 0.0;
uniform float smoke = 0.0;
uniform int sparks = 0;
uniform vec4 spark_line[SPARKS];
uniform float spark_hot[SPARKS];

uniform vec3 body = vec3(0.7);
uniform float metal = 1.0;
uniform float brushed = 0.0;
uniform float rainbow = 0.0;
uniform float engraved = 0.0;

float cover_of(float edge, float px) {
	return clamp(0.5 - edge / px, 0.0, 1.0);
}

// Smooth noise along one line.
float row(float at) {
	float whole = floor(at);
	float part = at - whole;
	return mix(hash(vec2(whole, 3.0)), hash(vec2(whole + 1.0, 3.0)), part * part * (3.0 - 2.0 * part));
}

// The flame's light on a surface here that faces n.
vec3 firelight(vec2 q, vec3 n) {
	if (flame < 0.5) {
		return vec3(0.0);
	}
	vec3 to = vec3(WICK + vec2(lean.x * flame * 0.4, flame * 0.45), 5.0) - vec3(q, 0.0);
	float far = dot(to, to);
	float facing = max(dot(n, to) / sqrt(far) * 0.75 + 0.25, 0.0);
	return FIRE * facing * flame * 7.0 / (far + 60.0);
}

// The sheet metal of the case or the lid: flat, with rolled edges. `l` is the
// place in the part, `edge` how far to its outline, `way` turns it to the world.
vec3 sheet(vec2 l, vec2 out_of, float edge, mat2 way, vec2 q, float shade) {
	float roll = smoothstep(-2.4, 0.0, edge);
	vec2 bulge = out_of * roll * roll * 1.5 + vec2(l.x * 0.020, l.y * 0.016) * mix(0.5, 1.0, metal);
	vec3 tone = body;
	float soft = mix(0.42, 0.10, metal);
	if (brushed > 0.0) {
		float line = (texture(brushing, l * vec2(0.016, 0.042)).r - 0.5) * brushed;
		bulge.y += line * 0.12;
		tone *= 1.0 + line * 0.30;
		soft += 0.20 * brushed;
	}
	if (engraved > 0.0) {
		// Turned by an engine: waves round a rose in the middle of the case.
		vec2 c = l;
		float far = length(c);
		float round_at = atan(c.y, c.x);
		float frame = rounded(l, vec2(15.8, 14.6), 1.0);
		float wave = far * 2.6 + 1.5 * sin(round_at * 12.0) * smoothstep(0.0, 6.0, far);
		float inside = smoothstep(0.2, -0.2, frame) * engraved;
		vec2 along = c / max(far, 0.01);
		bulge += along * cos(wave) * 0.20 * inside;
		tone *= 1.0 - 0.45 * inside * smoothstep(0.55, 1.0, sin(wave));
		tone *= 1.0 - 0.6 * engraved * smoothstep(0.35, 0.12, abs(frame));
	}
	vec3 n = normalize(vec3(way * bulge, 1.0));
	if (rainbow > 0.0) {
		// A film thinner than light is long: its colour follows its thickness and the angle.
		float film = l.x * 0.012 + l.y * 0.020 + dot(n.xy, vec2(0.45, 0.8)) + dot(tilt, vec2(0.9, 0.7)) + 0.05 * sin(l.x * 0.31 + 1.3 * sin(l.y * 0.17));
		vec3 play = vec3(0.55, 0.42, 0.66) + vec3(0.45, 0.42, 0.34) * cos(6.2832 * (film * 0.8 + vec3(0.05, 0.55, 0.22)));
		tone = mix(tone, play * 1.35, rainbow);
	}
	vec3 colour = lit(tone, metal, n, vec3(0.0, 0.0, 1.0), vec2(0.0), soft, 0.0, shade);
	return colour + firelight(q, n) * mix(vec3(0.10), tone, metal * 0.8);
}

vec4 cam_at(vec2 q, float px) {
	float open = smoothstep(0.25, 1.5, lid);
	float at = mix(1.75, 3.22, open);
	vec2 way = vec2(cos(at), sin(at));
	vec2 off = q - CAM;
	float along = clamp(dot(off, way), 0.0, 11.0);
	float bend = sin(along * 0.5) * 0.7;
	float side = dot(off, vec2(-way.y, way.x)) - bend;
	float edge = length(vec2(dot(off, way) - along, side)) - mix(2.1, 1.35, smoothstep(0.0, 6.0, along)) - 0.45 * smoothstep(8.0, 11.0, along);
	float ear = max(rounded(turned(0.5) * (q - vec2(-14.2, 4.4)), vec2(1.9, 3.6), 1.7), -q.y + 1.0);
	float cover = cover_of(min(edge, ear), px);
	if (cover <= 0.0) {
		return vec4(0.0);
	}
	vec3 n = normalize(vec3(off * 0.05 + vec2(-way.y, way.x) * side * 0.35, 1.0));
	vec3 tone = edge < ear ? vec3(0.13, 0.125, 0.12) : STEEL;
	vec3 colour = lit(tone, 1.0, n, vec3(0.0, 0.0, 1.0), way, 0.35, 0.0, 1.0);
	float pin = length(off) - 1.25;
	colour = mix(colour, lit(STEEL * 1.2, 1.0, normalize(vec3(off * 0.7, 1.0)), vec3(0.0, 0.0, 1.0), vec2(0.0), 0.12, 0.0, 1.0), cover_of(pin, px));
	colour *= 1.0 - 0.6 * cover_of(abs(pin) - 0.12, px);
	return vec4(colour + firelight(q, n) * tone, cover);
}

vec4 wheel_at(vec2 q, float px) {
	vec2 off = q - WHEEL;
	float far = length(off);
	if (far > 8.0) {
		return vec4(0.0);
	}
	vec4 colour = vec4(0.0);
	// The brass tube that holds the flint.
	float tube = rounded(q - vec2(11.4, 5.0), vec2(2.1, 2.2), 0.4);
	if (tube < px) {
		vec3 n = normalize(vec3((q.x - 11.4) / 2.3, 0.0, 0.75));
		float ring = 0.75 + 0.25 * sin(q.y * 7.0);
		colour = vec4(lit(vec3(0.75, 0.50, 0.20) * ring, 1.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.22, 0.0, 0.8), cover_of(tube, px));
	}
	float round_at = atan(off.y, off.x);
	float teeth = sin((round_at - wheel) * 44.0);
	float edge = far - 4.3 - 0.16 * teeth;
	float cover = cover_of(edge, px);
	if (cover > 0.0) {
		float rim = smoothstep(3.2, 3.5, far);
		vec2 out_of = off / max(far, 0.01);
		vec3 n = normalize(vec3(out_of * mix(0.12, 0.9, rim) + vec2(-out_of.y, out_of.x) * teeth * 0.5 * rim, 1.0));
		vec3 tone = mix(vec3(0.17, 0.165, 0.16), vec3(0.10), rim * (0.5 - 0.5 * teeth));
		vec3 disc = lit(tone, 1.0, n, vec3(0.0, 0.0, 1.0), out_of, 0.30, 0.6 * (1.0 - rim), 1.0) + firelight(q, n) * 0.4;
		colour = mix(colour, vec4(disc, 1.0), cover);
	}
	// The steel ear that carries it, and its rivet.
	vec2 b = q - vec2(9.6, 10.6);
	float ear = min(max(rounded(b, vec2(3.2, 5.6), 0.6), dot(q - WHEEL, normalize(vec2(1.0, 0.75))) - 2.3), far - 2.4);
	ear = max(ear, dot(q - WHEEL, normalize(vec2(0.8, 1.0))) - 2.4);
	cover = cover_of(ear, px);
	if (cover > 0.0) {
		vec3 n = normalize(vec3(b * 0.03, 1.0));
		vec3 plate = lit(STEEL, 1.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.20, 0.0, 0.85) + firelight(q, n) * 0.6;
		plate *= 1.0 - 0.5 * cover_of(abs(ear + 0.2) - 0.15, px);
		colour = mix(colour, vec4(plate, 1.0), cover);
	}
	cover = cover_of(far - 1.6, px);
	if (cover > 0.0) {
		vec3 rivet = lit(STEEL * 1.3, 1.0, normalize(vec3(off * 0.5, 1.0)), vec3(0.0, 0.0, 1.0), vec2(0.0), 0.10, 0.0, 1.0);
		colour.rgb = mix(colour.rgb, rivet * (1.0 - 0.5 * smoothstep(1.25, 1.6, far)), cover);
	}
	return colour;
}

float hole_at(vec2 c) {
	// Three rows; the middle one stands between the others.
	float middle = step(abs(c.y - 0.2), 2.6);
	float line = middle > 0.5 ? 0.2 : (c.y > 0.0 ? 5.5 : -5.1);
	float x = middle > 0.5 ? abs(c.x) - 4.2 : (abs(c.x) < 3.5 ? c.x : abs(c.x) - 7.0);
	float wide = abs(c.x) > 5.6 ? 0.62 : 1.0;  // the metal turns away there
	return length(vec2(x / wide, c.y - line)) - 1.12;
}

vec4 chimney_at(vec2 q, float px) {
	vec2 c = q - vec2(-0.95, 12.2);
	float edge = rounded(c, vec2(8.85, 8.9), 0.7);
	float cover = cover_of(edge, px);
	if (cover <= 0.0) {
		return vec4(0.0);
	}
	float side = c.x / 8.85;
	float turn = side * side * side;
	vec3 n = normalize(vec3(turn * 1.3 + side * 0.10, smoothstep(8.0, 8.9, c.y) * 0.8, 1.0));
	vec3 tone = STEEL * (0.94 + 0.12 * row(q.x * 9.0));
	vec3 colour = lit(tone, 1.0, n, vec3(0.0, 0.0, 1.0), vec2(1.0, 0.0), 0.12, 0.12, 1.0);
	// Years of flame have browned its upper end.
	colour *= mix(vec3(1.0), vec3(0.80, 0.68, 0.55), smoothstep(1.0, 8.5, c.y) * 0.7);
	float lit_up = min(flame / 32.0, 1.0);
	colour += FIRE * lit_up * smoothstep(2.0, 8.9, c.y) * 0.25;
	float hole = hole_at(c);
	float through = cover_of(hole, px);
	if (through > 0.0) {
		float up = smoothstep(-8.0, 8.0, c.y);
		vec3 inside = vec3(0.012, 0.011, 0.012) + vec3(0.05) * smoothstep(0.2, -1.0, hole + (c.y - 0.2) * 0.02) * 0.3;
		inside += mix(vec3(0.10, 0.18, 0.75), FIRE * 3.2, up) * lit_up * (0.6 + 0.4 * sin(time * 23.0 + c.x));
		colour = mix(colour, inside, through);
	}
	colour *= 1.0 - 0.45 * cover_of(abs(hole - 0.10) - 0.10, px);
	return vec4(colour, cover);
}

// The flame as light added to what is behind it. rgb, and how solid it is.
vec4 flame_at(vec2 q) {
	if (flame < 0.5 || q.y > WICK.y + flame * 1.3 + 4.0) {
		return vec4(0.0);
	}
	float tall = flame * (1.0 + flicker * restless) + 3.0;
	float up_scale = clamp(1.0 + lean.y * 0.75, 0.35, 1.0);
	float t = (q.y - WICK.y) / (tall * up_scale);
	if (t < -0.05 || t > 1.1) {
		return vec4(0.0);
	}
	float middle = WICK.x + lean.x * tall * (0.25 * t + 0.75 * t * t);
	middle += flicker * t * t * (1.5 * sin(t * 5.0 - beat) + 1.5 * sin(t * 2.6 - time * 3.7) + 1.1 * sin(t * 4.1 - time * 6.1));
	float above = max(t, 0.0);
	float wide = 5.9 * pow(above + 0.02, 0.30) * pow(max(1.0 - above, 0.0), 0.62) * (1.0 + 0.4 * abs(lean.x));
	wide *= 1.0 + flicker * 0.10 * sin(t * 6.0 - beat);
	float x = abs(q.x - middle) / max(wide, 0.05);
	if (x > 1.6) {
		return vec4(0.0);
	}
	float solid = smoothstep(1.12, 0.55, x);
	float core = smoothstep(0.95, 0.0, x);
	// Blue and nearly clear where the gas first burns, glowing soot above it.
	float soot = smoothstep(0.06, 0.38, t) * smoothstep(1.02, 0.72, t);
	vec3 colour = mix(vec3(1.5, 0.36, 0.05), vec3(3.4, 1.9, 0.62), core * smoothstep(1.0, 0.45, t));
	colour = mix(colour, vec3(4.2, 3.2, 1.7), core * core * smoothstep(0.85, 0.35, t) * 0.8);
	vec3 blue = vec3(0.05, 0.13, 0.55) * smoothstep(0.45, 0.0, t) * smoothstep(-0.05, 0.03, t) * (0.35 + 0.65 * smoothstep(0.3, 0.9, x));
	return vec4(colour * solid * soot + blue * solid, solid * soot * 0.92);
}

vec3 sparks_at(vec2 q, float px) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < sparks; i++) {
		vec4 line = spark_line[i];
		vec2 along = line.zw - line.xy;
		float t = clamp(dot(q - line.xy, along) / max(dot(along, along), 0.001), 0.0, 1.0);
		float off = length(q - line.xy - along * t);
		float thin = max(0.09, px * 0.6);
		sum += (vec3(3.6, 2.3, 1.0) * smoothstep(thin * 1.8, thin * 0.4, off) + FIRE * 0.30 * fades(off * 2.6)) * (1.0 - t * 0.8) * spark_hot[i];
	}
	return sum;
}

float case_edge(vec2 q) {
	return rounded(q - vec2(0.0, -17.8), vec2(19.0, 17.8), q.y > -17.8 ? 0.5 : 1.7);
}

float lid_edge(vec2 l) {
	float crown = 0.9 * (l.x / 19.0) * (l.x / 19.0);
	return rounded(l + vec2(0.0, crown * smoothstep(0.0, 9.0, l.y)), vec2(19.0, 10.95), l.y < 0.0 ? 0.5 : 1.7);
}

void fragment() {
	vec2 q = vec2(place.x - centre.x, centre.y - place.y) / half_size * MM + looks_at;
	float px = pixel_size * MM;
	mat2 way = mat2(lid_way, vec2(-lid_way.y, lid_way.x));
	mat2 back = mat2(vec2(lid_way.x, -lid_way.y), vec2(lid_way.y, lid_way.x));
	vec2 lid_middle = vec2(19.6, 10.75);
	vec2 l = back * (q - HINGE) - lid_middle;
	float lid_far = lid_edge(l);
	float case_far = case_edge(q);
	float near = min(lid_far, case_far);
	bool seen = near > -px;  // something behind the case and the lid shows
	vec3 colour = vec3(0.0);
	if (seen) {
		colour = backdrop(place);
	}
	// Its shadow on the table, and the flame's light there.
	if (seen && (near < 11.0 || (lid > 0.3 && q.y < 32.0 && abs(q.x) < 26.0))) {
		vec2 s = q - vec2(2.6, -4.2);
		float under = min(case_edge(s), lid_edge(back * (s - HINGE) - lid_middle));
		under = min(under, lid > 0.3 ? rounded(s - vec2(1.0, 11.0), vec2(12.0, 9.5), 2.0) : under);
		colour *= 1.0 - 0.78 * (1.0 - smoothstep(-3.5, 5.0, under));
	}
	if (seen && flame > 0.5) {
		vec2 to = q - WICK - vec2(lean.x * flame * 0.4, flame * 0.45);
		float away = dot(to, to);
		if (away < 7200.0) {
			float glow = 0.085 * fades(away * 0.0011) + (away < 660.0 ? 0.16 * fades(away * 0.012) : 0.0);
			colour += FIRE * (flame / 32.0 * (1.0 + flicker * restless) * glow);
		}
	}
	float room_dims = mix(1.0, 0.45, dark);
	if (seen && lid > 0.02 && q.y > -1.0 && q.y < 23.0 && q.x > -30.0 && q.x < 19.0) {
		vec4 part = cam_at(q, px);
		colour = mix(colour, part.rgb * room_dims, part.a);
		part = wheel_at(q, px);
		colour = mix(colour, part.rgb * room_dims, part.a);
		part = chimney_at(q, px);
		colour = mix(colour, part.rgb * mix(room_dims, 1.0, min(flame / 32.0, 1.0) * 0.6), part.a);
		float plate = rounded(q - vec2(0.0, 1.2), vec2(18.2, 2.5), 1.3);
		float cover = cover_of(plate, px);
		if (cover > 0.0) {
			vec3 n = normalize(vec3(q.x * 0.008, smoothstep(1.8, 3.7, q.y) * 1.2, 1.0));
			vec3 tone = lit(STEEL, 1.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.14, 0.0, 0.9) + firelight(q, n) * 0.7;
			colour = mix(colour, tone * room_dims * mix(0.45, 1.0, smoothstep(0.0, 1.6, q.y)), cover);
		}
	}
	float cover = cover_of(case_far, px);
	if (cover > 0.0) {
		vec2 c = q - vec2(0.0, -17.85);
		vec2 over = max(vec2(abs(c.x), -c.y) - vec2(16.6, 15.4), 0.0);  // the seam is not rolled
		vec2 out_of = sign(c) * over / max(length(over), 0.001);
		vec3 tone = sheet(c, out_of, rounded(c - vec2(0.0, 5.0), vec2(19.0, 22.8), 1.7), mat2(1.0), q, 1.0);
		tone *= mix(0.35, 1.0, smoothstep(0.0, 0.35, -case_far));
		colour = mix(colour, tone * room_dims, cover);
	}
	cover = cover_of(lid_far, px);
	if (cover > 0.0) {
		vec2 over = max(vec2(abs(l.x), l.y) - vec2(16.6, 8.4), 0.0);
		vec2 out_of = sign(l) * over / max(length(over), 0.001);
		vec3 tone = sheet(l + vec2(0.0, engraved * 28.6), out_of, max(rounded(l + vec2(0.0, 5.0), vec2(19.0, 15.95), 1.7), l.y > 6.0 ? lid_far : -99.0), way, q, 1.0);
		tone *= mix(0.35, 1.0, smoothstep(0.0, 0.35, -lid_far));
		colour = mix(colour, tone * room_dims, cover);
	}
	// The hinge's barrel.
	vec2 h = q - HINGE + vec2(0.35, 0.0);
	cover = cover_of(rounded(h, vec2(0.85, 1.7), 0.6), px);
	if (cover > 0.0) {
		vec3 n = normalize(vec3(h.x * 1.1, 0.0, 0.7));
		colour = mix(colour, lit(STEEL, 1.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.2, 0.0, 0.9) * room_dims, cover);
	}
	// Only where the flame or its smoke can be.
	if (q.y > 17.0 && abs(q.x - WICK.x) < 9.0 + 1.2 * max(q.y - WICK.y, 0.0) * abs(lean.x) && (flame > 0.5 || smoke > 0.0)) {
		vec4 fire = flame_at(q);
		float shown = lid > 0.02 ? 1.0 - cover_of(lid_far, px) : 0.0;
		colour = mix(colour, fire.rgb, fire.a * shown) + fire.rgb * (1.0 - fire.a) * shown * 0.6;
		if (smoke > 0.0) {
			float t = (q.y - 17.0) / 34.0;
			float rise = 1.0 - smoke;
			float drift = q.x + 1.0 - sin(t * 6.0 - time * 3.0) * 3.0 * t;
			float wisp = fades(drift * drift / (0.6 + 7.0 * t)) * smoothstep(0.0, 0.12, t) * smoothstep(rise * 2.0 + 0.2, rise * 1.2 - 0.1, t) * smoothstep(1.2, 0.5, t);
			colour += vec3(0.10, 0.10, 0.11) * wisp * smoothstep(0.0, 0.4, smoke) * room_dims;
		}
	}
	if (sparks > 0) {
		colour += sparks_at(q, px);
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
