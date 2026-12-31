class_name StudioMirror
extends SubViewport
## The studio's lights as a mirror sees them, painted once for shaders that cover
## much of the screen.


func _init(sharp: float, satin: float) -> void:
	size = Vector2i(512, 256)
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://src/presentation/draw/studio_mirror.gdshader")
	paint.set_shader_parameter("sharp", sharp)
	paint.set_shader_parameter("satin", satin)
	var whole := ColorRect.new()
	whole.size = size
	whole.material = paint
	add_child(whole)
