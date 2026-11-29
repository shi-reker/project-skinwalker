extends Node

var whiteBG := preload("res://Assets/Visuals/text_notif_w.png")
var blackBG := preload("res://Assets/Visuals/text_notif_b.png")

var mssgDisplay: TextDisplay

func RegisterDisplay(display:TextDisplay):
	mssgDisplay = display
