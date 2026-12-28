class_name StoreOfferCards
extends RefCounted

const PREVIEW_SIZE := 64.0


static func fill(column: VBoxContainer, on_buy: Callable) -> void:
	column.add_child(UIKit.label(UIKit.t("store.more.intro"), "MutedLabel", true))
	for offer: Dictionary in StoreOffers.visible(Config.store_offers["offers"], Platform.store.accepts_codes()):
		_add_card(column, offer, on_buy)


static func describe(card: VBoxContainer, offer: Dictionary) -> void:
	var id: String = offer["id"]
	card.add_child(UIKit.label(UIKit.t("store." + id), "HeaderLabel", true))
	card.add_child(UIKit.label(UIKit.t("store.%s.desc" % id), "MutedLabel", true))
	var items := Config.items_of_product(offer.get("product", ""))
	if not items.is_empty():
		card.add_child(_previews(items))


static func price(offer: Dictionary) -> String:
	if Platform.store.accepts_codes():
		return StoreOffers.price_text(offer, Config.store_offers["currency_symbol"], I18n.locale())
	return Platform.store.store_price(offer.get("product", ""))


static func sellable(offer: Dictionary) -> bool:
	return price(offer) != "" and (not Platform.store.accepts_codes() or str(offer["url"]) != "")


static func buy_action(offer: Dictionary, on_buy: Callable) -> Callable:
	if Platform.store.accepts_codes():
		return OS.shell_open.bind(str(offer["url"]))
	return on_buy.bind(offer.get("product", ""))


static func _add_card(column: VBoxContainer, offer: Dictionary, on_buy: Callable) -> void:
	var card := UIKit.card(column)
	describe(card, offer)
	var product: String = offer.get("product", "")
	var price_label := price(offer)
	if product != "" and Platform.store.has_entitlement(product):
		card.add_child(UIKit.label(UIKit.t("build.owned"), "MutedLabel"))
	elif sellable(offer):
		card.add_child(UIKit.primary_button(UIKit.fmt("purchase.buy", [price_label]), buy_action(offer, on_buy)))
	else:
		if price_label != "":
			card.add_child(UIKit.label(price_label))
		var soon := UIKit.button(UIKit.t("store.soon"), func() -> void: pass)
		soon.disabled = true
		card.add_child(soon)


static func _previews(items: Array) -> HFlowContainer:
	var flow := HFlowContainer.new()
	for item: Dictionary in items:
		flow.add_child(UIKit.picture(ArtRegistry.item_thumbnail(item["id"]), PREVIEW_SIZE))
	return flow
