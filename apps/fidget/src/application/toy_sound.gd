class_name ToySound
extends RefCounted
## Port: sound made live from a toy's motion. This one is silent.

enum Output { SPEAKER, EARPHONES, BLUETOOTH }


## Called every frame. Speed in rad/s, load in g, rub and hush 0..1.
func follow(_speed: float, _load: float, _rub: float, _hush: float) -> void:
	pass


## A tap or knock on the toy, 0..1, from the left (-1) to the right (1).
func strike(_strength: float, _side := 0.0) -> void:
	pass


## Soft rubber snaps through: its note (Hz) and how long that rings (s).
func pop(_strength: float, _side: float, _note: float, _ring: float) -> void:
	pass


## A piece of metal, 0..23, is hit. How it sounds is set with set_metal().
func clank(_metal: int, _strength: float, _side := 0.0) -> void:
	pass


## The same in so many seconds, so quick clicks keep their order between frames, and
## with every note this many times as high.
func clank_at(_metal: int, _strength: float, _side: float, _later: float, _pitch: float) -> void:
	pass


## Ten notes (Hz, level 0..1, fade in dB/s), then the noise of the hit (level, Hz,
## fade): 33 numbers.
func set_metal(_metal: int, _values: PackedFloat32Array) -> void:
	pass


## A tooth of a music box, 0..23, is let go: its note (Hz), how fast it fades (dB
## a second), and in how many seconds, so a tune keeps its time between frames.
func pluck(_tooth: int, _hertz: float, _fade: float, _strength: float, _side: float, _later: float) -> void:
	pass


## Pure notes that sound until they are changed: hertz, left, right for each, at
## most 16. An empty list lets them fade away.
func tones(_values: PackedFloat32Array) -> void:
	pass


func set_voice(_voice: ToyVoice) -> void:
	pass


func set_volume(_volume: float) -> void:
	pass


## Where the sound comes out now.
func output() -> Output:
	return Output.SPEAKER
