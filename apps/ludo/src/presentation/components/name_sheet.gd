class_name NameSheet
## Asks for the player's name, with the profile's length limit and tidying.


## Opens the sheet on `host`; `on_done` gets the tidied name.
static func open(host: Control, title_text: String, button_text: String, on_done: Callable) -> Sheet:
	var current := App.profiles.profile.name
	return Sheet.text_entry(host, title_text, "This is how other players will see you.", button_text,
		func(text: String) -> void: on_done.call(Profile.clean_name(text)),
		"" if current == Profile.DEFAULT_NAME else current, "Your name", Profile.MAX_NAME)
