extends TestCase

var _previous: StoreService


func before_each() -> void:
	GameState.reset_for_tests("user://test_closed_test_store/", FakeClock.new())
	_previous = Platform.store
	Platform.store = ClosedTestStore.new()


func after_each() -> void:
	Platform.store = _previous


func test_every_product_is_unlocked_without_being_saved() -> void:
	for product_id in StoreService.PRODUCTS:
		assert_true(Platform.store.has_entitlement(product_id))
	assert_false(Platform.store.has_entitlement("gems_9999"))
	assert_eq(GameState.progress["entitlements"], [])


func test_rejects_codes_and_purchases() -> void:
	assert_false(Platform.store.accepts_codes())
	assert_eq(Platform.store.purchase(StoreService.PREMIUM)["error"], "store_unavailable")


func test_only_builds_with_the_feature_use_it() -> void:
	assert_false(ClosedTestStore.available())


func test_park_uses_the_store_entitlements() -> void:
	assert_eq(ParkService.rename_animal("missing", "Luna")["error"], "invalid_uid")
