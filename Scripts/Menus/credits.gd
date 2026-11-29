extends Control

func _ready() -> void:
	if has_node("Button"):
		$Button.pressed.connect(_on_kembali_pressed)

func _on_kembali_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
