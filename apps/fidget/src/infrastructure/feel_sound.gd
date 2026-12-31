class_name FeelSound
extends ToySound
## Sound through the Feel Android plugin's C++ synth, about 20 ms from finger
## to ear on the phone's speaker or a cable. Bluetooth adds its own delay.

var _feel: Object


func _init(feel: Object) -> void:
	_feel = feel


func follow(speed: float, bearing_load: float, rub: float, hush: float) -> void:
	_feel.soundMotion(speed, bearing_load, rub, hush)


func strike(strength: float, side := 0.0) -> void:
	_feel.strike(strength, side)


func pop(strength: float, side: float, note: float, ring: float) -> void:
	_feel.pop(strength, side, note, ring)


func set_voice(voice: ToyVoice) -> void:
	_feel.voice(voice.notes + PackedFloat32Array([voice.ring, voice.bright, voice.hiss, voice.air, voice.ticks, voice.thud]))


func set_volume(volume: float) -> void:
	# Ears hear loudness by ratio, so an even slider needs a curve.
	_feel.volume(volume * volume)


func output() -> Output:
	match _feel.output():
		1: return Output.EARPHONES
		2: return Output.BLUETOOTH
	return Output.SPEAKER
