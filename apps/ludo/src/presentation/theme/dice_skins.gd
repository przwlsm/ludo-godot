class_name DiceSkins
## How each dice cosmetic looks. Ids match Cosmetics.ITEMS.

const SKINS := {
	"ivory": {"face": "#fffdf7", "pip": "#1f2a44", "one": "#e0383e", "gloss": 0.25},
	"ruby": {"face": "#e5485f", "pip": "#fff4f2", "one": "#fff4f2", "gloss": 0.18},
	"mint": {"face": "#8fe3c8", "pip": "#14524a", "one": "#14524a", "gloss": 0.3},
	"gold": {"face": "#f6c75c", "pip": "#5b3613", "one": "#5b3613", "gloss": 0.15, "metal": 0.55},
	"galaxy": {"face": "#6d4fc4", "pip": "#fbefff", "one": "#ffd36e", "gloss": 0.2},
	"midnight": {"face": "#222c3e", "pip": "#ecc979", "one": "#ecc979", "gloss": 0.22, "metal": 0.35},
	"royal-dice": {"face": "#4a2a6b", "pip": "#ffd98a", "one": "#ffd98a", "gloss": 0.16, "metal": 0.2},
	"aurora": {"face": "#7fe0c4", "pip": "#e8b84a", "one": "#e8b84a", "gloss": 0.05, "glass": true},
}


static func face(id: String) -> Color:
	return Color(_skin(id).face)


static func pip(id: String) -> Color:
	return Color(_skin(id).pip)


## Colour of the single pip on the one face (red on a classic dice).
static func one(id: String) -> Color:
	return Color(_skin(id).one)


static func roughness(id: String) -> float:
	return _skin(id).gloss


static func metallic(id: String) -> float:
	return _skin(id).get("metal", 0.0)


## Glass skins are see-through, with a soft inner glow.
static func glass(id: String) -> bool:
	return _skin(id).get("glass", false)


static func _skin(id: String) -> Dictionary:
	return SKINS.get(id, SKINS.ivory)
