class_name TuningCard
extends BottomCard
## The hidden panel (hold the settings button): change how a toy feels while
## playing it. Every row is a number in the toy's data file; "%s" in its path
## stands for the material.


func _init(kind: ToyKind, data: Dictionary, settings: ToySettings) -> void:
	var material_name := settings.material_of(kind.id)
	super("Tuning: %s %s" % [material_name, kind.title.to_lower()])
	for row: Array in kind.tuning:
		var path := path_of(row, material_name)
		add_slider(row[1], value_at(data, path, row[2]), row[2], row[3], func(to: float) -> void: settings.tune(kind.id, path, to), row[3] >= 0.01)
	add_button("Print the numbers", func() -> void: print("TUNED ", kind.id, " ", JSON.stringify(settings.tuned(kind.id))))
	add_button("Back to the original", func() -> void:
		settings.forget_tuning(kind.id)
		closed.emit())


static func path_of(row: Array, material_name: String) -> String:
	return row[0] % material_name if row[0].contains("%s") else row[0]


static func value_at(data: Dictionary, path: String, fallback: float) -> float:
	var at: Variant = data
	for key in path.split("/"):
		at = at.get(key) if at is Dictionary else null
	return float(at) if at is float or at is int else fallback
