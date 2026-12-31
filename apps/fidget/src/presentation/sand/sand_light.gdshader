// What the eye needs of the sand: slopes in red and green, light in blue.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

const vec2 SUN = vec2(-0.588, -0.809);  // towards the window, y down
const float SUN_HIGH = 0.62;

uniform sampler2D sand : filter_nearest, repeat_disable;
uniform vec2 size = vec2(56.0, 94.0);

float height_at(ivec2 cell, ivec2 cells) {
	vec2 code = texelFetch(sand, clamp(cell, ivec2(0), cells - 1), 0).rg;
	return (floor(code.r * 255.0 + 0.5) * 256.0 + floor(code.g * 255.0 + 0.5) - 32768.0) / 32768.0 * 6.0;
}

void fragment() {
	ivec2 cells = textureSize(sand, 0);
	ivec2 cell = ivec2(UV * vec2(cells));
	float gap = size.x / float(cells.x);
	float h = height_at(cell, cells);
	float left = height_at(cell - ivec2(1, 0), cells);
	float right = height_at(cell + ivec2(1, 0), cells);
	float up = height_at(cell - ivec2(0, 1), cells);
	float down = height_at(cell + ivec2(0, 1), cells);
	vec2 slope = vec2(right - left, down - up) / (2.0 * gap);
	float blocked = 0.0;
	for (int i = 1; i <= 7; i++) {
		float far = float(i) * 0.36;
		float there = height_at(cell + ivec2(round(SUN * far / gap)), cells);
		blocked = max(blocked, (there - h - far * SUN_HIGH) / (0.07 + far * 0.16));
	}
	// A hollow sees less of the sky than a ridge, whichever way it runs.
	float around = 0.0;
	for (int i = 0; i < 4; i++) {
		float one = i < 2 ? 1.1 : -1.1;
		float other = i % 2 == 0 ? 1.1 : -1.1;
		around += height_at(cell + ivec2(round(vec2(one, other) / gap)), cells) * 0.25;
	}
	float light = (1.0 - clamp(blocked, 0.0, 1.0)) * clamp(0.90 - (around - h) * 0.75, 0.45, 1.0);
	COLOR = vec4(slope * 0.4 + 0.5, light, 1.0);
}
