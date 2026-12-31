class_name Entitlements
extends RefCounted
## What real-money purchases give (spec §8): a lamp pack adds lamps; an
## unlock (a premium board theme) is owned for good. It listens to the
## Billing port, so only a purchase the store confirmed grants anything.
## The catalogue comes from data/store.json: {id: {"lamps": n, "unlock": true}}
## (either or both); anything not listed grants nothing.

signal changed

const KEY := "entitlements"
const MAX_OWNED := 64

var _store: KeyValueStore
var _wallet: Wallet
var _catalogue: Dictionary
var _owned := {}
var _billing: Billing


func _init(store: KeyValueStore, wallet: Wallet, billing: Billing, catalogue: Dictionary) -> void:
	_store = store
	_wallet = wallet
	_catalogue = catalogue
	var saved: Variant = store.load_dict(KEY).get("owned")
	if saved is Array:
		for id: Variant in saved.slice(0, MAX_OWNED):
			# Only unlocks the catalogue knows: an edited save can't add others.
			if id is String and _catalogue.get(id, {}).get("unlock", false) == true:
				_owned[id] = true
	_billing = billing
	billing.purchased.connect(_on_purchased)


## Stops listening (the services are being rebuilt after a cloud restore),
## so one purchase can never be granted twice.
func detach() -> void:
	if _billing != null and _billing.purchased.is_connected(_on_purchased):
		_billing.purchased.disconnect(_on_purchased)


func owns(product_id: String) -> bool:
	return _owned.has(product_id)


## The store confirmed a purchase (or a restore): grant it.
func _on_purchased(product_id: String) -> void:
	var entry: Dictionary = _catalogue.get(product_id, {})
	if entry.is_empty():
		return
	var lamps := int(entry.get("lamps", 0))
	if lamps > 0:
		_wallet.earn_lamps(lamps)
	if entry.get("unlock", false) == true and not _owned.has(product_id):
		_owned[product_id] = true
		_store.save_dict(KEY, {"owned": _owned.keys()})
	changed.emit()


## {id: {"lamps": n, "unlock": true}} (either or both) from store.json's products,
## range-checked.
static func catalogue_from(data: Dictionary) -> Dictionary:
	var out := {}
	var entries: Variant = data.get("products")
	if not entries is Array:
		return out
	for entry: Variant in entries:
		if not entry is Dictionary:
			continue
		var id := SafeRead.text(entry, "id", "", 40)
		if not id.is_valid_identifier():
			continue
		var grant := {}
		var lamps := SafeRead.int_in(entry, "lamps", 0, 0, 1000)
		if lamps > 0:
			grant["lamps"] = lamps
		if SafeRead.bool_of(entry, "unlock", false):
			grant["unlock"] = true
		if not grant.is_empty():
			out[id] = grant
	return out
