extends StaticBody2D

## Emitted right before this collectable is removed, so listeners can react to which one was picked up.
signal collected

const POWER_FONT := preload("res://scenes/game/assets/Bangers-Regular.ttf")

@export var collectable_type: CollectableTypes = CollectableTypes.BASE
enum CollectableTypes {
	BASE,
	DOUBLE_JUMP,
	DASH
}
## Slot within the level (0-2), assigned by Level in tree order.
var index : int = -1

func _ready() -> void:
	if collectable_type == CollectableTypes.BASE:
		add_to_group("collectable")
		return

	z_index = 7
	EventBus.ability_unlocked.connect(_on_ability_unlocked)
	if GameSaveManager.has_ability(_get_ability_name()):
		_disable_ability_collectable()

func _draw() -> void:
	if collectable_type == CollectableTypes.BASE:
		return
	var jump := collectable_type == CollectableTypes.DOUBLE_JUMP
	var pad := GameSaveManager.is_joypad_connected
	var action := "A" if jump else "X"
	if not pad:
		for input in InputMap.action_get_events("jump" if jump else "dash"):
			if input is InputEventKey:
				action = OS.get_keycode_string(input.physical_keycode if input.physical_keycode else input.keycode)
				break
	if jump:
		action += " twice"
	var title := ("Double jump   " if jump else "Dash   ") + action
	draw_circle(Vector2.ZERO, 51, Color("#241406cb"), true, -1, true)
	draw_arc(Vector2.ZERO, 51, 0, TAU, 56, Color("#f3bd6c"), 3, true)
	for i in 12:
		var v := Vector2.RIGHT.rotated(TAU * i / 12)
		draw_line(v * 47, v * 52, Color("#ffda8d"), 4, true)
	var width := POWER_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 36
	draw_rect(Rect2(-width / 2, -126, width, 54), Color("#241406ed"))
	draw_string(POWER_FONT, Vector2(-width / 2, -86), title, HORIZONTAL_ALIGNMENT_CENTER, width, 34, Color("#ffe4a8"))


func _get_ability_name() -> String:
	match collectable_type:
		CollectableTypes.DOUBLE_JUMP:
			return GameSaveManager.ABILITY_DOUBLE_JUMP
		CollectableTypes.DASH:
			return GameSaveManager.ABILITY_DASH
	return ""

func _on_ability_unlocked(ability: String) -> void:
	if ability == _get_ability_name():
		_disable_ability_collectable()

func _disable_ability_collectable() -> void:
	hide()
	$Area2D.set_deferred("monitoring", false)
	queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or not body.is_in_group("player"):
		return

	if collectable_type == CollectableTypes.BASE:
		AudioManager.play_sfx("collected")
		collected.emit()
		EventBus.collectables_changed.emit()
		queue_free()
		return

	if collectable_type == CollectableTypes.DOUBLE_JUMP:
		EventBus.double_jump_collected.emit()
	elif collectable_type == CollectableTypes.DASH:
		EventBus.dash_collected.emit()
	if is_queued_for_deletion():
		AudioManager.play_sfx("collected")
