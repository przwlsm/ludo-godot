class_name Cosmetics
## Boards, dice, tables and signature pawns a player can own: ids, names, rarity and, for items
## sold in the Theme Store, a price in coins or gems. How each one looks lives
## in presentation. Everyone owns the defaults. A table is the world the board
## is played in.

const BOARD := "board"
const DICE := "dice"
const TABLE := "table"
## A signature pawn: the player's own pieces wear its crown in a match.
const PAWN := "pawn"

const DEFAULT_BOARD := "classic"
const DEFAULT_DICE := "ivory"
const DEFAULT_TABLE := "classic-table"
const DEFAULT_PAWN := "classic-pawn"
## The plain hall with the flat board: the one table without a 3D world.
const CLASSIC_TABLE := "royal-table"
const COINS := "coins"
const GEMS := "gems"

## Tables everyone owns from the start.
const FREE_TABLES := ["elemental-isles", "clockwork-citadel", "sunken-temple", "hero-keep", "classic-table", "royal-table", "sky-kingdom"]
## Testing: every table theme is owned by everyone. Set to false to sell them
## in the Theme Store at their prices again.
const ALL_TABLES_FREE := true

const ITEMS := {
	"classic": {"kind": BOARD, "name": "Arcade Classic", "rarity": "Classic"},
	"ocean": {"kind": BOARD, "name": "Ocean Blue", "rarity": "Rare", "price": 2500, "currency": COINS},
	"forest": {"kind": BOARD, "name": "Forest Retreat", "rarity": "Rare", "price": 2500, "currency": COINS},
	"sunset": {"kind": BOARD, "name": "Desert Gold", "rarity": "Rare", "price": 3500, "currency": COINS},
	"heritage": {"kind": BOARD, "name": "Heritage Wood", "rarity": "Epic", "price": 2500, "currency": COINS},
	"neon": {"kind": BOARD, "name": "Neon Arcade", "rarity": "Epic", "price": 7500, "currency": COINS},
	"obsidian": {"kind": BOARD, "name": "Obsidian Gold", "rarity": "Legendary", "price": 600, "currency": GEMS},
	"royal": {"kind": BOARD, "name": "Royal Palace", "rarity": "Legendary", "price": 480, "currency": GEMS},
	"ivory": {"kind": DICE, "name": "Ivory Original", "rarity": "Classic"},
	"ruby": {"kind": DICE, "name": "Ruby Red", "rarity": "Rare", "price": 2000, "currency": COINS},
	"mint": {"kind": DICE, "name": "Fresh Mint", "rarity": "Rare", "price": 2000, "currency": COINS},
	"gold": {"kind": DICE, "name": "Golden Hour", "rarity": "Epic", "price": 2400, "currency": COINS},
	"galaxy": {"kind": DICE, "name": "Galaxy", "rarity": "Epic", "price": 5000, "currency": COINS},
	"midnight": {"kind": DICE, "name": "Midnight Metal", "rarity": "Legendary", "price": 240, "currency": GEMS},
	"royal-dice": {"kind": DICE, "name": "Royal Crest", "rarity": "Legendary", "price": 1200, "currency": COINS},
	"aurora": {"kind": DICE, "name": "Aurora Crystal", "rarity": "Legendary", "price": 240, "currency": GEMS},
	"classic-pawn": {"kind": PAWN, "name": "Classic Pawn", "rarity": "Classic"},
	"ruby-regent": {"kind": PAWN, "name": "Ruby Regent", "rarity": "Legendary", "price": 220, "currency": GEMS},
	"ivory-crown": {"kind": PAWN, "name": "Ivory Crown", "rarity": "Epic", "price": 9000, "currency": COINS},
	"obsidian-king": {"kind": PAWN, "name": "Obsidian King", "rarity": "Legendary", "price": 260, "currency": GEMS},
	"emerald-crown": {"kind": PAWN, "name": "Emerald Crown", "rarity": "Rare", "price": 4000, "currency": COINS},
	"sapphire-crown": {"kind": PAWN, "name": "Sapphire Crown", "rarity": "Rare", "price": 4000, "currency": COINS},
	"gold-crown": {"kind": PAWN, "name": "Gold Crown", "rarity": "Epic", "price": 140, "currency": GEMS},
	"elemental-isles": {"kind": TABLE, "name": "Elemental Isles", "rarity": "Legendary"},
	"clockwork-citadel": {"kind": TABLE, "name": "Clockwork Citadel", "rarity": "Legendary"},
	"sunken-temple": {"kind": TABLE, "name": "Sunken Temple", "rarity": "Legendary"},
	"hero-keep": {"kind": TABLE, "name": "Champions' Keep", "rarity": "Legendary"},
	"classic-table": {"kind": TABLE, "name": "Classic Table", "rarity": "Classic"},
	"royal-table": {"kind": TABLE, "name": "Royal Hall", "rarity": "Classic"},
	"sky-kingdom": {"kind": TABLE, "name": "Sky Kingdom", "rarity": "Rare"},
	"pirate-cove": {"kind": TABLE, "name": "Pirate Cove", "rarity": "Rare", "price": 4000, "currency": COINS},
	"medieval-village": {"kind": TABLE, "name": "Medieval Village", "rarity": "Rare", "price": 5000, "currency": COINS},
	"desert-oasis": {"kind": TABLE, "name": "Desert Oasis", "rarity": "Rare", "price": 6000, "currency": COINS},
	"winter-wonderland": {"kind": TABLE, "name": "Winter Wonderland", "rarity": "Epic", "price": 9000, "currency": COINS},
	"sakura-garden": {"kind": TABLE, "name": "Sakura Garden", "rarity": "Epic", "price": 12000, "currency": COINS},
	"haunted-night": {"kind": TABLE, "name": "Haunted Night", "rarity": "Epic", "price": 150, "currency": GEMS},
	"candy-land": {"kind": TABLE, "name": "Candy Land", "rarity": "Epic", "price": 180, "currency": GEMS},
	"space-station": {"kind": TABLE, "name": "Space Station", "rarity": "Legendary", "price": 280, "currency": GEMS},
	"volcano-forge": {"kind": TABLE, "name": "Volcano Forge", "rarity": "Legendary", "price": 350, "currency": GEMS},
}


static func is_known(id: String) -> bool:
	return ITEMS.has(id)


static func kind_of(id: String) -> String:
	return ITEMS[id].kind if ITEMS.has(id) else ""


static func name_of(id: String) -> String:
	return ITEMS[id].name if ITEMS.has(id) else id


static func rarity_of(id: String) -> String:
	return ITEMS[id].rarity if ITEMS.has(id) else ""


## The store price, or 0 for items that are not sold (the free defaults).
static func price_of(id: String) -> int:
	return ITEMS[id].get("price", 0) if ITEMS.has(id) else 0


static func currency_of(id: String) -> String:
	return ITEMS[id].get("currency", COINS) if ITEMS.has(id) else COINS


static func defaults() -> Array[String]:
	var out: Array[String] = [DEFAULT_BOARD, DEFAULT_DICE, DEFAULT_PAWN]
	out.append_array(FREE_TABLES)
	if ALL_TABLES_FREE:
		for id in ids_of(TABLE):
			if not out.has(id):
				out.append(id)
	return out


## Every id of one kind, in catalogue order.
static func ids_of(kind: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in ITEMS:
		if ITEMS[id].kind == kind:
			out.append(id)
	return out
