class_name PaintedThemes
## Tables painted as one picture: the island, its yards and scenery are the
## image, and its painted track is the board. PaintedBoardView maps the rules'
## 15 x 15 grid onto the painted cross and places the pawns on it. Each theme
## says where things are in its image, in image pixels:
##   grid_x / grid_y: [grid line, pixel] pairs; the board's 15 x 15 grid maps
##     piecewise-linearly onto the painted cross between them;
##   plain_tile: a clean painted plain square, used to repaint any seat square
##     the art paints in another seat's colour;
##   sockets / yards: each seat's four pawn holes, and its yard platform
##     (centre and radii) for the turn glow;
##   colors / names: what each seat looks like here, so the seats match the art.
## Optional: h_x / h_y / v_x / v_y when the side and up-down arms are painted
## at different scales; arms to re-tile painted arms that have fewer than six
## squares; focus_width to zoom in on the board; steam (chimney pixels); dice
## (a DiceView style); features (the store's one-line summary); covers (cells
## where the art painted pieces, each covered by a clean source cell); ghosts
## (seat -> haze that fades the yard pieces the art painted); caustics and
## bubbles (underwater light and rising bubbles).

const ORDER := ["sunken-temple", "clockwork-citadel", "elemental-isles"]

const THEMES := {
	"sunken-temple": {
		"name": "Sunken Temple",
		"blurb": "A coral-wrapped temple on the sea floor: sunbeams through the waves, crystal pieces and a glowing aquamarine dice with pearl pips.",
		"image": "res://assets/theme/underwater/board.png",
		"focus_width": 760.0,
		"h_x": [[0, 102.0], [6, 342.0], [9, 555.0], [15, 790.0]],
		"h_y": [[0, 278.0], [6, 540.0], [9, 645.0], [15, 922.0]],
		"v_x": [[0, 102.0], [6, 393.0], [9, 503.0], [15, 790.0]],
		"v_y": [[0, 278.0], [6, 503.0], [9, 690.0], [15, 922.0]],
		"grid_x": [[0, 102.0], [6, 393.0], [9, 503.0], [15, 790.0]],
		"grid_y": [[0, 278.0], [6, 540.0], [9, 645.0], [15, 922.0]],
		"plain_tile": Vector2i(2, 6),
		# Squares where the art painted pieces, and clean squares to cover them.
		"covers": [
			[Vector2i(8, 2), Vector2i(8, 3)], [Vector2i(1, 6), Vector2i(2, 6)], [Vector2i(1, 5), Vector2i(2, 5)],
			[Vector2i(3, 8), Vector2i(4, 8)], [Vector2i(3, 7), Vector2i(2, 7)], [Vector2i(11, 6), Vector2i(10, 6)],
			[Vector2i(11, 5), Vector2i(10, 5)], [Vector2i(13, 8), Vector2i(12, 8)], [Vector2i(13, 7), Vector2i(12, 7)],
			[Vector2i(6, 10), Vector2i(8, 12)], [Vector2i(6, 11), Vector2i(8, 12)], [Vector2i(6, 12), Vector2i(8, 12)],
			[Vector2i(6, 13), Vector2i(8, 13)], [Vector2i(8, 10), Vector2i(8, 12)], [Vector2i(8, 11), Vector2i(8, 12)],
		],
		"sockets": {
			"RED": [Vector2(167, 337), Vector2(227, 322), Vector2(247, 340), Vector2(197, 362)],
			"GREEN": [Vector2(670, 335), Vector2(712, 317), Vector2(740, 352), Vector2(698, 370)],
			"YELLOW": [Vector2(701, 820), Vector2(751, 802), Vector2(771, 840), Vector2(721, 865)],
			"BLUE": [Vector2(134, 825), Vector2(184, 802), Vector2(212, 845), Vector2(166, 865)],
		},
		# The painted yard crystals fade into these hazes.
		"ghosts": {"RED": Color("#d9a99a"), "GREEN": Color("#5f8fb0"), "YELLOW": Color("#7fae6a"), "BLUE": Color("#d9c08a")},
		"ghost_size": Vector2(50, 78),
		"yards": {
			"RED": [Vector2(205, 345), Vector2(80, 55)], "GREEN": [Vector2(705, 345), Vector2(80, 55)],
			"YELLOW": [Vector2(735, 835), Vector2(85, 58)], "BLUE": [Vector2(172, 835), Vector2(85, 58)],
		},
		"caustics": true,
		"bubbles": [Vector2(205, 330), Vector2(705, 330), Vector2(735, 820), Vector2(172, 820), Vector2(60, 640), Vector2(840, 560), Vector2(448, 592)],
		"colors": {"RED": Color("#e8455a"), "GREEN": Color("#3a8ef5"), "YELLOW": Color("#3cc46a"), "BLUE": Color("#f2c230")},
		"names": {"RED": "Coral", "GREEN": "Lagoon", "YELLOW": "Kelp", "BLUE": "Sunreef"},
		"pawns": {"RED": "reef_red", "GREEN": "reef_blue", "YELLOW": "reef_green", "BLUE": "reef_yellow"},
		"portraits": {"RED": "RED", "GREEN": "BLUE", "YELLOW": "GREEN", "BLUE": "YELLOW"},
		"dice": "pearl",
		"piece_scale": 1.25,
		"features": "Painted coral temple · crystal pieces · pearl dice · bubbles and sunlight",
	},
	"clockwork-citadel": {
		"name": "Clockwork Citadel",
		"blurb": "A brass engine of gears and gauges ticking on an inventor's desk, with gem-capped pieces and a nixie-tube dice.",
		"image": "res://assets/theme/clock/board.png",
		"focus_width": 800.0,
		# The side arms and the up-down arms are painted at different scales.
		"h_x": [[0, 110.0], [6, 339.0], [9, 557.0], [15, 787.0]],
		"h_y": [[0, 287.0], [6, 520.0], [9, 643.0], [15, 887.0]],
		"v_x": [[0, 110.0], [6, 380.0], [9, 517.0], [15, 787.0]],
		"v_y": [[0, 287.0], [6, 487.0], [9, 677.0], [15, 887.0]],
		"grid_x": [[0, 110.0], [6, 339.0], [9, 557.0], [15, 787.0]],
		"grid_y": [[0, 287.0], [6, 487.0], [9, 677.0], [15, 887.0]],
		# The painted arms have five squares; each is re-tiled with six from
		# its own middle line.
		"arms": {
			"left": {"rect": Rect2(110, 562, 229, 41), "cells": 5},
			"right": {"rect": Rect2(557, 562, 230, 41), "cells": 5, "flip": true},
			"top": {"rect": Rect2(427, 287, 46, 200), "cells": 5},
			"bottom": {"rect": Rect2(427, 677, 46, 210), "cells": 5, "flip": true},
		},
		"grout": Color("#2a1e14"),
		"sockets": {
			"RED": [Vector2(215, 338), Vector2(283, 336), Vector2(218, 393), Vector2(287, 394)],
			"GREEN": [Vector2(605, 330), Vector2(688, 325), Vector2(607, 408), Vector2(682, 408)],
			"YELLOW": [Vector2(610, 690), Vector2(690, 690), Vector2(607, 770), Vector2(690, 770)],
			"BLUE": [Vector2(205, 690), Vector2(280, 690), Vector2(200, 752), Vector2(272, 752)],
		},
		"yards": {
			"RED": [Vector2(250, 366), Vector2(95, 68)], "GREEN": [Vector2(645, 368), Vector2(95, 68)],
			"YELLOW": [Vector2(650, 730), Vector2(95, 68)], "BLUE": [Vector2(240, 722), Vector2(95, 68)],
		},
		"steam": [Vector2(578, 205), Vector2(606, 235), Vector2(795, 335)],
		"colors": {"RED": Color("#e0402e"), "GREEN": Color("#3b8cf0"), "YELLOW": Color("#f5b52a"), "BLUE": Color("#36b85a")},
		"names": {"RED": "Ruby", "GREEN": "Sapphire", "YELLOW": "Topaz", "BLUE": "Emerald"},
		"pawns": {"RED": "clock_red", "GREEN": "clock_blue", "YELLOW": "clock_yellow", "BLUE": "clock_green"},
		"portraits": {"RED": "RED", "GREEN": "BLUE", "YELLOW": "YELLOW", "BLUE": "GREEN"},
		"dice": "clockwork",
		"piece_scale": 1.45,
		"piece_anchor": 0.7,
		"features": "Painted brass engine · gem-capped pieces · nixie-tube dice · steam",
	},
	"elemental-isles": {
		"name": "Elemental Isles",
		"blurb": "Four realms on one floating island: the cherry pagoda, the ice citadel, the jungle shrine and the golden palace.",
		"image": "res://assets/theme/Gemini_Generated_Image_lyumznlyumznlyum.png",
		"sky": [Color("#323875"), Color("#4e557f")],
		"grid_x": [[0, 107.0], [6, 325.0], [9, 445.0], [15, 660.0]],
		"grid_y": [[0, 440.0], [6, 620.0], [9, 731.0], [15, 940.0]],
		"plain_tile": Vector2i(11, 8),
		"sockets": {
			"RED": [Vector2(185, 492), Vector2(236, 492), Vector2(182, 532), Vector2(236, 532)],
			"GREEN": [Vector2(540, 492), Vector2(592, 492), Vector2(540, 532), Vector2(592, 532)],
			"YELLOW": [Vector2(547, 835), Vector2(605, 835), Vector2(547, 877), Vector2(605, 877)],
			"BLUE": [Vector2(165, 835), Vector2(225, 835), Vector2(165, 877), Vector2(225, 877)],
		},
		"yards": {
			"RED": [Vector2(210, 512), Vector2(64, 47)], "GREEN": [Vector2(566, 513), Vector2(64, 47)],
			"YELLOW": [Vector2(577, 857), Vector2(68, 50)], "BLUE": [Vector2(196, 857), Vector2(68, 50)],
		},
		# The art puts the ice realm where Ludo seats green, and the jungle
		# where it seats blue, so those two seats wear the art's colours.
		"colors": {"RED": Color("#d8352b"), "GREEN": Color("#2f7fe0"), "YELLOW": Color("#f2b022"), "BLUE": Color("#2fa64a")},
		"names": {"RED": "Red", "GREEN": "Blue", "YELLOW": "Yellow", "BLUE": "Green"},
		"pawns": {"RED": "pawn_red", "GREEN": "pawn_blue", "YELLOW": "pawn_yellow", "BLUE": "pawn_green"},
		"portraits": {"RED": "RED", "GREEN": "BLUE", "YELLOW": "YELLOW", "BLUE": "GREEN"},
		"features": "Hand-painted island · four realms · glossy pawns · glowing turns",
	},
}


static func has_theme(id: String) -> bool:
	return THEMES.has(id)


static func get_theme(id: String) -> Dictionary:
	return THEMES.get(id, THEMES[ORDER[0]])
