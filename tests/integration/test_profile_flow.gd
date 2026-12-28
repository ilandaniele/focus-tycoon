extends TestCase

var _profile: ProfileScreen


func before_each() -> void:
	GameState.reset_for_tests("user://test_profile_flow/", FakeClock.new())
	GameState.park.add_animal("a1", "rabbit", "pen")
	GameState.park.add_animal("a2", "rabbit", "pen")
	_profile = ProfileScreen.new()
	Platform.get_tree().root.add_child(_profile)


func after_each() -> void:
	_profile.free()


func test_collection_counts_species_once_and_hides_missing_names() -> void:
	var texts := _texts()
	assert_true(texts.has(UIKit.fmt("profile.species_found", [1, Config.species.size()])))
	assert_true(texts.has(UIKit.t("species.rabbit")))
	assert_false(texts.has(UIKit.t("species.penguin")))


func test_settings_live_in_their_own_tab() -> void:
	assert_eq(_profile.find_children("*", "HSlider", true, false).size(), 0)
	_profile._set_tab("settings")
	assert_eq(_profile.find_children("*", "HSlider", true, false).size(), SettingsPanel.VOLUMES.size())
	assert_false(_texts().has(UIKit.t("species.rabbit")))


func test_progress_never_reads_above_its_target() -> void:
	assert_eq(UIKit.progress_text(395, 60), "60/60")
	assert_eq(UIKit.progress_text(2, 5), "2/5")


func _texts() -> Array:
	return _profile.find_children("*", "Label", true, false).map(func(node: Label) -> String: return node.text)
