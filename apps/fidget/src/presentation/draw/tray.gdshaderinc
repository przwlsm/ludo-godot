// A wooden tray, shared by the toys that live in one. Needs studio.gdshaderinc.

float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Planed wood with its grain along y, from a picture (tools/make_wood.py): worked
// out here it cost more than everything lying on it. One unit is 5 cm.
uniform sampler2D wood_grain : filter_linear_mipmap, repeat_enable;

vec3 wood_at(vec2 p, vec3 colour) {
	return colour * texture(wood_grain, p / 2.3 + 0.5).r * 1.275;
}

// The rim, `out_of` past the inner edge and `wide` across. The side pieces' grain
// runs along them.
vec3 rim_at(vec2 p, vec2 inner, float out_of, float wide, vec3 colour) {
	vec2 d = abs(p) - inner;
	bool upright = d.x > d.y;
	vec2 rim = min(d.x, d.y) > 0.0 ? normalize(d) : (upright ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
	rim *= sign(p);
	float across = clamp(out_of / wide, 0.0, 1.0) * 2.0 - 1.0;
	vec3 n = normalize(vec3(rim * across * abs(across) * 1.3, 1.0));
	vec3 grain = wood_at(upright ? p : p.yx + vec2(0.0, 0.45), colour);
	float seam = smoothstep(0.0, 0.006, abs(d.x - d.y));
	float shade = min(d.x, d.y) > 0.0 ? mix(0.55, 1.0, seam) : 1.0;
	return lit(grain, 0.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.35, 0.0, shade);
}
