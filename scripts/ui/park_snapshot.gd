class_name ParkSnapshot
extends RefCounted


static func take(ui: CanvasLayer) -> void:
	if not Platform.store.has_entitlement(StoreService.PREMIUM):
		UIKit.toast(ui, UIKit.t("photo.premium"))
		return
	ui.visible = false
	await RenderingServer.frame_post_draw
	var image := ui.get_viewport().get_texture().get_image()
	ui.visible = true
	var result := PhotoSaver.save(image, ParkPhoto.file_name(GameState.now(), GameState.clock.tz_offset_seconds()))
	if not result["ok"]:
		UIKit.toast_error(ui, result["error"])
		return
	Platform.haptic(20)
	if result["path"] == "":
		UIKit.toast(ui, UIKit.t("photo.downloaded"))
	else:
		UIKit.toast(ui, UIKit.fmt("photo.saved", [result["path"]]))
