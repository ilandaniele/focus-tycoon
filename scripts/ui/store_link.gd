class_name StoreLink
extends RefCounted

const FRAGMENT := "store"


static func pending() -> bool:
	if not OS.has_feature("web"):
		return false
	if not requested(str(JavaScriptBridge.eval("location.hash", true))):
		return false
	JavaScriptBridge.eval("history.replaceState(null, '', location.pathname + location.search)", true)
	return true


static func requested(fragment: String) -> bool:
	return fragment.trim_prefix("#").split("&", false).has(FRAGMENT)
