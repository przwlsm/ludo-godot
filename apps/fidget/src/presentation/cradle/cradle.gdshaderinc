// Newton's cradle, seen from the front and a little above. Balls are true
// spheres: each mirrors its neighbours, the base and the room. A moving ball is
// spread over the way it went while the frame was shown; its highlight streaks
// with it. One unit here is a decimetre; x right, y up, z towards the eye.

#include "res://src/presentation/draw/studio.gdshaderinc"

const float LIFT = 0.30;       // how far the eye looks down
const float BAR_Z = 0.34;      // the two frames stand this far before and behind the balls
const float BAR_X = 0.72;
const float BAR_THICK = 0.026;
const float BAR_CORNER = 0.13;
const float NEAR = 0.06;       // things in front look a little bigger
const float BASE_X = 0.86;
const float BASE_Z = 0.44;
const float BASE_CORNER = 0.10;
const float BASE_TALL = 0.105;
const float STRING = 0.0034;
const vec3 UP = vec3(0.0, 0.958, 0.287);     // the base's top, as the eye sees it
const vec3 FRONT = vec3(0.0, -0.287, 0.958);
const vec3 EYE = vec3(0.0, 0.0, 1.0);

uniform vec2 balls[5];
uniform vec2 smears[5];     // how far each went during this frame
uniform float ball_size = 0.13;
uniform float hooks = 0.58; // height of the strings' upper ends
uniform float base_y = -0.46;

uniform vec3 ball = vec3(0.8);
uniform vec3 frame = vec3(0.7);
uniform vec3 base = vec3(0.01);
uniform vec3 glow = vec3(1.0, 0.6, 0.3);
uniform float metal = 1.0;
uniform float rough = 0.0;

// Share of the time something `wide` to each side covers a place `along` its way.
float seen_of(float along, float wide, float blur) {
	return max(min(along + wide, blur * 0.5) - max(along - wide, -blur * 0.5), 0.0) / blur;
}

// What a ray from ball `i` meets, in ball sizes from its middle.
vec3 mirrored(vec3 from, vec3 ray, int i) {
	// The ceiling falls off into the dark, so a ball has a round look.
	vec3 light = room(ray, rough) * mix(1.0, 0.55, smoothstep(0.35, 1.0, ray.y));
	for (int side = -1; side <= 1; side += 2) {
		int j = i + side;
		if (j < 0 || j > 4) {
			continue;
		}
		vec3 away = from - vec3((balls[j] - balls[i]) / ball_size, 0.0);
		float b = dot(away, ray);
		float c = dot(away, away) - 1.0;
		float d = b * b - c;
		if (b < 0.0 && d > 0.0) {
			vec3 n = away + ray * (-b - sqrt(d));
			vec3 there = surface(ball, metal, n, -ray, room(reflect(ray, n), rough + 0.05), 0.75);
			light = mix(light, there, smoothstep(0.0, 0.12, d));
		}
	}
	float falling = dot(ray, UP);
	if (falling < -0.02) {
		float high = (balls[i].y - base_y) / ball_size + dot(from, UP);
		vec3 at = from - ray * high / falling;
		vec2 on_base = vec2(balls[i].x / ball_size + at.x, dot(at, FRONT)) * ball_size;
		float inside = -rounded(on_base, vec2(BASE_X, BASE_Z), BASE_CORNER);
		// Bright where the base mirrors the room, dark in the ball's own shade.
		vec3 top = base * 0.7 + mix(vec3(0.17, 0.16, 0.165), vec3(0.075, 0.07, 0.072), smoothstep(0.0, 1.0, -falling));
		top *= mix(0.30, 1.0, smoothstep(0.1, 1.5, length(at.xz)));
		vec3 floor_there = vec3(0.045, 0.040, 0.038);
		light = mix(light, mix(floor_there, top, smoothstep(-0.03, 0.03, inside)), smoothstep(0.0, -0.16, falling));
	}
	return light;
}

vec4 ball_at(vec2 p, int i, float pixel) {
	vec2 from = p - balls[i];
	float moved = length(smears[i]);
	float reach_x = ball_size + moved + pixel;
	if (abs(from.x) > reach_x || abs(from.y) > reach_x) {
		return vec4(0.0);
	}
	vec2 way = moved > pixel ? smears[i] / moved : from / max(length(from), 1e-5);
	float blur = max(moved, pixel);
	float along = dot(from, way);
	float off = from.x * way.y - from.y * way.x;
	float wide = sqrt(max(ball_size * ball_size - off * off, 0.0));
	float seen = seen_of(along, wide, blur);
	if (seen <= 0.002) {
		return vec4(0.0);
	}
	if (moved > pixel) {
		from -= way * 0.5 * (min(along + wide, blur * 0.5) + max(along - wide, -blur * 0.5));
	}
	vec2 lean = from / ball_size;
	vec3 n = vec3(lean, sqrt(max(1.0 - dot(lean, lean), 0.0)));
	n = normalize(n + vec3(0.0, 0.0, 0.02));
	vec3 light = mirrored(n, reflect(-EYE, n), i);
	// Glazed: a clear coat over the colour.
	vec3 colour = surface(ball, metal, n, EYE, light, 1.0);
	colour = mix(colour * 0.72 + light * 0.16, colour, metal);
	return vec4(colour, seen);
}

// One string of ball `i`; `z` is the frame it hangs from.
float string_at(vec2 p, int i, float z, float pixel) {
	vec2 hook = vec2((float(i) - 2.0) * 2.0 * ball_size * (1.0 + z * NEAR), hooks - z * LIFT + BAR_THICK);
	vec2 way = balls[i] - hook;
	// Nearly every place is far from this string: found out without a square root.
	float share = (p.y - hook.y) / way.y;
	if (share < -0.02 || share > 1.02 || abs(p.x - hook.x - way.x * share) > 0.012 + pixel * 2.0 + abs(smears[i].x) + abs(smears[i].y)) {
		return 0.0;
	}
	float tall = length(way);
	way /= tall;
	float down = dot(p - hook, way);
	float end = tall - ball_size * 0.98;
	if (down < 0.0 || down > end) {
		return 0.0;
	}
	vec2 side = vec2(way.y, -way.x);
	float off = dot(p - hook, side);
	float blur = max(abs(dot(smears[i], side)) * down / tall, pixel);
	return seen_of(off, STRING, blur);
}

// A bent tube: two posts and the bar between them.
vec4 tube(vec2 p, float z, float pixel) {
	float top = hooks - z * LIFT + BAR_THICK;
	float foot = base_y - z * LIFT;
	if (p.y < foot - 0.01) {
		return vec4(0.0);
	}
	vec2 half_box = vec2(BAR_X * (1.0 + z * NEAR), (top - foot) * 0.5 + 0.2);
	vec2 q = p - vec2(0.0, top - half_box.y);
	float edge = rounded(q, half_box, BAR_CORNER);
	float across = edge / BAR_THICK;
	if (abs(across) > 1.0 + pixel / BAR_THICK) {
		return vec4(0.0);
	}
	vec2 d = abs(q) - half_box + BAR_CORNER;
	vec2 out_way = min(d.x, d.y) > 0.0 ? normalize(d) : (d.x > d.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
	out_way *= sign(q);
	float u = clamp(across, -0.98, 0.98);
	vec3 n = vec3(out_way * u, sqrt(1.0 - u * u));
	vec3 colour = room(reflect(-EYE, n), 0.03) * frame;
	colour *= mix(0.35, 1.0, smoothstep(0.0, 0.10, p.y - foot));
	colour *= z < 0.0 ? 0.62 : 1.0;
	float cover = clamp((BAR_THICK - abs(edge)) / pixel + 0.5, 0.0, 1.0);
	return vec4(colour, cover * smoothstep(foot - pixel, foot + pixel, p.y));
}

// The polished block it stands on.
vec4 block(vec2 p, float pixel, float lamp) {
	if (p.y > base_y + BASE_Z * LIFT + 0.02 || p.y < base_y - BASE_Z * LIFT - BASE_TALL - 0.02) {
		return vec4(0.0);
	}
	float z = (base_y - p.y) / LIFT;
	float x = p.x / (1.0 + clamp(z, -BASE_Z, BASE_Z) * NEAR);
	float bend = max(abs(p.x) / (1.0 + BASE_Z * NEAR) - (BASE_X - BASE_CORNER), 0.0);
	float rim_z = BASE_Z - (BASE_CORNER - sqrt(max(BASE_CORNER * BASE_CORNER - bend * bend, 0.0)));
	float rim_y = base_y - rim_z * LIFT;
	float on_top = rounded(vec2(x, z), vec2(BASE_X, BASE_Z), BASE_CORNER);
	float cover_top = clamp(0.5 - on_top * (abs(z) > BASE_Z - BASE_CORNER ? LIFT : 1.0) / pixel, 0.0, 1.0);
	float side = clamp((BASE_X * (1.0 + BASE_Z * NEAR) - abs(p.x)) / pixel + 0.5, 0.0, 1.0);
	float cover_wall = side * clamp((rim_y - p.y) / pixel + 0.5, 0.0, 1.0) * clamp((p.y - rim_y + BASE_TALL) / pixel + 0.5, 0.0, 1.0);
	vec3 colour = vec3(0.0);
	if (cover_top > 0.0) {
		vec3 ray = vec3(0.0, 0.287, -0.958);
		vec3 light = room(reflect(-EYE, UP), 0.10) * 0.8;
		float shade = 1.0;
		for (int i = 0; i < 5; i++) {
			vec3 away = vec3(x - balls[i].x, base_y - balls[i].y, z) / ball_size;
			float high = -away.y;
			shade *= 1.0 - 0.62 * exp(-(away.x * away.x + away.z * away.z) / (high * high * 0.9)) / max(high * high * 0.45, 1.0);
			float b = dot(away, ray);
			float d = b * b - dot(away, away) + 1.0;
			if (b < 0.0 && d > 0.0) {
				vec3 n = away + ray * (-b - sqrt(d));
				vec3 under = max(room(reflect(ray, n), 0.12), vec3(0.22)) * ball;
				light = mix(light, under, smoothstep(0.0, 0.25, d));
			}
		}
		colour = base * (0.35 + 0.75 * shade) * 0.8 + light * 0.17 * mix(0.6, 1.0, shade);
		colour += vec3(0.22, 0.20, 0.19) * smoothstep(-0.022, -0.004, on_top) * 0.35;
	}
	if (cover_wall > 0.0) {
		float around = clamp(bend / BASE_CORNER, 0.0, 1.0) * sign(p.x);
		vec3 n = normalize(FRONT * sqrt(max(1.0 - around * around, 0.0)) + vec3(around, 0.0, 0.0));
		vec3 wall = surface(base, 0.0, n, EYE, room(reflect(-EYE, n), 0.12), 0.8);
		float down = rim_y - p.y;
		wall += vec3(0.30, 0.28, 0.26) * smoothstep(0.012, 0.0, down) * 0.5;
		float strip = smoothstep(0.010, 0.004, abs(down - BASE_TALL * 0.62)) * smoothstep(BASE_X * 0.86, BASE_X * 0.80, abs(p.x));
		wall = mix(wall, glow * (0.25 + lamp * 2.0), strip);
		colour = mix(colour, wall, cover_wall);
	}
	return vec4(colour, max(cover_top, cover_wall));
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, centre.y - place.y) / half_size;
	float pixel = pixel_size;
	vec3 colour = backdrop(place);
	float lamp = mix(0.30, 1.25, dark);
	float foot = base_y - BASE_Z * LIFT - BASE_TALL;
	if (abs(p.x) < 1.6 && p.y < base_y + 0.7 && p.y > foot - 0.7) {
		float middle = (base_y + BASE_Z * LIFT + foot) * 0.5;
		float edge = rounded(p - vec2(0.06, middle - 0.09), vec2(BASE_X, (base_y + BASE_Z * LIFT - foot) * 0.5), 0.12);
		colour *= 1.0 - 0.80 * (1.0 - smoothstep(-0.12, 0.24, edge));
		float below = length(max(vec2(abs(p.x) - BASE_X * 0.7, foot - p.y), 0.0));
		colour += glow * lamp * 0.055 * fades(below * below * 18.0) * smoothstep(foot + 0.06, foot - 0.05, p.y);
	}
	if (abs(p.x) < 1.35 && p.y > foot - 0.02 && p.y < hooks + BAR_Z * LIFT + 0.1) {
		float dim = mix(1.0, 0.72, dark);
		vec4 part = block(p, pixel, lamp);
		vec3 toy = mix(colour, part.rgb * dim, part.a);
		part = tube(p, -BAR_Z, pixel);
		toy = mix(toy, part.rgb * dim, part.a);
		float strings = 0.0;
		for (int i = 0; i < 5; i++) {
			strings = max(strings, string_at(p, i, -BAR_Z, pixel));
		}
		toy = mix(toy, vec3(0.34, 0.33, 0.32), strings * 0.75);
		for (int i = 0; i < 5; i++) {
			part = ball_at(p, i, pixel);
			toy = mix(toy, part.rgb * dim, part.a);
		}
		strings = 0.0;
		for (int i = 0; i < 5; i++) {
			strings = max(strings, string_at(p, i, BAR_Z, pixel));
		}
		toy = mix(toy, vec3(0.62, 0.60, 0.57), strings * 0.85);
		part = tube(p, BAR_Z, pixel);
		toy = mix(toy, part.rgb * dim, part.a);
		colour = toy;
	}
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
