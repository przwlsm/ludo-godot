class_name Palette
## Design tokens from the Figma screens (puzzle-figma, 2026-11-21): a warm
## peach-cream page, white cards with a peach edge, ink-brown text, forest
## green actions and wood-brown accents. Every widget takes its colours here.

## One Figma px (the frames are 390 wide) in our 720-wide design space.
const PX := 720.0 / 390.0

# Page and surfaces
const PAGE := Color("#FFF6F1")
const PAGE_DEEP := Color("#FBE7DC")
const CARD := Color("#FFFBF8")
const CARD_WARM := Color("#FDEDE4")
const CARD_PEACH := Color("#FCE3D6")
const CARD_LINE := Color("#F3D9CA")
const SCRIM := Color(0.16, 0.10, 0.07, 0.55)

# Text
const INK := Color("#3A2A22")
const INK_SOFT := Color("#7A5C4E")
const INK_FAINT := Color("#A88B7C")
const INK_ON_DARK := Color("#FFFFFF")
const ACCENT := Color("#9A5530")  # small brown labels ("Chapter 3 · Sunlit Glade")

# Wood (frames, ribbons, back buttons)
const WOOD := Color("#8E5230")
const WOOD_DARK := Color("#5E3119")
const WOOD_LIGHT := Color("#B4764A")

# Button faces and their lips
const LEAF := Color("#62A05C")
const LEAF_DARK := Color("#40743F")
const FOREST := Color("#3E6B40")
const FOREST_DARK := Color("#274827")
const HONEY := Color("#F3B43C")
const HONEY_DARK := Color("#B97B12")
const TERRACOTTA := Color("#E2734F")
const TERRACOTTA_DARK := Color("#A8472E")
const SKY := Color("#62B2E6")
const SKY_DARK := Color("#2F79B8")
const BERRY := Color("#D6363A")
const BERRY_DARK := Color("#8E1E22")
const CREAM := Color("#FCE3D6")
const CREAM_DARK := Color("#E8C2AE")

# Feedback
const GOOD := Color("#4CAF50")
const WARN := Color("#E8A33D")
const BAD := Color("#E0473F")
const GLOW := Color("#FFD27A")

# The enchanted night look (Firefly Forest): dark glass with gold trim and
# cream words over a living backdrop.
const GLASS := Color("#0D2429")
const GLASS_DARK := Color("#040E11")
const GOLD_TRIM := Color("#E2B65A")
const NIGHT_INK := Color("#F4ECD8")
const NIGHT_SOFT := Color("#AEC2BC")

# Shape (px at the 720-wide design size)
const RADIUS := 44.0
const RADIUS_SMALL := 26.0
const LIP := 8.0
const GAP := 20.0
const GUTTER := 30.0
