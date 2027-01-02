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
	["materials/%s/density", "Weight", 1000.0, 20000.0],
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

const SAND := [
	["touch/fingerWide", "Width of a finger's line", 0.0, 0.006],
	["touch/fingerDeep", "Depth of a finger's line", 0.0006, 0.003],
	["touch/toothDeep", "Depth of the rake", 0.0002, 0.0015],
	["touch/toothGap", "Between the rake's teeth", 0.002, 0.008],
	["materials/%s/repose", "Steepest the sand stands (degrees)", 20.0, 42.0],
	["materials/%s/kept", "Height of the ridges", 0.2, 1.0],
	["materials/%s/voice/hiss", "Hiss of the sand", 0.0, 1.2],
	["materials/%s/voice/ticks", "Single grains", 0.0, 1.5],
	["feel/rub", "Body of the sound", 0.0, 1.0],
]

const BALLS := [
	["materials/%s/bounce", "Bounce between balls", 0.4, 0.98],
	["materials/%s/rimBounce", "Bounce off the wood", 0.1, 0.9],
	["roll/resistance", "How easily they roll", 0.0, 0.03],
	["roll/drag", "How soon they slow down", 0.0, 1.0],
	["feel/fullClick", "Speed for the loudest click", 0.2, 2.5],
	["feel/rimNote", "Note of the wood", 120.0, 700.0],
	["feel/rumble", "Sound of rolling", 0.0, 400.0],
	["materials/%s/voice/ring", "How long a click rings", 0.01, 0.2],
]

const PEN := [
	["materials/%s/preload", "Spring with the button up", 0.3, 2.5],
	["materials/%s/stiffness", "Stiffness of the spring", 100.0, 900.0],
	["materials/%s/mass", "Weight of what moves", 0.001, 0.008],
	["touch/downSpeed", "How fast a finger presses", 0.05, 0.6],
	["move/bounce", "Bounce as it stops", 0.0, 0.6],
	["feel/fullClick", "Speed for the loudest click", 0.5, 4.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
	["feel/tock", "Low knock under the click", 0.0, 1.0],
	["materials/%s/voice/ring", "How long it rings", 0.005, 0.12],
]

const FERRO := [
	["magnet/pull", "Pull of the magnet", 5.0, 120.0],
	["magnet/deep", "How deep the magnet lies", 0.005, 0.025],
	["magnet/bring", "How quickly it comes up", 2.0, 40.0],
	["liquid/apartMagnetised", "Between two spikes", 0.0035, 0.009],
	["liquid/push", "How hard spikes push apart", 2.0, 40.0],
	["liquid/hold", "Surface tension", 0.0, 20.0],
	["liquid/slide", "How easily it runs downhill", 0.0, 1.0],
	["materials/%s/drag", "Thickness of the liquid", 5.0, 60.0],
	["spikes/calm", "How soon spikes stop quivering", 0.03, 0.8],
	["feel/drip", "Loudness of the small sounds", 0.0, 0.6],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]

const BOWL := [
	["rub/grow", "How soon rubbing makes it sing", 0.3, 6.0],
	["rub/slowest", "Slowest rub that sings", 0.01, 0.2],
	["rub/chatters", "Speed where the mallet chatters", 0.3, 1.5],
	["rub/turns", "How closely the sound follows the mallet", 0.0, 20.0],
	["materials/%s/split", "Slow beating, a second", 0.0, 4.0],
	["touch/stops", "How soon a resting finger stops it", 5.0, 120.0],
	["feel/loud", "Loudness of the notes", 0.02, 0.5],
	["feel/hiss", "Sound of the mallet on the rim", 0.0, 0.4],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]

const LIGHTER := [
	["lid/spring", "Snap of the lid", 300.0, 4000.0],
	["lid/slips", "Where the lid snaps over", 0.2, 1.4],
	["lid/bounce", "Bounce when it shuts", 0.0, 0.5],
	["wheel/lights", "Speed that lights it", 5.0, 80.0],
	["flame/tall", "Height of the flame", 0.01, 0.05],
	["flame/flicker", "Restless flame", 0.0, 1.0],
	["materials/%s/pitch", "Pitch of the clang", 0.5, 1.5],
	["feel/loud", "Loudness of the clang", 0.1, 1.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
	["feel/flick", "Wrist flick that opens it", 4.0, 25.0],
]

const LOCK := [
	["dial/forgives", "Marks a number may be missed by", 0.3, 3.0],
	["dial/friction", "How soon the dial stops", 2.0, 200.0],
	["shackle/travel", "How far the shackle springs out", 0.003, 0.02],
	["shackle/spring", "Snap of the shackle", 5.0, 200.0],
	["materials/%s/pitch", "Pitch of the metal", 0.5, 1.5],
	["feel/loud", "Loudness of the clunks", 0.1, 1.0],
	["feel/ticks", "Loudness of the ticks", 0.0, 0.5],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]

const SLIME := [
	["materials/%s/stiffness", "Stiffness", 300.0, 6000.0],
	["materials/%s/viscosity", "Thickness", 50.0, 6000.0],
	["touch/along", "How far round a finger it moves", 0.005, 0.03],
	["touch/tears", "How far it stretches before it slips", 0.003, 0.03],
	["touch/recoils", "How quickly it springs back", 2.0, 40.0],
	["touch/deep", "Depth of a finger's dent", 0.001, 0.008],
	["touch/quiver", "Speed of the jiggle", 20.0, 150.0],
	["touch/calm", "How soon the jiggle stops", 0.08, 1.0],
	["feel/wet", "Loudness of the squelch", 0.0, 1.0],
	["feel/pops", "Loudness of the bubbles", 0.0, 1.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]

const GARDEN := [
	["feel/loud", "Loudness of the flowers", 0.0, 1.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]

const GYROBALL := [
	["wheel/assist", "Help for the wrist", 0.5, 4.0],
	["materials/%s/lift", "How quickly it speeds up", 20.0, 400.0],
	["wheel/coast", "How soon it slows down", 1.0, 60.0],
	["wheel/brake", "Brake of a finger", 50.0, 3000.0],
	["lamps/first", "Speed of the first lamp", 20.0, 400.0],
	["lamps/next", "Speed between two lamps", 10.0, 250.0],
	["feel/swipe", "Strength of a swipe", 2.0, 40.0],
	["feel/hum", "Loudness of the hum", 0.0, 1.0],
	["feel/rush", "Loudness of the rush", 0.0, 1.0],
	["feel/loud", "Loudness of the chimes", 0.0, 1.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]

const MUSICBOX := [
	["materials/%s/turn", "Seconds for one round of the tune", 8.0, 40.0],
	["drive/raise", "Pitch of the comb (half steps)", 5.0, 26.0],
	["drive/perKeyTurn", "Winding of one turn of the key", 0.5, 8.0],
	["drive/weakens", "How much it slows as it runs down", 0.0, 0.7],
	["feel/loud", "Loudness of the notes", 0.05, 1.0],
	["feel/clicks", "Loudness of the winding", 0.0, 1.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]

const WATER := [
	["touch/dent", "Height of the rings", 0.0, 2.0],
	["touch/drag", "Rings of a moving finger", 0.0, 2.0],
	["touch/stream", "How a finger takes the water along", 0.0, 20.0],
	["candles/bob", "How fast a candle bobs", 1.0, 8.0],
	["candles/drift", "How soon a candle stops", 0.02, 3.0],
	["slosh/fades", "How long the water swings", 0.3, 10.0],
	["slosh/follows", "How far the water leans", 0.0, 2.0],
	["feel/wet", "Loudness of the drops", 0.0, 1.0],
	["feel/lap", "Loudness of the lapping", 0.0, 1.0],
	["feel/touch", "Loudness of touching candles", 0.0, 1.0],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]

const SWITCHES := [
	["toggle/rate", "Snap of the metal toggle", 100.0, 1500.0],
	["rocker/rate", "Snap of the rocker", 300.0, 3000.0],
	["cover/rate", "Snap of the cover", 60.0, 1500.0],
	["rotary/rate", "Snap of the knob", 60.0, 1000.0],
	["all/springy", "Bounce where they land", 0.0, 0.7],
	["button/down", "Seconds to press the button in", 0.02, 0.3],
	["key/down", "Seconds to press the key", 0.01, 0.2],
	["feel/loud", "Loudness of the clicks", 0.0, 1.0],
	["feel/panel", "Answer of the panel", 0.0, 1.0],
	["feel/creak", "Creak of the knob", 0.0, 1.0],
	["feel/varies", "How much each click differs", 0.0, 0.08],
	["feel/tap", "Strength of the tap", 0.0, 1.0],
]
