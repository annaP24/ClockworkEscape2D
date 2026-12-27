extends WorldViewState

func enter() -> void:
	var menu := scene.instantiate() as SlotsMenu
	instance = menu
	menu.back_requested.connect(_on_back_requested)
	menu.play_requested.connect(_on_play_requested)
	actor.add_child(menu)


func exit() -> void:
	instance.queue_free()


func _on_back_requested() -> void:
	request_change.emit(self, "StartMenu")


func _on_play_requested() -> void:
	GameSession.current_level_id = -1
	request_change.emit(self, "LevelPickMenu")
