// A wooden tray of sand under a low light. The surface itself comes from
// sand_field.gd; here it gets its grains, colour and tray. One unit is 5 cm.

#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/tray.gdshaderinc"

const float RIM = 0.105;
const float CORNER = 0.035;
const float TILE = 0.52;  // 26 mm of grains, then they repeat

uniform sampler2D surface_of_sand : filter_linear, repeat_disable;
uniform sampler2D grains : filter_linear_mipmap, repeat_enable;
uniform vec2 bed = vec2(0.56, 0.94);

uniform vec3 body = vec3(0.8);
uniform vec3 dark_grain = vec3(0.4);
uniform vec3 glow = vec3(1.0);
uniform vec3 wood = vec3(0.2, 0.08, 0.03);

vec3 sand_at(vec2 p, float edge) {
	vec3 seen = texture(surface_of_sand, vec2(p.x, -p.y) / bed * 0.5 + 0.5).rgb;
	vec2 slope = (seen.rg - 0.5) * 2.5;
	// Even smoothed sand is never quite level.
	slope += (vec2(soft_noise(p * 5.0), soft_noise(p * 5.0 + 31.0)) - 0.5) * 0.16;
	vec4 grain = texture(grains, vec2(p.x, -p.y) / TILE);
	vec2 own = (grain.rg - 0.5) * 1.5;
	vec3 n = normalize(vec3(-slope.x + own.x, slope.y - own.y, 1.0));
	vec3 sun = normalize(vec3(-0.588 + tilt.x * 0.8, 0.809 + tilt.y * 0.8, 0.80));
	float facing = max(dot(n, sun), 0.0);
	// Dark minerals, stained grains, plain ones and clear quartz.
	vec3 colour = mix(dark_grain * 0.55, mix(dark_grain, body, 0.55), smoothstep(0.05, 0.32, grain.a));
	colour = mix(colour, body, smoothstep(0.30, 0.52, grain.a));
	colour = mix(colour, mix(body, glow, 0.45), smoothstep(0.62, 0.95, grain.a));
	float open_to_sky = clamp(0.5 + 0.5 * seen.b + 0.2 * (slope.y - slope.x), 0.45, 1.0);
	// The rim's shadow lies on the sand.
	float towards = rounded(p - vec2(-0.045, 0.060), bed, CORNER);
	float sunny = seen.b * mix(0.10, 1.0, smoothstep(0.012, -0.030, towards));
	open_to_sky *= mix(0.55, 1.0, smoothstep(0.0, -0.030, edge));
	// Light that sand throws on sand takes on its colour, so shadows stay warm.
	vec3 light = vec3(1.95, 1.80, 1.58) * facing * sunny + (vec3(0.20, 0.22, 0.27) + body * vec3(0.24, 0.20, 0.16)) * open_to_sky;
	light *= colour * grain.b;
	// Clear grains catch the lamp; which ones changes with the lean.
	float glint = pow(max(dot(n, normalize(sun + vec3(0.0, 0.0, 1.0))), 0.0), 60.0) * smoothstep(0.80, 0.95, grain.a);
	light += glow * glint * 1.3 * sunny;
	return light * mix(1.0, 0.45, dark);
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
			tray = rim_at(p, bed, edge, RIM, wood) * mix(1.0, 0.45, dark);
		}
		if (inside > 0.0) {
			tray = mix(tray, sand_at(p, edge), inside);
		}
		colour = mix(colour, tray, cover);
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
