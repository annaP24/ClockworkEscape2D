@tool
extends StaticBody2D
class_name Switch

signal is_active
signal is_not_active

## Wheel speed while the player is moving against the switch.
@export_range(0.0, 360.0, 1.0, "or_greater", "suffix:°/s") var rotation_speed_deg := 90.0

@onready var switch_sprite: Sprite2D = $Sprite2D
@onready var switch_sprite_small: Sprite2D = $Sprite2D2

var is_active_emitted : bool = false
var is_not_active_emitted : bool = true

var player : PlayerFsmCustomDataLayer
var ratchet: AudioStreamPlayer

func _process(delta: float) -> void:
	var moving := is_instance_valid(player) and player.is_player_moving
	if moving != is_active_emitted:
		is_active_emitted = moving
		is_not_active_emitted = !moving
		if moving:
			if not Engine.is_editor_hint():
				_start_ratchet()
			is_active.emit()
		else:
			if ratchet:
				ratchet.stop()
			is_not_active.emit()
	if moving:
		rotate_switch(delta)


func _start_ratchet() -> void:
	if not ratchet:
		ratchet = AudioStreamPlayer.new()
		var clip := preload("res://assets/sounds/clockwork/ratchet.wav")
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = roundi(clip.get_length() * clip.mix_rate)
		ratchet.stream = clip
		ratchet.bus = &"SFX"
		ratchet.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(ratchet)
	ratchet.play()


func rotate_switch(delta: float) -> void:
	# Positive rotation is clockwise in Godot's 2D coordinates.
	var direction := 1.0 if player.global_position.x > global_position.x else -1.0
	switch_sprite.rotate(direction * deg_to_rad(rotation_speed_deg) * delta)


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body

func _on_detection_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = null
