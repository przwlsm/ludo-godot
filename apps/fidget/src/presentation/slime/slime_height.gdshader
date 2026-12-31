// How the slime's surface slopes: red and green are the slopes, square-rooted so
// that gentle ones are exact, blue up to half is how deep it is pressed. Worked
// out at the corners of a fine net, which is far cheaper than at every point.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform vec4 dents[26];  // x, y (mm, y down), deep, wide (mm)
uniform int dent_count = 0;
uniform vec2 size = vec2(60.0, 102.0);
uniform vec2 cells = vec2(180.0, 306.0);

varying vec3 form;

void vertex() {
	vec2 at = VERTEX * size;
	float h = 0.0;
	vec2 slope = vec2(0.0);
	for (int i = 0; i < dent_count; i++) {
		vec4 dent = dents[i];
		vec2 off = at - dent.xy;
		float q = dot(off, off) / (dent.w * dent.w);
		if (q < 9.0) {
			// What is pressed down here comes up round it.
			float e = dent.z * exp(-q);
			h -= (1.0 - q) * e;
			slope += off * (2.0 - q) * e * 2.0 / (dent.w * dent.w);
		}
	}
	if (h < 0.0) {
		float left = exp(h / 5.5);
		h = -5.5 * (1.0 - left);
		slope *= left;
	}
	form = vec3(slope.x, -slope.y, clamp(-h * 0.13, 0.0, 0.6));
	VERTEX = (VERTEX + 0.5) * cells;
}

void fragment() {
	COLOR = vec4(sign(form.xy) * sqrt(min(abs(form.xy) / 2.5, 1.0)) * 0.5 + 0.5, form.z / 1.2, 1.0);
}
