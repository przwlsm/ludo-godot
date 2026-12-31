// Metal, paint, plastic or cord in the studio's light, for 3D models. With PAINTED
// defined the lamps are looked up in a StudioMirror, for toys that fill the screen.

uniform vec3 colour = vec3(0.6);
uniform float is_metal = 1.0;
uniform float rough = 0.12;
uniform float marks = 0.0;  // fine turning marks round the axle
uniform vec3 below = vec3(0.0);  // the light of the board it stands on, seen in its lower side

varying vec3 outwards;
varying vec2 local;

vec3 lamps(vec3 way) {
#ifdef PAINTED
	return painted_room(way, rough > 0.18 ? 1.0 : 0.0);
#else
	return room(way, rough);
#endif
}

void vertex() {
	local = VERTEX.xz;
	outwards = MODEL_NORMAL_MATRIX * vec3(VERTEX.x, 0.0, VERTEX.z);
	outwards = (VIEW_MATRIX * vec4(outwards, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec2 across = marks > 0.0 ? normalize(outwards.xy + vec2(0.0001)) : vec2(0.0);
	float shade = 0.72 + 0.28 * n.y;
	vec3 light;
	if (marks > 0.0) {
		// Each turning mark is a tiny round ridge: it mirrors the room fanned out
		// across itself, which draws the bright bow ties on turned metal.
		vec3 out_of = vec3(across, 0.0) * marks;
		float grain = 0.93 + 0.14 * hash(vec2(floor(length(local) * 34.0), 3.0));
		vec3 fan = 0.25 * (lamps(reflect(-VIEW, normalize(n + out_of * 0.35))) + lamps(reflect(-VIEW, normalize(n - out_of * 0.35)))
				+ lamps(reflect(-VIEW, normalize(n + out_of))) + lamps(reflect(-VIEW, normalize(n - out_of))));
		light = surface(colour, is_metal, n, VIEW, fan * grain * 1.25, shade);
	} else {
		light = surface(colour, is_metal, n, VIEW, lamps(reflect(-VIEW, n)), shade);
	}
	if (below.r > 0.0) {
		vec3 way = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n);
		light += below * mix(vec3(0.06), colour, is_metal) * smoothstep(0.15, -0.35, way.y);
	}
	light *= mix(1.0, 0.5, dark);
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
