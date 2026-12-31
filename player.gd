extends Node2D

const SPEED := 150.0

var bounds: Rect2
var stick: Control
var target := Vector2.INF
var facing := 1.0
var slash := 0.0
var cooldown := 0.0

const SLASH_TIME := 0.25
const REACH := 70.0

var auto_moving := false

# Basic attack: returns the monster hit, or null.
func attack(monsters: Array):
	if cooldown > 0:
		return null
	cooldown = 0.5
	var best = nearest(monsters)
	swing(best)
	return best

func nearest(monsters: Array):
	var best = null
	for m in monsters:
		if m.alive() and position.distance_to(m.position) <= REACH:
			if best == null or position.distance_to(m.position) < position.distance_to(best.position):
				best = m
	return best

func swing(target) -> void:
	slash = SLASH_TIME
	if target != null:
		facing = 1.0 if target.position.x >= position.x else -1.0


func _unhandled_input(event: InputEvent) -> void:
	if not stick.visible and event is InputEventMouseButton and event.pressed:
		target = get_global_mouse_position().clamp(bounds.position, bounds.end)

func _ready() -> void:
	var camera := Camera2D.new()
	camera.zoom = Vector2(0.85, 0.85)
	add_child(camera)

func _process(delta: float) -> void:
	cooldown -= delta
	if slash > 0:
		slash = max(slash - delta, 0.0)
		queue_redraw()
	var old_x := position.x
	var dir: Vector2 = stick.dir
	if dir == Vector2.ZERO:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if stick.visible and not auto_moving:
		target = Vector2.INF
	if dir != Vector2.ZERO:
		dir = Vector2.from_angle(snappedf(dir.angle(), PI / 4))
		position = (position + dir * SPEED * delta).clamp(bounds.position, bounds.end)
	elif target != Vector2.INF:
		var step := SPEED * delta
		if not is_equal_approx(position.x, target.x) and not is_equal_approx(position.y, target.y):
			step *= 0.707
		position = Vector2(move_toward(position.x, target.x, step), move_toward(position.y, target.y, step))
	if not is_equal_approx(position.x, old_x):
		facing = signf(position.x - old_x)

func _draw() -> void:
	draw_rect(Rect2(-9, -2, 18, 19), Color("3f6fb5"))
	draw_circle(Vector2(0, -9), 10, Color("f2c9a0"))
	draw_circle(Vector2(0, -15), 7, Color("6b3f22"))
	if slash > 0:
		# Sword swings from up to down on the side you face.
		var angle := lerpf(-1.4, 1.4, 1.0 - slash / SLASH_TIME)
		draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1))
		draw_arc(Vector2.ZERO, 30, -1.4, angle, 16, Color(1, 1, 1, 0.7), 6)
		draw_line(Vector2.from_angle(angle) * 10, Vector2.from_angle(angle) * 36, Color("e8e8f0"), 4)
