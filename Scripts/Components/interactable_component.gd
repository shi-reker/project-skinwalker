
extends Area2D
class_name InteractableComponent

signal interaction_ended

@export var interact_name: String = ""
@export var weight: ItemManager.Weight = ItemManager.Weight.NONE
signal interactable_changed(value: bool)

@export var is_interactable: bool = true:
	set(value):
		if is_interactable == value:
			return

		is_interactable = value
		interactable_changed.emit(value)

var entity: Node2D
var progress_bar: TextureProgressBar
var interact: Callable = func (): pass

var bypass_weight: bool = false

var _holding: bool = false
var _hold_progress: float = 0.0
var _hold_duration: float = 0.0
var _tween: Tween = null

const WEIGHT_DURATION := {
	ItemManager.Weight.LIGHT: 10,
	ItemManager.Weight.MEDIUM: 15,
	ItemManager.Weight.HEAVY: 20,
}

const PROGRESS_BAR_SCENE: PackedScene = preload(
	"res://Scenes/Components/interaction_progress_bar.tscn"
)


func _ready() -> void:
	_ensure_progress_bar()


func setup(_entity: Node2D, name: String = "", _weight: ItemManager.Weight = ItemManager.Weight.NONE, _interact: Callable = Callable()) -> void:
	entity = _entity

	if name != "":
		interact_name = name

	if _weight != ItemManager.Weight.NONE:
		weight = _weight
		_ensure_progress_bar()

	if _interact.is_valid():
		interact = _interact


func _ensure_progress_bar() -> void:
	if progress_bar != null or not WEIGHT_DURATION.has(weight):
		return

	progress_bar = PROGRESS_BAR_SCENE.instantiate() as TextureProgressBar

	if progress_bar == null:
		push_error("Interaction progress bar scene must have a TextureProgressBar root.")
		return

	add_child(progress_bar)
	progress_bar.position = Vector2(0, -20)
	progress_bar.z_index = 100
	progress_bar.hide()


func begin_hold() -> void:
	if not is_interactable:
		return

	# Bypass hold when interacting with the locked home.
	if entity is House:
		var house := entity as House

		if not house.is_home_unlocked():
			if interact.is_valid():
				interact.call()
			return

	if not WEIGHT_DURATION.has(weight):
		if interact.is_valid():
			interact.call()
		return

	if progress_bar == null:
		push_error("Weighted interaction has no progress bar instance.")
		return

	_holding = true
	_hold_duration = WEIGHT_DURATION[weight]
	_hold_progress = 0.0
	_show_progress_bar()

	if _tween:
		_tween.kill()

	_tween = create_tween()
	_tween.tween_property(
		progress_bar,
		"value",
		progress_bar.max_value,
		_hold_duration
	)
	_tween.finished.connect(_on_hold_finished)

func cancel_hold() -> void:
	_holding = false

	if _tween:
		_tween.kill()
		_tween = null

	_hide_progress_bar()
	_hold_progress = 0.0
	interaction_ended.emit()


func _on_hold_finished() -> void:
	if not _holding:
		return

	_holding = false
	_hide_progress_bar()
	interaction_ended.emit()

	if interact.is_valid():
		interact.call()


func _show_progress_bar() -> void:
	if progress_bar == null:
		return

	progress_bar.value = 0.0
	progress_bar.show()


func _hide_progress_bar() -> void:
	if progress_bar == null:
		return

	progress_bar.hide()


func interact_with_player() -> void:
	if not is_interactable:
		return

	if bypass_weight or weight == ItemManager.Weight.NONE:
		if interact.is_valid():
			interact.call()
