class_name DemoBilling
extends Billing
## Adapter for debug builds only: a stand-in store that "sells" anything after
## a short pause, so purchases can be tried on a phone before the Google Play
## Billing plugin is set up. The composition root never uses it in a release
## build (that keeps OfflineBilling: nothing can be bought).

const PAUSE := 1.2


func is_available() -> bool:
	return Engine.get_main_loop() is SceneTree


func purchase(product_id: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		failed.emit(product_id, "unavailable")
		return
	await tree.create_timer(PAUSE).timeout
	purchased.emit(product_id)


func restore() -> void:
	failed.emit("", "nothing to restore in the demo store")
