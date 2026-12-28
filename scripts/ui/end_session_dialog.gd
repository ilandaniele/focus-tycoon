class_name EndSessionDialog
extends RefCounted


static func open(from: Node, on_end: Callable) -> void:
	var dialog := ModalDialog.open(from, UIKit.t("focus.end_title"))
	dialog.body.add_child(UIKit.label(UIKit.t("focus.end_body"), "", true))
	dialog.add_button(UIKit.t("focus.end_confirm"), true, on_end)
	dialog.add_button(UIKit.t("focus.keep_going"), false)
