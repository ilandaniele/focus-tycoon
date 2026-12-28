class_name ShopScreen
extends ScreenBase

var _requested := ""
var _from_offer := false


func _ready() -> void:
	super()
	Platform.store.purchased.connect(_on_purchased)
	Platform.store.purchase_failed.connect(_on_purchase_failed)
	Platform.store.prices_updated.connect(_rebuild)


func buy(product_id: String) -> void:
	_request(product_id, false)


func _build(_container: VBoxContainer) -> void:
	_add_header(UIKit.t("hud.shop"))
	var column := _add_scroll_body()
	StoreOfferCards.fill(column, buy)
	column.add_child(UIKit.button(UIKit.t("profile.restore"), _restore))


func _request(product_id: String, from_offer: bool) -> void:
	_requested = product_id
	_from_offer = from_offer
	var result: Dictionary = Platform.store.purchase(product_id)
	if not result.get("ok", false):
		_on_purchase_failed(result.get("error", "store_unavailable"))


func _on_purchased(product_id: String) -> void:
	_rebuild()
	if product_id != _requested:
		return
	_requested = ""
	PurchaseDialog.open(self, product_id, _request.bind(true), not _from_offer)


func _on_purchase_failed(error: String) -> void:
	_requested = ""
	UIKit.toast_error(self, error)


func _restore() -> void:
	Platform.store.restore()
	UIKit.toast(self, UIKit.t("profile.restored"))
	_rebuild()
