class_name BadgeMedallion
extends Control
## A badge's round medallion (Figma "Tactile Badge Grid"): a soft glow, a
## metal rim in the tier's colours, a domed face with a lustrous highlight and
## the badge's icon. Earned gold and celestial ones catch a slow sheen; a
## locked one is a matt grey with a faint icon. Data in; nothing goes out.

## [rim light, rim dark, face light, face dark, icon] per tier.
const TIERS := {
	"bronze": [Color("#E6A877"), Color("#9A5A2E"), Color("#FBE3CF"), Color("#E9B68E"), Color("#8A4B22")],
	"silver": [Color("#E9EEF3"), Color("#8E9BA8"), Color("#FFFFFF"), Color("#D3DCE4"), Color("#4F5E6D")],
	"gold": [Color("#FFE08A"), Color("#C98A1E"), Color("#FFF6D6"), Color("#F5CD62"), Color("#8A5A0A")],
	"celestial": [Color("#C9B8FF"), Color("#5B47C9"), Color("#EAF4FF"), Color("#9FD4F5"), Color("#3A2F8F")],
}
const LOCKED := [Color("#E2D6CE"), Color("#B7A699"), Color("#F4ECE6"), Color("#E3D7CE"), Color("#B9A79A")]

var tier := "bronze"
var icon := "star"
var earned := true
var _time := 0.0


func _init(p_tier: String, p_icon: String, p_earned: bool, side := 118.0) -> void:
	tier = p_tier if TIERS.has(p_tier) else "bronze"
	icon = p_icon
	earned = p_earned
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(earned and (tier == "gold" or tier == "celestial") and not UiFeedback.reduced_motion())


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var colours: Array = TIERS[tier] if earned else LOCKED
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 * 0.9
	if earned:
		Smooth.circle(self, c, r * 1.1, Color(colours[0], 0.25))
	Smooth.circle(self, c + Vector2(0, r * 0.07), r, Color(colours[1], 0.9))
	Smooth.circle(self, c, r, colours[1])
	Smooth.circle(self, c, r * 0.94, colours[0])
	Smooth.circle(self, c + Vector2(0, r * 0.04), r * 0.78, colours[1])
	Smooth.circle(self, c, r * 0.76, colours[3])
	Smooth.circle(self, c + Vector2(0, -r * 0.08), r * 0.66, colours[2])
	Smooth.ellipse(self, c + Vector2(0, -r * 0.46), Vector2(r * 0.42, r * 0.14), Color(1, 1, 1, 0.55 if earned else 0.3))
	if tier == "celestial" and earned:
		for k in 6:
			var a := TAU * k / 6.0 + _time * 0.3
			Smooth.polygon(self, Smooth.star(c + Vector2.from_angle(a) * r * 0.86, r * 0.08), Color.WHITE)
	var side := r * 0.82
	Glyph.draw(self, icon, Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), colours[4] if earned else Color(colours[4], 0.55))
	if earned and _time > 0.0:
		var sweep := fposmod(_time * 0.35, 1.6) - 0.3
		if sweep >= 0.0 and sweep <= 1.0:
			var x := c.x - r + sweep * r * 2.0
			var band := PackedVector2Array()
			for k in 13:
				var y := c.y - r + r * 2.0 * k / 12.0
				var half := sqrt(maxf(0.0, r * r - (y - c.y) * (y - c.y)))
				band.append(Vector2(clampf(x + (y - c.y) * 0.4, c.x - half, c.x + half), y))
			Smooth.line(self, band, Color(1, 1, 1, 0.35), r * 0.16)
