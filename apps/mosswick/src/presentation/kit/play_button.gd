class_name PlayButton
extends CandyButton
## The big PLAY from the Figma district map: a small "READY?" over a large
## PLAY, a soft disc with a play triangle on the left, and a level tag
## ("Lv. 14") on its top right corner.

const TAG := Color("#7A3E1C")

var kicker := ""
var tag := ""


func _init(p_label := "PLAY", p_kicker := "READY?", p_tag := "", p_tone := Tones.LEAF, p_icon := "play") -> void:
	super(p_label, p_tone, p_icon, 128.0)
	kicker = p_kicker
	tag = p_tag
	font_size = 54
	custom_minimum_size = Vector2(450, 128)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	accessibility_name = "%s %s" % [p_label, p_tag] if p_tag != "" else p_label


func _draw_content(face_rect: Rect2) -> void:
	var ink := Tones.text(tone)
	var mid := face_rect.get_center()
	var disc_r := face_rect.size.y * 0.29
	var disc := Vector2(face_rect.position.x + face_rect.size.y * 0.62, mid.y)
	Smooth.circle(self, disc, disc_r, Color(1, 1, 1, 0.2))
	Smooth.ring(self, disc, disc_r - 1.0, 2.0, Color(1, 1, 1, 0.35))
	var nudge := Vector2(disc_r * 0.06, 0) if icon_name == "play" else Vector2.ZERO
	Glyph.draw(self, icon_name, Rect2(disc - Vector2(disc_r, disc_r) * 0.52 + nudge, Vector2(disc_r, disc_r) * 1.04), ink)
	var big := Fonts.display(700)
	var small := Fonts.caps(800, 3)
	var small_size := Fonts.TINY - 1
	var big_w := big.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var small_w := small.get_string_size(kicker, HORIZONTAL_ALIGNMENT_LEFT, -1, small_size).x
	var text_x := disc.x + disc_r + (face_rect.end.x - disc.x - disc_r - big_w) / 2.0 - 10.0
	var base := mid.y + font_size * 0.52
	if kicker != "":
		draw_string(small, Vector2(text_x + (big_w - small_w) / 2.0, mid.y - font_size * 0.28), kicker, HORIZONTAL_ALIGNMENT_LEFT, -1, small_size, Color(ink, 0.82))
	else:
		base = mid.y + font_size * 0.36
	var shadow := Tones.outline(tone)
	if shadow.a > 0.0:
		draw_string(big, Vector2(text_x, base + 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(shadow, 0.4))
	draw_string(big, Vector2(text_x, base), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	if tag != "":
		var tag_font := Fonts.display(700)
		var tag_size := Fonts.TINY + 1
		var tw := tag_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x
		var box := Rect2(Vector2(size.x - tw - 56.0, -24.0), Vector2(tw + 36.0, 46.0))
		Smooth.rounded_rect(self, Rect2(box.position + Vector2(0, 4), box.size), 16.0, Color(0, 0, 0, 0.2))
		Smooth.rounded_rect(self, box, 16.0, TAG)
		draw_string(tag_font, Vector2(box.position.x + 18.0, box.get_center().y + tag_size * 0.36), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, Color.WHITE)
