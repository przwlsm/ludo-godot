// The wheel in the ball and the lamps on it, for the wheel itself and for the shell
// it is seen through. Include after studio_mirror. Centimetres, in the ball's frame.

const float WHEEL = 2.35;
const float APART = 0.44;  // from lamp to lamp along the axle

uniform float axle = 0.0;  // where the axle points in its groove
uniform float turn_at = 0.0;
uniform float blur = 0.0;  // rad the wheel turns while an eye looks
uniform float drift = 0.0;
uniform float lamps[7];
uniform vec3 lamp_colour = vec3(1.0, 0.1, 0.05);
uniform vec3 wheel_colour = vec3(0.02);
uniform float wheel_metal = 0.0;

vec3 in_ring(vec3 p) {
	float c = cos(axle);
	float s = sin(axle);
	return vec3(c * p.x + s * p.z, p.y, c * p.z - s * p.x);
}

// `p`: a place on the wheel, `n` which way it faces, as the eye has it.
vec3 wheel_look(vec3 p, vec3 n, vec3 eye) {
	vec3 q = in_ring(p);
	float round_at = atan(q.z, q.y);
	float behind = mod(turn_at - round_at + PI, TAU) - PI;  // 0 under the lamps
	float round_there = max(length(q.yz), 0.3);
	float slow = 1.0 - smoothstep(0.15, 0.9, blur);
	// The groove for the cord, two seams, and the slot the lamps sit in.
	float groove = 1.0 - smoothstep(0.09, 0.13, abs(q.x));
	float seams = 1.0 - smoothstep(0.015, 0.045, abs(abs(q.x) - 1.72));
	float slot = (1.0 - smoothstep(0.17, 0.21, abs(behind * round_there))) * (1.0 - smoothstep(1.50, 1.58, abs(q.x))) * slow;
	float shade = (1.0 - 0.75 * max(groove, seams)) * (1.0 - 0.8 * slot);
	vec3 light = surface(wheel_colour, wheel_metal, n, eye, painted_room(reflect(-eye, n), 1.0), shade);
	// What the lamps draw while the eye looks: a dot, a comet, a whole ring.
	float half_lamp = 0.13 / round_there;
	float past = mod(behind + half_lamp, TAU);
	float tail = min(blur, TAU) + 2.0 * half_lamp;
	float drawn = blur >= TAU - 0.4 ? 1.0 : smoothstep(0.0, half_lamp * 0.6, past) * (1.0 - smoothstep(tail - half_lamp * 0.6 - min(blur, 3.0) * 0.5, tail, past));
	// Only the two lamps next to this place reach it.
	int first = int(clamp(floor(q.x / APART + 3.0), 0.0, 5.0));
	for (int i = first; i < first + 2; i++) {
		float off = q.x - (float(i) - 3.0) * APART;
		float far = off * off;
		if (slot > 0.01) {
			float aside = behind * round_there / 0.12;
			light += lamp_colour * exp(-far * 90.0 - aside * aside) * slot * 0.35;
		}
		if (lamps[i] > 0.01) {
			float beads = mix(1.0, 0.62 + 0.38 * sin(round_at * 11.0 + drift * (1.0 + 0.25 * float(i)) + float(i) * 2.1), smoothstep(3.0, 7.0, blur));
			float core = exp(-far * 260.0) * drawn * beads;
			light += lamps[i] * ((lamp_colour + 0.10) * core * 5.5 + lamp_colour * exp(-far * 22.0) * (0.12 + 0.65 * drawn * beads));
		}
	}
	return light;
}
