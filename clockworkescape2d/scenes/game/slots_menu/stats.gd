extends Button
class_name Stats

const PLATE := preload("res://scenes/game/assets/menu_plate_warm_brass.png")
const LIT_PLATE := preload("res://scenes/game/assets/menu_plate_lit_warm_brass.png")

@export_range(1, 3) var slot_id := 1
@onready var plate: TextureRect = %Plate
@onready var slot_title: Label = %SlotTitle
var empty := true


func _ready() -> void:
	slot_title.text = "Slot %d" % slot_id
	toggled.connect(_set_selected)
	pressed.connect(func(): AudioManager.play_sfx("click"))
	_set_selected(button_pressed)


func _set_selected(active: bool) -> void:
	plate.texture = LIT_PLATE if active else PLATE
	slot_title.add_theme_color_override("font_color", Color("#211305") if active else Color("#ffe6b3"))


func fill_data(data: Dictionary) -> void:
	empty = data.is_empty()
	%GoldBadge.visible = data.get("mastery", false)
	%Saved.visible = not empty
	%Empty.visible = empty
	if empty:
		return
	%Level.text = "%d / %d" % [data.level, GameSaveManager.MAX_NUM_OF_LEVELS]
	%Collectables.text = "%d / %d" % [data.collected, GameSaveManager.TOTAL_COLLECTABLES]
	%Deaths.text = str(data.deaths)
	%Time.text = GameSaveManager.format_play_time(data.time)
	%Progress.value = data.progress
	%ProgressLabel.text = "%.1f%%" % data.progress
