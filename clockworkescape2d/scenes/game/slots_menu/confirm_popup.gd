extends ColorRect
class_name ConfirmPopup

signal confirmed
signal cancelled

@onready var message_label: Label = %MessageLabel
@onready var yes_button: StandardButton = %YesButton
@onready var cancel_button: StandardButton = %CancelButton

func _ready() -> void:
	yes_button.pressed.connect(_on_yes_pressed)
	cancel_button.pressed.connect(cancel)
	cancel_button.grab_focus()

func set_message(text: String) -> void:
	message_label.text = text

func _on_yes_pressed() -> void:
	if not is_queued_for_deletion():
		queue_free()
		confirmed.emit()

func cancel() -> void:
	if not is_queued_for_deletion():
		queue_free()
		cancelled.emit()
