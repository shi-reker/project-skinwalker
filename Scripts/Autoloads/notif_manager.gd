extends Node

var whiteBG := preload("res://Assets/Visuals/text_notif_w.png")
var blackBG := preload("res://Assets/Visuals/text_notif_b.png")

var mssgDisplay: TextDisplay
var _pending_white_messages: Array[String] = []

func RegisterDisplay(display:TextDisplay):
	mssgDisplay = display
	for message in _pending_white_messages:
		mssgDisplay.Spawn(whiteBG, message)
	_pending_white_messages.clear()

func ShowWhiteMessage(message: String) -> void:
	if not is_instance_valid(mssgDisplay):
		_pending_white_messages.append(message)
		return
	mssgDisplay.Spawn(whiteBG, message)
