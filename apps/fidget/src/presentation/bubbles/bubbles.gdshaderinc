// A sheet of rubber bubbles on the table. Each dome is part of a true ball. As
// it is pushed in, its middle turns inside out, bounded by a ring that runs
// outwards: the shape real rubber shells take (mirror buckling). One unit here
// is 5 cm; x right, y up, z towards the eye.

#include "res://src/presentation/draw/studio.gdshaderinc"

const int COLUMNS = 4;
const int ROWS = 6;
const float CORNER = 0.17;
const float BEVEL = 0.045;
const float NEARER = 0.1667;  // perspective of the turning sheet, seen from 30 cm
const vec2 SUN = vec2(-0.588, 0.809);  // where the window's light comes from

uniform float depths[24];   // 0 up, 1 down
uniform vec2 dents[24];     // where a finger pushes, from the dome's middle
uniform float pitch = 0.31;
uniform vec3 dome = vec3(0.124, 0.110, 0.125);  // half width, height, ball radius
uniform float ridge = 0.022;
uniform vec2 sheet = vec2(0.65, 0.96);
uniform float turn = 0.0;

uniform vec3 body = vec3(0.8, 0.4, 0.45);
uniform vec3 middle = vec3(0.9, 0.6, 0.35);
uniform vec3 low = vec3(0.4, 0.6, 0.75);
uniform vec3 glow = vec3(1.0);
uniform float clear = 0.35;
uniform float gloss = 0.35;
uniform float shines = 0.0;

vec3 rubber(vec2 at, float edge) {
	vec2 cell = clamp(floor(vec2(at.x / pitch + float(COLUMNS) * 0.5, float(ROWS) * 0.5 - at.y / pitch)), vec2(0.0), vec2(float(COLUMNS - 1), float(ROWS - 1)));
	int i = int(cell.y) * COLUMNS + int(cell.x);
	vec2 q = at - vec2(cell.x - float(COLUMNS - 1) * 0.5, float(ROWS - 1) * 0.5 - cell.y) * pitch;
	float down = depths[i];
	float far = length(q);
	float share = far / dome.x;
	vec2 out_way = q / max(far, 1e-4);

	// The rounded border of the sheet.
	vec2 slope = vec2(0.0);
	float bend = clamp(1.0 + edge / BEVEL, 0.0, 1.0);
	if (bend > 0.0) {
		vec2 d = abs(at) - sheet + CORNER;
		vec2 rim = min(d.x, d.y) > 0.0 ? normalize(d) : (d.x > d.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
		slope += rim * sign(at) * bend * bend * 1.5;
	}
	float shade = 1.0;
	float thin = 0.0;
	if (share < 1.25) {
		float ring_high = dome.y * (1.0 - clamp(down, 0.0, 1.0)) + dome.z - dome.y;
		float ring_at = sqrt(max(dome.z * dome.z - ring_high * ring_high, 0.0));
		// The dent sits under the finger until it has the whole dome.
		float loose = clamp(1.0 - ring_at / dome.x, 0.0, 1.0);
		float from_dent = length(q - dents[i] * loose * 0.8);
		float inside = down > 0.002 ? 1.0 - smoothstep(ring_at - ridge, ring_at + ridge, from_dent) : 0.0;
		inside = mix(inside, 1.0, smoothstep(0.93, 1.0, down));
		float wall = far / sqrt(max(dome.z * dome.z - far * far, dome.z * dome.z * 0.06));
		float on_dome = 1.0 - smoothstep(0.93, 1.07, share);
		slope += out_way * min(wall, 3.6) * (1.0 - 2.0 * inside) * on_dome;
		// Flat top: moulded domes are a little flatter in the middle.
		slope *= mix(0.75, 1.0, smoothstep(0.0, 0.5, share));
		float along = dot(q, SUN) / dome.x;
		float hollow_shade = 1.0 - 0.62 * smoothstep(-0.35, 0.85, along) * smoothstep(0.0, 0.35, 1.15 - share);
		hollow_shade *= mix(0.70, 1.0, smoothstep(0.0, 0.9, 1.0 - share * 0.55));
		shade = mix(1.0, hollow_shade, inside * on_dome);
		// The fold round every dome, and the shadow an upright one throws.
		shade *= 1.0 - 0.34 * smoothstep(0.90, 1.0, share) * (1.0 - smoothstep(1.02, 1.16, share));
		float cast = 1.0 - smoothstep(0.80, 1.20, length(q + SUN * dome.x * 0.16) / dome.x);
		shade *= 1.0 - 0.42 * cast * (1.0 - on_dome) * (1.0 - inside);
		thin = on_dome;
	}
	vec3 n = normalize(vec3(slope, 1.0));
	float c = cos(turn);
	float s = sin(turn);
	n = vec3(n.x * c - n.z * s, n.y, n.x * s + n.z * c);

	float high = clamp(at.y / sheet.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 colour = mix(mix(low, middle, smoothstep(0.0, 0.5, high)), body, smoothstep(0.5, 1.0, high));
	vec3 eye = vec3(0.0, 0.0, 1.0);
	vec3 sun = normalize(vec3(-0.45 + tilt.x, 0.62 + tilt.y, 0.95));
	// Light goes into rubber and comes out again a little further on: shadows
	// are soft and coloured, and thin walls glow on the side away from the light.
	float wrap = 0.30 + 0.35 * clear;
	float lit_part = clamp((dot(n, sun) + wrap) / (1.0 + wrap), 0.0, 1.0);
	vec3 deep = colour * colour * (0.55 + 0.45 * clear);
	vec3 light = colour * (0.12 + 1.22 * lit_part * lit_part) * shade + deep * 0.16 * (1.0 - shade * lit_part);
	light += deep * thin * clear * 0.55 * smoothstep(0.05, 0.85, dot(n.xy, SUN) * -1.0);
	// The skin: a satin sheen, sharper on smoother rubber.
	vec3 half_way = normalize(sun + eye);
	float shine = pow(max(dot(n, half_way), 0.0), mix(18.0, 160.0, gloss)) * mix(0.07, 0.75, gloss);
	float edge_on = pow(1.0 - clamp(n.z, 0.0, 1.0), 4.0);
	light += (vec3(1.0, 0.96, 0.90) * shine + room(reflect(-eye, n), mix(0.7, 0.12, gloss)) * (0.035 + 0.30 * edge_on)) * mix(0.35, 1.0, shade);
	light *= mix(1.0, 0.50, dark);
	return light + glow * colour * shines * dark * shade * shade * (0.10 + 0.30 * lit_part * lit_part * lit_part + 0.05 * thin);
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, centre.y - place.y) / half_size;
	float c = max(cos(turn), 0.02);
	float s = sin(turn);
	float x = p.x / (c + p.x * s * NEARER);
	vec2 at = vec2(x, p.y * (1.0 - x * s * NEARER));
	float edge = rounded(at, sheet, CORNER);
	float cover = clamp(0.5 - edge * mix(c, 1.0, step(sheet.x - 0.02, abs(at.y))) / pixel_size, 0.0, 1.0);
	// The sheet hides most of the table: only what is seen is worked out.
	vec3 colour = vec3(0.0);
	if (cover < 1.0) {
		float lifted = abs(s);
		vec2 low_at = p - vec2(0.035, -0.055) * (1.0 + 2.5 * lifted) - tilt * 0.05;
		float under = rounded(low_at, vec2(sheet.x * mix(1.0, c, 0.8), sheet.y), CORNER * mix(0.4, 1.0, c));
		float soft = 0.07 + 0.16 * lifted;
		colour = backdrop(place) * (1.0 - mix(0.80, 0.50, lifted) * (1.0 - smoothstep(-soft, soft * 1.3, under)));
		colour += glow * shines * dark * 0.035 * fades(max(under, 0.0) * 5.0);
	}
	if (cover > 0.0) {
		colour = mix(colour, rubber(at, edge), cover);
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
