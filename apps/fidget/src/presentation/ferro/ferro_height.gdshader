// The liquid's height (mm) in red and green, from its lumps. Lumps side by side
// make one smooth puddle; each magnetised one also carries a spike. Blue tells
// where liquid is near enough to be seen, so the rest needs no searching.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

const float RANGE = 12.0;

uniform vec4 lumps[36];  // where, and how far the tip leans (mm, y down)
uniform float talls[36];
uniform vec2 size = vec2(56.0, 94.0);
uniform float apart = 5.0;
uniform vec4 patch_at = vec4(-28.0, -47.0, 28.0, 47.0);  // where any liquid is

void fragment() {
	vec2 at = (UV - 0.5) * size;
	// Room for the edge of the pool, and for spikes drawn up the screen.
	bool empty = at.x < patch_at.x - 10.0 || at.x > patch_at.z + 10.0 || at.y < patch_at.y - 14.0 || at.y > patch_at.w + 10.0;
	float reach = apart * 1.7;
	float foot = apart * 0.62;
	float together = 0.0;
	float raised = 0.0;
	float spikes = 0.0;
	float seen = 0.0;
	for (int i = 0; !empty && i < 36; i++) {
		vec2 off = at - lumps[i].xy;
		float far = dot(off, off);
		if (far > 260.0) {
			continue;
		}
		// Heights are drawn up the screen, so what stands below here may cover it.
		if (abs(off.x) < 9.0 && off.y < 9.0) {
			seen = 1.0;
		}
		float w = max(1.0 - far / (reach * reach), 0.0);
		w *= w;
		together += w;
		float tall = talls[i];
		raised += w * tall;
		if (tall > 0.01 && far < 80.0) {
			// The higher up a spike, the further it has leaned over.
			float up = clamp(1.0 - sqrt(far) / (foot * 1.6), 0.0, 1.0);
			for (int k = 0; k < 2; k++) {
				up = max(1.0 - length(off - lumps[i].zw * up) / foot, 0.0);
			}
			vec2 leaned = off - lumps[i].zw * up;
			float t = clamp((sqrt(dot(leaned, leaned) + 0.05) - 0.12) / foot, 0.0, 1.0);
			// Straight sides, a worn tip, and a foot that runs out into the pool.
			float cone = (1.0 - t) * (1.0 - t * t * 0.35) - 0.16 * t * (1.0 - t);
			spikes = max(spikes, tall * cone * apart * 1.35);
		}
	}
	float u = clamp((together - 0.55) / 0.80, 0.0, 1.0);
	float pool = u * (2.0 - u) * 1.6;
	float mound = raised / max(together, 0.5) * 2.2;
	float h = pool + (mound + spikes) * smoothstep(0.0, 0.5, u);
	float code = floor(clamp(h / RANGE, 0.0, 1.0) * 65535.0 + 0.5);
	float high = floor(code / 256.0);
	COLOR = vec4(high / 255.0, (code - high * 256.0) / 255.0, seen, 1.0);
}
