// The bubbles, laid over the slopes of slime_height: each corner's number says
// whose it is. Blue above half is how much of the thin skin lies here.
shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec4 bubbles[14];  // x, y, radius (mm), how far up
uniform int bubble_count = 0;
uniform vec2 size = vec2(60.0, 102.0);
uniform vec2 cells = vec2(180.0, 306.0);

varying vec2 off;
varying vec2 shows;  // how high its dome stands, how much of its skin is seen

void vertex() {
	int which = int(VERTEX.x + 0.5) / 4;
	off = UV * 1.15;
	vec4 bubble = bubbles[which];
	shows = vec2(smoothstep(0.35, 1.0, bubble.w), smoothstep(0.0, 0.6, bubble.w));
	VERTEX = which < bubble_count ? ((bubble.xy + off * bubble.z) / size + 0.5) * cells : vec2(-9.0);
}

void fragment() {
	float q = dot(off, off);
	vec2 slope = -0.60 * shows.x * off / sqrt(max(1.0 - q * 0.96, 0.05));
	float skin = smoothstep(1.12, 0.88, q) * shows.y;
	COLOR = vec4(vec2(1.0, -1.0) * sign(slope) * sqrt(min(abs(slope) / 2.5, 1.0)) * 0.5 + 0.5, 0.5 + 0.5 * skin, skin);
}
