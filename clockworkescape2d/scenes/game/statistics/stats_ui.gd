extends Panel

func _ready() -> void:
	EventBus.world_hide_score_view.connect(_set_stats_visible)
	# LevelPick loads the selected slot in its own _ready, after its children.
	_refresh.call_deferred()


func _refresh() -> void:
	var total := GameSaveManager.max_collected
	var goal := GameSaveManager.GEARS_TO_WIND
	var wound := GameSaveManager.is_scene_seen(GameSaveManager.CLOCK_WOUND_TAG)
	%Clock.set_progress(total, wound)
	$ClockCaption.text = "Clock" if wound else "Repair"
	%ClockValue.text = "Restored" if wound else "%d / %d" % [mini(total, goal), goal]
	%LevelsLabel.text = "%d / %d" % [GameSaveManager.max_level_reached, GameSaveManager.MAX_NUM_OF_LEVELS]
	%ScoreLabel.text = "%d / %d" % [GameSaveManager.max_collected, GameSaveManager.TOTAL_COLLECTABLES]
	%DeathsLabel.text = str(GameSaveManager.max_deaths_for_slot)
	%TimeLabel.text = GameSaveManager.format_play_time(GameSaveManager.get_total_play_time())


func _set_stats_visible(show_stats: bool) -> void:
	visible = show_stats
	if visible:
		_refresh()
