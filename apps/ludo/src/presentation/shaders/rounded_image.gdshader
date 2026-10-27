// An image cut to a rounded rectangle with a smooth edge, for store cards.
shader_type canvas_item;

uniform sampler2D image : source_color, filter_linear_mipmap;
uniform vec2 rect_size = vec2(300.0, 300.0);
uniform float radius = 22.0;
uniform float zoom = 1.0;
// Width over height of the image itself.
uniform float image_aspect = 1.0;

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * rect_size;
	float inside = smoothstep(0.75, -0.75, rounded_box(p, rect_size * 0.5, radius));
	// Cover: fill the rectangle with the image, cropping the overflow.
	float aspect = rect_size.x / rect_size.y;
	vec2 uv = UV - 0.5;
	if (aspect > image_aspect) {
		uv.y *= image_aspect / aspect;
	} else {
		uv.x *= aspect / image_aspect;
	}
	vec4 c = texture(image, uv / zoom + 0.5);
	COLOR = vec4(c.rgb, c.a * inside);
}
