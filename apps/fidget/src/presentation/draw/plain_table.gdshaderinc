// Only the table, for toys that are real 3D models.

#include "res://src/presentation/draw/studio.gdshaderinc"

void fragment() {
	COLOR = finished(backdrop(place), place, FRAGCOORD.xy, COLOR.a);
}
