extends StaticBody2D

## Emitted right before this collectable is removed, so listeners can react to which one was picked up.
signal collected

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

func _get_ability_name() -> String:
	match collectable_type:
		CollectableTypes.DOUBLE_JUMP:
			return GameSaveManager.ABILITY_DOUBLE_JUMP
		CollectableTypes.DASH:
			return GameSaveManager.ABILITY_DASH
	return ""

func _on_ability_unlocked(ability: String) -> void:
	if ability == _get_ability_name():
		collected.emit()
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
