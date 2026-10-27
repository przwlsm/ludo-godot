class_name Themes3D
## The 3D table themes sold in the Theme Store: each one is data, the colours
## of its sky, stone, tiles and seats, the kind of world the board stands in,
## a landmark at each yard's corner in that seat's colour, the scenery around
## the rim, and its weather. dress() builds the world from that data. Ids
## match Cosmetics.ITEMS (kind TABLE). Models: Kenney's CC0 kits in
## assets/kits/.

const DEFAULT := "classic-table"
const KITS := "res://assets/kits/"

## The order the store shows them in.
const ORDER := [
	"hero-keep", "classic-table", "sky-kingdom", "pirate-cove", "medieval-village", "desert-oasis", "winter-wonderland",
	"sakura-garden", "haunted-night", "candy-land", "space-station", "volcano-forge",
]

const CLASSIC_SEATS := {"RED": Color("#d1232a"), "GREEN": Color("#16a04a"), "YELLOW": Color("#f0a000"), "BLUE": Color("#1b63c9")}

const THEMES := {
	"hero-keep": {
		"name": "Champions' Keep", "blurb": "A floating fortress where a champion guards every yard and cheers on its player's turn.",
		"base": "island", "clouds": Color.WHITE, "waterfalls": true, "islets": true, "torches": true,
		"sky_top": Color("#3b7fe0"), "sky_horizon": Color("#bfe3ff"), "sky_bottom": Color("#e9f6ff"),
		"sun": Color("#fff1d6"), "sun_energy": 0.85, "ambient": 0.32,
		"slab": Color("#6d6a78"), "floor": Color("#55525f"), "plinth": Color("#8a8794"),
		"tile": Color("#efebe2"), "rim": Color("#f2b632"), "crystal": Color("#ffd36b"),
		"grass": Color("#3c9a3a"), "rock": Color("#7a6656"),
		"landmark": {"build": "champion"},
		"ring": [["nature/tree_oak", 3.0], ["nature/plant_bushLarge", 1.2], ["nature/tree_pineRoundA", 3.2], ["nature/flower_redA", 0.6],
			["nature/tree_detailed", 3.0], ["nature/rock_largeA", 1.0], ["nature/tree_fat", 2.6], ["nature/flower_yellowA", 0.6],
			["nature/plant_bushDetailed", 1.0], ["nature/mushroom_redGroup", 0.6], ["nature/tree_pineTallA", 3.4], ["nature/flower_purpleA", 0.6]],
	},
	"classic-table": {
		"name": "Classic Table", "blurb": "A lacquered wooden board alone on soft green felt, lit like a studio photo.",
		"base": "felt", "style": "lacquer", "felt": Color("#1b3627"), "backdrop": Color("#1f3d2c"), "fill": 0.97,
		"sky_top": Color("#1f3d2c"), "sky_horizon": Color("#2c5640"), "sky_bottom": Color("#1f3d2c"),
		"sun": Color("#fff4e6"), "sun_energy": 0.85, "ambient": 0.3,
		"slab": Color("#8a5530"), "floor": Color("#74462a"), "plinth": Color("#a06a3c"),
		"tile": Color("#f2e6cc"), "rim": Color("#e4aa36"), "crystal": Color("#fff4dc"), "rock": Color("#6b5a48"),
		"seats": {"RED": Color("#cc4a3e"), "GREEN": Color("#2f9058"), "YELLOW": Color("#e4aa36"), "BLUE": Color("#3a70b8")},
	},
	"sky-kingdom": {
		"name": "Sky Kingdom", "blurb": "A castle island floating above the clouds, waterfalls spilling into the sky.",
		"base": "island", "clouds": Color.WHITE, "waterfalls": true, "islets": true, "torches": true,
		"sky_top": Color("#3b7fe0"), "sky_horizon": Color("#bfe3ff"), "sky_bottom": Color("#e9f6ff"),
		"sun": Color("#fff1d6"), "sun_energy": 0.8, "ambient": 0.3,
		"slab": Color("#6d6a78"), "floor": Color("#55525f"), "plinth": Color("#8a8794"),
		"tile": Color("#efebe2"), "rim": Color("#f2b632"), "crystal": Color("#7fd8ff"),
		"grass": Color("#3c9a3a"), "rock": Color("#7a6656"),
		"landmark": {"stack": [["castle/tower-hexagon-base", 1.6, ""], ["castle/tower-hexagon-mid", 1.6, ""], ["castle/tower-hexagon-roof", 1.8, "seat"]],
			"side": ["castle/flag-banner-long", 2.4, "seat"]},
		"ring": [["nature/tree_oak", 3.0], ["nature/plant_bushLarge", 1.2], ["nature/tree_pineRoundA", 3.2], ["nature/flower_redA", 0.6],
			["nature/tree_detailed", 3.0], ["nature/rock_largeA", 1.0], ["nature/tree_fat", 2.6], ["nature/flower_yellowA", 0.6],
			["nature/plant_bushDetailed", 1.0], ["nature/mushroom_redGroup", 0.6], ["nature/tree_pineTallA", 3.4], ["nature/flower_purpleA", 0.6]],
	},
	"pirate-cove": {
		"name": "Pirate Cove", "blurb": "A sandy island in a turquoise sea, pirate ships at anchor and treasure in the sand.",
		"base": "sea", "water": [Color("#0b5f8a"), Color("#2fd0c8")], "clouds": Color.WHITE, "torches": true, "slab_tex": "wood_table_worn",
		"sky_top": Color("#2f8fe0"), "sky_horizon": Color("#c8f0ff"), "sky_bottom": Color("#c8f0ff"),
		"sun": Color("#fff4dc"), "sun_energy": 0.85, "ambient": 0.32,
		"slab": Color("#8a6a4a"), "floor": Color("#6e523a"), "plinth": Color("#a88663"),
		"tile": Color("#f6efe0"), "rim": Color("#e8b23a"), "crystal": Color("#ffd36b"),
		"grass": Color("#e9d39a"), "rock": Color("#b89868"),
		"landmark": {"stack": [["pirate/tower-complete-small", 4.6, ""]], "side": ["pirate/flag-pirate-high", 3.2, "seat"]},
		"ring": [["pirate/palm-detailed-bend", 4.0], ["pirate/barrel", 0.9], ["pirate/palm-straight", 4.2], ["pirate/chest", 0.8],
			["pirate/cannon", 0.9], ["pirate/palm-bend", 3.6], ["pirate/crate", 0.8], ["pirate/rocks-sand-a", 1.0],
			["pirate/crate-bottles", 0.8], ["pirate/palm-detailed-bend", 3.8], ["pirate/patch-sand-foliage", 0.5], ["pirate/rocks-sand-b", 0.8]],
		"accents": [["pirate/ship-pirate-large", Vector3(-25, -1.5, -8), 8.0, 0.6, "float"], ["pirate/ship-pirate-medium", Vector3(24, -1.5, 12), 6.0, -2.4, "float"],
			["pirate/ship-wreck", Vector3(17, -1.5, -22), 3.5, 1.0, ""], ["pirate/boat-row-large", Vector3(-15, -1.5, 17), 1.2, 0.4, "float"]],
	},
	"medieval-village": {
		"name": "Medieval Village", "blurb": "A village green with cottages, market stalls and lanterns.",
		"base": "island", "clouds": Color.WHITE, "torches": true, "slab_tex": "wood_table_worn",
		"sky_top": Color("#4a8fe8"), "sky_horizon": Color("#d8ecff"), "sky_bottom": Color("#e9f6ff"),
		"sun": Color("#fff0d8"), "sun_energy": 0.82, "ambient": 0.3,
		"slab": Color("#7b6a58"), "floor": Color("#5f5244"), "plinth": Color("#9a8873"),
		"tile": Color("#f1ece2"), "rim": Color("#e5ac35"), "crystal": Color("#9be7ff"),
		"grass": Color("#5aa83f"), "rock": Color("#7f6a58"),
		"landmark": {"build": "house"},
		"ring": [["town/tree", 3.0], ["town/stall-red", 2.2], ["town/hedge", 1.0], ["town/tree-high-round", 3.6],
			["town/cart", 1.4], ["town/lantern", 2.0], ["town/tree-crooked", 3.0], ["town/stall-green", 2.2],
			["town/hedge-large", 1.3], ["town/banner-red", 2.2], ["town/rock-large", 1.0], ["town/stall-bench", 0.7]],
	},
	"desert-oasis": {
		"name": "Desert Oasis", "blurb": "Sandstone towers, palms and cacti around a cool desert spring.",
		"base": "island", "clouds": Color("#fff4e6"), "ground_tex": "coast_sand_01", "slab_tex": "wood_table_worn",
		"sky_top": Color("#e08a3c"), "sky_horizon": Color("#ffe0b0"), "sky_bottom": Color("#ffe8c8"),
		"sun": Color("#ffe2b0"), "sun_energy": 0.9, "ambient": 0.32,
		"slab": Color("#a8784e"), "floor": Color("#8a6240"), "plinth": Color("#c49a6c"),
		"tile": Color("#f7ecd6"), "rim": Color("#e8a62e"), "crystal": Color("#5ee0ff"),
		"grass": Color("#e3bf7e"), "rock": Color("#b9784a"),
		"landmark": {"stack": [["castle/tower-square-base", 1.4, ""], ["castle/tower-square-mid-windows", 1.4, ""], ["castle/tower-square-top-roof-high", 2.0, "seat"]],
			"side": ["castle/flag-banner-short", 1.8, "seat"]},
		"ring": [["nature/cactus_tall", 2.2], ["nature/tree_palmTall", 4.0], ["nature/rock_tallA", 2.0, "tint:#c98a55"], ["nature/cactus_short", 1.2],
			["nature/tree_palmDetailedTall", 4.2], ["pirate/rocks-sand-a", 1.0], ["pirate/barrel", 0.8], ["nature/tree_palmShort", 2.8],
			["nature/stone_tallB", 1.6, "tint:#d49a62"], ["pirate/chest", 0.8], ["nature/cactus_tall", 2.0], ["pirate/crate", 0.8]],
		"pond": Vector3(0, -0.7, -10.0),
	},
	"winter-wonderland": {
		"name": "Winter Wonderland", "blurb": "A snowy island of decorated pines, snowmen and presents, with snow falling.",
		"base": "island", "clouds": Color.WHITE, "weather": "snow", "backdrop": Color("#5f8fc6"), "ground_tex": "snow_02",
		"sky_top": Color("#7aa6d6"), "sky_horizon": Color("#e6f0fa"), "sky_bottom": Color("#f2f7fc"),
		"sun": Color("#eef4ff"), "sun_energy": 0.78, "ambient": 0.36,
		"slab": Color("#7d8aa0"), "floor": Color("#64708a"), "plinth": Color("#a4b3c8"),
		"tile": Color("#ffffff"), "rim": Color("#d9e6f5"), "crystal": Color("#bfe8ff"),
		"grass": Color("#f2f6fb"), "rock": Color("#9fb3c8"),
		"landmark": {"stack": [["holiday/tree-decorated-snow", 4.4, ""]], "side": ["holiday/present-a-cube", 1.0, "seat"]},
		"ring": [["holiday/tree-snow-a", 3.6], ["holiday/snowman-hat", 1.6], ["holiday/present-a-round", 0.8], ["holiday/tree-snow-b", 3.0],
			["holiday/candy-cane-red", 1.4], ["holiday/lantern", 1.2], ["holiday/tree-snow-c", 2.6], ["holiday/reindeer", 1.6],
			["holiday/present-b-cube", 0.8], ["holiday/snowman", 1.4], ["holiday/candy-cane-green", 1.4], ["holiday/sled", 0.8]],
	},
	"sakura-garden": {
		"name": "Sakura Garden", "blurb": "Cherry blossoms over a quiet pond, torii gates in every seat's colour.",
		"base": "island", "clouds": Color("#ffeef5"), "weather": "petals", "backdrop": Color("#e68fb1"),
		"sky_top": Color("#f2a7c3"), "sky_horizon": Color("#ffe6ee"), "sky_bottom": Color("#fff0f5"),
		"sun": Color("#fff0f0"), "sun_energy": 0.8, "ambient": 0.34,
		"slab": Color("#6d5a5e"), "floor": Color("#54444a"), "plinth": Color("#8f7b80"),
		"tile": Color("#fbf4f2"), "rim": Color("#e8b04a"), "crystal": Color("#ffb3d1"),
		"grass": Color("#6fae5a"), "rock": Color("#8b7a6a"),
		"landmark": {"build": "torii"},
		"ring": [["nature/tree_oak", 3.2, "pink"], ["town/lantern", 1.8], ["nature/rock_largeA", 1.0], ["nature/tree_detailed", 3.0, "pink"],
			["nature/plant_bushSmall", 0.9], ["nature/stone_tallB", 1.6], ["nature/tree_default", 3.0, "pink"], ["nature/flower_purpleA", 0.6],
			["nature/grass_leafsLarge", 0.6], ["nature/tree_fat", 2.6, "pink"], ["nature/fence_simple", 0.8], ["nature/flower_redA", 0.6]],
		"pond": Vector3(0, -0.7, -10.0),
	},
	"haunted-night": {
		"name": "Haunted Night", "blurb": "A moonlit graveyard of crypts and glowing pumpkins. Who goes there?",
		"base": "island", "clouds": Color("#6b5a8a"), "weather": "fireflies", "torches": true, "moon": true, "ground_tint": Color("#6f8274"),
		"fog": Color("#2a1c40"),
		"sky_top": Color("#0e0820"), "sky_horizon": Color("#3a2660"), "sky_bottom": Color("#1a1030"),
		"sun": Color("#c4cdff"), "sun_energy": 0.75, "ambient": 0.28, "exposure": 1.05,
		"slab": Color("#4a4458"), "floor": Color("#363244"), "plinth": Color("#5e5870"),
		"tile": Color("#e4e0ea"), "rim": Color("#9b6bff"), "crystal": Color("#9dff7a"),
		"grass": Color("#3f5a3a"), "rock": Color("#4a4552"),
		"landmark": {"stack": [["graveyard/crypt-small", 3.0, ""]], "side": ["castle/flag-banner-long", 2.4, "seat"]},
		"ring": [["graveyard/gravestone-round", 0.9], ["graveyard/pine-crooked", 3.4], ["graveyard/pumpkin-carved", 0.7, "glow:#ff8a1f"], ["graveyard/gravestone-cross", 1.0],
			["graveyard/lantern-candle", 1.0, "glow:#ffc861"], ["graveyard/iron-fence", 1.0], ["graveyard/pine-fall-crooked", 3.0], ["graveyard/gravestone-decorative", 1.0],
			["graveyard/urn-round", 0.7], ["graveyard/pumpkin-tall-carved", 0.9, "glow:#ff8a1f"], ["graveyard/gravestone-broken", 0.7], ["graveyard/trunk", 0.6]],
	},
	"candy-land": {
		"name": "Candy Land", "blurb": "A sugar island of cakes, donuts and lollipops under a cotton-candy sky.",
		"base": "island", "clouds": Color("#ffe3f1"), "weather": "sparkles", "backdrop": Color("#f777b5"), "ground_tex": "marble_01", "ground_tint": Color("#ffc6df"), "slab_tex": "wood_table_worn",
		"sky_top": Color("#ff8fc8"), "sky_horizon": Color("#ffe0f0"), "sky_bottom": Color("#fff0f8"),
		"sun": Color("#fff2fa"), "sun_energy": 0.82, "ambient": 0.36,
		"slab": Color("#b07a52"), "floor": Color("#8f5f3e"), "plinth": Color("#f3b8d4"),
		"tile": Color("#fff8fb"), "rim": Color("#ff5fa8"), "crystal": Color("#ffd1ea"),
		"grass": Color("#ffb6d9"), "rock": Color("#c98f63"),
		"landmark": {"stack": [["food/cake-birthday", 2.4, ""]], "side": ["food/lollypop", 2.6, "seat"]},
		"ring": [["food/cupcake", 1.3], ["food/ice-cream", 1.8], ["food/donut-sprinkles", 1.0], ["food/popsicle", 1.6],
			["food/cake", 1.2], ["food/lollypop", 2.2], ["food/donut-chocolate", 1.0], ["food/sundae", 1.4],
			["food/muffin", 1.0], ["food/strawberry", 0.8], ["food/pudding", 0.9], ["food/cherries", 0.8]],
	},
	"space-station": {
		"name": "Space Station", "blurb": "A landing deck among the stars: rockets, satellite dishes and alien crystals.",
		"base": "space", "planets": true, "weather": "stars", "slab_tex": "metal_plate",
		"sky_top": Color("#04030c"), "sky_horizon": Color("#1b1640"), "sky_bottom": Color("#04030c"),
		"sun": Color("#dfe6ff"), "sun_energy": 0.75, "ambient": 0.26, "exposure": 1.05,
		"slab": Color("#4a5266"), "floor": Color("#363c4c"), "plinth": Color("#6a7388"),
		"tile": Color("#e8edf5"), "rim": Color("#3fd0ff"), "crystal": Color("#b36bff"),
		"grass": Color("#8f99ad"), "rock": Color("#3c4152"),
		"landmark": {"stack": [["space/rocket_baseA", 1.0, ""], ["space/rocket_fuelA", 1.8, ""], ["space/rocket_topA", 1.4, "seat"]],
			"side": ["space/satelliteDish", 1.6, ""]},
		"ring": [["space/satelliteDish_large", 2.6], ["space/rock_crystalsLargeA", 1.8, "glow:#b36bff"], ["space/machine_generator", 1.5], ["space/meteor", 0.9],
			["space/hangar_roundGlass", 2.4], ["space/rover", 1.0], ["space/machine_wireless", 1.8], ["space/astronautA", 1.2],
			["space/rock_crystals", 1.0, "glow:#3fd0ff"], ["space/turret_single", 1.4], ["space/barrels", 0.8], ["space/alien", 1.0]],
	},
	"volcano-forge": {
		"name": "Volcano Forge", "blurb": "A black-rock fortress in a sea of lava, crystals glowing, embers in the air.",
		"base": "lava", "weather": "embers", "torches": true, "ground_tint": Color("#9a8a86"),
		"fog": Color("#3a1408"),
		"sky_top": Color("#1a0606"), "sky_horizon": Color("#7a2a10"), "sky_bottom": Color("#2a0a04"),
		"sun": Color("#ffb08a"), "sun_energy": 0.7, "ambient": 0.24, "exposure": 1.05,
		"slab": Color("#3a3034"), "floor": Color("#2a2226"), "plinth": Color("#4f4448"),
		"tile": Color("#ece4dc"), "rim": Color("#ff7a1a"), "crystal": Color("#ff5a1a"),
		"grass": Color("#3b2f2f"), "rock": Color("#241c1c"),
		"landmark": {"stack": [["volcano/tower-round-bottom-a", 1.6, "dark"], ["volcano/tower-round-middle-a", 1.6, "dark"], ["volcano/tower-round-roof-a", 1.6, "seat"]],
			"side": ["volcano/tower-round-crystals", 1.6, "glow:seat"]},
		"ring": [["volcano/detail-crystal-large", 1.6, "glow:#ff7a1a"], ["nature/rock_tallA", 2.6, "dark"], ["volcano/detail-rocks-large", 1.2, "dark"], ["graveyard/fire-basket", 1.2],
			["nature/stone_tallB", 2.0, "dark"], ["volcano/detail-crystal", 1.0, "glow:#ffb21a"], ["graveyard/pine-fall-crooked", 2.6, "dark"], ["castle/rocks-large", 1.2, "dark"],
			["volcano/detail-rocks", 0.8, "dark"], ["volcano/detail-crystal-large", 1.4, "glow:#ff4a1a"], ["nature/rock_tallB", 2.2, "dark"], ["graveyard/fire-basket", 1.2]],
	},
}


static func get_theme(id: String) -> Dictionary:
	var t: Dictionary = THEMES.get(id, THEMES[DEFAULT]).duplicate()
	if not t.has("seats"):
		t.seats = CLASSIC_SEATS
	return t


static func has_theme(id: String) -> bool:
	return THEMES.has(id)


static func seat(theme: Dictionary, color: String) -> Color:
	return theme.seats.get(color, BoardThemes.seat(Cosmetics.DEFAULT_BOARD, color))


## Builds the world for `id`. `root` turns with the board (the landmarks belong
## to seats); `scenery` stays put, so the rim props are placed knowing where the
## camera is.
static func dress(id: String, root: Node3D, scenery: Node3D, view: Board3DView) -> void:
	var t := get_theme(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	_ground(scenery, view, t)
	# A plain table (the felt) has no buildings or trees around the board.
	if t.has("landmark"):
		_landmarks(root, view, t)
	if t.has("ring"):
		_ring(scenery, view, t, rng)
	for accent in t.get("accents", []):
		var node := place(scenery, accent[0], accent[1], accent[2], accent[3], "", t)
		if accent[4] == "float":
			_bob(view, node, 0.18, 2.6 + rng.randf())
	if t.has("pond"):
		_pond(scenery, view, t, t.pond)
	if t.get("torches", false):
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_torch(root, view, Vector3(c.x * 6.6, -0.75, c.y * 9.6))
			_torch(root, view, Vector3(c.x * 9.6, -0.75, c.y * 6.6))
	if t.has("clouds"):
		_clouds(scenery, view, t.clouds, rng)
	if t.get("moon", false):
		_moon(scenery, view)
	if t.get("planets", false):
		_planets(scenery, view)
	if t.get("weather", "") != "":
		_weather(scenery, t.weather)


# ---------- the world under the board ----------

## The island's surface: a real photo texture for its world (grass, sand,
## snow, scorched rock, deck plating), or the theme's own.
static func _ground_material(view: Board3DView, t: Dictionary) -> StandardMaterial3D:
	var defaults := {"sea": "coast_sand_01", "lava": "burned_ground_01", "space": "metal_plate"}
	var texture: String = t.get("ground_tex", defaults.get(t.base, "leafy_grass"))
	var space: bool = t.base == "space"
	return view.textured(texture, t.get("ground_tint", Color.WHITE), 0.12, 0.45 if space else 0.92, 0.5 if space else 0.0)


static func _rock_material(view: Board3DView, t: Dictionary) -> StandardMaterial3D:
	if t.base == "space":
		return view.textured("metal_plate", Color.WHITE.lerp(t.rock, 0.7), 0.1, 0.5, 0.6)
	return view.textured("aerial_rocks_02", Color.WHITE.lerp(t.rock, 0.55), 0.1, 0.95)


static func _ground(parent: Node3D, view: Board3DView, t: Dictionary) -> void:
	var top := _ground_material(view, t)
	var rock := _rock_material(view, t)
	match t.base:
		"felt":
			# One soft colour under the board, catching its shadow.
			var felt := PlaneMesh.new()
			felt.size = Vector2(400, 400)
			view.mesh(parent, felt, view.material(t.felt, 1.0), Vector3(0, -0.72, 0))
		"sea":
			view.mesh(parent, Meshes3D.island_top(11.6, 0.6), top, Vector3(0, -1.3, 0))
			view.mesh(parent, Meshes3D.island(11.3, 1.6, 11), rock, Vector3(0, -1.25, 0))
			_plane(parent, "res://src/presentation/shaders/water.gdshader", -1.45, {"deep": t.water[0], "shallow": t.water[1]})
		"lava":
			view.mesh(parent, Meshes3D.island_top(11.6, 0.6), top, Vector3(0, -1.3, 0))
			view.mesh(parent, Meshes3D.island(11.3, 2.4, 5), rock, Vector3(0, -1.25, 0))
			_plane(parent, "res://src/presentation/shaders/lava.gdshader", -1.55, {})
			var glow := OmniLight3D.new()
			glow.light_color = Color("#ff6a1a")
			glow.light_energy = 1.2
			glow.omni_range = 30.0
			glow.position = Vector3(0, -3.0, 6.0)
			parent.add_child(glow)
		"space":
			view.mesh(parent, Meshes3D.island_top(11.6, 0.6), top, Vector3(0, -1.3, 0))
			view.mesh(parent, Meshes3D.island(11.3, 4.0, 3), rock, Vector3(0, -1.25, 0))
			# Glowing deck lights around the edge.
			var lamp := view.material(t.rim, 0.3, 0.0, t.rim)
			var bulb := SphereMesh.new()
			bulb.radius = 0.14
			bulb.height = 0.28
			for i in 32:
				var a := TAU * i / 32.0
				var dir := Vector2(cos(a), sin(a))
				var square := 1.0 / pow(pow(absf(dir.x), 4.0) + pow(absf(dir.y), 4.0), 0.25)
				view.mesh(parent, bulb, lamp, Vector3(dir.x, 0, dir.y) * 11.2 * square + Vector3(0, -0.68, 0))
		_:
			view.mesh(parent, Meshes3D.island_top(11.6, 0.6), top, Vector3(0, -1.3, 0))
			view.mesh(parent, Meshes3D.island(11.3, 9.0, 11), rock, Vector3(0, -1.25, 0))
			if t.get("waterfalls", false):
				for side in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]:
					_waterfall(parent, side * 11.3 + Vector3(0, -1.0, 0), side)
			if t.get("islets", false):
				for spot in [Vector3(-24, -6, -16), Vector3(26, -9, -6), Vector3(-20, -12, 14), Vector3(18, -5, -26)]:
					var islet := Node3D.new()
					islet.position = spot
					parent.add_child(islet)
					view.mesh(islet, Meshes3D.island_top(2.6, 0.4), top)
					view.mesh(islet, Meshes3D.island(2.5, 3.2, int(spot.x)), rock, Vector3(0, 0.05, 0))
					place(islet, "nature/tree_pineRoundA", Vector3(0.4, 0.4, 0.2), 2.4, 0.0, "", t)
					_bob(view, islet, 0.4, 5.0 + absf(spot.x) * 0.1)


static func _plane(parent: Node3D, shader_path: String, y: float, params: Dictionary) -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(220, 220)
	mesh.subdivide_width = 60
	mesh.subdivide_depth = 60
	plane.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = load(shader_path)
	for key: String in params:
		material.set_shader_parameter(key, params[key])
	plane.material_override = material
	plane.position = Vector3(0, y, 0)
	parent.add_child(plane)


# ---------- landmarks: one per yard, in the seat's colour ----------

static func _landmarks(root: Node3D, view: Board3DView, t: Dictionary) -> void:
	var corners := {"RED": Vector2(-1, -1), "GREEN": Vector2(1, -1), "YELLOW": Vector2(1, 1), "BLUE": Vector2(-1, 1)}
	var spec: Dictionary = t.landmark
	for color: String in corners:
		var c: Vector2 = corners[color]
		var tint := seat(t, color)
		var base := Vector3(c.x * 9.5, -0.75, c.y * 9.5)
		var yaw := atan2(-c.x, -c.y)
		match spec.get("build", ""):
			"torii":
				_torii(root, view, base, yaw, tint)
			"house":
				_house(root, view, base, yaw, tint)
			"champion":
				_champion(root, view, base, yaw, color, tint)
			_:
				var y := base.y
				for part in spec.stack:
					place(root, part[0], Vector3(base.x, y, base.z), part[1], yaw, part[2], t, tint)
					y += part[1]
				if spec.has("side"):
					var side: Array = spec.side
					place(root, side[0], base + Vector3(-c.x * 2.1, 0, c.y * 0.3), side[1], yaw, side[2], t, tint)
					place(root, side[0], base + Vector3(c.x * 0.3, 0, -c.y * 2.1), side[1], yaw + PI / 2.0, side[2], t, tint)


## A Japanese torii gate: two posts and a double lintel.
## The KayKit hero (CC0) guarding each yard on the Champions' Keep.
const CHAMPIONS := {"RED": "heroes/Knight", "GREEN": "heroes/Rogue", "YELLOW": "heroes/Barbarian", "BLUE": "heroes/Mage"}


## A champion on a round stone pedestal with a gold rim, facing the viewer,
## between two banners in the seat's colour. It idles, and the view makes it
## cheer on its seat's turn.
static func _champion(root: Node3D, view: Board3DView, at: Vector3, yaw: float, color: String, tint: Color) -> void:
	var stone := view.textured("granite_tile", Color("#b9b4ad"), 0.4, 0.6)
	var pedestal := CylinderMesh.new()
	pedestal.top_radius = 1.55
	pedestal.bottom_radius = 1.8
	pedestal.height = 0.9
	pedestal.radial_segments = 40
	view.mesh(root, pedestal, stone, at + Vector3(0, 0.45, 0))
	var rim := TorusMesh.new()
	rim.inner_radius = 1.5
	rim.outer_radius = 1.68
	rim.rings = 40
	view.mesh(root, rim, view.material(Color("#f2b632"), 0.3, 0.7), at + Vector3(0, 0.9, 0))
	var hero := place(root, CHAMPIONS[color], at + Vector3(0, 0.9, 0), 5.2, yaw)
	var player: AnimationPlayer = hero.find_children("*", "AnimationPlayer", true, false).front()
	if player != null and player.has_animation("Idle"):
		player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		player.play("Idle")
		player.seek(randf() * 1.5, true)
		view.champions[color] = player
	view.champion_nodes.append(hero)
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * 2.3
	for s in [-1.0, 1.0]:
		place(root, "castle/flag-banner-long", at + side * s + Vector3(0, -0.05, 0), 2.6, yaw, "seat", {}, tint)


static func _torii(root: Node3D, view: Board3DView, at: Vector3, yaw: float, tint: Color) -> void:
	var gate := Node3D.new()
	gate.position = at
	gate.rotation.y = yaw + PI / 4.0
	root.add_child(gate)
	var red := view.material(tint, 0.45)
	var black := view.material(Color("#2a2228"), 0.6)
	for x in [-1.1, 1.1]:
		var post := CylinderMesh.new()
		post.top_radius = 0.16
		post.bottom_radius = 0.2
		post.height = 3.0
		view.mesh(gate, post, red, Vector3(x, 1.5, 0))
		view.mesh(gate, Meshes3D.rounded_box(Vector3(0.5, 0.25, 0.5), 0.06), black, Vector3(x, 0.12, 0))
	view.mesh(gate, Meshes3D.rounded_box(Vector3(2.9, 0.22, 0.3), 0.06), red, Vector3(0, 2.4, 0))
	view.mesh(gate, Meshes3D.rounded_box(Vector3(3.5, 0.26, 0.42), 0.08), red, Vector3(0, 3.05, 0))
	view.mesh(gate, Meshes3D.rounded_box(Vector3(3.8, 0.14, 0.5), 0.06), black, Vector3(0, 3.25, 0))


## A cottage: timbered walls, a gabled roof in the seat's colour, a door,
## glowing windows and a chimney.
static func _house(root: Node3D, view: Board3DView, at: Vector3, yaw: float, tint: Color) -> void:
	var house := Node3D.new()
	house.position = at
	house.rotation.y = yaw + PI / 4.0
	root.add_child(house)
	view.mesh(house, Meshes3D.rounded_box(Vector3(2.6, 1.9, 2.2), 0.08), view.material(Color("#f2e6cf"), 0.85), Vector3(0, 0.95, 0))
	var beam := view.material(Color("#6b4a32"), 0.8)
	for x in [-1.25, 1.25]:
		view.mesh(house, Meshes3D.rounded_box(Vector3(0.14, 1.9, 2.26), 0.03), beam, Vector3(x, 0.95, 0))
	view.mesh(house, Meshes3D.rounded_box(Vector3(2.66, 0.14, 2.26), 0.03), beam, Vector3(0, 1.85, 0))
	view.mesh(house, Meshes3D.gable(3.1, 2.7, 1.4), view.material(tint, 0.55), Vector3(0, 1.9, 0))
	view.mesh(house, Meshes3D.rounded_box(Vector3(0.6, 1.0, 0.1), 0.04), beam, Vector3(0, 0.5, 1.11))
	var lit := view.material(Color("#ffd98a"), 0.4, 0.0, Color("#ffb84a"))
	for x in [-0.8, 0.8]:
		view.mesh(house, Meshes3D.rounded_box(Vector3(0.42, 0.42, 0.08), 0.03), lit, Vector3(x, 1.2, 1.11))
	view.mesh(house, Meshes3D.rounded_box(Vector3(0.4, 1.0, 0.4), 0.04), view.material(Color("#9a8873"), 0.9), Vector3(0.8, 3.0, -0.4))


# ---------- scenery around the rim ----------

## Props on a rounded square around the board, clear of the corner landmarks.
static func _ring(scenery: Node3D, view: Board3DView, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var items: Array = t.ring
	var count := 28
	var placed := 0
	for i in count:
		var a := TAU * (i + 0.5) / count
		# Keep the corners for the landmarks.
		if absf(fposmod(a, PI / 2.0) - PI / 4.0) < 0.2:
			continue
		var dir := Vector2(cos(a), sin(a))
		var square := 1.0 / pow(pow(absf(dir.x), 4.0) + pow(absf(dir.y), 4.0), 0.25)
		var r := rng.randf_range(9.5, 10.9)
		var at := Vector3(dir.x * square * r, -0.75, dir.y * square * r)
		var item: Array = items[placed % items.size()]
		placed += 1
		var height: float = item[1] * rng.randf_range(0.85, 1.15)
		# On the side nearest the camera, keep things low so the board stays clear.
		if at.z > 6.0:
			height = minf(height, 1.6)
		var mode: String = item[2] if item.size() > 2 else ""
		place(scenery, item[0], at, height, rng.randf() * TAU, mode, t)


static func _pond(parent: Node3D, view: Board3DView, t: Dictionary, at: Vector3) -> void:
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.9
	disc.bottom_radius = 1.9
	disc.height = 0.06
	disc.radial_segments = 40
	water.mesh = disc
	var material := ShaderMaterial.new()
	material.shader = load("res://src/presentation/shaders/water.gdshader")
	material.set_shader_parameter("deep", Color("#2a8fb0"))
	material.set_shader_parameter("shallow", Color("#7fe0e0"))
	water.material_override = material
	water.position = at + Vector3(0, 0.03, 0)
	parent.add_child(water)
	var stone := view.material(t.plinth, 0.9)
	for i in 14:
		var a := TAU * i / 14.0
		var rock := view.mesh(parent, Meshes3D.rounded_box(Vector3(0.55, 0.25, 0.45), 0.1), stone, at + Vector3(cos(a) * 2.05, 0.08, sin(a) * 2.05))
		rock.rotation.y = -a
	place(parent, "nature/lily_large", at + Vector3(0.6, 0.06, 0.3), 0.12, 0.3, "", t)
	place(parent, "nature/lily_small", at + Vector3(-0.7, 0.06, -0.4), 0.1, 1.3, "", t)


# ---------- placing models ----------

## Loads a kit model ("kit/name"), scales it to `height`, stands it on `at`,
## turns it by `yaw`, and recolours it by `mode`:
##   "" (nature models are repainted green), "seat" (flat seat colour),
##   "pink" (blossom), "dark" (charred), "tint:#hex" (flat colour),
##   "glow:#hex" or "glow:seat" (glowing).
static func place(parent: Node3D, model: String, at: Vector3, height: float, yaw := 0.0, mode := "", t := {}, seat_color := Color.WHITE) -> Node3D:
	var scene: PackedScene = load(KITS + model + ".glb")
	var node: Node3D = scene.instantiate()
	var box := _bounds(node, Transform3D.IDENTITY)
	var s := height / maxf(0.001, box.size.y)
	var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * s)
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	node.transform = Transform3D(basis, at - basis * foot)
	parent.add_child(node)
	if mode == "" and model.begins_with("nature/"):
		mode = "green"
	if mode != "":
		_recolor(node, mode, t, seat_color)
	return node


static func _bounds(node: Node, xform: Transform3D) -> AABB:
	var box := AABB()
	var found := false
	if node is MeshInstance3D and node.mesh != null:
		box = xform * node.mesh.get_aabb()
		found = true
	for child in node.get_children():
		if child is Node3D:
			var sub := _bounds(child, xform * child.transform)
			if sub.size != Vector3.ZERO:
				box = sub if not found else box.merge(sub)
				found = true
	return box


static func _recolor(node: Node, mode: String, t: Dictionary, seat_color: Color) -> void:
	for mesh_node in _meshes(node):
		for i in mesh_node.mesh.get_surface_count():
			var original := mesh_node.get_active_material(i)
			var m: StandardMaterial3D = original.duplicate() if original is StandardMaterial3D else StandardMaterial3D.new()
			var c := m.albedo_color
			var foliage := c.h > 0.38 and c.h < 0.56 and c.s > 0.3
			var bark := c.h > 0.02 and c.h < 0.1 and c.s > 0.4
			if mode == "green" or mode == "pink":
				var leaf: Color = t.get("grass", Color("#3c9a3a")) if mode == "green" else Color("#f7a8c8")
				if mode == "green" and (leaf.get_luminance() > 0.6 or leaf.s < 0.3):
					leaf = Color("#3c9a3a")
				# Blossom covers every leaf, whatever its shade; green only the teal ones.
				if foliage or (mode == "pink" and not bark and c.s > 0.15):
					m.albedo_color = leaf.lerp(leaf.darkened(0.25), clampf(1.0 - c.v, 0.0, 1.0) * 0.6)
				elif bark:
					m.albedo_color = Color("#8b5e3c").lerp(Color("#6b4428"), clampf(1.0 - c.v, 0.0, 1.0))
			elif mode == "seat" or mode.begins_with("tint:"):
				m.albedo_texture = null
				m.albedo_color = seat_color if mode == "seat" else Color(mode.substr(5))
			elif mode == "dark":
				m.albedo_color = c.darkened(0.55)
			elif mode.begins_with("glow:"):
				var glow := seat_color if mode == "glow:seat" else Color(mode.substr(5))
				m.emission_enabled = true
				m.emission = glow
				m.emission_energy_multiplier = 1.6
			mesh_node.set_surface_override_material(i, m)


static func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D and node.mesh != null:
		out.append(node)
	for child in node.get_children():
		out.append_array(_meshes(child))
	return out


# ---------- effects ----------

## A torch on a post: flickering flame and warm light.
static func _torch(parent: Node3D, view: Board3DView, at: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = at
	parent.add_child(holder)
	var post := CylinderMesh.new()
	post.top_radius = 0.09
	post.bottom_radius = 0.13
	post.height = 1.6
	view.mesh(holder, post, view.material(Color("#5a4636"), 0.9), Vector3(0, 0.8, 0))
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.24
	bowl.bottom_radius = 0.12
	bowl.height = 0.2
	view.mesh(holder, bowl, view.material(Color("#c99a3a"), 0.4, 0.6), Vector3(0, 1.66, 0))
	var flame := _particles(14, 0.6, 0.32, true)
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
	flame.direction = Vector3.UP
	flame.spread = 12.0
	flame.initial_velocity_min = 0.6
	flame.initial_velocity_max = 1.1
	flame.gravity = Vector3(0, 0.6, 0)
	flame.scale_amount_min = 0.7
	flame.scale_amount_max = 1.3
	flame.color_ramp = _ramp([Color("#fff3b0"), Color("#ff8a1f"), Color(1, 0.2, 0, 0)])
	flame.position = Vector3(0, 1.8, 0)
	holder.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffa44a")
	light.light_energy = 1.4
	light.omni_range = 3.2
	light.position = Vector3(0, 2.0, 0)
	holder.add_child(light)
	var flicker := view.create_tween().set_loops()
	flicker.tween_property(light, "light_energy", 1.0, 0.12 + randf() * 0.1)
	flicker.tween_property(light, "light_energy", 1.6, 0.1 + randf() * 0.1)


static func _waterfall(parent: Node3D, at: Vector3, outward: Vector3) -> void:
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 10.0)
	sheet.mesh = quad
	var shader := ShaderMaterial.new()
	shader.shader = load("res://src/presentation/shaders/waterfall.gdshader")
	sheet.material_override = shader
	sheet.position = at + outward * 0.15 + Vector3(0, -5.0, 0)
	sheet.rotation.y = atan2(outward.x, outward.z)
	parent.add_child(sheet)


## Soft clouds drifting below and around the island.
static func _clouds(parent: Node3D, view: Board3DView, tint: Color, rng: RandomNumberGenerator) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Textures.soft()
	m.albedo_color = Color(tint, 0.9)
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var spots := [
		[Vector3(-16, -7, 6), 12.0], [Vector3(15, -8, 9), 14.0], [Vector3(0, -12, 16), 18.0],
		[Vector3(-22, -3, -10), 10.0], [Vector3(22, -4, -14), 11.0], [Vector3(-8, -14, -4), 16.0],
		[Vector3(9, -13, -2), 15.0], [Vector3(-28, -9, 20), 13.0], [Vector3(28, -10, 22), 13.0],
	]
	for spot in spots:
		var cloud := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(spot[1], spot[1] * 0.55)
		cloud.mesh = quad
		cloud.material_override = m
		cloud.position = spot[0]
		parent.add_child(cloud)
		_bob(view, cloud, 1.2, 9.0 + rng.randf() * 6.0, true)


static func _moon(parent: Node3D, view: Board3DView) -> void:
	var moon := SphereMesh.new()
	moon.radius = 5.0
	moon.height = 10.0
	var node := view.mesh(parent, moon, view.material(Color("#e8ecff"), 1.0, 0.0, Color("#c8d0ff")), Vector3(-34, 22, -60))
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(34, 34)
	halo.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Textures.soft()
	m.albedo_color = Color(0.55, 0.6, 1.0, 0.45)
	halo.material_override = m
	halo.position = node.position
	parent.add_child(halo)


static func _planets(parent: Node3D, view: Board3DView) -> void:
	var specs := [[Vector3(-40, 14, -70), 9.0, Color("#e0864a"), true], [Vector3(46, 8, -50), 5.0, Color("#6a8cff"), false], [Vector3(30, -18, -40), 3.0, Color("#c86aff"), false]]
	for spec in specs:
		var ball := SphereMesh.new()
		ball.radius = spec[1]
		ball.height = spec[1] * 2.0
		var node := view.mesh(parent, ball, view.material(spec[2], 0.8, 0.0, Color(spec[2]).darkened(0.6)), spec[0])
		if spec[3]:
			var ring := TorusMesh.new()
			ring.inner_radius = spec[1] * 1.3
			ring.outer_radius = spec[1] * 1.7
			var ring_node := view.mesh(node, ring, view.material(Color("#f5d6a8"), 0.7, 0.0, Color("#8a6a40")))
			ring_node.rotation_degrees = Vector3(70, 0, 18)


## Weather over the whole table.
static func _weather(parent: Node3D, kind: String) -> void:
	var p: CPUParticles3D
	match kind:
		"snow":
			p = _particles(160, 9.0, 0.22, false)
			p.gravity = Vector3(0.3, -0.9, 0)
			p.initial_velocity_min = 0.2
			p.initial_velocity_max = 0.6
			p.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0)])
			p.position = Vector3(0, 9, 0)
		"petals":
			p = _particles(70, 10.0, 0.26, false)
			p.gravity = Vector3(0.5, -0.5, 0.2)
			p.initial_velocity_min = 0.2
			p.initial_velocity_max = 0.5
			p.color_ramp = _ramp([Color("#ffc6dc00"), Color("#ffb3cfff"), Color("#ff9cc200")])
			p.position = Vector3(0, 8, 0)
		"embers":
			p = _particles(90, 5.0, 0.16, true)
			p.gravity = Vector3(0.2, 1.4, 0)
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 1.0
			p.color_ramp = _ramp([Color("#ffd27a00"), Color("#ff8a1fff"), Color("#ff3a0a00")])
			p.position = Vector3(0, -0.5, 0)
		"fireflies":
			p = _particles(36, 6.0, 0.22, true)
			p.gravity = Vector3(0, 0.08, 0)
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.4
			p.color_ramp = _ramp([Color("#c8ff7a00"), Color("#d6ff8aff"), Color("#a8ff5a00")])
			p.position = Vector3(0, 1.2, 0)
		"sparkles":
			p = _particles(60, 3.0, 0.24, true)
			p.gravity = Vector3(0, 0.15, 0)
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.2
			p.color_ramp = _ramp([Color("#ffffff00"), Color("#fff0faff"), Color("#ff9cd200")])
			p.position = Vector3(0, 2.0, 0)
		"stars":
			p = _particles(120, 4.0, 0.5, true)
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.05
			p.color_ramp = _ramp([Color("#ffffff00"), Color("#ffffffff"), Color("#ffffff00")])
			p.position = Vector3(0, 10, -30)
		_:
			return
	if kind == "stars":
		p.emission_box_extents = Vector3(70, 30, 70)
	else:
		p.emission_box_extents = Vector3(13, 0.8 if kind == "fireflies" else 1.5, 13)
	parent.add_child(p)


static func _particles(amount: int, lifetime: float, size: float, additive: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Textures.soft()
	m.vertex_color_use_as_albedo = true
	quad.material = m
	p.mesh = quad
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.direction = Vector3(0, -1, 0)
	p.spread = 30.0
	return p


static func _ramp(colors: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray(colors)
	return g


## Drifts a node gently up and down (or sideways) forever.
static func _bob(view: Board3DView, node: Node3D, amount: float, seconds: float, sideways := false) -> void:
	var start := node.position
	var away := start + (Vector3(amount * 2.0, 0, 0) if sideways else Vector3(0, amount, 0))
	var tween := view.create_tween().set_loops()
	tween.tween_property(node, "position", away, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, "position", start, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
