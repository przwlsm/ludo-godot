class_name RoundedPicture
extends TextureRect
## A painting that fills its box (cropped, never stretched) with rounded
## corners, for scene cards and district cards. `dim` greys it for locked items.

const SHADER := """
shader_type canvas_item;
uniform vec2 box_size = vec2(100.0);
uniform float radius = 24.0;
uniform float dim = 0.0;
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec4 colour = texture(TEXTURE, UV);
	float grey = dot(colour.rgb, vec3(0.3, 0.59, 0.11));
	colour.rgb = mix(colour.rgb, vec3(grey) * 0.85 + 0.12, dim);
	vec2 p = local;
	vec2 q = abs(p - box_size * 0.5) - (box_size * 0.5 - vec2(radius));
	float d = length(max(q, 0.0)) - radius;
	colour.a *= clamp(0.5 - d, 0.0, 1.0);
	COLOR = colour;
}
"""

static var _shader: Shader

var radius: float


func _init(picture: Texture2D, p_radius := Palette.RADIUS_SMALL, dim := 0.0) -> void:
	texture = picture
	radius = p_radius
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var shader_material := ShaderMaterial.new()
	shader_material.shader = _shader
	shader_material.set_shader_parameter("radius", radius)
	shader_material.set_shader_parameter("dim", dim)
	material = shader_material
	resized.connect(_on_resized)


## Loads a picture from a res:// path, or null when it is missing.
static func load_texture(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _on_resized() -> void:
	(material as ShaderMaterial).set_shader_parameter("box_size", size)
