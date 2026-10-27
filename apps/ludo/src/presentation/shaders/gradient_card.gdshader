// A card face: a diagonal two-colour gradient with a soft gloss across the top,
// cut to a rounded rectangle with an anti-aliased edge.
shader_type canvas_item;

uniform vec4 color_a : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform vec4 color_b : source_color = vec4(0.9, 0.55, 0.1, 1.0);
uniform vec2 rect_size = vec2(600.0, 200.0);
uniform float radius = 28.0;
uniform float gloss = 0.16;

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * rect_size;
	float inside = smoothstep(0.75, -0.75, rounded_box(p, rect_size * 0.5, radius));
	float t = clamp(UV.x * 0.45 + UV.y * 0.75, 0.0, 1.0);
	vec3 color = mix(color_a.rgb, color_b.rgb, smoothstep(0.0, 1.0, t));
	color += vec3(1.0) * gloss * smoothstep(0.55, 0.0, UV.y) * (1.0 - UV.y);
	COLOR = vec4(color, inside * color_a.a);
}
