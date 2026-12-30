extends Node

var current_level : int = 0
var current_level_id : int = 0
var all_level_paths : Array[String] = []
var levels_path : String = "res://scenes/levels/scenes/"

# F5 keeps local debugging slots. Installed games write to the player’s data folder.
var progress_path := "res://" if OS.has_feature("editor") and FileAccess.file_exists("res://project.godot") else "user://"
const LEVELS_PATH = "res://levels.cfg"
const COLLECTED_IN_LEVEL_TAG = "collected_per_level" # legacy: count per level
const COLLECTED_MASK_TAG = "collected_mask"
const INTRO_TAG := "intro_seen"
const SWITCH_TAG := "switch_learned"
const FIRST_REPAIR_TAG := "first_gear_repair"
const SECOND_REPAIR_TAG := "second_gear_repair"
const CLOCK_WOUND_TAG := "clock_wound"
const MASTERY_TAG := "golden_gear"
const MAX_LEVEL_TAG = "max_level"
const MAX_COLLECTED_TAG = "max_collected"
const TOTAL_DEATHS_TAG = "deaths"
const TOTAL_TIME_PLAYED_TAG = "play_time_seconds"
const ABILITIES_TAG = "abilities"
const ABILITY_DASH = "dash"
const ABILITY_DOUBLE_JUMP = "double_jump"
const NR_OF_LEVLES_TAG = "nr_of_levels"
const MAX_NUM_OF_LEVELS = 40
const ABILITY_ROOMS := {
	ABILITY_DOUBLE_JUMP: "level_16_j.tscn",
	ABILITY_DASH: "level_31_d_j.tscn",
}
const GEARS_PER_LEVEL := 3
const TOTAL_COLLECTABLES := MAX_NUM_OF_LEVELS * GEARS_PER_LEVEL
const FIRST_REPAIR := TOTAL_COLLECTABLES / 3
const GEARS_TO_WIND := FIRST_REPAIR * 2

# F6 runs use temporary powers and never write to a campaign slot.
var practice_abilities: Dictionary = {}
var practice_level_id := 0
var gear_save_ids: Dictionary[int, String] = {}
var max_level_reached : int = 0 # Number of finished levels
var max_collected : int = 0
var _session_started_msec := -1
var _remaining_msec := 0
var total_play_time_seconds : int = 0
var current_save_slot : int = -1
var current_progress_path : String = ""
var max_deaths_for_slot : int = 0
var slot_data : Dictionary = {
	"deaths" : 0,
	"playtime": 0,
	"collectables": 0,
	"level": 0
}

var is_joypad_connected : bool = false
var mouse_forced_hidden : bool = false

func _check_input_controller():
	var joypads = Input.get_connected_joypads()
	if joypads.size() > 0:
		is_joypad_connected = true
	else:
		is_joypad_connected = false

	#update_mouse_visibility(mouse_forced_hidden)
	if not Input.joy_connection_changed.is_connected(_on_joypad_connection_changed):
		# Subscribe to joypad connection
		Input.joy_connection_changed.connect(_on_joypad_connection_changed)

func update_mouse_visibility(force_hidden: bool = false) -> void:
	mouse_forced_hidden = force_hidden
	if mouse_forced_hidden or is_joypad_connected:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_joypad_connection_changed(_device: int, connected: bool):
	is_joypad_connected = connected
	update_mouse_visibility(mouse_forced_hidden)

func _ready() -> void:
	set_level_paths()
	_check_input_controller()
	EventBus.dash_collected.connect(_on_dash_collected)
	EventBus.double_jump_collected.connect(_on_double_jump_collected)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("mute"):
		var is_muted = SettingManager.toggle_mute()
		if is_muted:
			AudioManager.mute_all_sound(true)
		else:
			AudioManager.mute_all_sound(false)
	_check_input_controller()

func set_current_slot_id(slot_id: int) -> void:
	if slot_id != current_save_slot:
		_session_started_msec = -1
		_remaining_msec = 0
	if slot_id < 1 or slot_id > 3:
		current_progress_path = ""
		current_save_slot = -1
		return
	current_progress_path = _get_file_name(slot_id)
	current_save_slot = slot_id

func load_progress() -> int:
	if current_progress_path.is_empty():
		return 0
	var cf = ConfigFile.new()
	#Check if file exists
	if !FileAccess.file_exists(current_progress_path):
		print("No cfg file found creating one")
		_create_default_progress(current_progress_path)
		return max_level_reached

	if cf.load(current_progress_path) == OK:
		max_level_reached = cf.get_value("progress", MAX_LEVEL_TAG, 0)
		max_collected = _count_gears(cf)
		total_play_time_seconds = cf.get_value("progress", TOTAL_TIME_PLAYED_TAG,0.0)
		max_deaths_for_slot = cf.get_value("progress", TOTAL_DEATHS_TAG,0)
		return max_level_reached
	return 0

func _get_file_name(slot_id : int) -> String:
	var file = progress_path + "progress_slot_" + str(slot_id) + ".cfg"
	return file

func save_progress(new_max_level : int ):
	var cf = ConfigFile.new()
	#Check if dile exists
	if FileAccess.file_exists(current_progress_path):
		cf.load(current_progress_path)
	#Update value
	cf.set_value("progress", MAX_LEVEL_TAG, new_max_level)
	#Write to disk
	cf.save(current_progress_path)
	max_level_reached = new_max_level
	
func get_collected_count_for_level(level_id : int) -> int:
	if current_progress_path.is_empty():
		return 0
	var cfg = ConfigFile.new()
	if cfg.load(current_progress_path) == OK:
		return _count_bits(_read_mask(cfg, level_id))
	return 0

## Bit i is set when collectable i of the level was collected on a completed run.
func get_collected_mask(level_id : int) -> int:
	if current_progress_path.is_empty():
		return 0
	var cfg = ConfigFile.new()
	if cfg.load(current_progress_path) == OK:
		return _read_mask(cfg, level_id)
	return 0

func _read_mask(cfg : ConfigFile, level_id : int) -> int:
	var key: String = gear_save_ids.get(level_id, str(level_id))
	if cfg.has_section_key(COLLECTED_MASK_TAG, key):
		return int(cfg.get_value(COLLECTED_MASK_TAG, key, 0)) & ((1 << GEARS_PER_LEVEL) - 1)
	# Old saves stored only a count. Treat it as the first n collectables.
	var legacy_count : int = int(cfg.get_value(COLLECTED_IN_LEVEL_TAG, key, 0))
	return (1 << clampi(legacy_count, 0, GEARS_PER_LEVEL)) - 1

func _count_bits(mask : int) -> int:
	var n := 0
	while mask > 0:
		n += mask & 1
		mask >>= 1
	return n

func get_total_collected() -> int:
	var cfg = ConfigFile.new()
	if current_progress_path.is_empty() or cfg.load(current_progress_path) != OK:
		return 0
	return _count_gears(cfg)

func _count_gears(cfg: ConfigFile) -> int:
	var total := 0
	for i in range(1, MAX_NUM_OF_LEVELS + 1):
		total += _count_bits(_read_mask(cfg, i))
	return total

## A gear already collected in the last room cannot be picked up again there.
func gears_needed_to_enter_final() -> int:
	var available := GEARS_PER_LEVEL - get_collected_count_for_level(MAX_NUM_OF_LEVELS)
	return maxi(0, GEARS_TO_WIND - max_collected - available)

func is_scene_seen(tag : String) -> bool:
	if current_progress_path.is_empty():
		return false
	var cfg = ConfigFile.new()
	if cfg.load(current_progress_path) != OK:
		return false
	return cfg.get_value("progress", tag, false)

func mark_scene_seen(tag : String) -> void:
	var cfg = ConfigFile.new()
	if cfg.load(current_progress_path) != OK:
		return
	cfg.set_value("progress", tag, true)
	cfg.save(current_progress_path)

func has_ability(ability: String) -> bool:
	# Both the campaign and direct scene runs follow the order in levels.cfg.
	var lesson := all_level_paths.find(levels_path + ABILITY_ROOMS[ability]) + 1
	if current_progress_path.is_empty():
		return practice_abilities.has(ability) or (lesson > 0 and practice_level_id > lesson)
	var cfg := ConfigFile.new()
	if cfg.load(current_progress_path) != OK:
		return false
	# Existing slots may already be past a relocated pickup.
	var completed := int(cfg.get_value("progress", MAX_LEVEL_TAG, 0))
	return (lesson > 0 and completed >= lesson) or cfg.get_value(ABILITIES_TAG, ability, false)

func unlock_ability(ability: String) -> void:
	if current_progress_path.is_empty():
		practice_abilities[ability] = true
		EventBus.ability_unlocked.emit(ability)
		return
	var cfg = ConfigFile.new()
	var error : Error = cfg.load(current_progress_path)
	if error != OK:
		push_error("Failed to load save slot for ability %s. Error: %d" % [ability, error])
		return
	cfg.set_value(ABILITIES_TAG, ability, true)
	error = cfg.save(current_progress_path)
	if error != OK:
		push_error("Failed to save ability %s. Error: %d" % [ability, error])
		return
	EventBus.ability_unlocked.emit(ability)

func _on_dash_collected() -> void:
	unlock_ability(ABILITY_DASH)

func _on_double_jump_collected() -> void:
	unlock_ability(ABILITY_DOUBLE_JUMP)

func delete_configuration(slot : int):
	var path_name = _get_file_name(slot)
	#Check if dile exists
	if FileAccess.file_exists(path_name):
		var err = DirAccess.remove_absolute(path_name)

		if err == OK:
			print("Deleted save slot ", slot)
			return true
		else:
			push_error("Failed to delete save slot %d. Error: %d" % [slot, err])
			return false

func _create_default_progress(filename : String):
	var cf := ConfigFile.new()
	max_collected = 0
	max_deaths_for_slot = 0
	total_play_time_seconds = 0
	#------------ MAX/MIN Level reached ------------------
	cf.set_value("progress", MAX_LEVEL_TAG, 0) # Number of finished levels
	cf.set_value("progress", MAX_COLLECTED_TAG, 0)
	cf.set_value("progress", TOTAL_DEATHS_TAG, max_deaths_for_slot) # Starting at level 1
	cf.set_value("progress", TOTAL_TIME_PLAYED_TAG, 0) # Starting at level 1

	#-------- Levels progress ----------------------------
	#Initialize empty array of level-collectables_nr for progress
	for i in range(1,MAX_NUM_OF_LEVELS + 1):
		cf.set_value(COLLECTED_MASK_TAG, str(i), 0)

	#------ Settings -------------------------------------
	SettingManager.create_default_settings(cf)
	cf.save(filename)
	max_level_reached = 0

## Merges the collectables picked up in a completed run into the saved mask.
func commit_level_collectables(level_id : int, run_mask : int):
	var cf = ConfigFile.new()
	if FileAccess.file_exists(current_progress_path):
		cf.load(current_progress_path)
	var saved_mask := _read_mask(cf, level_id)
	var key: String = gear_save_ids.get(level_id, str(level_id))
	var new_mask := saved_mask | run_mask
	if new_mask == saved_mask and cf.has_section_key(COLLECTED_MASK_TAG, key):
		return
	cf.set_value(COLLECTED_MASK_TAG, key, new_mask)
	max_collected = _count_gears(cf)
	cf.set_value("progress", MAX_COLLECTED_TAG, max_collected)
	cf.save(current_progress_path)

func set_level_paths():
	all_level_paths.clear()
	gear_save_ids.clear()
	var nr_of_levels : int
	var cfg = ConfigFile.new()
	if FileAccess.file_exists(LEVELS_PATH):
		if cfg.load(LEVELS_PATH) == OK:
			nr_of_levels = cfg.get_value(NR_OF_LEVLES_TAG, "max")
			for i in range(1, nr_of_levels + 1):
				var level_scene : String = cfg.get_value("level_order", str(i))
				all_level_paths.append(levels_path + level_scene if not level_scene.is_empty() else "")
				gear_save_ids[i] = str(cfg.get_value("gear_save_ids", level_scene.get_basename(), i))

func get_next_level_path() -> String:
	current_level += 1
	if current_level <= all_level_paths.size()-1:
		return all_level_paths[current_level]
	else:
		#ToDo The end screen, return to menu
		return ""

func get_level_path() -> String:
	if all_level_paths.is_empty():
		set_level_paths()
	if current_level >= 0 and current_level <= all_level_paths.size()-1:
		return all_level_paths[current_level]
	else:
		#ToDo The end screen, return to menu
		return ""

func update_number_of_deaths():
	if current_progress_path.is_empty():
		return
	max_deaths_for_slot += 1
	# TODO: do this once when player quits, goes back to main menu
	_update_number_of_deaths()

func _update_number_of_deaths():
	var cf = ConfigFile.new()
	#Check if file exists
	if FileAccess.file_exists(current_progress_path):
		cf.load(current_progress_path)

	#Update value
	cf.set_value("progress", TOTAL_DEATHS_TAG, max_deaths_for_slot)
	#Write to disk
	cf.save(current_progress_path)

# Count only time spent in a campaign level. Menus and practice runs are excluded.
func start_play_session() -> void:
	if not current_progress_path.is_empty():
		_session_started_msec = Time.get_ticks_msec()


func get_current_session_time() -> int:
	if _session_started_msec < 0:
		return 0
	return (Time.get_ticks_msec() - _session_started_msec + _remaining_msec) / 1000


func get_total_play_time() -> int:
	return total_play_time_seconds + get_current_session_time()


func save_stats_progress() -> void:
	if _session_started_msec < 0 or current_progress_path.is_empty():
		return
	# Carry fractional seconds across retries without changing the save format.
	var elapsed := Time.get_ticks_msec() - _session_started_msec + _remaining_msec
	_remaining_msec = elapsed % 1000
	var seconds := elapsed / 1000
	_session_started_msec = -1
	if seconds <= 0:
		return
	var cf := ConfigFile.new()
	if cf.load(current_progress_path) != OK:
		return
	total_play_time_seconds += seconds
	cf.set_value("progress", TOTAL_TIME_PLAYED_TAG, total_play_time_seconds)
	if cf.save(current_progress_path) != OK:
		push_warning("Could not save play time for slot %d." % current_save_slot)


func _exit_tree() -> void:
	save_stats_progress()


func check_progress_data_for_slot(slot_id: int) -> Dictionary:
	var cf = ConfigFile.new()
	var file_name = _get_file_name(slot_id)
	var dic : Dictionary = {}
	#Check if dile exists
	if !FileAccess.file_exists(file_name):
		return dic

	if cf.load(file_name) == OK:
		dic["level"] = cf.get_value("progress", MAX_LEVEL_TAG, 0)
		dic["collected"] = _count_gears(cf)
		dic["wound"] = cf.get_value("progress", CLOCK_WOUND_TAG, false)
		dic["story"] = [
			cf.get_value("progress", INTRO_TAG, false),
			cf.get_value("progress", FIRST_REPAIR_TAG, false),
			cf.get_value("progress", SECOND_REPAIR_TAG, false),
			dic.wound,
			cf.get_value("progress", MASTERY_TAG, false)
		]
		dic["mastery"] = cf.get_value("progress", MASTERY_TAG, false)
		dic["time"] = cf.get_value("progress", TOTAL_TIME_PLAYED_TAG, 0)
		dic["deaths"] = cf.get_value("progress", TOTAL_DEATHS_TAG, 0)
		dic["progress"] = get_completion_percentage(float(dic["level"]), float(dic["collected"]))
		return dic
	return dic

func format_play_time(total_seconds: float) -> String:
	# Ensure we are working with whole numbers
	var total_seconds_int : int = int(total_seconds)
	var hours = int(total_seconds_int / 3600)
	var minutes = int((total_seconds_int % 3600) / 60)
	var seconds = int(total_seconds_int % 60)
	if hours > 0:
		return "%02d:%02d:%02d" % [hours, minutes, seconds]
	else:
		return "%02d:%02d" % [minutes, seconds]
	#TODO: if we want to show hours, we can add it to the string
func get_completion_percentage(max_level : float, max_collected_coll : float) -> float:

	var level_progress = max_level / MAX_NUM_OF_LEVELS
	var collectable_progress = max_collected_coll / TOTAL_COLLECTABLES

	return (level_progress * 0.6 + collectable_progress * 0.4) * 100.0
