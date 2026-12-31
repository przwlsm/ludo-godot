// The clear shell. The eye's ray goes on through it to the wheel, the groove the
// axle runs in, or the far wall; or it is metal, and only mirrors.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/studio_mirror.gdshaderinc"
#include "res://src/presentation/gyroball/gyroball_wheel.gdshaderinc"

uniform vec3 colour = vec3(0.02, 0.08, 0.7);
uniform float is_metal = 0.0;
uniform float glow = 0.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

// The windows a round shoulder mirrors: a tall one with its bars, and a low strip.
vec3 windows(vec3 n) {
	vec2 q = n.xy / (0.25 + n.z) + tilt * 0.9;
	vec2 w = turned(-0.80) * (q - vec2(-0.86, 0.80));
	float pane = softbox(w, vec2(0.0), vec2(0.40, 0.135), 0.022);
	pane *= 1.0 - 0.85 * (1.0 - smoothstep(0.012, 0.03, abs(w.x + 0.06)));
	vec2 l = turned(-0.80) * (q - vec2(1.02, -1.02));
	float strip = softbox(l, vec2(0.0), vec2(0.62, 0.045), 0.05);
	return vec3(1.55, 1.48, 1.40) * pane + vec3(0.30, 0.38, 0.50) * strip;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	mat3 to_eye = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	vec3 out_of = n * to_eye;
	vec3 look = -VIEW * to_eye;
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 5.0);
	float inner = 1.0 - smoothstep(1.9, 2.5, length(at.xz));  // the wall of the opening
	// The lamps' light leaves the wheel square to its axle.
	vec3 ring = in_ring(at);
	float band = exp(-ring.x * ring.x * 0.30);
	vec3 light;
	if (is_metal > 0.5) {
		light = surface(colour, 1.0, n, VIEW, painted_room(reflect(-VIEW, n), 1.0), 0.75 + 0.25 * out_of.y);
		light *= 1.0 - 0.6 * inner * (1.0 - out_of.y);
		light += colour * windows(n) * 0.8 * (1.0 - inner);
		light += lamp_colour * glow * inner * (0.2 + 1.1 * band);
	} else {
		vec3 d = refract(look, out_of, 1.0 / 1.16);
		float b = dot(at, d);
		float h = b * b - dot(at, at) + WHEEL * WHEEL;
		vec3 behind;
		if (h > 0.0 && b < 0.0) {
			vec3 hit = at + d * (-b - sqrt(h));
			behind = wheel_look(hit, normalize(to_eye * hit), VIEW);
		} else {
			// The far wall: the window's light comes through and gathers there.
			vec3 far = normalize(at - 2.0 * b * d);
			float gathers = max(dot(far, normalize(vec3(0.50, -0.55, 0.62))), 0.0);
			behind = vec3(0.10) + vec3(1.5, 1.4, 1.3) * pow(gathers, 5.0) + vec3(0.25) * smoothstep(0.2, -0.9, far.y);
		}
		float along = d.y < -0.05 ? -at.y / d.y : -1.0;
		float away = length((at + d * along).xz);
		if (along > 0.0) {
			float groove = smoothstep(2.50, 2.54, away) * (1.0 - smoothstep(2.88, 2.92, away));
			behind = mix(behind, vec3(0.30) * (0.5 + 0.5 * smoothstep(2.5, 2.9, away)) + lamp_colour * glow * band * 0.8, groove * 0.75);
		}
		float thick = 0.9 / (0.28 + facing) + inner * 0.5;
		vec3 tint = pow(max(colour, vec3(0.012)), vec3(clamp(thick * 0.72, 0.0, 2.0)));
		light = behind * tint * 1.5;
		// The shell's own colour where light runs along inside it.
		light += colour * (0.02 + 0.20 * pow(1.0 - facing, 3.0)) * (0.6 + 0.4 * n.y);
		vec3 lit_glass = mix(lamp_colour, colour * 1.4 + lamp_colour * 0.25, 0.45);
		light += lit_glass * glow * (0.06 + 0.50 * band) * (0.10 + 1.1 * pow(1.0 - facing, 2.0) + 0.9 * inner);
		light += (painted_room(reflect(-VIEW, n), 0.0) * (0.06 + 0.38 * edge) + windows(n)) * (1.0 - 0.8 * inner);
		// A fine bright line where the lip was polished.
		float lip = 1.0 - smoothstep(0.0, 0.035, abs(length(at.xz) - 2.52));
		light += (vec3(0.05) + colour * 0.2) * lip * step(0.0, at.y);
	}
	light *= mix(1.0, 0.62, dark);
	ALBEDO = finished(light, vec2(0.0), FRAGCOORD.xy, 1.0).rgb;
}
