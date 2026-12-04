
extends TextureButton
class_name DialogueBox


# =========================================================
# UI References
# =========================================================

@export var speakerBox: MarginContainer
@export var speakerText: Label
@export var text: Label
@export var closeButton : Button


# =========================================================
# Dialogue Choices
# =========================================================

@export var c1: DialogueChoice
@export var c2: DialogueChoice
@export var c3: DialogueChoice
@export var c4: DialogueChoice

var choices: Array[DialogueChoice] = []


# =========================================================
# Initialization
# =========================================================

func _ready() -> void:
	_initialize_choices()
	DialogueManager.setup(self)


func _initialize_choices() -> void:
	choices = [c1, c2, c3, c4]
