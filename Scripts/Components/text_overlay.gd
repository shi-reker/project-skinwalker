extends TextureRect
class_name TextDisplay

const FADE_IN := 0.7
const FADE_OUT := 0.6

enum overlayMode {START, NOTIF}

@export var text:Label
@export var timer:Timer
@export var mode:overlayMode

func _ready() -> void:
	if mode == overlayMode.START:
		Spawn(NotifManager.blackBG, "get home safely")
	else:
		NotifManager.RegisterDisplay(self)
		hide()

func Spawn(_bg:Texture2D = NotifManager.blackBG, _mssg:String = ""):
	show()
	timer.start(2)
	SpawnAnimation(_bg, _mssg)

func SpawnAnimation(_bg:Texture2D = NotifManager.blackBG, _mssg:String = "") -> void:
	if _mssg != "":
		text.text = _mssg
	
	texture = _bg
	modulate.a = 0.0
	await get_tree().process_frame
	
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, FADE_IN)

func CompleteAnimation() -> void:
	modulate.a = 1.0
	await get_tree().process_frame
	
	var tween := create_tween()
	for i in 4:
		var FLICKER = randf_range(0.04, 0.1)
		var mod = randf_range(0.6, 0.9)
		tween.tween_property(self, "modulate:a", 0.0, FLICKER)
		tween.tween_property(self, "modulate:a", mod, FLICKER)
	tween.tween_property(self, "modulate:a", 0.0, FADE_OUT)
	
	await tween.finished

func _on_timer_timeout() -> void:
	CompleteAnimation()
