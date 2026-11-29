extends Control
class_name Pointer

@onready var tex: TextureRect = $TextureRect/MarginContainer/TextureRect

func set_texture(texture: Texture2D) -> void:
	if texture != null:
		tex.texture = texture
			
