extends Panel

func _ready() -> void:
	EventBus.world_hide_score_view.connect(_set_stats_visible)
	# LevelPick loads the selected slot in its own _ready, after its children.
	_refresh.call_deferred()


func _refresh() -> void:
	%LevelsLabel.text = "%d / %d" % [GameSaveManager.max_level_reached, GameSaveManager.MAX_NUM_OF_LEVELS]
	%ScoreLabel.text = "%d / %d" % [GameSaveManager.max_collected, GameSaveManager.TOTAL_COLLECTABLES]
	%DeathsLabel.text = str(GameSaveManager.max_deaths_for_slot)
	%TimeLabel.text = GameSaveManager.format_play_time(GameSaveManager.get_total_play_time())


func _set_stats_visible(show_stats: bool) -> void:
	visible = show_stats
	if visible:
		_refresh()
