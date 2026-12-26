class_name PurchaseDialog
extends RefCounted


static func open(from: Node, product_id: String, on_buy: Callable = Callable(), with_offer: bool = true) -> ModalDialog:
	var dialog := ModalDialog.open(from, UIKit.t("store.thanks"))
	dialog.body.add_child(UIKit.label(UIKit.fmt("purchase.unlocked", [UIKit.t("store." + product_id)]), "", true))
	var offer := _follow_up() if with_offer else {}
	if offer.is_empty():
		dialog.add_button(UIKit.t("ui.continue"), true)
		return dialog
	dialog.body.add_child(UIKit.label(UIKit.t("purchase.also"), "MutedLabel", true))
	StoreOfferCards.describe(UIKit.card(dialog.body, "InsetPanel"), offer)
	dialog.add_button(UIKit.fmt("purchase.buy", [StoreOfferCards.price(offer)]), true, StoreOfferCards.buy_action(offer, on_buy))
	dialog.add_button(UIKit.t("purchase.no_thanks"), false)
	return dialog


static func _follow_up() -> Dictionary:
	return StoreOffers.follow_up(Config.store_offers["offers"], Platform.store.has_entitlement, StoreOfferCards.sellable)
