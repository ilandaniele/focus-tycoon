class_name StoreService
extends RefCounted

signal purchased(product_id: String)
signal purchase_failed(error: String)
signal prices_updated

const PREMIUM := "premium"
const FOCUS_PRO := "focus_pro"
const TESTER := "tester"
const PRODUCTS: Array[String] = [PREMIUM, "cosmetic_pack_garden", "cosmetic_pack_night", "cosmetic_pack_winter", FOCUS_PRO]

var _prices: Dictionary = {}


func products() -> Array[String]:
	return PRODUCTS


func has_entitlement(product_id: String) -> bool:
	return product_id in _entitlements() or is_tester()


func is_tester() -> bool:
	return TESTER in _entitlements()


func purchase(_product_id: String) -> Dictionary:
	return {"ok": false, "error": "store_unavailable"}


func restore() -> void:
	pass


func accepts_codes() -> bool:
	return true


func redeems_codes() -> bool:
	return accepts_codes()


func store_price(product_id: String) -> String:
	return _prices.get(product_id, "")


func grant_redeemed(product_id: String) -> void:
	for granted in _unbundled(product_id):
		_grant(granted)


func revoke(product_ids: Array) -> void:
	for product_id in product_ids:
		for revoked in _unbundled(product_id):
			_entitlements().erase(revoked)
	GameState.mark_dirty()


func _unbundled(product_id: String) -> Array:
	return Config.store_offers["bundles"].get(product_id, [product_id])


func _precheck(product_id: String) -> Dictionary:
	if product_id not in PRODUCTS:
		return {"ok": false, "error": "unknown_product"}
	if has_entitlement(product_id):
		return {"ok": false, "error": "already_owned"}
	return {"ok": true}


func _set_price(product_id: String, price: String) -> void:
	if product_id not in PRODUCTS or price in ["", store_price(product_id)]:
		return
	_prices[product_id] = price
	prices_updated.emit()


func _grant(product_id: String) -> void:
	if product_id not in PRODUCTS + [TESTER] or has_entitlement(product_id):
		return
	_entitlements().append(product_id)
	GameState.mark_dirty()
	purchased.emit(product_id)


func _entitlements() -> Array:
	return GameState.progress.get_or_add("entitlements", [])
