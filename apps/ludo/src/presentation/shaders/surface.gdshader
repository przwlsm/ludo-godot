// A button or card face with a satin (matte) finish: a vertical gradient, a
// crisp line of light along the top edge, a soft satin sheen across the upper
// left, gentle depth towards the bottom, a fine grain so it reads as a real
// surface instead of flat colour, a darker lip that gives it thickness, and a
// fine edge line. All inside a rounded rectangle with an anti-aliased edge.
shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.95, 0.6, 0.1, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 1.0, 1.0, 0.2);
uniform vec4 lip_color : source_color = vec4(0.7, 0.4, 0.0, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 0.7);
uniform vec2 rect_size = vec2(300.0, 90.0);
uniform float radius = 22.0;
uniform float lip = 6.0;
uniform float gloss = 0.18;
uniform float edge_width = 1.5;
// The satin finish: sheen across the top left, depth at the bottom, grain.
uniform float sheen = 0.07;
uniform float depth = 0.06;
uniform float grain = 0.018;
// Up to two soft colour blooms on the face (the design's blurred circles):
// each centred at anchor * rect_size + offset, fading out over its radius.
uniform vec4 glow1_color : source_color = vec4(0.0);
uniform vec2 glow1_anchor = vec2(1.0, 0.0);
uniform vec2 glow1_offset = vec2(0.0);
uniform float glow1_radius = 1.0;
uniform vec4 glow2_color : source_color = vec4(0.0);
uniform vec2 glow2_anchor = vec2(0.0, 1.0);
uniform vec2 glow2_offset = vec2(0.0);
uniform float glow2_radius = 1.0;

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Interleaved gradient noise: a fine, even grain, steady on any GPU.
float noise(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	vec2 half_size = rect_size * 0.5;
	vec2 p = UV * rect_size - half_size;
	float r = min(radius, min(half_size.x, half_size.y));
	float outer = rounded_box(p, half_size, r);
	float inside = smoothstep(0.75, -0.75, outer);
	// The face sits above the lip: the same shape, raised by `lip` pixels.
	vec2 face_half = vec2(half_size.x, half_size.y - lip * 0.5);
	float face = rounded_box(p + vec2(0.0, lip * 0.5), face_half, r);
	float on_face = smoothstep(0.75, -0.75, face);

	float t = clamp((p.y + face_half.y + lip * 0.5) / (face_half.y * 2.0), 0.0, 1.0);
	vec3 color = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, t));
	// Gloss over the top half, fading downwards.
	color += vec3(1.0) * gloss * smoothstep(0.55, 0.0, t) * on_face;
	// Satin sheen: a soft diagonal band of light across the upper left.
	float d = UV.x * 0.55 + t;
	float band = smoothstep(0.0, 0.4, d) * smoothstep(0.95, 0.35, d);
	color += vec3(1.0) * sheen * band * on_face;
	// Depth: the bottom edge of the face turns gently away from the light
	// (the last few dozen pixels, so a tall panel stays clean), barely at all
	// on a white face.
	float from_bottom = face_half.y - (p.y + lip * 0.5);
	float lum = dot(top_color.rgb, vec3(0.299, 0.587, 0.114));
	float shade = depth * (1.0 - 0.85 * smoothstep(0.7, 0.95, lum));
	color *= 1.0 - shade * smoothstep(min(64.0, face_half.y), 0.0, from_bottom) * on_face;
	// The crisp line of light along the top edge, with a soft glow under it.
	float inner = -face;
	float line = smoothstep(2.2, 0.6, inner) * smoothstep(0.0, 0.6, inner);
	float glow = smoothstep(7.0, 0.0, inner) * 0.35;
	float rim = (line + glow) * smoothstep(0.7, 0.0, t);
	color = mix(color, rim_color.rgb, clamp(rim, 0.0, 1.0) * rim_color.a);
	// The blooms, inside the face only.
	vec2 px = UV * rect_size;
	float g1 = 1.0 - smoothstep(0.0, glow1_radius, distance(px, glow1_anchor * rect_size + glow1_offset));
	float g2 = 1.0 - smoothstep(0.0, glow2_radius, distance(px, glow2_anchor * rect_size + glow2_offset));
	color = mix(color, glow1_color.rgb, g1 * g1 * glow1_color.a * on_face);
	color = mix(color, glow2_color.rgb, g2 * g2 * glow2_color.a * on_face);
	// The lip below the face.
	color = mix(lip_color.rgb, color, on_face);
	// Fine grain, the matte finish.
	color += (noise(FRAGCOORD.xy) - 0.5) * grain;
	// The fine edge line all around.
	float edge = smoothstep(edge_width + 0.75, edge_width - 0.75, -outer);
	color = mix(color, edge_color.rgb, edge * edge_color.a);
	float alpha = mix(lip_color.a, mix(top_color.a, bottom_color.a, t), on_face);
	COLOR = vec4(color, inside * max(alpha, edge * edge_color.a));
}
