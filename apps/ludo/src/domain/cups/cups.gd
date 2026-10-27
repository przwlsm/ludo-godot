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
		"throne": {"base": "#8b5a2b", "light": "#c98f55", "gem": ""}},
	{"id": "merchant", "name": "Amber Court", "entry": 250, "prize": 750, "runner_up": 250, "gems": 2,
		"throne": {"base": "#a05a2c", "light": "#e08b4f", "gem": ""}},
	{"id": "knight", "name": "Emerald Palace", "entry": 1000, "prize": 3000, "runner_up": 1000, "gems": 3,
		"throne": {"base": "#8a94a6", "light": "#dfe5ee", "gem": "#5b6b8a"}},
	{"id": "baron", "name": "Ruby Citadel", "entry": 5000, "prize": 15000, "runner_up": 5000, "gems": 5,
		"throne": {"base": "#b8860b", "light": "#ffd76a", "gem": "#c0392b"}},
	{"id": "duke", "name": "Sapphire Keep", "entry": 25000, "prize": 75000, "runner_up": 25000, "gems": 8,
		"throne": {"base": "#1f4e9c", "light": "#6fa3ff", "gem": "#2563eb"}},
	{"id": "king", "name": "Royal Hall", "entry": 75000, "prize": 225000, "runner_up": 75000, "gems": 15,
		"throne": {"base": "#9b1c31", "light": "#ff6b81", "gem": "#e11d48"}},
	{"id": "emperor", "name": "Celestial Spire", "entry": 200000, "prize": 600000, "runner_up": 200000, "gems": 25,
		"throne": {"base": "#4b5563", "light": "#e5f6ff", "gem": "#a5f3fc"}},
	{"id": "legends", "name": "Hall of Legends", "entry": 500000, "prize": 1500000, "runner_up": 500000, "gems": 50,
		"throne": {"base": "#111827", "light": "#fbbf24", "gem": "#f59e0b"}},
]


## The hall with this id, or null.
static func hall(id: String) -> Variant:
	for h: Dictionary in HALLS:
		if h.id == id:
			return h
	return null
