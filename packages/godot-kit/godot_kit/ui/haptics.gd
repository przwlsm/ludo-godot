class_name Haptics
extends RefCounted
## Taps you can feel. On Android 10+ it plays the phone's own tuned effects
## (tick, click, heavy click, double click) through Godot's AndroidRuntime
## bridge: crisp on a good motor instead of a mushy buzz. Older phones, other
## platforms' handhelds and any failure fall back to short pulses with
## Input.vibrate_handheld. A pattern is a list of [delay_ms, Kind] steps.
## Off everywhere but phones and tablets.

enum Kind { TICK, CLICK, HEAVY, DOUBLE }

## android.os.VibrationEffect.EFFECT_* for each kind.
const PREDEFINED := {Kind.TICK: 2, Kind.CLICK: 0, Kind.HEAVY: 5, Kind.DOUBLE: 1}
## [ms, amplitude] pulses when the phone's effects aren't there.
const FALLBACK := {Kind.TICK: [10, 0.35], Kind.CLICK: [16, 0.55], Kind.HEAVY: [30, 0.95], Kind.DOUBLE: [22, 0.7]}
const DOUBLE_GAP_MS := 90
const MAX_STEPS := 16
const MAX_PULSE_MS := 400

## -1 not looked yet, 0 no phone effects, 1 ready.
static var _native := -1
static var _vibrator: Object
static var _effects: Object


static func play(kind: Kind) -> void:
	if not OS.has_feature("mobile"):
		return
	if _native_ready() and _play_native(kind):
		return
	var pulse_of: Array = FALLBACK[kind]
	pulse(pulse_of[0], pulse_of[1])
	if kind == Kind.DOUBLE:
		_later(DOUBLE_GAP_MS, pulse.bind(pulse_of[0], pulse_of[1]))


## Plays [[delay_ms, Kind], ...]; delays count from the start.
static func pattern(steps: Array) -> void:
	for i in mini(steps.size(), MAX_STEPS):
		var step: Variant = steps[i]
		if not step is Array or step.size() < 2:
			continue
		var delay := clampi(int(step[0]), 0, 5000)
		if delay == 0:
			play(step[1])
		else:
			_later(delay, play.bind(step[1]))


## A plain buzz: `ms` long, `amplitude` 0..1 (-1 = the phone's default).
static func pulse(ms: int, amplitude := -1.0) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(clampi(ms, 1, MAX_PULSE_MS), clampf(amplitude, -1.0, 1.0))


static func _later(ms: int, call: Callable) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.create_timer(ms / 1000.0, true, false, true).timeout.connect(call)


static func _play_native(kind: Kind) -> bool:
	var effect: Object = _effects.createPredefined(PREDEFINED[kind])
	if effect != null:
		_vibrator.vibrate(effect)
	if effect == null or JavaClassWrapper.get_exception() != null:
		_native = 0  # stop asking; pulses from now on
		return false
	return true


## Finds the vibrator and VibrationEffect.createPredefined (Android 10+) once.
static func _native_ready() -> bool:
	if _native == -1:
		_native = 0
		if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime"):
			var context: Object = Engine.get_singleton("AndroidRuntime").getApplicationContext()
			var vibrator: Object = context.getSystemService("vibrator") if context != null else null
			var effects: Object = JavaClassWrapper.wrap("android.os.VibrationEffect")
			if vibrator != null and effects != null and vibrator.hasVibrator() and _has_method(effects, "createPredefined"):
				_vibrator = vibrator
				_effects = effects
				_native = 1
			JavaClassWrapper.get_exception()  # clear any
	return _native == 1


static func _has_method(java_class: Object, method: String) -> bool:
	for entry: Variant in java_class.get_java_method_list():
		if entry is Dictionary and entry.get("name", "") == method:
			return true
	return false
