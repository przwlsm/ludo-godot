class_name BoardThemes
## How each board cosmetic looks: frame, tiles and seat colours. Ids match
## Cosmetics.ITEMS.

## Soft printed-board colours, as in the Royal Road design.
const _CLASSIC_SEATS := {"RED": "#d0574e", "GREEN": "#4f9a64", "YELLOW": "#e6b33f", "BLUE": "#4a7cad"}

const THEMES := {
	"classic": {"frame": "#c9a26a", "tile": "#fbf6ea", "line": "#ece3d2", "star": "#d9c49a", "seats": _CLASSIC_SEATS},
	"ocean": {"frame": "#2f78a8", "tile": "#eefbff", "line": "#cfe9f3", "star": "#8cc3d8", "seats": _CLASSIC_SEATS},
	"forest": {"frame": "#6f5235", "tile": "#f4f3df", "line": "#dedcc0", "star": "#b6b48a", "seats": _CLASSIC_SEATS},
	"sunset": {"frame": "#b8683b", "tile": "#fff3e0", "line": "#f0dcc0", "star": "#ddb486", "seats": _CLASSIC_SEATS},
	"heritage": {
		"frame": "#7a5230", "tile": "#efe4ca", "line": "#d9c9a6", "star": "#b49a6c",
		"seats": {"RED": "#b5473a", "GREEN": "#3d7a50", "YELLOW": "#d9a62a", "BLUE": "#2d6185"},
	},
	"neon": {
		"frame": "#6d3ae0", "tile": "#e8eeff", "line": "#c9d3f5", "star": "#9aa8e6",
		"seats": {"RED": "#ff4f8f", "GREEN": "#2fe0b0", "YELLOW": "#f7d94a", "BLUE": "#6476ff"},
	},
	"obsidian": {
		"frame": "#2b2e33", "tile": "#f1ebdc", "line": "#ddd3bd", "star": "#b8a272",
		"seats": {"RED": "#cf6d73", "GREEN": "#5fa98c", "YELLOW": "#d6b25e", "BLUE": "#6f8fc2"},
	},
	"royal": {
		"frame": "#b8892f", "tile": "#fff4dc", "line": "#efdcb5", "star": "#d4b06a",
		"seats": {"RED": "#e0557a", "GREEN": "#2fb895", "YELLOW": "#eab43c", "BLUE": "#7f7cf0"},
	},
}

## Seats five to eight, the same on every board.
const _EXTRA_SEATS := {"PURPLE": "#a77bea", "ORANGE": "#f26b1d", "PINK": "#f472b6", "CYAN": "#22d3ee"}


static func frame(id: String) -> Color:
	return Color(_theme(id).frame)


static func tile(id: String) -> Color:
	return Color(_theme(id).tile)


static func line(id: String) -> Color:
	return Color(_theme(id).line)


static func star(id: String) -> Color:
	return Color(_theme(id).star)


static func seat(id: String, color: String) -> Color:
	var seats: Dictionary = _theme(id).seats
	return Color(seats.get(color, _EXTRA_SEATS.get(color, "#888888")))


static func _theme(id: String) -> Dictionary:
	return THEMES.get(id, THEMES.classic)
