// The slime itself: wet, glossy, a little see-through. VERTEX is where it is
// now, UV where that piece lay at first (both in mm), so its marbling, pearl and
// glitter are carried along and stretched.
shader_type canvas_item;
render_mode unshaded, blend_mix;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/studio_mirror.gdshaderinc"

uniform sampler2D slopes : filter_linear, repeat_disable;
uniform sampler2D marble : filter_linear_mipmap, repeat_enable;
uniform sampler2D flakes : filter_linear_mipmap, repeat_enable;
uniform vec2 bed = vec2(30.0, 51.0);
uniform float corner = 10.0;
uniform float pixel = 0.1;  // mm in one pixel

uniform vec3 body = vec3(0.1, 0.4, 0.6);
uniform vec3 second = vec3(0.6, 0.4, 0.1);
uniform vec3 third = vec3(0.2, 0.1, 0.4);
uniform vec3 glow = vec3(0.6, 0.9, 1.0);
uniform float pearl = 0.0;
uniform float glitter = 0.0;
uniform float clear = 0.0;

varying vec2 lay;

void vertex() {
	place = VERTEX;
	lay = UV;
}

void fragment() {
	vec2 q = place;
	float edge = rounded(q, bed, corner);
	float cover = clamp(0.5 - edge / pixel, 0.0, 1.0);
	vec3 form = textureLod(slopes, vec2(q.x, -q.y) / bed * 0.5 + 0.5, 0.0).rgb;
	vec2 root = form.rg * 2.0 - 1.0;
	float skin = max(form.b * 2.0 - 1.0, 0.0);
	float thin = min(form.b, 0.5) * 1.2 * (1.0 - skin);
	vec3 swirl = texture(marble, lay * mix(0.0105, 0.0150, pearl)).rgb;
	// It bulges up from the wall it sticks to, and is never quite flat.
	vec2 slope = root * abs(root) * 2.5;
	if (edge > -4.5) {
		vec2 d = abs(q) - bed + corner;
		vec2 out_of = (min(d.x, d.y) > 0.0 ? normalize(d) : (d.x > d.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0))) * sign(q);
		float roll = smoothstep(-4.5, 0.0, edge);
		slope -= out_of * roll * roll * 1.1;
	}
	vec2 lazy = texture(marble, lay * 0.0052 + 0.37).rg - 0.5;
	slope += lazy * 0.16;
	vec3 n = normalize(vec3(-slope, 1.0));
	vec3 way = normalize(reflect(vec3(0.0, 0.0, -1.0), n) + vec3(q * vec2(0.010, 0.0075), 0.0));

	vec3 tone = mix(body, second, smoothstep(0.42 - 0.2 * pearl, 0.72 + 0.2 * pearl, swirl.r));
	tone = mix(tone, third, smoothstep(0.50 - 0.2 * pearl, 0.80 + 0.2 * pearl, swirl.g));
	// Light goes in, wanders and comes out softened; thin places glow.
	vec3 key = normalize(vec3(-0.45 + tilt.x, 0.62 + tilt.y, 0.95));
	float facing = dot(n, key);
	float soft = clamp(facing * 0.60 + 0.40, 0.0, 1.0);
	vec3 colour = tone * (0.20 + 0.72 * soft * soft);
	colour += glow * tone * (clear * (0.22 + 0.5 * thin) + 0.10) * smoothstep(-0.2, 0.9, soft);
	colour *= 1.0 - 0.35 * thin * (1.0 - clear);
	if (pearl > 0.0) {
		float line = swirl.b * 2.0 - 1.0;
		float streak = 0.80 + 0.55 * line + 0.5 * line * line;
		vec3 satin = painted_room(way + vec3(line * 0.28, line * 0.10, 0.0), 1.0);
		colour = mix(colour, mix(tone, glow, 0.16 + 0.12 * line) * (satin * 1.25 * streak + 0.12), pearl * 0.85);
	}
	if (glitter > 0.0) {
		// Small flat flakes, each lying its own way: one flashes when it mirrors a
		// lamp. Red: a flake is here. Green, blue: how it lies.
		vec3 flake = texture(flakes, lay * 0.04).rgb;
		vec2 lies = n.xy + (flake.gb - 0.5) * 1.1 + tilt * 0.6;
		vec2 miss = lies - vec2(-0.14, 0.18);
		float flash = max(1.0 - dot(miss, miss) * 22.0, 0.0);
		vec3 hue = 0.62 + 0.38 * cos(6.2832 * (flake.g * 3.0 + dot(lies, vec2(1.4, 1.1)) + vec3(0.0, 0.33, 0.67)));
		colour += hue * (0.14 + 2.6 * flash * flash + 0.5 * soft * flake.b) * flake.r * glitter;
	}
	// A bubble: a thin skin over air.
	float ring = skin * (1.0 - skin) * 4.0;
	colour = mix(colour, colour * 0.72 + glow * tone * 0.42, skin * 0.75);
	colour *= 1.0 - 0.35 * ring;
	// The wet film on top.
	vec3 shine = painted_room(way, 0.0);
	float edge_on = (1.0 - n.z) * (1.0 - n.z) * (1.0 - n.z);
	float spark = fades((1.0 - dot(n, normalize(key + vec3(0.0, 0.0, 1.0)))) * 380.0);
	colour += shine * (0.075 + 0.6 * edge_on) + vec3(1.6) * spark;
	colour *= mix(0.55, 1.0, smoothstep(0.0, 1.6, -edge)) * mix(1.0, 0.45, dark);
	COLOR = vec4(finished(colour, vec2(0.0), FRAGCOORD.xy, 1.0).rgb, cover);
}
