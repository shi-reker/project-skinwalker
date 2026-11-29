extends CanvasLayer

func _on_play_again_pressed() -> void:
	SoundManager.play_button_sfx()
	get_tree().change_scene_to_file("res://Scenes/alt-world.tscn")

func _on_back_to_menu_pressed() -> void:
	SoundManager.general_button_sfx()
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")

func _on_play_again_mouse_entered() -> void:
	SoundManager._play_ui_hover(SoundManager.generic_button_hover)

func _on_back_to_menu_mouse_entered() -> void:
	SoundManager._play_ui_hover(SoundManager.generic_button_hover)
