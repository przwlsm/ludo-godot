class_name OfflineBilling
extends Billing
## The billing adapter used until the Google Play Billing plugin is added:
## the store is never available, so nothing can be bought by accident and the
## Market says so plainly.


func is_available() -> bool:
	return false


func purchase(product_id: String) -> void:
	failed.emit(product_id, "unavailable")


func restore() -> void:
	failed.emit("", "unavailable")
