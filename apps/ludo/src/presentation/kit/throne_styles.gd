class_name ThroneStyles
## Each hall's own look, so no two thrones are alike: the throne's frame,
## trim, velvet, gems, dais and crest (see ThroneModel), and the colours of
## its card on the Royal Road (top, bottom and accent).
##
## `metal` is how metallic the frame is (0 for wood); `crest` picks what
## crowns the throne's back.

const STYLES := {
	"village": {"tagline": "Where every legend begins.", "crest": "leaves",
		"frame": "#8a5a32", "trim": "#c99a5c", "metal": 0.0, "velvet": "#4f8a3c", "gem": "#a8e06a", "dais": "#6b4a2b",
		"top": "#3e6a33", "bottom": "#15301a", "accent": "#b9e07a"},
	"merchant": {"tagline": "Traders' gold, won at dusk.", "crest": "orbs",
		"frame": "#b8733a", "trim": "#f0b468", "metal": 0.7, "velvet": "#c4661c", "gem": "#ffb238", "dais": "#9c7a54",
		"top": "#8a4a1c", "bottom": "#2e1608", "accent": "#ffc56b"},
	"knight": {"tagline": "Silver halls of the knightly order.", "crest": "crown",
		"frame": "#d5dde3", "trim": "#f4f7f9", "metal": 0.6, "velvet": "#17784a", "gem": "#2ee68a", "dais": "#dfe4e1",
		"top": "#1d6846", "bottom": "#0a2a1c", "accent": "#7af0b4"},
	"baron": {"tagline": "Red walls. Redder stakes.", "crest": "battlements",
		"frame": "#dcaa44", "trim": "#ffd76a", "metal": 0.8, "velvet": "#a01a33", "gem": "#ff2d4a", "dais": "#5a2028",
		"top": "#7a1626", "bottom": "#26060d", "accent": "#ff8a98"},
	"duke": {"tagline": "Blue banners over the high keep.", "crest": "spires",
		"frame": "#a9bad2", "trim": "#e2ecff", "metal": 0.7, "velvet": "#1d3f91", "gem": "#4a8cff", "dais": "#3a4660",
		"top": "#1f3f86", "bottom": "#08132e", "accent": "#94bfff"},
	"king": {"tagline": "The whole court bows to one name.", "crest": "royal",
		"frame": "#e0b04a", "trim": "#ffe08a", "metal": 0.85, "velvet": "#5b2a86", "gem": "#ff3d7f", "dais": "#3d2357",
		"top": "#4b2273", "bottom": "#160926", "accent": "#dcb2ff"},
	"emperor": {"tagline": "A throne among the stars.", "crest": "wings",
		"frame": "#eef2f7", "trim": "#bfe9ff", "metal": 0.4, "velvet": "#6cbde3", "gem": "#a5f3fc", "dais": "#f0f4f8",
		"top": "#2f6497", "bottom": "#0b1834", "accent": "#c9f1ff"},
	"legends": {"tagline": "Earned, never bought.", "crest": "sunburst",
		"frame": "#1c1c24", "trim": "#f5c04a", "metal": 0.45, "velvet": "#7a1020", "gem": "#ffb020", "dais": "#15151b",
		"top": "#3c2c0e", "bottom": "#080705", "accent": "#ffd36b"},
}


static func of(hall_id: String) -> Dictionary:
	return STYLES.get(hall_id, STYLES.village)


static func color(hall_id: String, key: String) -> Color:
	return Color(of(hall_id)[key])
