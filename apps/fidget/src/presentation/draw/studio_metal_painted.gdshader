// The same as studio_metal, with its lamps from a StudioMirror.
shader_type spatial;
render_mode unshaded;

#define OWN_VERTEX
#include "res://src/presentation/draw/studio.gdshaderinc"
#include "res://src/presentation/draw/studio_mirror.gdshaderinc"
#define PAINTED
#include "res://src/presentation/draw/studio_metal.gdshaderinc"
