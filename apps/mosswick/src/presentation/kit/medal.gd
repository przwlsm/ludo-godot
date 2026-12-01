class_name Medal
extends Control
## A finisher badge: a round medal on a V of ribbon, its metal rim, a star in
## the middle and the number of journeys on the ribbon knot. Locked, it is a
## grey outline with a lock. Data in; nothing goes out.

## Metal colours by badge id.
const METALS := {
	"bronze": Color("#C47A3D"), "silver": Color("#B8C2CC"), "gold": Color("#E8B33C"),
	"platinum": Color("#8FD3DE"), "legend": Color("#9B6BFF"),
}
const RIBBONS := [Color("#D6363A"), Color("#2F79B8")]

var badge_id := "bronze"
var count := 1
var earned := true:
	set(value):
		earned = value
		queue_redraw()


func _init(p_badge_id: String, p_count: int, p_earned: bool, side := 120.0) -> void:
	badge_id = p_badge_id
	count = p_count
	earned = p_earned
	custom_minimum_size = Vector2(side, side * 1.2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y / 1.2)
	var c := Vector2(size.x / 2.0, s * 0.72)
	var r := s * 0.4
	var metal: Color = METALS.get(badge_id, METALS.bronze)
	if not earned:
		metal = Color("#C9B8AD")
	# Ribbon tails above the medal.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var colour: Color = RIBBONS[i] if earned else Color("#DCCFC6")
		var top := Vector2(size.x / 2.0 + side * s * 0.08, 0)
		var inner := c + Vector2(side * s * 0.02, -r * 0.7)
		var outer := c + Vector2(side * s * 0.16, -r * 0.6)
		# Clockwise: top left, top right, then the lower corner on the right.
		var right := inner if inner.x > outer.x else outer
		var left := outer if inner.x > outer.x else inner
		Smooth.polygon(self, PackedVector2Array([top + Vector2(-s * 0.12, 0), top + Vector2(s * 0.12, 0), right, left]), colour)
	# The medal: shadow, rim, face, shine, star.
	Smooth.circle(self, c + Vector2(0, s * 0.03), r, Color(0, 0, 0, 0.15))
	Smooth.circle(self, c, r, metal.darkened(0.25))
	Smooth.circle(self, c, r * 0.84, metal)
	Smooth.circle(self, c + Vector2(-r * 0.3, -r * 0.35), r * 0.22, Color(1, 1, 1, 0.35 if earned else 0.2))
	if earned:
		Smooth.polygon(self, Smooth.star(c, r * 0.5), metal.lightened(0.45))
		Smooth.polygon(self, Smooth.star(c, r * 0.36), metal.darkened(0.1))
		var font := Fonts.display(700)
		var text := "×%d" % count
		var fs := int(r * 0.42)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var plate := Rect2(Vector2(c.x - w / 2.0 - fs * 0.35, c.y + r * 0.62), Vector2(w + fs * 0.7, fs * 1.15))
		Smooth.rounded_rect(self, plate, fs * 0.5, metal.darkened(0.4))
		draw_string(font, Vector2(plate.position.x + fs * 0.35, plate.position.y + fs * 0.88), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	else:
		var icon := r * 0.8
		Glyph.draw(self, "lock", Rect2(c - Vector2(icon, icon) / 2.0, Vector2(icon, icon)), Color("#A88B7C"))
