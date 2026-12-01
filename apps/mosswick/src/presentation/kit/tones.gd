class_name Tones
## Colour sets for buttons and ribbons: face, lip (the darker 3D edge), text,
## text outline. One table, so every widget in a tone matches.

## GLASS is the night look: dark glass in a gold ring, cream icon and words.
enum { LEAF, FOREST, HONEY, TERRACOTTA, SKY, WOOD, CREAM, BERRY, PEACH, WHITE, GLASS }

const SETS := {
	LEAF: [Palette.LEAF, Palette.LEAF_DARK, Palette.INK_ON_DARK, Palette.LEAF_DARK],
	FOREST: [Palette.FOREST, Palette.FOREST_DARK, Palette.INK_ON_DARK, Palette.FOREST_DARK],
	HONEY: [Palette.HONEY, Palette.HONEY_DARK, Palette.INK_ON_DARK, Palette.HONEY_DARK],
	TERRACOTTA: [Palette.TERRACOTTA, Palette.TERRACOTTA_DARK, Palette.INK_ON_DARK, Palette.TERRACOTTA_DARK],
	SKY: [Palette.SKY, Palette.SKY_DARK, Palette.INK_ON_DARK, Palette.SKY_DARK],
	WOOD: [Palette.WOOD, Palette.WOOD_DARK, Palette.INK_ON_DARK, Palette.WOOD_DARK],
	CREAM: [Palette.CREAM, Palette.CREAM_DARK, Palette.INK, Color(0, 0, 0, 0)],
	BERRY: [Palette.BERRY, Palette.BERRY_DARK, Palette.INK_ON_DARK, Palette.BERRY_DARK],
	PEACH: [Palette.CARD_PEACH, Palette.CREAM_DARK, Palette.FOREST, Color(0, 0, 0, 0)],
	WHITE: [Palette.CARD, Palette.CARD_LINE, Palette.WOOD, Color(0, 0, 0, 0)],
	GLASS: [Palette.GLASS, Palette.GLASS_DARK, Palette.NIGHT_INK, Color(0, 0, 0, 0)],
}


static func face(tone: int) -> Color:
	return SETS.get(tone, SETS[LEAF])[0]


static func lip(tone: int) -> Color:
	return SETS.get(tone, SETS[LEAF])[1]


static func text(tone: int) -> Color:
	return SETS.get(tone, SETS[LEAF])[2]


static func outline(tone: int) -> Color:
	return SETS.get(tone, SETS[LEAF])[3]


## Whether the tone wears a gold ring (the night look).
static func ringed(tone: int) -> bool:
	return tone == GLASS
