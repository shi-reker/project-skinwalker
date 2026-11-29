extends Control
class_name Pointer

const white_pointer = preload("res://Assets/UI/Map Legend Icons 2 by spoicat.itch.io/Map Legend Icons 2/Icons/Blank.png")
const red_pointer = preload("res://Assets/UI/Map Legend Icons 2 by spoicat.itch.io/Map Legend Icons 2/Icons/red.png")

@onready var tex: TextureRect = $TextureRect/MarginContainer/TextureRect
@export var pointerTex: TextureRect

func set_texture(texture: Texture2D) -> void:
	if texture != null:
		tex.texture = texture
			
