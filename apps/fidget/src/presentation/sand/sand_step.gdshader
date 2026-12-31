// One step of the sand. Each pixel is a point of the surface; its height (mm) is
// kept in red and green. Sand slides to a neighbour only where the slope is
// steeper than sand can stand, and what one point loses the other gets.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

const float RANGE = 6.0;  // mm up and down
const float FLOOR = -3.2;  // the bottom of the tray

uniform sampler2D before : filter_nearest, repeat_disable;
uniform sampler2D start : filter_nearest, repeat_disable;
uniform bool fresh = false;
uniform vec2 size = vec2(56.0, 94.0);  // mm
uniform float steepest = 0.67;
uniform vec4 lines[12];  // from and to (mm, y down)
uniform vec4 tools[12];  // half width, depth, ridge, 1 if just put down
uniform int count = 0;
// A rake's tooth heaps sand only this far: beyond is its neighbour's line (mm).
uniform float heaps_to = 100.0;
uniform float loose = 0.0;
uniform vec2 downhill = vec2(0.0);
uniform int hop = 1;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// -1..1, in lumps one unit wide.
float lumps(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	return 2.0 * mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y) - 1.0;
}

float height_at(ivec2 cell) {
	vec2 code = fresh ? texelFetch(start, cell, 0).rg : texelFetch(before, cell, 0).rg;
	return (floor(code.r * 255.0 + 0.5) * 256.0 + floor(code.g * 255.0 + 0.5) - 32768.0) / 32768.0 * RANGE;
}

void fragment() {
	ivec2 cells = textureSize(before, 0);
	ivec2 cell = ivec2(UV * vec2(cells));
	vec2 step_size = size / vec2(cells);
	float h = height_at(cell);
	float gain = 0.0;
	const ivec2 WAYS[4] = {ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1)};
	for (int i = 0; i < 4; i++) {
		ivec2 other = cell + WAYS[i] * hop;
		if (any(lessThan(other, ivec2(0))) || any(greaterThanEqual(other, cells))) {
			continue;
		}
		float there = height_at(other);
		vec2 way = vec2(WAYS[i] * hop) * step_size;
		float drive = there - h - dot(downhill, way);
		float holds = steepest * length(way) * (1.0 - loose);
		float flow = sign(drive) * max(abs(drive) - holds, 0.0) * 0.2;
		// Sand can only leave a place that still has some.
		float source = drive > 0.0 ? there : h;
		gain += clamp(flow, -0.12, 0.12) * clamp((source - FLOOR) * 1.5, 0.0, 1.0);
	}
	h += gain;

	// First all ridges rise, then everything that was touched is cut.
	vec2 at = (vec2(cell) + 0.5) * step_size - size * 0.5;
	float cut = RANGE;
	// Sand breaks off in crumbs, so no wall or ridge is ever quite straight.
	float crumbs = 0.0;
	float heaped = 1.0;
	bool near = false;
	for (int i = 0; i < count; i++) {
		// Beyond its ridges a line changes nothing, and most of the sand is there.
		vec2 out_of = max(max(min(lines[i].xy, lines[i].zw) - at, at - max(lines[i].xy, lines[i].zw)), 0.0);
		float wide = tools[i].x + (tools[i].y + 2.0 * tools[i].z) / steepest + 0.5;
		near = near || dot(out_of, out_of) < wide * wide;
	}
	if (near) {
		crumbs = lumps(at * 0.9) * 0.16 + lumps(at * 2.3 + 40.0) * 0.13 + (hash(vec2(cell)) - 0.5) * 0.14;
		heaped = 1.0 + 0.30 * lumps(at * 1.5 + 90.0);
	}
	for (int i = 0; near && i < count; i++) {
		vec2 along = lines[i].zw - lines[i].xy;
		vec2 from = at - lines[i].xy;
		float share = dot(from, along) / max(dot(along, along), 1e-6);
		float far = length(from - along * clamp(share, 0.0, 1.0));
		float wall = -tools[i].y + max(far + crumbs - tools[i].x, 0.0) * steepest;
		float crest = 2.0 * tools[i].z - wall;
		if (wall < tools[i].z) {
			cut = min(cut, wall);  // up to the crest, or the bow wave would stay on the wall
		}
		if (far < heaps_to && wall >= 0.0 && crest > 0.0 && (tools[i].w > 0.5 || (share >= 0.0 && dot(along, along) > 1e-4))) {
			h = max(h, min(wall, crest) * heaped);
		}
	}
	h = min(h, cut);

	float code = floor(clamp(h / RANGE * 32768.0 + 32768.0, 0.0, 65535.0) + 0.5);
	float high = floor(code / 256.0);
	COLOR = vec4(high / 255.0, (code - high * 256.0) / 255.0, 0.0, 1.0);
}
