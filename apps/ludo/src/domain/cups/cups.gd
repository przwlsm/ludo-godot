class_name Cups
## The Royal Road: eight cup halls, each a four-player knockout (two semi-finals,
## then a final), every game a heads-up Quick 2. The champion takes the prize,
## the hall's gems and its throne; the runner-up gets the entry back. Mirrors the
## reference app's halls (thrones.ts).

const PLAYERS := 4
## Every cup game: two seats, first to bring two coins home.
const VARIANT := GameVariant.QUICK2

const HALLS := [
	{"id": "village", "name": "Village Green", "entry": 0, "prize": 300, "runner_up": 100, "gems": 1,
		"throne": {"base": "#8a5a32", "light": "#4f8a3c", "gem": "#a8e06a"}},
	{"id": "merchant", "name": "Amber Court", "entry": 250, "prize": 750, "runner_up": 250, "gems": 2,
		"throne": {"base": "#b8733a", "light": "#c4661c", "gem": "#ffb238"}},
	{"id": "knight", "name": "Emerald Palace", "entry": 1000, "prize": 3000, "runner_up": 1000, "gems": 3,
		"throne": {"base": "#c3ccd3", "light": "#17784a", "gem": "#2ee68a"}},
	{"id": "baron", "name": "Ruby Citadel", "entry": 5000, "prize": 15000, "runner_up": 5000, "gems": 5,
		"throne": {"base": "#dcaa44", "light": "#a01a33", "gem": "#ff2d4a"}},
	{"id": "duke", "name": "Sapphire Keep", "entry": 25000, "prize": 75000, "runner_up": 25000, "gems": 8,
		"throne": {"base": "#8fa3c0", "light": "#1d3f91", "gem": "#4a8cff"}},
	{"id": "king", "name": "Royal Hall", "entry": 75000, "prize": 225000, "runner_up": 75000, "gems": 15,
		"throne": {"base": "#e0b04a", "light": "#5b2a86", "gem": "#ff3d7f"}},
	{"id": "emperor", "name": "Celestial Spire", "entry": 200000, "prize": 600000, "runner_up": 200000, "gems": 25,
		"throne": {"base": "#dfe6ee", "light": "#6cbde3", "gem": "#a5f3fc"}},
	{"id": "legends", "name": "Hall of Legends", "entry": 500000, "prize": 1500000, "runner_up": 500000, "gems": 50,
		"throne": {"base": "#1c1c24", "light": "#7a1020", "gem": "#ffb020"}},
]


## The hall with this id, or null.
static func hall(id: String) -> Variant:
	for h: Dictionary in HALLS:
		if h.id == id:
			return h
	return null
