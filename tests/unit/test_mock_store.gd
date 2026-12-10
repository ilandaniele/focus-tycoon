extends TestCase

var _purchased: Array[String] = []


func before_each() -> void:
	GameState.reset_for_tests("user://test_mock_store/", FakeClock.new())
	_purchased.clear()


func test_purchase_grants_entitlement_once() -> void:
	var store := _store()
	var first := store.purchase(StoreService.PREMIUM)
	var second := store.purchase(StoreService.PREMIUM)
	assert_true(first["ok"])
	assert_false(second["ok"])
	assert_eq(second["error"], "already_owned")
	assert_true(store.has_entitlement(StoreService.PREMIUM))
	assert_eq(GameState.progress["entitlements"].count(StoreService.PREMIUM), 1)
	assert_eq(_purchased, [StoreService.PREMIUM] as Array[String])


func test_unknown_product_rejected() -> void:
	var store := _store()
	var result := store.purchase("gems_9999")
	assert_false(result["ok"])
	assert_eq(result["error"], "unknown_product")
	assert_false(store.has_entitlement("gems_9999"))


func test_restore_keeps_owned_products_without_duplicates() -> void:
	var store := _store()
	store.purchase(StoreService.PREMIUM)
	_purchased.clear()
	store.restore()
	assert_true(store.has_entitlement(StoreService.PREMIUM))
	assert_eq(GameState.progress["entitlements"].count(StoreService.PREMIUM), 1)
	assert_eq(_purchased, [] as Array[String])


func test_redeemed_code_grants_once_and_ignores_unknown_products() -> void:
	var store := _store()
	store.grant_redeemed("cosmetic_pack_garden")
	store.grant_redeemed("cosmetic_pack_garden")
	store.grant_redeemed("gems_9999")
	assert_eq(_purchased, ["cosmetic_pack_garden"] as Array[String])
	assert_false(store.has_entitlement("gems_9999"))


func test_redeemed_bundle_grants_each_of_its_products() -> void:
	var store := _store()
	store.grant_redeemed("acceso_total")
	assert_true(store.has_entitlement(StoreService.PREMIUM))
	assert_true(store.has_entitlement("cosmetic_pack_garden"))
	assert_false(store.has_entitlement("acceso_total"))


func test_revoked_bundle_removes_its_products() -> void:
	var store := _store()
	store.grant_redeemed("coleccion_estaciones")
	store.revoke(["coleccion_estaciones"])
	assert_false(store.has_entitlement("cosmetic_pack_night"))
	assert_false(store.has_entitlement("cosmetic_pack_winter"))


func test_bundles_only_contain_known_products() -> void:
	for products: Array in Config.store_offers["bundles"].values():
		for product_id: String in products:
			assert_true(product_id in StoreService.PRODUCTS, product_id)


func test_fresh_store_has_no_entitlements() -> void:
	assert_false(_store().has_entitlement(StoreService.PREMIUM))


func _store() -> MockStore:
	var store := MockStore.new()
	store.purchased.connect(_on_purchased)
	return store


func _on_purchased(product_id: String) -> void:
	_purchased.append(product_id)


func test_code_redemption_availability() -> void:
	assert_true(_store().accepts_codes())


func test_revoke_removes_a_redeemed_entitlement() -> void:
	var store := _store()
	store.grant_redeemed(StoreService.PREMIUM)
	store.revoke([StoreService.PREMIUM, "unknown"])
	assert_false(store.has_entitlement(StoreService.PREMIUM))
	assert_eq(GameState.progress["entitlements"], [])
