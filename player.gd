extends Node2D

const SPEED := 150.0
const DEADZONE := 12.0

var bounds: Rect2
var touch_id := -1
var touch_start := Vector2.ZERO
var touch_dir := Vector2.ZERO

func _ready() -> void:
	var camera := Camera2D.new()
	camera.zoom = Vector2(0.75, 0.75)
	add_child(camera)

# Drag anywhere on the screen to move.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_id == -1:
			touch_id = event.index
			touch_start = event.position
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			touch_dir = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == touch_id:
		var offset: Vector2 = event.position - touch_start
		touch_dir = offset.normalized() if offset.length() > DEADZONE else Vector2.ZERO

func _process(delta: float) -> void:
	var dir := touch_dir
	if dir == Vector2.ZERO:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir != Vector2.ZERO:
		dir = Vector2.from_angle(snappedf(dir.angle(), PI / 4))
		position = (position + dir * SPEED * delta).clamp(bounds.position, bounds.end)

func _draw() -> void:
	draw_rect(Rect2(-9, -2, 18, 19), Color("3f6fb5"))
	draw_circle(Vector2(0, -9), 10, Color("f2c9a0"))
	draw_circle(Vector2(0, -15), 7, Color("6b3f22"))
