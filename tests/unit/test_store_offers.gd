extends TestCase


func test_every_store_product_has_an_offer() -> void:
	var offered: Array = Config.store_offers["offers"].map(func(offer: Dictionary) -> String: return offer.get("product", ""))
	for product: String in StoreService.PRODUCTS:
		assert_true(offered.has(product), product)


func test_link_only_offers_are_hidden_where_store_rules_forbid_links() -> void:
	var offers: Array = [{"id": "premium", "product": "premium"}, {"id": "pdf_guides"}]
	assert_eq(StoreOffers.visible(offers, true).size(), 2)
	assert_eq(StoreOffers.visible(offers, false), [{"id": "premium", "product": "premium"}])


func test_price_text_uses_locale_decimal_mark_and_hides_unknown_prices() -> void:
	assert_eq(StoreOffers.price_text({"price": 4.9}, "€", "en"), "4.90 €")
	assert_eq(StoreOffers.price_text({"price": 34.3}, "€", "es"), "34,30 €")
	assert_eq(StoreOffers.price_text({"price": 0}, "€", "es"), "")
	assert_eq(StoreOffers.price_text({}, "€", "es"), "")


func test_store_fragment_is_detected() -> void:
	assert_true(StoreLink.requested("#store"))
	assert_true(StoreLink.requested("#utm=mail&store"))
	assert_false(StoreLink.requested("#code=ABC"))
	assert_false(StoreLink.requested(""))
