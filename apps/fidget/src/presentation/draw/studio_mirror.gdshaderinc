// The studio as StudioMirror painted it: one look instead of working out every
// lamp. Include after studio.gdshaderinc.

uniform sampler2D studio : filter_linear, repeat_disable;

vec3 painted_room(vec3 d, float half_of) {
	vec2 q = clamp((d.xy / (1.0 + max(d.z, -0.6)) + tilt) * 0.25 + 0.5, vec2(0.01), vec2(0.99));
	vec3 light = textureLod(studio, vec2((q.x + half_of) * 0.5, q.y), 0.0).rgb;
	return light * light * 4.0;
}
