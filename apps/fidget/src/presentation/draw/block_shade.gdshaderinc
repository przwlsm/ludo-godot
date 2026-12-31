// Soft shadows of things that stand on a board. Include after studio.gdshaderinc.

// How much light a block takes that stands `high` over this place.
float shade_of(vec2 p, vec2 middle, vec2 half_box, float corner, float high) {
	vec2 away = vec2(0.42, 0.50) * high;
	float edge = rounded(p - middle - away * 0.5, half_box + away * 0.35, corner + high * 0.2);
	return 1.0 - 0.80 * (1.0 - smoothstep(-0.10 - high * 0.22, 0.05 + high * 0.40, edge));
}
