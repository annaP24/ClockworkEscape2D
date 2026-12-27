extends Control
class_name SlotsMenu

signal play_requested
signal back_requested

const CONFIRM_POPUP_SCENE := preload("res://scenes/game/slots_menu/confirm_popup.tscn")

@onready var cards: Array[Stats] = [%Slot1Button, %Slot2Button, %Slot3Button]
@onready var start_button: StandardButton = %Play
@onready var delete_button: StandardButton = %DeleteButton
@onready var back_button: StandardButton = %BackButton

var selected_slot := 0
var _confirm_popup: ConfirmPopup


func _ready() -> void:
	GameSaveManager.update_mouse_visibility()
	var group := ButtonGroup.new()
	for card in cards:
		card.button_group = group
		card.fill_data(GameSaveManager.check_progress_data_for_slot(card.slot_id))
		card.toggled.connect(_on_slot_toggled.bind(card))
	start_button.pressed.connect(_on_play_pressed)
	delete_button.pressed.connect(_on_delete_pressed)
	back_button.pressed.connect(_go_back)
	var last_slot := clampi(GameSaveManager.current_save_slot, 1, cards.size())
	cards[last_slot - 1].button_pressed = true
	cards[last_slot - 1].grab_focus()


func _draw() -> void:
	VisualsManager.draw_title_wings(self, 178, 112)


func _on_slot_toggled(active: bool, card: Stats) -> void:
	if not active:
		return
	selected_slot = card.slot_id
	start_button.get_node("Label").text = "Play slot %d" % selected_slot
	delete_button.get_node("Label").text = "Delete slot %d" % selected_slot
	for action in [start_button, delete_button, back_button]:
		action.focus_neighbor_top = action.get_path_to(card)
	_update_delete_button()


func _update_delete_button() -> void:
	var empty := cards[selected_slot - 1].empty
	delete_button.disabled = empty
	delete_button.focus_mode = Control.FOCUS_NONE if empty else Control.FOCUS_ALL
	delete_button.mouse_filter = Control.MOUSE_FILTER_IGNORE if empty else Control.MOUSE_FILTER_STOP
	delete_button.modulate = Color(0.65, 0.6, 0.55, 0.78) if empty else Color.WHITE
	start_button.focus_neighbor_right = start_button.get_path_to(back_button if empty else delete_button)
	back_button.focus_neighbor_left = back_button.get_path_to(start_button if empty else delete_button)


func _on_play_pressed() -> void:
	if _confirm_popup or not selected_slot:
		return
	GameSaveManager.set_current_slot_id(selected_slot)
	EventBus.save_slot_selected.emit(selected_slot)
	play_requested.emit()


func _on_delete_pressed() -> void:
	if _confirm_popup or delete_button.disabled:
		return
	_confirm_popup = CONFIRM_POPUP_SCENE.instantiate()
	add_child(_confirm_popup)
	_confirm_popup.set_message("Delete slot %d?" % selected_slot)
	_confirm_popup.confirmed.connect(_delete_slot.bind(selected_slot))
	_confirm_popup.tree_exited.connect(_on_popup_closed)


func _delete_slot(slot: int) -> void:
	if GameSaveManager.delete_configuration(slot):
		if GameSaveManager.current_save_slot == slot:
			GameSaveManager.set_current_slot_id(-1)
		cards[slot - 1].fill_data({})
		_update_delete_button()


func _on_popup_closed() -> void:
	_confirm_popup = null
	if is_inside_tree() and not is_queued_for_deletion():
		cards[selected_slot - 1].grab_focus()


func _go_back() -> void:
	if not _confirm_popup:
		back_requested.emit()


func _input(event: InputEvent) -> void:
	var pad_back: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	if pad_back or event.is_action_pressed("return") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _confirm_popup:
			_confirm_popup.cancel()
		else:
			_go_back()
