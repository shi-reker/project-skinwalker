extends Node

var pause_menu: PauseMenu
var world: World
var hud: Control

func setup(_world: World, _pause_menu: PauseMenu):
	world = _world
	pause_menu = _pause_menu
	hud = world.get_node("Overlays/HUD")
	pause_menu.will_queue_free = false
	pause_menu.hide()

func toggle_pause() -> void:
	if pause_menu == null:
		return
	if pause_menu.visible:
		pause_menu._on_resume_pressed()
	else:
		hud.hide()
		pause_menu.show()
		get_tree().paused = true

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
