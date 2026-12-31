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


func set_voice(_voice: ToyVoice) -> void:
	pass


func set_volume(_volume: float) -> void:
	pass


## Where the sound comes out now.
func output() -> Output:
	return Output.SPEAKER
