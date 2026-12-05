
extends Control


# =========================================================
# UI References
# =========================================================

@onready var tv: TextureButton = $SubViewportContainer/SubViewport/Buttons/Play
@onready var bookshelf: TextureButton = $SubViewportContainer/SubViewport/Buttons/Options
@onready var door: TextureButton = $SubViewportContainer/SubViewport/Buttons/Exit

@onready var music_delay: Timer = $MusicDelay

@onready var fire_ambiance: AudioStreamPlayer = $FireAmbiance
@onready var vhs_ambiance: AudioStreamPlayer = $VhsAmbiance


# =========================================================
# Scenes
# =========================================================

const SETTINGS_SCENE: PackedScene = preload(
	"res://Scenes/Menus/options.tscn"
	
)

const CREDITS_SCENE: PackedScene = preload(
	"res://Scenes/Menus/credits.tscn"
	
)

const WORLD_SCENE: String = "res://Scenes/Gameplay Scenes/alt-world.tscn"


# =========================================================
# Lifecycle
# =========================================================

func _ready() -> void:
	_connect_signals()
	_setup_audio()


func _connect_signals() -> void:
	SoundManager.BGMPlayer.finished.connect(_on_music_finished)
	music_delay.timeout.connect(_on_music_delay_timeout)


func _setup_audio() -> void:
	SoundManager.play_menu_music()

	SoundManager.play_ambience("vhs", 0.256)
	SoundManager.play_ambience("fire", -10)


# =========================================================
# Background Music
# =========================================================

func _on_music_finished() -> void:
	music_delay.start()


func _on_music_delay_timeout() -> void:
	SoundManager.play_menu_music()


# =========================================================
# Menu Navigation
# =========================================================

func _on_play_pressed() -> void:
	SoundManager.play_button_sfx()
	get_tree().change_scene_to_file(WORLD_SCENE)


func _on_options_pressed() -> void:
	SoundManager.option_button_sfx()

	var settings := SETTINGS_SCENE.instantiate()

	add_child(settings)
	_move_overlay_to_shader_layer(settings)

	settings.closed.connect(_on_settings_closed)


func _on_exit_pressed() -> void:
	SoundManager.quit_button_sfx()
	get_tree().quit()


func _on_credits_pressed() -> void:
	SoundManager.general_button_sfx()

	var credits := CREDITS_SCENE.instantiate()

	add_child(credits)
	_move_overlay_to_shader_layer(credits)


func _on_gallery_pressed() -> void:
	SoundManager.general_button_sfx()


# =========================================================
# Overlay Management
# =========================================================

func _move_overlay_to_shader_layer(overlay: Node) -> void:
	var shader_canvas := get_node("ShaderCanvas")
	var shader_index := shader_canvas.get_index()

	move_child(overlay, shader_index)


func _on_settings_closed() -> void:
	pass


# =========================================================
# Button Hover Effects
# =========================================================

func _on_play_mouse_entered() -> void:
	SoundManager._play_ui_hover(SoundManager.tv_on_sfx)
	SoundManager._play_ui_hover(SoundManager.tv_static_on_sfx)


func _on_play_mouse_exited() -> void:
	SoundManager._play_ui_hover(SoundManager.tv_off_sfx)


func _on_options_mouse_entered() -> void:
	SoundManager._play_ui_hover(SoundManager.lights_on_sfx)


func _on_options_mouse_exited() -> void:
	SoundManager._play_ui_hover(SoundManager.lights_off_sfx)


func _on_exit_mouse_entered() -> void:
	SoundManager._play_ui_hover(SoundManager.door_creak, 12)
