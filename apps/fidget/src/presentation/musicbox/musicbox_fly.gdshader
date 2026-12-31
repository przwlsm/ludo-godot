// The governor's two blades: sixty turns a second, so only a veil is seen.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float runs = 0.0;  // 0 still, 1 at full speed
uniform float angle = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float r = length(at);
	float inside = smoothstep(0.90, 0.86, r);
	float c = cos(angle);
	float s = sin(angle);
	vec2 q = vec2(c * at.x + s * at.y, c * at.y - s * at.x);
	float blade = smoothstep(0.30, 0.27, abs(q.y));
	ALBEDO = vec3(0.10, 0.10, 0.11);
	ALPHA = inside * mix(blade * 0.95, 0.42, smoothstep(0.05, 0.4, runs));
}
