extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")
const PHONE := Vector2i(720, 1280)
const LARGEST_TEXT := 1.5

var _main: Node
var _phone: SubViewport
var _locale: String
var _blocker: AppBlockerBackend


func before_each() -> void:
	GameState.reset_for_tests("user://test_layout_flow/", FakeClock.new())
	GameState.progress["tutorial_done"] = true
	GameState.settings["text_scale"] = LARGEST_TEXT
	_locale = I18n.locale()
	_blocker = Platform.app_blocker
	_phone = SubViewport.new()
	_phone.size = PHONE
	Platform.get_tree().root.add_child(_phone)
	_main = MAIN_SCENE.instantiate()
	_phone.add_child(_main)


func after_each() -> void:
	_phone.free()
	I18n.set_locale(_locale)
	Platform.app_blocker = _blocker


func test_every_screen_fits_the_phone_width_with_the_largest_text() -> void:
	_check_all_screens("")
	Platform.app_blocker = FakeAppBlocker.new()
	_check_all_screens("with blocker")


func _check_all_screens(variant: String) -> void:
	for locale: String in ["en", "es", "de", "fr"]:
		I18n.set_locale(locale)
		for screen_name: String in _main.SCREEN_SCENES:
			_main.open_screen(screen_name)
			_assert_fits("%s %s %s" % [locale, screen_name, variant])
			if screen_name == "profile":
				_main._screen._set_tab("settings")
				_assert_fits("%s settings %s" % [locale, variant])


func _assert_fits(place: String) -> void:
	var screen: ScreenBase = _main._screen
	var margins := 48.0
	var widest := screen._root.get_combined_minimum_size().x
	assert_true(widest <= PHONE.x - margins, "%s needs %d px" % [place, widest])
