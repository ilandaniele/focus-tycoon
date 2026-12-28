class_name StoreOffers
extends RefCounted


static func visible(offers: Array, accepts_links: bool) -> Array:
	return offers.filter(func(offer: Dictionary) -> bool: return accepts_links or offer.has("product"))


static func follow_up(offers: Array, owned: Callable, sellable: Callable) -> Dictionary:
	for offer: Dictionary in offers:
		if offer.has("product") and not owned.call(offer["product"]) and sellable.call(offer):
			return offer
	return {}


static func price_text(offer: Dictionary, symbol: String, locale: String) -> String:
	var price := float(offer.get("price", 0.0))
	if price <= 0.0:
		return ""
	var amount := "%.2f" % price
	if locale != "en":
		amount = amount.replace(".", ",")
	return "%s %s" % [amount, symbol]
