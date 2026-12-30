extends Button
class_name Stats

const EnamelPlate := preload("res://scenes/ui/standard_button/enamel_plate.gd")

@export_range(1, 3) var slot_id := 1
@onready var plate: EnamelPlate = %Plate
@onready var slot_title: Label = %SlotTitle
var empty := true
var medal := preload("res://scenes/game/repair_dial.gd").new()
var restored_text := Label.new()


func _ready() -> void:
	slot_title.text = "Slot %d" % slot_id
	_build_badge()
	toggled.connect(_set_selected)
	pressed.connect(func(): AudioManager.play_sfx("click"))
	_set_selected(button_pressed)


func _build_badge() -> void:
	medal.position = Vector2(48, 20)
	medal.size = Vector2(44, 44)
	medal.visible = false
	add_child(medal)
	medal.set_progress(GameSaveManager.GEARS_TO_WIND, true)
	restored_text.text = "Clock restored"
	restored_text.position = Vector2(93, 42)
	restored_text.size = Vector2(122, 22)
	restored_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	restored_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	restored_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	restored_text.add_theme_font_override("font", slot_title.get_theme_font("font"))
	restored_text.add_theme_font_size_override("font_size", 18)
	restored_text.visible = false
	add_child(restored_text)


func _set_selected(active: bool) -> void:
	plate.lit = active
	slot_title.add_theme_color_override("font_color", EnamelPlate.GOLD if active else EnamelPlate.CREAM)
	restored_text.add_theme_color_override("font_color", Color("#fff0bd") if active else Color("#ffce6a"))


func fill_data(data: Dictionary) -> void:
	empty = data.is_empty()
	# Reaching 80 gears makes winding possible. Only turning the key finishes the story.
	var restored: bool = data.get("wound", false)
	medal.visible = restored
	restored_text.visible = restored
	slot_title.add_theme_font_size_override("font_size", 28 if restored else 35)
	slot_title.position.y = 14 if restored else 12
	slot_title.size.y = 32 if restored else 60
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
