extends TextureRect

@export var rotation_speed: float = 0.2

func _ready() -> void:
	pivot_offset = size / 2

	var tween = create_tween()
	tween.set_loops()

	tween.tween_property(
		self,
		"rotation",
		TAU,
		TAU / rotation_speed
	).as_relative()
