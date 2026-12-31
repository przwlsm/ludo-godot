// The bare table.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://src/presentation/draw/studio.gdshaderinc"

void fragment() {
	COLOR = finished(table(place / area), place, FRAGCOORD.xy, 1.0);
}
