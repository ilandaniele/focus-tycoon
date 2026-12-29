extends TestCase


func before_each() -> void:
	GameState.reset_for_tests("user://test_tester_flow/", FakeClock.new())


func test_players_have_no_free_credits() -> void:
	Economy.refill_tester()
	assert_eq(Economy.balance("coins"), 0)
	assert_false(Platform.store.has_entitlement(StoreService.PREMIUM))


func test_the_tester_code_unlocks_everything_and_never_runs_out() -> void:
	Platform.store.grant_redeemed(StoreService.TESTER)
	Economy.refill_tester()
	var full: Dictionary = Config.economy["tester"]
	assert_true(Economy.balance("coins") >= int(full["coins"]))
	for item: Dictionary in Config.catalog.values():
		assert_true(Economy.level() >= int(item["unlock_level"]), item["id"])
	assert_true(Platform.store.has_entitlement(StoreService.PREMIUM))
	assert_true(ParkService.buy_and_place("fountain", GameState.park.nearest_free_cell(Vector2i(2, 2), Vector2i(14, 14)))["ok"])
	assert_true(Economy.balance("coins") >= int(full["coins"]))
	assert_true(Economy.balance("nature") >= int(full["nature"]))


func test_the_tester_code_also_works_in_the_closed_test() -> void:
	var store := ClosedTestStore.new()
	assert_true(store.redeems_codes())
	assert_false(store.is_tester())
	store.grant_redeemed(StoreService.TESTER)
	assert_true(store.is_tester())
