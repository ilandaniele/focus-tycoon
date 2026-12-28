extends TestCase

const STORE_PRICE := "UYU 1.099,00"

var _previous: StoreService
var _client: FakeBillingClient
var _column: VBoxContainer


func before_each() -> void:
	GameState.reset_for_tests("user://test_store_offer_cards/", FakeClock.new())
	_previous = Platform.store
	_client = FakeBillingClient.new()
	Platform.store = GooglePlayStore.new(_client)
	_column = VBoxContainer.new()


func after_each() -> void:
	Platform.store = _previous
	_column.free()
	_client.free()


func test_native_store_only_sells_products_priced_by_the_store() -> void:
	_client.query_product_details_response.emit({"response_code": 0, "product_details": [
		{"product_id": StoreService.PREMIUM, "one_time_purchase_offer_details_list": [{"formatted_price": STORE_PRICE}]},
	]})
	StoreOfferCards.fill(_column, func(_id: String) -> void: pass)
	var texts := _texts("Label") + _texts("Button")
	var prices := texts.filter(func(text: String) -> bool: return text.contains(STORE_PRICE))
	assert_eq(prices.size(), 1)
	assert_eq(_enabled_buttons(), 1)
	assert_false(texts.any(func(text: String) -> bool: return text.contains(Config.store_offers["currency_symbol"])))


func _texts(type: String) -> Array:
	return _column.find_children("*", type, true, false).map(func(node: Node) -> String: return node.get("text"))


func _enabled_buttons() -> int:
	return _column.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return not button.disabled).size()


func test_offers_without_a_product_show_no_catalog_items() -> void:
	StoreOfferCards.describe(_column, {"id": "pdf_guides"})
	assert_eq(_column.find_children("*", "TextureRect", true, false).size(), 0)
	assert_eq(Config.items_of_product(""), [])
