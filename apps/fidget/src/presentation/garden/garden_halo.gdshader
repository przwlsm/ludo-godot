// The soft light round a glowing flower.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never;

uniform float dark = 0.0;

varying vec3 colour;
varying vec2 at;

void vertex() {
	colour = COLOR.rgb;
	at = VERTEX.xy;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float r = clamp(1.0 - length(at) / 1.6, 0.0, 1.0);
	ALBEDO = colour * r * r * r * mix(0.32, 0.55, dark);
	ALPHA = 0.0;
}
