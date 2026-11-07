class_name Palette
## Every app colour outside the board, from the Royal Ludo Champions design
## (DESIGN.md): Material 3 dark tokens on a midnight-indigo page. Surfaces
## step up from LOWEST to HIGHEST; gold (SECONDARY_C, GOLD_DIM) is for the
## main actions, rewards and the active tab; electric blue (PRIMARY_C) for
## secondary actions; vermilion (TERTIARY_C) for live and urgent states; sky
## blue for gems.
##
## The older names (SURFACE, TEXT, EMERALD_*, YELLOW, ...) map onto these
## tokens so every screen follows. The page tokens are static vars set by
## use_scheme() (one look for Day and Night); the rest are constants. Board and
## dice colours live in BoardThemes and DiceSkins.

const NIGHT := "night"
const DAY := "day"

# ---- the design's tokens ----
const BACKGROUND := Color("#101320")
const LOWEST := Color("#0a0d1a")
const LOW := Color("#181b28")
const CONTAINER := Color("#1c1f2d")
const HIGH := Color("#262937")
const HIGHEST := Color("#313443")
const BRIGHT := Color("#363847")
const ON_SURFACE := Color("#e0e1f4")
const ON_VARIANT := Color("#c3c5d9")
const OUTLINE := Color("#8d90a2")
const OUTLINE_VARIANT := Color("#434656")
const PRIMARY := Color("#b7c4ff")
const PRIMARY_FIXED := Color("#dce1ff")
const ON_PRIMARY := Color("#002681")
const PRIMARY_C := Color("#1e5cff")
const ON_PRIMARY_C := Color("#eeeeff")
const SECONDARY := Color("#ffdb9d")
const SECONDARY_FIXED := Color("#ffdea8")
const SECONDARY_C := Color("#feb700")
const ON_SECONDARY_C := Color("#6b4b00")
const GOLD_DIM := Color("#ffba20")
## The 3D shelf under a gold button.
const GOLD_SHELF := Color("#925900")
const TERTIARY := Color("#ffb3b6")
const TERTIARY_FIXED := Color("#ffdada")
const TERTIARY_C := Color("#d90040")
const ON_TERTIARY := Color("#68001a")
const ON_TERTIARY_C := Color("#ffebeb")
const ERROR := Color("#ffb4ab")
const SKY := Color("#38bdf8")
const MINT := Color("#10b981")

# ---- older names, on the design's tokens ----
const GOLD := GOLD_DIM
const GOLD_LIGHT := SECONDARY_FIXED
const GOLD_DEEP := GOLD_SHELF
## Text on a gold button.
const ON_GOLD := ON_SECONDARY_C
const GREEN_FILL := MINT
const GREEN_LIP := Color("#0a7a55")
const BLUE := PRIMARY_C
const DANGER := TERTIARY_C
const GEM := SKY
const ON_COLOR := Color("#ffffff")
const ON_NAVY := ON_SURFACE
const ON_NAVY_MUTED := ON_VARIANT
const NAVY_RIM := LOWEST
const SCRIM := Color(0.02, 0.03, 0.07, 0.75)
const EMERALD_TOP := BACKGROUND
const EMERALD_BOTTOM := LOWEST
const EMERALD_CARD := CONTAINER
const EMERALD_CARD_HIGH := HIGH
const EMERALD_LINE := Color(1, 1, 1, 0.06)
const EMERALD_TEXT := ON_SURFACE
const EMERALD_MUTED := ON_VARIANT
const BRAND := PRIMARY_C
const BRAND_DEEP := ON_PRIMARY

## The four Ludo colours, as on the design's arena board, and amethyst.
const LUDO_RED := Color("#ff2a55")
const LUDO_GREEN := Color("#00e575")
const LUDO_YELLOW := Color("#ffb800")
const LUDO_BLUE := Color("#1e5cff")
const PURPLE := Color("#8a2be2")
## Midnight ink for text on gold; red for live states; gold for actions.
const INK := LOWEST
const INK_SOFT := HIGH
const PLAY_RED := TERTIARY_C
const YELLOW := SECONDARY_C
const YELLOW_LIGHT := SECONDARY_FIXED
const PINK := TERTIARY
const GLOW_BLUE := PRIMARY_C
const CYAN := Color("#00f0ff")
## Avatar tiles, picked by name so everyone keeps theirs.
const AVATARS := [PRIMARY_C, TERTIARY_C, Color("#b28900"), Color("#008a3e"), Color("#5b3fd6"), Color("#0e7490"), Color("#a3410c")]

const RARITY := {
	"Classic": HIGHEST,
	"Rare": PRIMARY_C,
	"Epic": PURPLE,
	"Legendary": SECONDARY_C,
}

const SEAT_NAMES := {
	"RED": "Red", "GREEN": "Green", "YELLOW": "Yellow", "BLUE": "Blue",
	"PURPLE": "Purple", "ORANGE": "Orange", "PINK": "Pink", "CYAN": "Cyan",
}

static var scheme := NIGHT

# ---- the page ----
static var PAGE_TOP: Color
static var PAGE_BOTTOM: Color
## Text and icons straight on the page.
static var ON_PAGE: Color
static var ON_PAGE_MUTED: Color

# ---- structure ----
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
	# One look whichever scheme is asked for.
	scheme = name
	PAGE_TOP = BACKGROUND
	PAGE_BOTTOM = BACKGROUND
	ON_PAGE = ON_SURFACE
	ON_PAGE_MUTED = ON_VARIANT
	SURFACE = CONTAINER
	SURFACE_LOW = LOW
	SURFACE_HIGH = HIGH
	LIP = LOWEST
	LINE = Color(1, 1, 1, 0.05)
	BORDER = OUTLINE_VARIANT
	SHADOW = Color(0, 0, 0, 0.6)
	TEXT = ON_SURFACE
	MUTED = ON_VARIANT
	SUBTLE = OUTLINE
	NAVY = HIGHEST
	NAVY_HERO_TOP = HIGH
	NAVY_HERO_BOTTOM = LOW
	TRACK = HIGHEST
	GOLD_TEXT = SECONDARY
	GREEN = MINT


static func is_night() -> bool:
	return scheme == NIGHT


static func seat_name(color: String) -> String:
	return SEAT_NAMES.get(color, color.capitalize())


## An avatar colour for a name: the same name always gets the same colour.
static func avatar_color(name: String) -> Color:
	return AVATARS[posmod(hash(name), AVATARS.size())]


static func rarity(name: String) -> Color:
	return RARITY.get(name, SUBTLE)
