extends Control
signal closed

func _ready() -> void:
	if has_node("Button"):
		$Button.pressed.connect(_on_back_pressed)

func _on_back_pressed() -> void:
	SoundManager.general_button_sfx()
	closed.emit()
	queue_free()
