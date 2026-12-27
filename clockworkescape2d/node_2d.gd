extends Node2D

var engine_start_time := Time.get_ticks_msec()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var delta = Time.get_ticks_msec() - engine_start_time
	print("Autoload-Init:", engine_start_time)
	print("Zeit bis erstes _ready():", delta, "ms")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
