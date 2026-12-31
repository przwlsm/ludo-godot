// The dark studio every toy lives in: the table, the lights round it, and how
// metal and other surfaces answer them. All colours here are real light; only
// finished() turns them into screen colours.

uniform vec2 area = vec2(720.0, 1280.0);  // this rectangle's size
uniform vec2 centre = vec2(360.0, 640.0);
uniform float half_size = 340.0;
uniform float pixel_size = 0.0035;  // a real pixel of the screen, as a share of half_size
uniform vec2 tilt = vec2(0.0);
uniform float dark = 0.0;    // how dark the room is, 0..1
// Above 0 the toy lies in a well of the collector's case with corners this round.
uniform float well = 0.0;

varying vec2 place;

#ifndef OWN_VERTEX
void vertex() {
	place = VERTEX;
}
#endif

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// exp(-x), near enough for soft glows and much cheaper: most of the screen is
// plain table, so what each of its pixels costs decides how smoothly toys move.
float fades(float x) {
	float k = max(1.0 - x * 0.125, 0.0);
	k *= k;
	k *= k;
	return k * k;
}

mat2 turned(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

float softbox(vec2 q, vec2 at, vec2 size, float soft) {
	vec2 inside = 1.0 - smoothstep(vec2(-soft), vec2(soft), abs(q - at) - size);
	return inside.x * inside.y;
}

// The studio round the toy: a wide warm window, a cool strip, a low rim light.
// `d` is where a reflection looks; tilting the phone slides the room past.
vec3 room(vec3 d, float soft) {
	vec2 q = d.xy / (1.0 + max(d.z, -0.6)) + tilt;
	float s = 0.05 + soft * 0.75;
	float spread = 1.0 / (1.0 + soft * 1.2);
	vec3 light = mix(vec3(0.030, 0.027, 0.030), vec3(0.62, 0.60, 0.62), smoothstep(-0.55, 0.75, q.y - q.x * 0.35));
	light += vec3(2.6, 2.35, 2.05) * spread * softbox(q, vec2(-0.26, 0.34), vec2(0.24, 0.13), s);
	light += vec3(0.75, 0.95, 1.25) * spread * softbox(q, vec2(0.50, -0.05), vec2(0.06, 0.42), s);
	light += vec3(0.70, 0.50, 0.36) * spread * softbox(q, vec2(-0.12, -0.74), vec2(0.42, 0.05), s);
	return light;
}

// Fine turning marks spread a reflection across them, towards and away from
// `across`: that draws the bright fans seen on turned metal.
vec3 mirror(vec3 n, vec3 eye, vec2 across, float soft, float marks) {
	if (marks < 0.01) {
		return room(reflect(-eye, n), soft);
	}
	vec3 step_out = vec3(across * marks * 0.65, 0.0);
	return 0.5 * (room(reflect(-eye, normalize(n + step_out)), soft + marks * 0.38)
			+ room(reflect(-eye, normalize(n - step_out)), soft + marks * 0.38));
}

// A surface with what it mirrors already looked up.
vec3 surface(vec3 colour, float is_metal, vec3 n, vec3 eye, vec3 shine, float shade) {
	float edge = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 5.0);
	vec3 key = normalize(vec3(-0.45 + tilt.x, 0.62 + tilt.y, 0.95));
	float facing = clamp(dot(n, key) * 0.75 + 0.25, 0.0, 1.0);
	vec3 matte = colour * (0.16 + 0.95 * facing * facing) * shade;
	vec3 plain = matte + shine * (0.04 + 0.6 * edge) * mix(1.0, shade, 0.7);
	vec3 metallic = shine * mix(colour, vec3(1.0), edge) * mix(0.35, 1.0, shade);
	return mix(plain, metallic, is_metal);
}

vec3 lit(vec3 colour, float is_metal, vec3 n, vec3 eye, vec2 across, float soft, float marks, float shade) {
	return surface(colour, is_metal, n, eye, mirror(n, eye, across, soft, marks), shade);
}

float rounded(vec2 p, vec2 half_box, float corner) {
	vec2 d = abs(p) - half_box + corner;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - corner;
}

vec3 table(vec2 screen) {
	vec2 q = screen - vec2(0.38, 0.30);
	float pool = fades(dot(q, q) * 2.6);
	vec3 colour = mix(vec3(0.0075, 0.0072, 0.0095), vec3(0.036, 0.030, 0.028), pool);
	return colour * mix(1.0, 0.45, dark);
}

// A soft-lined hollow: its upper left wall throws a shadow in, the lower right
// edge catches the light.
vec3 hollow(vec2 at, float edge, float edge_towards_light, float deep, vec3 lining) {
	float nap = (hash(floor(at * 2.0)) - 0.5) * 0.10;
	vec3 colour = lining * (1.0 + nap);
	colour *= mix(0.30, 1.0, smoothstep(0.0, deep, -edge_towards_light));
	colour *= mix(0.75, 1.0, smoothstep(0.0, deep * 0.4, -edge));
	return colour * mix(1.0, 0.6, dark);
}

vec3 backdrop(vec2 at) {
	if (well <= 0.0) {
		return table(at / area);
	}
	vec2 q = at - area * 0.5;
	float edge = rounded(q, area * 0.5 - 1.0, well);
	float towards = rounded(q - vec2(5.0, 8.0), area * 0.5 - 1.0, well);
	vec3 lining = mix(vec3(0.020, 0.0185, 0.021), vec3(0.036, 0.032, 0.033), at.y / area.y);
	vec3 colour = hollow(at, edge, towards, 16.0, lining);
	float lip = smoothstep(-1.6, -0.4, edge) * smoothstep(0.2, 1.0, at.y / area.y);
	return colour + vec3(0.10, 0.09, 0.085) * lip;
}

// Light to screen, with a trace of grain so dark tones never show steps.
vec4 finished(vec3 colour, vec2 at, vec2 grain, float alpha) {
	colour = colour * (1.0 + colour * 0.12) / (1.0 + colour * 0.55);
	// The power 1/2.2, within a quarter of a step in the dark tones.
	colour = max(colour, vec3(0.0));
	vec3 root = sqrt(colour);
	colour = root * 1.0179 + sqrt(root) * 0.0684 - colour * 0.0852;
	if (well > 0.0) {
		alpha *= clamp(0.5 - rounded(at - area * 0.5, area * 0.5 - 1.0, well) / (pixel_size * half_size), 0.0, 1.0);
	}
	return vec4(colour + (fract(52.9829189 * fract(dot(grain, vec2(0.06711056, 0.00583715)))) - 0.5) / 160.0, alpha);
}
