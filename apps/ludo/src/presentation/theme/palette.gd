class_name Palette
## Every app colour outside the board, after the Royal Road design:
##
## Day (cream): warm cream pages with white rounded cards and near-black text,
##   for the list screens (Home, Cups, Store, Friends, Settings).
## Night: the same screens on deep emerald with lighter green cards.
## Immersive screens (the table, matchmaking, the player card, the halls) are
##   always emerald: EMERALD_* below, the same in both schemes.
## Gold is the one accent: main actions, rewards, highlights. The Ludo colours
## are soft and earthy, as on a printed board.
##
## Colours that change with the scheme are static vars, set by use_scheme();
## the rest are constants. Screens read these tokens, never raw colours, and are
## rebuilt when the scheme changes. Board and dice colours live in BoardThemes
## and DiceSkins and are the same by day and night: they are the game.

const NIGHT := "night"
const DAY := "day"

# ---- the same in both schemes ----
const GOLD := Color("#efc45a")
const GOLD_LIGHT := Color("#f6d98a")
const GOLD_DEEP := Color("#c99a2e")
## Text on a gold button: a deep brown.
const ON_GOLD := Color("#3a2a08")
const GREEN_FILL := Color("#3fae6a")
const GREEN_LIP := Color("#2a7a4a")
const BLUE := Color("#4a78a8")
const DANGER := Color("#c8504a")
const GEM := Color("#5a9ad6")
const ON_COLOR := Color("#ffffff")
const ON_NAVY := Color("#ffffff")
const ON_NAVY_MUTED := Color("#a9c2b4")
const NAVY_RIM := Color("#0b1a12")
const SCRIM := Color(0.02, 0.06, 0.04, 0.72)

## The immersive emerald: the page gradient, its cards, their edges and text.
const EMERALD_TOP := Color("#22432f")
const EMERALD_BOTTOM := Color("#0f2118")
const EMERALD_CARD := Color("#1e3a2b")
const EMERALD_CARD_HIGH := Color("#28483a")
const EMERALD_LINE := Color(1, 1, 1, 0.09)
const EMERALD_TEXT := Color("#ffffff")
const EMERALD_MUTED := Color("#9fb8aa")
## The brand green: active tabs, icon tiles, the hero cards on cream.
const BRAND := Color("#2f5d43")
const BRAND_DEEP := Color("#1d3d2c")

## The four Ludo colours (soft, as printed on a board) and purple.
const LUDO_RED := Color("#d0574e")
const LUDO_GREEN := Color("#4f9a64")
const LUDO_YELLOW := Color("#e6b33f")
const LUDO_BLUE := Color("#4a7cad")
const PURPLE := Color("#7a5aa6")
## Avatar tiles: earthy colours, picked by name so everyone keeps theirs.
const AVATARS := [Color("#9a6a56"), Color("#7a5aa6"), Color("#b7883e"), Color("#8a8a84"), Color("#4a7cad"), Color("#5f8a5f"), Color("#b0625a")]

const RARITY := {
	"Classic": Color("#8a9188"),
	"Rare": Color("#4a7cad"),
	"Epic": Color("#7a5aa6"),
	"Legendary": Color("#c99a2e"),
}

const SEAT_NAMES := {
	"RED": "Red", "GREEN": "Green", "YELLOW": "Yellow", "BLUE": "Blue",
	"PURPLE": "Purple", "ORANGE": "Orange", "PINK": "Pink", "CYAN": "Cyan",
}

static var scheme := NIGHT

# ---- 60%: the page ----
static var PAGE_TOP: Color
static var PAGE_BOTTOM: Color
## Text and icons straight on the page.
static var ON_PAGE: Color
static var ON_PAGE_MUTED: Color

# ---- 30%: structure ----
static var SURFACE: Color
static var SURFACE_LOW: Color
static var SURFACE_HIGH: Color
## The lip under a card or outline button.
static var LIP: Color
static var LINE: Color
static var BORDER: Color
static var SHADOW: Color
static var TEXT: Color
static var MUTED: Color
static var SUBTLE: Color
## Secondary buttons and selected options.
static var NAVY: Color
## The one hero card per screen.
static var NAVY_HERO_TOP: Color
static var NAVY_HERO_BOTTOM: Color
## Off state of switches and empty bars.
static var TRACK: Color
## Gold and green used as text on a card.
static var GOLD_TEXT: Color
static var GREEN: Color


static func _static_init() -> void:
	use_scheme(NIGHT)


static func use_scheme(name: String) -> void:
	scheme = name
	if name == DAY:
		PAGE_TOP = Color("#f6f3ec")
		PAGE_BOTTOM = Color("#f1ede4")
		ON_PAGE = Color("#1f2a23")
		ON_PAGE_MUTED = Color("#8a9089")
		SURFACE = Color("#ffffff")
		SURFACE_LOW = Color("#f3efe6")
		SURFACE_HIGH = Color("#ece7dc")
		LIP = Color("#ddd6c8")
		LINE = Color(0.12, 0.16, 0.13, 0.08)
		BORDER = Color(0.12, 0.16, 0.13, 0.12)
		SHADOW = Color(0.1, 0.12, 0.08, 0.06)
		TEXT = Color("#1f2a23")
		MUTED = Color("#46514a")
		SUBTLE = Color("#8a9089")
		NAVY = BRAND
		NAVY_HERO_TOP = Color("#2c5640")
		NAVY_HERO_BOTTOM = Color("#173325")
		TRACK = Color("#ddd7ca")
		GOLD_TEXT = Color("#a87a1a")
		GREEN = Color("#2f7a4c")
	else:
		PAGE_TOP = Color("#18301f")
		PAGE_BOTTOM = Color("#0f2118")
		ON_PAGE = Color("#ffffff")
		ON_PAGE_MUTED = Color("#9fb8aa")
		SURFACE = Color("#1e3a2b")
		SURFACE_LOW = Color("#183223")
		SURFACE_HIGH = Color("#28483a")
		LIP = Color("#0e1f16")
		LINE = Color(1, 1, 1, 0.07)
		BORDER = Color(1, 1, 1, 0.12)
		SHADOW = Color(0, 0, 0, 0.3)
		TEXT = Color("#ffffff")
		MUTED = Color("#d5e2da")
		SUBTLE = Color("#9fb8aa")
		NAVY = Color("#2f5d43")
		NAVY_HERO_TOP = Color("#2c5640")
		NAVY_HERO_BOTTOM = Color("#173325")
		TRACK = Color("#2c4a3a")
		GOLD_TEXT = Color("#efc45a")
		GREEN = Color("#7fd19a")


static func is_night() -> bool:
	return scheme == NIGHT


static func seat_name(color: String) -> String:
	return SEAT_NAMES.get(color, color.capitalize())


## An avatar colour for a name: the same name always gets the same colour.
static func avatar_color(name: String) -> Color:
	return AVATARS[posmod(hash(name), AVATARS.size())]


static func rarity(name: String) -> Color:
	return RARITY.get(name, SUBTLE)
