class_name RedeemLink
extends RefCounted

const PARAM := "code"


static func redeem_pending(from: Node) -> void:
	if not OS.has_feature("web") or not Platform.store.accepts_codes():
		return
	var code := code_from_fragment(str(JavaScriptBridge.eval("location.hash", true)))
	if code == "":
		return
	JavaScriptBridge.eval("history.replaceState(null, '', location.pathname + location.search)", true)
	RedeemDialog.redeem(from, code)


static func code_from_fragment(fragment: String) -> String:
	for pair in fragment.trim_prefix("#").split("&", false):
		var parts := pair.split("=", true, 1)
		if parts.size() == 2 and parts[0] == PARAM:
			return parts[1].uri_decode().strip_edges()
	return ""
