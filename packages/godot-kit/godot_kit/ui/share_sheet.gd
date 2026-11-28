class_name ShareSheet
extends RefCounted
## Shares a text the way the phone does it: Android's share sheet (WhatsApp,
## Messages, email...) through Godot's AndroidRuntime bridge, no plugin
## needed. Anywhere else, or if Android refuses, the text goes to the
## clipboard instead and share() returns false so the screen can say
## "Copied".

const MAX_CHARS := 2000


## True when the share sheet opened; false when the text was copied instead.
static func share(text: String, title := "Share") -> bool:
	text = text.left(MAX_CHARS)
	if _android_share(text, title):
		return true
	copy(text)
	return false


static func copy(text: String) -> void:
	DisplayServer.clipboard_set(text.left(MAX_CHARS))


## The clipboard's text ("" when there is none or it can't be read).
static func paste() -> String:
	return DisplayServer.clipboard_get().left(MAX_CHARS) if DisplayServer.clipboard_has() else ""


static func _android_share(text: String, title: String) -> bool:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return false
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var activity: Object = runtime.getActivity()
	var intent_class: Object = JavaClassWrapper.wrap("android.content.Intent")
	if activity == null or intent_class == null:
		return false
	var intent: Object = intent_class.Intent("android.intent.action.SEND")
	if intent == null:
		JavaClassWrapper.get_exception()  # clear it
		return false
	intent.setType("text/plain")
	intent.putExtra("android.intent.extra.TEXT", text)
	var chooser: Object = intent_class.createChooser(intent, title)
	var shown: Object = chooser if chooser != null else intent
	# Activities start on Android's UI thread. The callable runs there, so it
	# touches only these Java objects, never the scene tree.
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(func() -> void: activity.startActivity(shown)))
	return JavaClassWrapper.get_exception() == null
