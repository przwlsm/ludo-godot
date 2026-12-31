class_name SettingsCard
extends BottomCard
## Sound and vibration, nothing more.


func _init(settings: ToySettings, vibration_allowed: bool) -> void:
	super("Settings")
	add_slider("Sound", settings.volume, 0.0, 1.0, func(to: float) -> void:
		settings.volume = to
		settings.save())
	add_text("Your own music keeps playing underneath.", 14, ToyTheme.FAINT)
	var button := add_button("", func() -> void: pass)
	var name_it := func() -> void: button.text = "Vibration: %s" % ("on" if settings.vibration else "off")
	name_it.call()
	button.pressed.connect(func() -> void:
		settings.vibration = not settings.vibration
		settings.save()
		name_it.call())
	if not vibration_allowed:
		add_text("Vibration is switched off in your phone's settings. Turn it on there to feel the toy.", 14, ToyTheme.FAINT)
