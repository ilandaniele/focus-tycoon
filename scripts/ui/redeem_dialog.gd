class_name RedeemDialog
extends RefCounted

const KNOWN_ERRORS: Array[String] = ["invalid_code", "code_used", "code_revoked", "rate_limited"]
const MAX_CHARS := 32


static func open(from: Node) -> void:
	var dialog := ModalDialog.open(from, UIKit.t("redeem.title"))
	dialog.body.add_child(UIKit.label(UIKit.t("redeem.body"), "MutedLabel", true))
	var input := LineEdit.new()
	input.placeholder_text = UIKit.t("redeem.placeholder")
	input.max_length = MAX_CHARS
	dialog.body.add_child(input)
	dialog.add_button(UIKit.t("redeem.send"), true, func() -> void: redeem(from, input.text))
	dialog.add_button(UIKit.t("feedback.cancel"), false)


static func redeem(from: Node, code: String) -> void:
	if code.strip_edges() == "":
		UIKit.toast(from, UIKit.t("redeem.empty"))
		return
	var result: Dictionary = await SyncService.redeem_code(code)
	if result["ok"]:
		Platform.store.grant_redeemed(result["product_id"])
		if Platform.store.is_tester():
			Economy.refill_tester()
			UIKit.toast(from, UIKit.t("redeem.tester"))
			return
		PurchaseDialog.open(from, result["product_id"])
		return
	var error: String = result["error"] if result["error"] in KNOWN_ERRORS else "offline"
	UIKit.toast(from, UIKit.t("redeem.error_" + error))
