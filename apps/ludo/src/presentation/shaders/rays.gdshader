// Golden rays turning slowly behind a crown or trophy, fading out from the
// centre. Soft-edged, with a warm glow at the heart.
shader_type canvas_item;

uniform vec4 ray_color : source_color = vec4(1.0, 0.843, 0.416, 1.0);
uniform vec2 center = vec2(0.5, 0.5);
uniform float rays = 12.0;
uniform float speed = 0.08;
uniform float strength = 0.35;
uniform float aspect = 1.0;

void fragment() {
	vec2 d = (UV - center) * vec2(aspect, 1.0);
	float r = length(d);
	float angle = atan(d.y, d.x) + TIME * speed;
	float beam = smoothstep(0.35, 0.95, 0.5 + 0.5 * cos(angle * rays));
	float falloff = exp(-r * 2.6);
	float heart = exp(-r * r * 22.0);
	// Fade out well before the rectangle's edges, so no hard border ever shows.
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float alpha = (beam * falloff * strength + heart * 0.45) * ray_color.a * smoothstep(0.0, 0.22, edge);
	COLOR = vec4(ray_color.rgb, alpha);
}
