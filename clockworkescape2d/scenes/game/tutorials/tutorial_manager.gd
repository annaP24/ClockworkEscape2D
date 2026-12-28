extends Node2D
## Each mechanic gets one introduction per run. Exiting its area retires
## the hint so backtracking won't bring it back.

const PLATE := preload("res://scenes/game/tutorial_banner/tutorial_banner.tscn")
@onready var banner: TutorialBanner = PLATE.instantiate()

func _ready() -> void:
	add_child(banner)

func teach(zone: Area2D, title: String, verb: String, binding: StringName,
		detail: String, icon: Texture2D = TutorialBanner.PLAYER) -> void:
	zone.hide()
	zone.body_entered.connect(func(body: Node2D):
		if body.is_in_group("player"):
			zone.show()
			banner.show_hint(title, verb, binding, detail, icon)
	)
	zone.body_exited.connect(func(body: Node2D):
		if body.is_in_group("player"):
			zone.hide()
			zone.set_deferred("monitoring", false)
			banner.hide_hint()
	)
