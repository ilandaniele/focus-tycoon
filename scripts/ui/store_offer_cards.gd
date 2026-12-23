class_name StoreOfferCards
extends RefCounted


static func fill(column: VBoxContainer, on_buy: Callable) -> void:
	column.add_child(UIKit.label(UIKit.t("store.more.intro"), "MutedLabel", true))
	var symbol: String = Config.store_offers["currency_symbol"]
	for offer: Dictionary in StoreOffers.visible(Config.store_offers["offers"], Platform.store.accepts_codes()):
		_add_card(column, offer, symbol, on_buy)


static func _add_card(column: VBoxContainer, offer: Dictionary, symbol: String, on_buy: Callable) -> void:
	var id: String = offer["id"]
	var card := UIKit.card(column)
	card.add_child(UIKit.label(UIKit.t("store." + id), "HeaderLabel", true))
	card.add_child(UIKit.label(UIKit.t("store.%s.desc" % id), "MutedLabel", true))
	var product: String = offer.get("product", "")
	var sells_in_app := not Platform.store.accepts_codes()
	var price := Platform.store.store_price(product) if sells_in_app else StoreOffers.price_text(offer, symbol, I18n.locale())
	if price != "":
		card.add_child(UIKit.label(price))
	if product != "" and Platform.store.has_entitlement(product):
		card.add_child(UIKit.label(UIKit.t("build.owned"), "MutedLabel"))
	elif sells_in_app and price != "":
		card.add_child(UIKit.primary_button(UIKit.t("store.buy"), on_buy.bind(product)))
	elif not sells_in_app and str(offer["url"]) != "":
		card.add_child(UIKit.primary_button(UIKit.t("store.buy"), OS.shell_open.bind(str(offer["url"]))))
	else:
		var soon := UIKit.button(UIKit.t("store.soon"), func() -> void: pass)
		soon.disabled = true
		card.add_child(soon)
