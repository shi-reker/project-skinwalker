extends CanvasLayer

@export var animatedStalker1:AnimatedSprite2D
@export var animatedStalker2:AnimatedSprite2D
@export var UIBlock:VBoxContainer
@export var bg:TextureRect
@export var sub:Label

# =========================================================
# Scenes
# =========================================================

const WORLD_SCENE: String = "res://Scenes/Gameplay Scenes/alt-world.tscn"
const MAIN_MENU_SCENE: String = "res://Scenes/Menus/main_menu.tscn"
# =========================================================
# Assets
# =========================================================
var bg1 := preload("res://Assets/Game Over & Victory Screens/gameover1.png")
var bg2 := preload("res://Assets/Game Over & Victory Screens/gameover2.png")

var gameOver1Pos:Vector2 = Vector2(96, 220)
var gameOver2Pos:Vector2 = Vector2(934, 220)
var subText1:String = "You've Been Caught by The Stalker"
var subText2:String = "The Stalker Has Found Your House"

func _ready() -> void:
	match Events.ending:
		1:
			bg.hide()
			animatedStalker1.hide()
			animatedStalker2.show()
			UIBlock.position = gameOver1Pos
			sub.text = subText1
		2:
			bg.texture = bg2
			animatedStalker1.show()
			animatedStalker2.hide()
			UIBlock.position = gameOver2Pos
			sub.text = subText2
		_:
			pass

func _on_retry_pressed() -> void:
	SoundManager.play_button_sfx()
	get_tree().change_scene_to_file(WORLD_SCENE)

func _on_back_to_menu_pressed() -> void:
	SoundManager.general_button_sfx()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
