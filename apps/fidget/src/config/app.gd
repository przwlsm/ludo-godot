extends Node
## Composition root (autoload "App"): the only place that chooses concrete
## classes and reads the toys' data files. A new toy is one more line in `toys`.

const NAME := "Fidget"
const SCREENS := {
	"home": "res://src/presentation/home/home_screen.gd",
	"toy": "res://src/presentation/toy/toy_screen.gd",
}

## The collection, in the order of the case until the player has favourites.
var toys: Array[ToyKind] = [
	ToyKind.finished("spinner", "Spinner", "Flick it", SpinnerSpec.MATERIALS, SpinnerToy.new, SpinnerView.new, TuningRows.SPINNER),
	ToyKind.finished("cradle", "Newton's cradle", "Lift a ball and let go", CradleSpec.MATERIALS, CradleToy.new, CradleView.new, TuningRows.CRADLE),
	ToyKind.finished("bubbles", "Bubble popper", "Press the bubbles", BubbleSpec.MATERIALS, BubbleToy.new, BubbleView.new, TuningRows.BUBBLES),
	ToyKind.finished("slider", "Magnetic slider", "Push it until it snaps", SliderSpec.MATERIALS, SliderToy.new, SliderView.new, TuningRows.SLIDER),
	ToyKind.finished("sand", "Sand tray", "Draw in the sand", SandSpec.MATERIALS, SandToy.new, SandView.new, TuningRows.SAND),
	ToyKind.finished("balls", "Steel balls", "Tilt the phone", BallsSpec.MATERIALS, BallsToy.new, BallsView.new, TuningRows.BALLS),
	ToyKind.finished("pen", "Clicky pen", "Press the button", PenSpec.MATERIALS, PenToy.new, PenView.new, TuningRows.PEN),
	ToyKind.finished("ferro", "Magnetic liquid", "Hold a finger on it", FerroSpec.MATERIALS, FerroToy.new, FerroView.new, TuningRows.FERRO),
	ToyKind.finished("bowl", "Singing bowl", "Circle the rim slowly", BowlSpec.MATERIALS, BowlToy.new, BowlView.new, TuningRows.BOWL),
	ToyKind.finished("lighter", "Flip lighter", "Flip it open", LighterSpec.MATERIALS, LighterToy.new, LighterView.new, TuningRows.LIGHTER),
	ToyKind.finished("lock", "Combination lock", "The tag has the numbers", LockSpec.MATERIALS, LockToy.new, LockView.new, TuningRows.LOCK),
	ToyKind.finished("slime", "Slime", "Press it and pull", SlimeSpec.MATERIALS, SlimeToy.new, SlimeView.new, TuningRows.SLIME),
	ToyKind.finished("musicbox", "Music box", "Turn the key", MusicboxSpec.MATERIALS, MusicboxToy.new, MusicboxView.new, TuningRows.MUSICBOX),
	ToyKind.finished("gyroball", "Gyro ball", "Circle your wrist", GyroballSpec.MATERIALS, GyroballToy.new, GyroballView.new, TuningRows.GYROBALL),
	ToyKind.finished("water", "Floating lights", "Touch the water", WaterSpec.MATERIALS, WaterToy.new, WaterView.new, TuningRows.WATER),
	ToyKind.finished("switches", "Switches", "Flip them all", SwitchesSpec.MATERIALS, SwitchesToy.new, SwitchesView.new, TuningRows.SWITCHES),
]
## The flowers of all played days. Opens like a toy, but lies in its own place.
var garden := ToyKind.finished("garden", "Your garden", "Stroke the flowers", ["bowl"], _make_garden, GardenView.new, TuningRows.GARDEN)
var router := SceneRouter.new(SCREENS)
var clock: Clock = SystemClock.new()
var settings: ToySettings
var played: PlayLog
var days: DayBook
var sensor: MotionSensor
var sound: ToySound
var haptics: ToyHaptics

var _data := {}  # toy -> its data file
var _merged := {}  # the same with tuned numbers laid over


func _init() -> void:
	var materials := {}
	var ids: Array[String] = []
	for toy in toys:
		ids.append(toy.id)
	days = DayBook.new(FileStore.new(), ids)
	days.grew.connect(_open_gifts)
	for toy: ToyKind in toys + [garden]:
		if toy.ready:
			materials[toy.id] = materials_of(toy)
			_data[toy.id] = _read(toy.data_path)
	settings = ToySettings.new(FileStore.new(), materials)
	played = PlayLog.new(FileStore.new(), clock, ids)
	sort_toys()
	var feel: Object = Engine.get_singleton("Feel") if Engine.has_singleton("Feel") else null
	if feel != null:
		if not feel.start():
			push_warning("The toys have no sound: the phone refused a sound stream")
		sensor = FeelMotion.new(feel)
		sound = FeelSound.new(feel)
	else:
		sensor = GodotMotion.new()
		sound = ToySound.new()
	haptics = PhoneHaptics.new(settings, feel)
	settings.changed.connect(_apply)
	_apply()


func _ready() -> void:
	Input.use_accumulated_input = false
	get_tree().quit_on_go_back = false
	get_window().size_changed.connect(_fit_window)
	_fit_window()


## The favourites come first. Only between visits: a toy never moves while the
## player looks for it.
func sort_toys() -> void:
	var sorted: Array[ToyKind] = []
	for id in played.order():
		sorted.append(kind(id))
	toys = sorted


func kind(toy: String) -> ToyKind:
	if toy == garden.id:
		return garden
	for entry in toys:
		if entry.id == toy:
			return entry
	return toys[0]


## Those the player may choose now: gifts still to come are left out.
func materials_of(toy: ToyKind) -> Array:
	return toy.materials.filter(func(material: String) -> bool:
		return not Gift.all().any(func(gift: Gift) -> bool:
			return gift.toy == toy.id and gift.material == material and gift.days > days.count()))


func toy_data(toy: String) -> Dictionary:
	return _merged.get(toy, {})


## One part ("look", "voice") of a material's data.
func material_part(toy: String, material: String, part: String) -> Dictionary:
	return _part(_part(_part(toy_data(toy), "materials"), material), part)


## The day on the player's calendar, counted from 1970.
func today() -> int:
	return floori((clock.now_unix() + int(Time.get_time_zone_from_system().bias) * 60) / 86400.0)


## Today's moment, new for each visit to a toy.
func moment() -> Moment:
	return Moments.for_day(today())


## The hour on the player's wall clock, 0..23.
func local_hour() -> int:
	return posmod((clock.now_unix() + int(Time.get_time_zone_from_system().bias) * 60) / 3600, 24)


func _open_gifts() -> void:
	for toy in toys:
		for material: String in materials_of(toy):
			settings.allow(toy.id, material)


func _make_garden(to_sensor: MotionSensor, to_sound: ToySound, to_haptics: ToyHaptics) -> GardenToy:
	return GardenToy.new(to_sensor, to_sound, to_haptics, days)


func _apply() -> void:
	for toy: String in _data:
		_merged[toy] = settings.over(toy, _data[toy])
	sound.set_volume(settings.volume)


## One layout unit is the same real size on every screen. Phones stay upright,
## so turning one spins the toy and not the picture; tablets work at any angle.
func _fit_window() -> void:
	var window := get_window()
	var pixels := Vector2(window.size)
	var dpi := float(DisplayServer.screen_get_dpi()) if OS.has_feature("mobile") else 160.0
	var factor := DeviceScreen.scale_of(pixels, dpi)
	if not is_equal_approx(window.content_scale_factor, factor):
		window.content_scale_factor = factor
	if OS.has_feature("mobile"):
		var wanted := DisplayServer.SCREEN_SENSOR if DeviceScreen.is_tablet(pixels / factor) else DisplayServer.SCREEN_PORTRAIT
		if DisplayServer.screen_get_orientation() != wanted:
			DisplayServer.screen_set_orientation(wanted)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}


static func _read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Unreadable toy data: %s" % path)
		return {}
	return parsed
