// A card face with a satin (matte) finish: a diagonal two-colour gradient, a
// soft gloss across the top, a satin sheen band, gentle depth at the bottom,
// a crisp line of light inside the top edge and a fine grain, cut to a
// rounded rectangle with an anti-aliased edge.
shader_type canvas_item;

uniform vec4 color_a : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform vec4 color_b : source_color = vec4(0.9, 0.55, 0.1, 1.0);
uniform vec2 rect_size = vec2(600.0, 200.0);
uniform float radius = 28.0;
uniform float gloss = 0.16;
// The light line inside the top edge (0 for a full-screen background).
uniform float rim = 0.22;
uniform float sheen = 0.06;
uniform float depth = 0.12;
uniform float grain = 0.02;

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Interleaved gradient noise: a fine, even grain, steady on any GPU.
float noise(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	vec2 p = (UV - 0.5) * rect_size;
	float shape = rounded_box(p, rect_size * 0.5, radius);
	float inside = smoothstep(0.75, -0.75, shape);
	float t = clamp(UV.x * 0.45 + UV.y * 0.75, 0.0, 1.0);
	vec3 color = mix(color_a.rgb, color_b.rgb, smoothstep(0.0, 1.0, t));
	color += vec3(1.0) * gloss * smoothstep(0.55, 0.0, UV.y) * (1.0 - UV.y);
	// Satin sheen: a soft diagonal band of light across the upper left.
	float d = UV.x * 0.5 + UV.y;
	color += vec3(1.0) * sheen * smoothstep(0.0, 0.35, d) * smoothstep(0.85, 0.3, d);
	// Depth: the bottom of the card falls gently into shade.
	color *= 1.0 - depth * smoothstep(0.55, 1.0, UV.y);
	// The crisp line of light inside the top edge, fading down the sides.
	float inner = -shape;
	float line = smoothstep(2.4, 0.8, inner) * smoothstep(0.0, 0.8, inner);
	color += vec3(1.0) * rim * line * smoothstep(0.6, 0.0, UV.y);
	// Fine grain, the matte finish.
	color += (noise(FRAGCOORD.xy) - 0.5) * grain;
	COLOR = vec4(color, inside * color_a.a);
}
