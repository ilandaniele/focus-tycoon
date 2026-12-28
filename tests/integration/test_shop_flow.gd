extends TestCase

const PRICE := "UYU 1.099,00"

var _previous: StoreService
var _client: FakeBillingClient
var _shop: ShopScreen


func before_each() -> void:
	GameState.reset_for_tests("user://test_shop_flow/", FakeClock.new())
	_previous = Platform.store
	_client = FakeBillingClient.new()
	Platform.store = GooglePlayStore.new(_client)
	_client.query_product_details_response.emit({"response_code": 0, "product_details": [
		_details(StoreService.PREMIUM), _details(StoreService.FOCUS_PRO), _details("cosmetic_pack_night")]})
	_shop = ShopScreen.new()
	Platform.get_tree().root.add_child(_shop)


func after_each() -> void:
	Platform.store = _previous
	_shop.free()
	_client.free()


func _details(product: String) -> Dictionary:
	return {"product_id": product, "one_time_purchase_offer_details_list": [{"formatted_price": PRICE}]}


func _deliver(product: String) -> void:
	_client.on_purchase_updated.emit({"response_code": 0, "purchases": [
		{"purchase_state": 1, "purchase_token": "t", "product_ids": [product]}]})


func _dialog() -> ModalDialog:
	var found := _shop.find_children("*", "ModalDialog", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
	return found[0] if not found.is_empty() else null


func _press(dialog: ModalDialog, text: String) -> void:
	for button: Button in dialog.find_children("*", "Button", true, false):
		if button.text == text:
			button.pressed.emit()
			return
	assert_true(false, "no button %s" % text)


func test_purchase_offers_one_more_product_and_never_chains() -> void:
	_shop.buy(StoreService.PREMIUM)
	_deliver(StoreService.PREMIUM)
	assert_true(_dialog() != null)
	_press(_dialog(), UIKit.fmt("purchase.buy", [PRICE]))
	assert_eq(_client.launched, [StoreService.PREMIUM, StoreService.FOCUS_PRO])
	_deliver(StoreService.FOCUS_PRO)
	var last := _dialog()
	assert_true(last != null)
	assert_eq(last.find_children("*", "Button", true, false).size(), 1)


func test_declining_the_offer_buys_nothing() -> void:
	_shop.buy(StoreService.PREMIUM)
	_deliver(StoreService.PREMIUM)
	_press(_dialog(), UIKit.t("purchase.no_thanks"))
	assert_eq(_client.launched, [StoreService.PREMIUM])


func test_restored_purchase_shows_no_offer() -> void:
	_deliver(StoreService.PREMIUM)
	assert_eq(_dialog(), null)
