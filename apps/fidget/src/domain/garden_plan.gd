class_name GardenPlan
extends RefCounted
## Where the flowers of a bed stand. Centimetres, the middle of the bowl at zero.

const BED := 30  # flowers in one bowl: a month of play
const WIDE := 4.25
const GOLDEN := 2.399963
const SHAPES := 5
const STEM := 2.6

## Shape and colour of each toy's flower.
const KINDS := {
	"spinner": [4, "#F0A030"], "cradle": [0, "#EDEFF6"], "bubbles": [3, "#FF8FB0"], "slider": [4, "#7FB4FF"],
	"sand": [0, "#F6D27A"], "balls": [1, "#5FD0B0"], "pen": [2, "#FF6A55"], "ferro": [1, "#8A5CFF"],
	"bowl": [3, "#FFB24A"], "lighter": [2, "#FF9A3C"], "lock": [4, "#E46A8A"], "slime": [1, "#C65BE0"],
	"musicbox": [0, "#FFC4D8"], "gyroball": [4, "#4F7BFF"], "water": [3, "#FFF0D8"], "switches": [2, "#FFD23C"],
}


## Turning each flower on by the golden angle spreads them evenly, however many
## there are; from the middle outwards.
static func stands(at: int) -> Transform3D:
	var way := at * GOLDEN + 0.6
	var out := WIDE * sqrt((at + 0.35) / BED)
	var size := 0.86 + 0.30 * _some(at, 0.618) - 0.10 * out / WIDE
	var place := Vector3(cos(way) * out, 0.45 * (1.0 - out * out / (WIDE * WIDE * 1.3)), sin(way) * out)
	var leans := Basis(Vector3(sin(way), 0.0, -cos(way)).normalized(), 0.34 * out / WIDE + 0.03)
	return Transform3D((leans * Basis(Vector3.UP, TAU * _some(at, 0.445))).scaled_local(Vector3.ONE * size), place)


static func head(at: int) -> Vector3:
	return stands(at) * Vector3(0.0, STEM, 0.0)


static func beds(flowers: int) -> int:
	return maxi(1, ceili(flowers / float(BED)))


static func _some(at: int, step: float) -> float:
	return fposmod(at * step + 0.37, 1.0)
