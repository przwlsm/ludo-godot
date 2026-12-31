class_name TuningRows
## What the hidden tuning panel offers for each toy: [path in the toy's data
## file, name, least, most].

const SPINNER := [
	["touch/assist", "Flick strength", 1.0, 3.0],
	["touch/push", "How fast a flick grips", 200.0, 4000.0],
	["touch/brake", "How fast a finger stops it", 20.0, 1500.0],
	["touch/capBrake", "Brake from the cap", 0.0, 120.0],
	["air/drag", "Air drag", 0.0, 6e-9],
	["materials/%s/bearing", "Bearing friction", 1e-5, 4e-4],
	["materials/%s/density", "Weight", 1000.0, 12000.0],
	["motion/wobbleTurn", "Wobble when the phone turns", 0.0, 2.0],
	["motion/wobblePush", "Wobble when shaken", 0.0, 4.0],
	["motion/loadFromTilt", "Drag when shaken", 0.0, 1.0],
	["motion/handBrake", "Brake from a hand above", 0.0, 60.0],
	["feel/tickBelow", "Ticks start below this speed", 0.0, 40.0],
	["feel/ticksASecond", "Most ticks a second", 2.0, 25.0],
	["feel/tickStrength", "Tick strength", 0.0, 1.0],
	["feel/fullKick", "Speed for the hardest kick", 10.0, 200.0],
	["feel/rattleFrom", "Shake needed to rattle", 4.0, 40.0],
	["materials/%s/voice/hiss", "Bearing sound", 0.0, 2.0],
	["materials/%s/voice/air", "Wind sound", 0.0, 2.0],
	["materials/%s/voice/ticks", "Ball ticks", 0.0, 2.0],
	["materials/%s/voice/ring", "How long it rings", 0.01, 1.2],
	["materials/%s/voice/bright", "Brightness of the ring", 0.0, 1.5],
	["materials/%s/look/rough", "Shine to matte", 0.02, 0.8],
	["materials/%s/look/brushed", "Brushed metal", 0.0, 1.0],
]

const CRADLE := [
	["materials/%s/bounce", "How long it keeps clicking", 0.9, 1.0],
	["swing/air", "Air drag", 0.0, 0.3],
	["swing/handAir", "Calmed by a hand above", 0.0, 6.0],
	["swing/tiltMost", "How far it follows a tilt", 0.0, 1.2],
	["shape/string", "Length of the strings", 0.05, 0.12],
	["touch/follow", "How tightly a ball follows", 10.0, 150.0],
	["touch/grab", "How near a finger must be", 1.0, 4.0],
	["feel/fullClick", "Speed for the hardest click", 0.1, 2.0],
	["feel/quietest", "Softest click still heard", 0.0, 0.1],
	["materials/%s/voice/ring", "How long it rings", 0.005, 0.5],
	["materials/%s/voice/bright", "Brightness of the click", 0.0, 1.5],
	["materials/%s/voice/thud", "Depth of the click", 0.0, 1.5],
	["materials/%s/voice/air", "Breath of the swing", 0.0, 1.0],
]

const BUBBLES := [
	["materials/%s/modulus", "Stiffness of the rubber", 5e5, 6e6],
	["materials/%s/wall", "Thickness of the rubber", 0.0006, 0.0016],
	["snap/depthFactor", "How deep before it gives way", 1.8, 4.5],
	["touch/downSpeed", "How fast a finger presses", 0.1, 0.8],
	["touch/tip", "How firm a fingertip is", 400.0, 4000.0],
	["touch/rim", "Harder at the rim", 0.0, 3.0],
	["feel/fullPop", "Speed for the loudest pop", 0.5, 10.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
	["feel/noteSpread", "Difference between bubbles", 0.0, 0.3],
	["feel/ring", "How long a pop rings", 0.003, 0.06],
	["materials/%s/look/gloss", "Matte to shiny", 0.0, 1.0],
	["materials/%s/look/clear", "How clear the rubber is", 0.0, 1.0],
]

const SLIDER := [
	["materials/%s/strength", "Strength of the magnets", 0.4, 1.8],
	["materials/%s/density", "Weight of the metal", 1500.0, 15000.0],
	["glide/friction", "Friction", 0.02, 0.3],
	["glide/drag", "Drag", 0.0, 8.0],
	["touch/thumb", "Firmness of the thumb", 1500.0, 9000.0],
	["touch/thumbSkin", "Grip of the skin", 0.0, 15.0],
	["touch/thumbTwist", "How straight the thumb holds it", 0.0, 2.0],
	["feel/fullClack", "Speed for the loudest snap", 0.4, 4.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
	["feel/letGo", "Click as it lets go", 0.0, 0.6],
	["feel/rub", "Sound of sliding", 0.0, 1.0],
	["feel/tock", "Low knock under the snap", 0.0, 1.0],
	["materials/%s/voice/ring", "How long it rings", 0.01, 0.3],
]
