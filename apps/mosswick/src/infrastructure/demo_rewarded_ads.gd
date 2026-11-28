class_name DemoRewardedAds
extends RewardedAds
## Adapter for debug builds only: a stand-in "ad" (a dark screen with a short
## countdown) so the rewarded flows can be tried on a phone before the AdMob
## plugin is set up. The composition root never uses it in a release build.

const SECONDS := 3


func available() -> bool:
	return Engine.get_main_loop() is SceneTree


func show_ad(placement: String) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var layer := CanvasLayer.new()
	layer.layer = 100
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.06, 0.05, 0.94)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var label := Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", Color.WHITE)
	shade.add_child(label)
	tree.root.add_child(layer)
	for left in range(SECONDS, 0, -1):
		label.text = "Demo ad\n(%s)\n\n%d" % [placement.replace("_", " "), left]
		await tree.create_timer(1.0).timeout
	layer.queue_free()
	return true
