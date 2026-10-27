extends Control
## A preview of the fantasy kit: HUD buttons pinned to the screen's corners and
## bottom edge by their anchors, each opening a FantasyPopup. Run this scene
## (F6) and resize the window to try any aspect ratio. Inside the app, Main's
## safe-area host keeps the same anchors clear of notches.


func _ready() -> void:
	%HomeButton.pressed.connect(func() -> void:
		FantasyPopup.open(self, "Leave Match?", "Your coins stay where they are, but the match counts as a loss.", "Stay", "Leave")
	)
	%SettingsButton.pressed.connect(func() -> void:
		FantasyPopup.open(self, "Settings", "Sound, vibration and colours live on the Settings screen.", "OK")
	)
	%GiftButton.pressed.connect(func() -> void:
		var popup := FantasyPopup.open(self, "Daily Reward", "Your chest is ready! Claim 250 coins before tomorrow's chest replaces it.", "Claim", "Later")
		popup.confirmed.connect(func() -> void: App.feedback.reward())
	)
	%PlayButton.pressed.connect(func() -> void:
		FantasyPopup.open(self, "Ready?", "Four seats, one crown. Roll a six to leave your yard.", "Play", "Not yet")
	)
