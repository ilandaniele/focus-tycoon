class_name NextPrizeCard
extends PanelContainer

signal ready_chosen(prize: Dictionary)
signal focus_chosen

const PICTURE_SIDE := 84.0
const SILHOUETTE := Color(0.25, 0.19, 0.36, 0.6)
const BAR_HEIGHT := 14.0

var _picture: TextureRect
var _title: Label
var _bar: ProgressBar
var _prize: Dictionary = {}
var _is_ready := false


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var row := UIKit.hbox(14)
	add_child(row)
	_picture = UIKit.picture(null, PICTURE_SIDE)
	row.add_child(_picture)
	var column := UIKit.vbox(8)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	_title = UIKit.label("", "HeaderLabel", true)
	column.add_child(_title)
	_bar = UIKit.gap_bar(0.0, BAR_HEIGHT)
	column.add_child(_bar)
	add_child(CatalogCard.tap_area(self, "", _on_pressed))
	refresh()


func refresh() -> void:
	_prize = ParkService.next_prize()
	visible = not _prize.is_empty()
	if not visible:
		return
	var balances: Dictionary = GameState.ledger.balances
	var gaps := NextAnimal.missing(_prize["cost"], balances)
	var was_ready := _is_ready
	_is_ready = gaps.is_empty()
	_picture.texture = _thumbnail()
	_picture.self_modulate = Color.WHITE if _is_ready else SILHOUETTE
	_title.text = _text(gaps)
	_bar.visible = not _is_ready
	_bar.value = NextAnimal.progress(_prize["cost"], balances)
	theme_type_variation = "PrizeReadyPanel" if _is_ready else "CardPanel"
	if _is_ready and not was_ready and is_visible_in_tree():
		Juice.bump(self)


func _text(gaps: Dictionary) -> String:
	var prize_name := UIKit.t(("species." if _is_species() else "item.") + _prize["id"])
	if not _is_ready:
		return UIKit.fmt("prize.missing", [NextAnimal.minutes_left(Config.economy, gaps), prize_name])
	return UIKit.fmt("prize.bring" if _is_species() else "prize.build", [prize_name])


func _thumbnail() -> Texture2D:
	return ArtRegistry.species_thumbnail(_prize["id"]) if _is_species() else ArtRegistry.item_thumbnail(_prize["id"])


func _is_species() -> bool:
	return _prize["kind"] == "species"


func _on_pressed() -> void:
	if _is_ready:
		ready_chosen.emit(_prize)
	else:
		focus_chosen.emit()
