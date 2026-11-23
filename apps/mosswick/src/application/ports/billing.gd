class_name Billing
extends RefCounted
## Port for real-money purchases (spec §8: Google Play Billing). The app only
## talks to this; the composition root picks the adapter. A finished purchase
## arrives as `purchased(product_id)`, after the store has confirmed it.

signal purchased(product_id: String)
signal failed(product_id: String, reason: String)


## True when the store can take payments right now.
func is_available() -> bool:
	return false


## Starts a purchase. The result comes back through the signals.
func purchase(product_id: String) -> void:
	failed.emit(product_id, "unavailable")


## Asks the store to replay owned non-consumables (after a reinstall).
func restore() -> void:
	failed.emit("", "unavailable")
