// A premium button or card face: a vertical gradient, a thin bright rim of
// light along the top edge, a soft gloss over the upper half, a darker lip at
// the bottom that gives it thickness, and a fine edge line. All inside a
// rounded rectangle with an anti-aliased edge.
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

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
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
	// The thin rim of light hugging the top edge of the face.
	float near_edge = smoothstep(3.0, 0.0, -face);
	float rim = near_edge * smoothstep(0.6, 0.0, t);
	color = mix(color, rim_color.rgb, rim * rim_color.a);
	// The lip below the face.
	color = mix(lip_color.rgb, color, on_face);
	// The fine edge line all around.
	float edge = smoothstep(edge_width + 0.75, edge_width - 0.75, -outer);
	color = mix(color, edge_color.rgb, edge * edge_color.a);
	float alpha = mix(lip_color.a, mix(top_color.a, bottom_color.a, t), on_face);
	COLOR = vec4(color, inside * max(alpha, edge * edge_color.a));
}
