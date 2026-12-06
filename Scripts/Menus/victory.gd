extends CanvasLayer

# =========================================================
# Scenes
# =========================================================
const WORLD_SCENE: String = "res://Scenes/Gameplay Scenes/alt-world.tscn"
const MAIN_MENU_SCENE: String = "res://Scenes/Menus/main_menu.tscn"


# =========================================================
# Button Press
# =========================================================
func _on_play_again_pressed() -> void:
	SoundManager.play_button_sfx()
	get_tree().change_scene_to_file(WORLD_SCENE)

func _on_back_to_menu_pressed() -> void:
	SoundManager.general_button_sfx()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

# =========================================================
# Button Hover
# =========================================================
func _on_play_again_mouse_entered() -> void:
	SoundManager._play_ui_hover(SoundManager.generic_button_hover)

func _on_back_to_menu_mouse_entered() -> void:
	SoundManager._play_ui_hover(SoundManager.generic_button_hover)
