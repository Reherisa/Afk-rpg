extends Node2D

const SPEED := 150.0

var bounds: Rect2
var stick: Control

func _ready() -> void:
	var camera := Camera2D.new()
	camera.zoom = Vector2(0.85, 0.85)
	add_child(camera)

func _process(delta: float) -> void:
	var dir: Vector2 = stick.dir
	if dir == Vector2.ZERO:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir != Vector2.ZERO:
		dir = Vector2.from_angle(snappedf(dir.angle(), PI / 4))
		position = (position + dir * SPEED * delta).clamp(bounds.position, bounds.end)

func _draw() -> void:
	draw_rect(Rect2(-9, -2, 18, 19), Color("3f6fb5"))
	draw_circle(Vector2(0, -9), 10, Color("f2c9a0"))
	draw_circle(Vector2(0, -15), 7, Color("6b3f22"))
