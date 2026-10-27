class_name ArenaZones
## The look of each Royal Road hall on the arena map: its ground colour and
## the kit models standing in it. Props are [model, height, dx, dz, dy, mode],
## placed relative to the zone's centre (heights and offsets are scaled up by
## ArenaMap.PROP_SCALE): negative dz is behind the track,
## positive dz in front of it (kept low, so the track stays in view). `mode`
## recolours a model as in Themes3D.place ("tint:#rrggbb").

const ZONES := {
	"village": {
		"title": "Village", "ground": Color("#7cc45c"),
		"props": [
			["town/tree-high-round", 2.0, -1.9, -1.7], ["nature/tree_oak", 2.2, -0.2, -2.1],
			["town/tree", 1.6, 1.2, -1.5], ["nature/tree_pineRoundA", 1.8, 2.1, -2.2],
			["town/hedge", 0.5, -2.0, 1.9], ["nature/flower_redA", 0.35, 0.4, 1.9],
			["nature/flower_yellowA", 0.35, 1.3, 2.0], ["nature/mushroom_redGroup", 0.3, -0.9, 2.0],
		],
	},
	"merchant": {
		"title": "Market", "ground": Color("#e9c37c"),
		"props": [
			["town/stall-red", 1.3, -1.7, -1.7], ["town/stall-green", 1.3, 0.0, -1.9],
			["town/cart", 0.8, 1.7, -1.6], ["town/banner-red", 1.5, 1.0, -2.2],
			["town/lantern", 0.8, 0.9, 1.9], ["pirate/barrel", 0.45, -1.8, 1.9],
			["pirate/crate", 0.45, -1.2, 2.0],
		],
	},
	"knight": {
		"title": "Knight", "ground": Color("#aab2bc"),
		"props": [
			["castle/tower-square-base", 1.0, -1.6, -1.8], ["castle/tower-square-mid-windows", 1.0, -1.6, -1.8, 1.0],
			["castle/tower-square-roof", 1.1, -1.6, -1.8, 2.0, "tint:#d6453b"],
			["castle/wall", 0.9, 0.1, -2.0], ["castle/wall", 0.9, 1.2, -2.0],
			["castle/flag-banner-long", 1.7, 1.9, -1.7, 0.0, "tint:#3b74c4"],
			["castle/rocks-small", 0.4, -1.4, 1.9], ["castle/rocks-small", 0.35, 1.5, 2.0],
		],
	},
	"baron": {
		"title": "Harbour", "ground": Color("#4fb3d9"), "glossy": true,
		"props": [
			["pirate/ship-pirate-medium", 2.0, -0.9, -1.8], ["pirate/structure-platform-dock", 0.5, 1.4, -1.5],
			["pirate/tower-complete-small", 2.0, 1.9, -2.1], ["pirate/boat-row-large", 0.45, 1.0, 1.3],
			["pirate/rocks-sand-a", 0.4, -1.6, 2.0],
		],
	},
	"duke": {
		"title": "Snow", "ground": Color("#eef3f7"),
		"props": [
			["holiday/tree-snow-a", 1.8, -1.9, -1.9], ["holiday/tree-decorated-snow", 2.1, -0.1, -2.1],
			["holiday/snowman-hat", 1.0, 1.4, -1.6], ["holiday/tree-snow-b", 1.6, 2.0, -2.2],
			["holiday/present-a-cube", 0.4, -1.4, 1.9], ["holiday/present-a-round", 0.4, -0.8, 2.0],
			["holiday/snow-pile", 0.35, 0.7, 1.9], ["holiday/present-b-cube", 0.4, 1.6, 2.0],
		],
	},
	"king": {
		"title": "Candy", "ground": Color("#f4a6c8"),
		"props": [
			["food/cake-birthday", 1.2, -1.6, -1.7], ["food/lollypop", 1.7, 0.1, -2.0],
			["food/cupcake", 0.8, 1.0, -1.6], ["food/ice-cream", 1.3, 1.9, -1.9],
			["food/donut-sprinkles", 0.35, -1.6, 1.9], ["holiday/candy-cane-red", 0.8, 0.2, 2.0],
			["food/strawberry", 0.35, 1.3, 1.9],
		],
	},
	"emperor": {
		"title": "Crystal", "ground": Color("#7a5cbf"),
		"props": [
			["volcano/tower-round-crystals", 2.3, -1.4, -1.8], ["volcano/detail-crystal-large", 1.2, 0.6, -1.9],
			["space/rock_crystalsLargeA", 1.0, 1.8, -1.6], ["volcano/detail-rocks", 0.5, -1.6, 1.9],
			["volcano/detail-crystal", 0.6, 1.4, 2.0],
		],
	},
	"legends": {
		"title": "Summit", "ground": Color("#f2c14e"), "summit": true,
		"props": [
			["castle/tower-hexagon-base", 1.2, 1.5, -1.9], ["castle/tower-hexagon-mid", 1.2, 1.5, -1.9, 1.2],
			["castle/tower-hexagon-roof", 1.3, 1.5, -1.9, 2.4, "tint:#e0a020"],
			["castle/flag-pennant", 1.4, 0.4, -2.2, 0.0, "tint:#d6453b"],
		],
	},
}


static func zone(hall_id: String) -> Dictionary:
	return ZONES.get(hall_id, ZONES.village)
