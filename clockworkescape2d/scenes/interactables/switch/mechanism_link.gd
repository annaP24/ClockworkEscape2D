extends Node
## A turn of the upper wheel powers the exit until the room restarts.
## The door and wheels keep their shared brass pin and its normal lighting.

@export var machine: Node2D
@export var wheel: Switch

@onready var sensor: Area2D = machine.get_node("ExitArea")
@onready var arrow: Sprite2D = machine.get_node("SpriteArrow")
@onready var light: PointLight2D = arrow.get_node("PointLight2D")


func _ready() -> void:
	sensor.monitoring = false
	arrow.modulate.a = 0.2
	light.enabled = false
	wheel.is_active.connect(_power_lift, CONNECT_ONE_SHOT)


func _power_lift() -> void:
	sensor.set_deferred("monitoring", true)
	arrow.modulate.a = 1.0
	light.enabled = true
	arrow.scale = Vector2.ONE * 1.28
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(arrow, "scale", Vector2.ONE, 0.42)
	AudioManager.play_sfx("collected")
