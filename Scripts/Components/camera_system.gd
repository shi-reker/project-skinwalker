
extends Camera2D


# =========================================================
# Camera Modes
# =========================================================

enum Modes {
	SCHOOL,
	WORLD
}


# =========================================================
# Camera Settings
# =========================================================

@export var speed: float = 400.0
@export var edge_margin: float = 20.0 # Pixels from the screen edge.
@export var mode: Modes


# =========================================================
# Lifecycle
# =========================================================

func _ready() -> void:
	_setup_mouse_mode()


func _process(delta: float) -> void:
	_handle_edge_scrolling(delta)


# =========================================================
# Initialization
# =========================================================

func _setup_mouse_mode() -> void:
	# Keep the cursor inside the window so it can reach the screen edge.
	if mode == Modes.WORLD:
		pass
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED


# =========================================================
# Camera Movement
# =========================================================

func _handle_edge_scrolling(delta: float) -> void:
	var mouse := get_viewport().get_mouse_position()
	var size := get_viewport().get_visible_rect().size
	var direction := _get_edge_direction(mouse, size)

	var pos_queue: Vector2 = (
		position + direction.normalized() * speed * delta
	)

	match mode:
		Modes.SCHOOL:
			_handle_school_movement(pos_queue, direction, delta)

		Modes.WORLD:
			pass


func _get_edge_direction(mouse: Vector2, size: Vector2) -> Vector2:
	var direction := Vector2.ZERO

	if mouse.x <= edge_margin:
		direction.x -= 1
	elif mouse.x >= size.x - edge_margin:
		direction.x += 1

	if mouse.y <= edge_margin:
		direction.y -= 1
	elif mouse.y >= size.y - edge_margin:
		direction.y += 1

	return direction


func _handle_school_movement(
	pos_queue: Vector2,
	direction: Vector2,
	delta: float
) -> void:
	if pos_queue.y < limit_bottom and pos_queue.y > limit_top:
		position += direction.normalized() * speed * delta

		if limit_right == 0 and limit_left == 0:
			position.x = 0


# =========================================================
# Disabled / Unused Code
# =========================================================

# Map bounds (adjust to your level size).
# limit_left = 0
# limit_right = 0
# limit_top = 0
# limit_bottom = 346

# print_debug("zero")

# position += direction.normalized() * speed * delta
