class_name ClosedTestStore
extends StoreService

const FEATURE := "closed_test"


static func available() -> bool:
	return OS.has_feature(FEATURE)


func has_entitlement(product_id: String) -> bool:
	return product_id in PRODUCTS


func accepts_codes() -> bool:
	return false


func redeems_codes() -> bool:
	return true
