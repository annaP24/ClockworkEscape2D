extends Area2D
class_name LevelNode
signal level_selected(level_id)
signal locked_pressed(level_id: int)


@export var level_id: int
@export var is_unlocked: bool = false
@export var neighbour_up : LevelNode
@export var neighbour_down : LevelNode
@onready var sprite_enabled: Sprite2D = %Sprite2D_Gear
@onready var sprite_disabled: Sprite2D = %Sprite2D_Disabled
@onready var sprite_2d_hover: Sprite2D = %Sprite2D_Hover
@onready var sprite_2d_pressed: Sprite2D = %Sprite2D_Pressed
@onready var sprite_2d_focused: Sprite2D = %Sprite2D_Focused

@onready var sprite: Node2D = $Sprite
@onready var label: Label = %Label
@onready var collectables_visual: CollectableVisual = $CollectablesVisual
var parent : LevelPick
var is_selected : bool = false
var gear_locked := false
var init_scale : Vector2 = Vector2(1,1)
var shake_tween :Tween
var focus_tween: Tween

enum  ButtonState { IDLE, HOVER, PRESSED, FOCUSED, DISABLED }

var current_state : ButtonState = ButtonState.IDLE

func _ready():
	set_sprite_state(current_state)
	init_scale = sprite.scale
	collectables_visual.update_collected_count()

func _input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		trigger_button()

func _shake_locked_button():
	if shake_tween != null and shake_tween.is_running():
		return
	shake_tween = create_tween()
	#Shake the locked button diagonally: up-left, down-right, back to initial position
	var shake_offset = Vector2(-4, -4)
	var original_position = sprite.position
	shake_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	shake_tween.tween_property(sprite, "position", original_position + shake_offset, 0.08)
	shake_tween.tween_property(sprite, "position", original_position - shake_offset, 0.12)
	shake_tween.tween_property(sprite, "position", original_position, 0.1)

func trigger_button():
	if parent and parent.is_transitioning:
		return
	if not is_unlocked:
		_shake_locked_button()
		locked_pressed.emit(level_id)
		return
	set_sprite_state(ButtonState.PRESSED)
	AudioManager.play_sfx("click", 0.2)
	level_selected.emit(level_id)

func set_sprite_state(state: ButtonState) -> void:
	current_state = state
	sprite_enabled.visible = state == ButtonState.IDLE
	sprite_disabled.visible = state == ButtonState.DISABLED
	sprite_2d_hover.visible = state == ButtonState.HOVER
	sprite_2d_pressed.visible = state == ButtonState.PRESSED
	sprite_2d_focused.visible = state == ButtonState.FOCUSED
	var highlighted := state == ButtonState.HOVER or state == ButtonState.FOCUSED
	var ink := Color("#fff1c9")
	if state == ButtonState.DISABLED:
		ink = Color("#b7a999")
	elif highlighted:
		ink = Color("#351b0b")
	label.add_theme_color_override("font_color", ink)
	collectables_visual.modulate = Color(1.33, 1.26, 1.18) if is_unlocked else Color(1.11, 1.06, 1.0)
	$SelectionGlow.visible = highlighted


func set_highlight(active: bool) -> void:
	is_selected = active and (is_unlocked or gear_locked)
	if not is_unlocked:
		set_sprite_state(ButtonState.DISABLED)
		$SelectionGlow.visible = is_selected
	elif is_selected:
		set_sprite_state(ButtonState.FOCUSED)
	else:
		set_sprite_state(ButtonState.IDLE)
	if focus_tween:
		focus_tween.kill()
	var target := init_scale * (1.045 if is_selected else 1.0)
	if sprite.scale != target:
		focus_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		focus_tween.tween_property(sprite, "scale", target, 0.15)

func update_id(new_id: int):
	level_id = new_id
	label.text = str(level_id)
	collectables_visual.update_collected_count()


func _on_mouse_entered() -> void:
	if is_unlocked and parent and not parent.is_transitioning:
		parent._focus_level(self)
		set_sprite_state(ButtonState.HOVER)


func _on_mouse_exited() -> void:
	if is_unlocked and current_state == ButtonState.HOVER:
		set_sprite_state(ButtonState.FOCUSED if is_selected else ButtonState.IDLE)
