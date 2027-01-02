// A candle's flame on an upright card, with a trace of glow in the air.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 bend = vec2(0.0);  // to the right, towards the player
uniform float tall = 1.0;
uniform float cold = 0.0;  // 1: a blue flame

varying vec2 at;  // cm from the foot of the flame

void vertex() {
	at = VERTEX.xy + vec2(0.0, 0.65);
	float rises = max(at.y, 0.0);
	VERTEX.x += bend.x * rises * rises * 0.32;
	VERTEX.z += bend.y * rises * rises * 0.32;
}

void fragment() {
	float h = at.y / (2.35 * tall);
	float inside = clamp(h, 0.0, 1.0);
	// Widest a third of the way up, then drawn out to a point.
	float wide = 0.335 * pow(inside, 0.45) * pow(1.0 - inside, 0.62) * 1.75;
	float edge = (abs(at.x) - wide) / 0.10;
	float body = smoothstep(0.5, -1.4, edge) * smoothstep(-0.01, 0.06, h) * smoothstep(1.02, 0.90, h);
	vec3 fire = mix(vec3(1.0, 0.48, 0.10), vec3(1.0, 0.95, 0.76), smoothstep(0.1, 0.75, body) * smoothstep(0.02, 0.30, h));
	fire = mix(vec3(0.16, 0.20, 0.55), fire, smoothstep(0.02, 0.20, h));
	float solid = body * mix(0.45, 1.0, smoothstep(0.02, 0.22, h));
	vec2 off = (at - vec2(0.0, 0.90)) / vec2(1.30, 1.70);
	float air = max(1.0 - dot(off, off), 0.0);
	air *= air * air * 0.17;
	ALPHA = clamp(solid + air * (1.0 - solid), 0.0, 1.0);
	ALBEDO = mix(vec3(1.0, 0.55, 0.20), fire, solid / max(ALPHA, 0.001));
	ALBEDO = mix(ALBEDO, ALBEDO.bgr * vec3(1.0, 1.05, 1.0), cold);
}
