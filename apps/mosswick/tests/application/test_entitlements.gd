extends MossTestSuite
## Purchases: what a confirmed purchase grants, and that nothing else does.


class FakeBilling:
	extends Billing

	func buy(product_id: String) -> void:
		purchased.emit(product_id)


const CATALOGUE := {"lamps_10": {"lamps": 10}, "theme_test": {"unlock": true}}


func test_a_lamp_pack_adds_lamps() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var billing := FakeBilling.new()
	var owned := Entitlements.new(store, wallet, billing, CATALOGUE)  # kept: a signal doesn't keep it alive
	billing.buy("lamps_10")
	expect_eq(wallet.lamps, 10)
	expect_false(owned.owns("lamps_10"))


func test_an_unlock_is_owned_for_good() -> void:
	var store := MemoryStore.new()
	var billing := FakeBilling.new()
	var owned := Entitlements.new(store, Wallet.new(store, 0), billing, CATALOGUE)
	expect_false(owned.owns("theme_test"))
	billing.buy("theme_test")
	expect_true(owned.owns("theme_test"))
	var later := Entitlements.new(store, Wallet.new(store, 0), FakeBilling.new(), CATALOGUE)
	expect_true(later.owns("theme_test"), "kept after a restart")


func test_nothing_unknown_is_granted() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var billing := FakeBilling.new()
	var owned := Entitlements.new(store, wallet, billing, CATALOGUE)
	billing.buy("free_everything")
	expect_eq(wallet.lamps, 0)
	expect_false(owned.owns("free_everything"))
	store.save_dict(Entitlements.KEY, {"owned": ["free_everything", "lamps_10", 42]})
	var edited := Entitlements.new(store, wallet, FakeBilling.new(), CATALOGUE)
	expect_false(edited.owns("free_everything"), "an edited save can't add an unlock")
	expect_false(edited.owns("lamps_10"), "a lamp pack is never 'owned'")


func test_a_rebuilt_service_never_grants_twice() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var billing := FakeBilling.new()
	var first := Entitlements.new(store, wallet, billing, CATALOGUE)
	first.detach()
	var second := Entitlements.new(store, wallet, billing, CATALOGUE)
	billing.buy("lamps_10")
	expect_true(first != null and second != null)
	expect_eq(wallet.lamps, 10, "only the live service pays")


func test_the_catalogue_is_read_from_store_data() -> void:
	var catalogue := Entitlements.catalogue_from(Catalog.read_json("res://data/store.json"))
	expect_eq(catalogue.get("lamps_30"), {"lamps": 30})
	expect_eq(catalogue.get("remove_ads"), {"unlock": true})
	expect_eq(Entitlements.catalogue_from({"products": [{"id": "x", "lamps": 99999}, {"id": "bad id!", "unlock": true}]}).get("x"), {"lamps": 1000}, "amounts are capped")


func test_a_theme_is_free_unless_it_names_a_purchase() -> void:
	var forest := BoardTheme.from_dict(Catalog.read_json("res://data/board_themes/firefly_forest.json"))
	expect_true(forest != null)
	if forest == null:
		return
	expect_eq(forest.product, "", "Firefly Forest is free")
	var regions := forest.regions.map(func(c: Color) -> String: return "#" + c.to_html(false))
	var paid := BoardTheme.from_dict({"name": "x", "product": "theme_test", "regions": regions})
	expect_eq(paid.product, "theme_test", "a theme for sale names its purchase")
	var plain := BoardTheme.from_dict({"name": "x", "style": "sparkly", "scene": "space", "regions": regions})
	expect_false(plain.is_gem(), "an unknown style is refused")
	expect_eq(plain.scene, "")
	expect_eq(plain.product, "", "free unless a product is named")
