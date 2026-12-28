extends Area2D
## The upper shaft is open. A boundary above the camera keeps the player
## in the room until they have the key and enough gears to wind the clock.
signal climbed

var has_key := false
var gears_missing := 0
var unlocked := false
var finished := false
var hint_tween: Tween


func _ready() -> void:
	EventBus.key_collected.connect(_on_key_collected)


func set_gear_total(total: int) -> void:
	var was_short := gears_missing > 0
	gears_missing = maxi(0, GameSaveManager.GEARS_TO_WIND - total)
	if gears_missing > 0 or has_key:
		_update_exit()
	elif was_short:
		_show_hint("%d gears collected!   Find the winding key." % GameSaveManager.GEARS_TO_WIND)


func _on_key_collected() -> void:
	has_key = true
	_update_exit()


func _update_exit() -> void:
	if unlocked:
		return
	if gears_missing > 0:
		var count := "1 more gear" if gears_missing == 1 else "%d more gears" % gears_missing
		_show_hint(("Key found!   " if has_key else "") + "Find %s to wind the clock." % count)
		return
	if has_key:
		unlocked = true
		$Ceiling/CollisionShape2D.set_deferred("disabled", true)
		_show_hint("Key ready!   Climb the far right wall.")


func _show_hint(text: String) -> void:
	if hint_tween:
		hint_tween.kill()
	$Hint.text = text
	$Hint.modulate.a = 1.0
	hint_tween = create_tween()
	hint_tween.tween_interval(3.2)
	hint_tween.tween_property($Hint, "modulate:a", 0.0, 0.3)


func _on_body_entered(body: Node2D) -> void:
	if finished or not body.is_in_group("player"):
		return
	if not has_key:
		_show_hint("Find the winding key first.")
	elif gears_missing > 0:
		_update_exit()
	else:
		finished = true
		$Hint.hide()
		climbed.emit()
