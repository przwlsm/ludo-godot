// A click pen lying on the table, its button up. Everything on it is round, so
// each part is a tube of its own width; through a clear barrel the refill, the
// spring and the cam are seen at work. One unit is 5 cm.

#include "res://src/presentation/draw/studio.gdshaderinc"

const float COLLAR = 0.86;   // where the button comes out
const float NOSE = -0.70;    // where the barrel narrows
const float POINT = -1.0;    // the end of the nose
const float SPRING_LOW = -0.76;
const float SPRING_HIGH = -0.26;
const float COILS = 11.0;

uniform vec2 size = vec2(0.112, 1.12);
uniform float press = 0.0;
uniform float cam = 0.0;
uniform float hop = 0.0;

uniform vec3 body = vec3(0.8);
uniform vec3 glow = vec3(0.1, 0.2, 0.9);
uniform vec3 trim = vec3(0.8);
uniform float clear = 1.0;
uniform float metal = 0.0;

float covers(float edge) {
	return clamp(0.5 - edge / pixel_size, 0.0, 1.0);
}

// Inside a tube of this width between two heights.
float tube(vec2 p, float wide, float low, float high) {
	return covers(max(abs(p.x) - wide, max(low - p.y, p.y - high)));
}

// A round surface; `lean_y` tips it up or down along the pen.
vec3 round_lit(float x, float wide, float lean_y, vec3 colour, float is_metal, float soft, float shade) {
	float u = clamp(x / wide, -0.995, 0.995);
	vec3 n = normalize(vec3(u, lean_y, sqrt(1.0 - u * u)));
	return lit(colour, is_metal, n, vec3(0.0, 0.0, 1.0), vec2(0.0), soft, 0.0, shade * mix(0.55, 1.0, sqrt(1.0 - u * u)));
}

float barrel_width(float y) {
	if (y > NOSE) {
		return size.x;
	}
	float t = clamp((NOSE - y) / (NOSE - POINT), 0.0, 1.0);
	return mix(size.x, 0.034, t * t * 0.45 + t * 0.55);
}

// What lies inside a clear barrel.
vec3 inside(vec2 p, float wide) {
	float u = p.x / wide;
	vec3 colour = mix(vec3(0.030, 0.028, 0.030), body * 0.10, 0.6);
	float top = SPRING_HIGH - press;
	float along = (p.y - SPRING_LOW) / (top - SPRING_LOW);
	float gap = (top - SPRING_LOW) / COILS;
	float ring = 0.060;
	bool coiled = along > 0.0 && along < 1.0 && abs(p.x) < ring;
	float bend = p.x / ring;
	if (coiled) {  // the strands behind the refill
		float back = abs(fract(along * COILS - bend * 0.25) - 0.5) * gap;
		colour = mix(colour, trim * 0.16, covers(back - 0.0075));
	}
	float refill = tube(p, 0.030, -0.98, 0.52 - press);
	if (refill > 0.0) {
		vec3 ink = mix(glow, vec3(0.75), step(0.20 - press, p.y) * 0.8);
		colour = mix(colour, round_lit(p.x, 0.030, 0.0, ink * 0.8, 0.0, 0.25, 0.9), refill);
	}
	float stop = tube(p, 0.052, top - 0.005, top + 0.045);
	if (stop > 0.0) {
		colour = mix(colour, round_lit(p.x, 0.052, 0.0, trim, 1.0, 0.2, 0.9), stop);
	}
	if (coiled) {
		float strand = (fract(along * COILS + bend * 0.25) - 0.5) * gap;
		float wire = covers(abs(strand) - 0.0085);
		if (wire > 0.0) {
			vec3 n = normalize(vec3(bend * 0.8, strand / 0.0085 * 0.8, 0.75));
			colour = mix(colour, lit(trim, 1.0, n, vec3(0.0, 0.0, 1.0), vec2(0.0), 0.12, 0.0, 1.0), wire);
		}
	}
	// The cam: a toothed crown that turns, and the button's own teeth above it.
	float crown = 0.074;
	if (abs(p.x) < crown && p.y > 0.30 - press) {
		float round_at = asin(clamp(p.x / crown, -0.999, 0.999));
		float teeth = abs(fract((round_at + cam) * 8.0 / 6.2832) - 0.5) * 0.085;
		float lower_edge = 0.56 - press + teeth;
		float turning = covers(max(0.36 - press - p.y, p.y - lower_edge));
		float rib = smoothstep(0.30, 0.42, abs(fract((round_at + cam) * 8.0 / 6.2832) - 0.5));
		colour = mix(colour, round_lit(p.x, crown, 0.0, mix(glow, vec3(0.9), 0.15), 0.0, 0.2, 1.0 - 0.45 * rib), turning);
		float upper = abs(fract(round_at * 8.0 / 6.2832 + 0.5) - 0.5) * 0.085;
		float pushing = covers(max(0.585 - press + upper - p.y, p.y - COLLAR));
		colour = mix(colour, round_lit(p.x, crown * 0.93, 0.0, vec3(0.80, 0.80, 0.78), 0.0, 0.25, 0.92), pushing);
	}
	return colour * mix(vec3(1.0), body * 1.15, 0.55) * (1.0 - 0.35 * u * u);
}

vec3 barrel(vec2 p, float wide) {
	float slope = p.y < NOSE ? -0.25 : 0.0;
	float u = clamp(p.x / wide, -0.995, 0.995);
	float rings = 0.0;
	if (p.y < -0.34 && p.y > -0.66) {  // grooves for the fingers
		rings = sin((p.y + 0.34) * 98.0);
	}
	if (clear > 0.5) {
		// Light bends in the wall: the inside looks a little wider than it is.
		vec3 seen = inside(vec2(p.x * 0.90, p.y), wide * 0.90);
		vec3 n = normalize(vec3(u, slope, sqrt(1.0 - u * u)));
		vec3 shine = room(reflect(vec3(0.0, 0.0, -1.0), n), 0.03);
		float edge = pow(abs(u), 5.0);
		seen = mix(seen, body * (0.10 + 0.30 * shine), edge * 0.75);
		return seen + shine * (0.055 + 0.40 * pow(1.0 - n.z, 3.0)) + body * 0.012;
	}
	return round_lit(p.x, wide, slope + rings * 0.28, body, metal, mix(0.06, 0.12, metal), 1.0);
}

void fragment() {
	vec2 p = vec2(place.x - centre.x, centre.y - place.y) / half_size;
	p.y -= hop;
	vec3 colour = backdrop(place);
	vec2 s = p - vec2(0.055, -0.060);
	float off = min(max(abs(s.x) - barrel_width(s.y), max(-1.02 - s.y, s.y - COLLAR)), max(abs(s.x) - 0.056, max(-s.y, s.y - size.y + press)));
	colour *= 1.0 - 0.78 * (1.0 - smoothstep(-0.055, 0.085, off));

	float wide = barrel_width(p.y);
	if (abs(p.x) < size.x + 0.03) {
		// The writing point, out only while the pen is clicked out.
		float tip_end = -0.985 - press;
		float sharp = mix(0.006, 0.022, clamp((p.y - tip_end) / 0.060, 0.0, 1.0));
		float tip = tube(p, sharp, tip_end, POINT + 0.01);
		if (tip > 0.0) {
			colour = mix(colour, round_lit(p.x, sharp, -0.2, vec3(0.80, 0.72, 0.55), 1.0, 0.1, 1.0), tip);
		}
		float button_top = size.y - press;
		float corner = 0.030;
		vec2 d = vec2(abs(p.x) - 0.056 + corner, p.y - button_top + corner);
		float button = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - corner;
		float is_button = covers(max(button, COLLAR - p.y));
		if (is_button > 0.0) {
			float tipped = smoothstep(button_top - corner * 1.6, button_top, p.y) * 1.1;
			float hidden = mix(0.45, 1.0, smoothstep(COLLAR, COLLAR + 0.05, p.y));
			colour = mix(colour, round_lit(p.x, 0.056, tipped, trim, 1.0, 0.08, hidden), is_button);
		}
		float is_barrel = tube(p, wide, POINT, COLLAR);
		if (is_barrel > 0.0) {
			colour = mix(colour, barrel(p, wide), is_barrel);
		}
		// Metal rings: at the button, above the nose, at the point.
		float bands = max(tube(p, size.x + 0.004, COLLAR - 0.050, COLLAR + 0.012), tube(p, size.x + 0.003, NOSE - 0.004, NOSE + 0.024));
		bands = max(bands, tube(p, 0.040, POINT - 0.004, POINT + 0.040));
		if (bands > 0.0) {
			float band_wide = p.y < -0.9 ? 0.040 : size.x + 0.004;
			float near_edge = p.y > COLLAR - 0.004 ? 0.7 : 0.0;
			colour = mix(colour, round_lit(p.x, band_wide, near_edge, trim, 1.0, 0.08, 1.0), bands);
		}
		// The clip, standing off the barrel on its right side.
		vec2 c = p - vec2(0.058, 0.48);
		float clip_shadow = 1.0 - smoothstep(-0.012, 0.022, rounded(c - vec2(0.018, -0.02), vec2(0.021, 0.34), 0.02));
		colour *= 1.0 - 0.45 * clip_shadow * is_barrel;
		float clip = covers(rounded(c, vec2(0.021, 0.34), 0.020));
		if (clip > 0.0) {
			float end = smoothstep(-0.27, -0.34, c.y) * 0.7;
			vec3 n = normalize(vec3(0.25 + c.x / 0.021 * 0.45, -end + 0.06, 1.0));
			colour = mix(colour, lit(trim, 1.0, n, vec3(0.0, 0.0, 1.0), vec2(1.0, 0.0), 0.10, 0.25, 1.0), clip);
		}
	}
	colour *= mix(1.0, 0.55, dark);
	COLOR = finished(colour, place, FRAGCOORD.xy, COLOR.a);
}
