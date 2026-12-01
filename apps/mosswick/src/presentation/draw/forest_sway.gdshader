shader_type canvas_item;
// A soft wind through a painted forest backdrop: the hanging vines near the
// top and the ferns and plants near the bottom sway a little, each column at
// its own pace; the open middle stays still. `strength` 0 keeps it still.

uniform float strength = 1.0;

void fragment() {
	vec2 uv = UV;
	// Vines hang from the branches: still at the branch, swaying more lower down.
	float vines = smoothstep(0.02, 0.2, uv.y) * (1.0 - smoothstep(0.26, 0.36, uv.y));
	// Plants grow from the floor: still at the roots, swaying at the tips.
	float plants = smoothstep(0.66, 0.78, uv.y) * (1.0 - smoothstep(0.9, 1.0, uv.y));
	float gust = 0.75 + 0.25 * sin(TIME * 0.3);
	float wind = sin(TIME * 1.2 + uv.y * 16.0 + uv.x * 7.0) * 0.0065 * vines * gust
		+ sin(TIME * 0.95 + uv.x * 13.0 + uv.y * 4.0) * 0.0045 * plants * gust;
	COLOR = texture(TEXTURE, uv + vec2(wind * strength, 0.0));
}
