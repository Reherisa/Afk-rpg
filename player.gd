extends Node2D

const SPEED := 150.0

var bounds: Rect2
var stick: Control
var target := Vector2.INF

# Tap-to-move, used while the joystick is switched off.
func _unhandled_input(event: InputEvent) -> void:
	if not stick.visible and event is InputEventMouseButton and event.pressed:
		target = get_global_mouse_position().clamp(bounds.position, bounds.end)

func _ready() -> void:
	var camera := Camera2D.new()
	camera.zoom = Vector2(0.85, 0.85)
	add_child(camera)

func _process(delta: float) -> void:
	var dir: Vector2 = stick.dir
	if dir == Vector2.ZERO:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if stick.visible:
		target = Vector2.INF
	if dir != Vector2.ZERO:
		dir = Vector2.from_angle(snappedf(dir.angle(), PI / 4))
		position = (position + dir * SPEED * delta).clamp(bounds.position, bounds.end)
	elif target != Vector2.INF:
		var step := SPEED * delta
		if not is_equal_approx(position.x, target.x) and not is_equal_approx(position.y, target.y):
			step *= 0.707
		position = Vector2(move_toward(position.x, target.x, step), move_toward(position.y, target.y, step))

func _draw() -> void:
	draw_rect(Rect2(-9, -2, 18, 19), Color("3f6fb5"))
	draw_circle(Vector2(0, -9), 10, Color("f2c9a0"))
	draw_circle(Vector2(0, -15), 7, Color("6b3f22"))
