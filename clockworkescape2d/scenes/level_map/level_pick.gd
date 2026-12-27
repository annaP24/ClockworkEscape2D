extends LevelPick
class_name LevelPick2

# Keep the original map scene usable by older hosts with a load_level method.
func _ready() -> void:
	super()
	if get_parent().has_method("load_level"):
		load_level.connect(Callable(get_parent(), "load_level"))


func hide_navigation() -> void:
	hide()
	levels_root.hide()
	navigation_layer.hide()
	set_process_input(false)
	set_process_unhandled_input(false)
