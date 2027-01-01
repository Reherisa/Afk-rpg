extends Node2D

const SPEED := 150.0

var bounds: Rect2
var stick: Control
var data
var tapped := false
var row := 0 # 0 front, 1 back, 2 side
var walk := 0.0
var sheet_name := ""
var sheet: Texture2D
var reach := 70.0
var bolt := Vector2.ZERO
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
		if m.alive() and position.distance_to(m.position) <= reach:
			if best == null or position.distance_to(m.position) < position.distance_to(best.position):
				best = m
	return best

func swing(target) -> void:
	slash = SLASH_TIME
	bolt = Vector2.ZERO
	if target != null:
		bolt = target.position - position
		facing = 1.0 if target.position.x >= position.x else -1.0


func _unhandled_input(event: InputEvent) -> void:
	if not stick.visible and event is InputEventMouseButton and event.pressed:
		tapped = true
		target = get_global_mouse_position().clamp(bounds.position, bounds.end)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var camera := Camera2D.new()
	camera.zoom = Vector2(0.85, 0.85)
	add_child(camera)

func _process(delta: float) -> void:
	cooldown -= delta
	if slash > 0:
		slash = max(slash - delta, 0.0)
		queue_redraw()
	var old := position
	_move(delta)
	var moved := position - old
	if moved.length() > 0.01:
		walk += delta * 8
		if absf(moved.x) >= absf(moved.y) * 0.9:
			row = 2
			if absf(moved.x) > 0.01:
				facing = signf(moved.x)
		else:
			row = 0 if moved.y > 0 else 1
	else:
		walk = 0
	queue_redraw()

func _move(delta: float) -> void:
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
func _draw() -> void:
	if sheet_name != data.sheet():
		sheet_name = data.sheet()
		sheet = load("res://Sprites/%s.png" % sheet_name)
	var side := row == 2 or slash > 0
	var line := 2 if side else row
	var frame := int(walk) % 4 if walk > 0 else line
	if walk == 0:
		line = 3
	draw_set_transform(Vector2(0, 18), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 16, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing if side else 1.0, 1))
	draw_texture_rect_region(sheet, Rect2(-27.6, -51.3, 55.2, 73.6), Rect2(frame * 48, line * 64, 48, 64))
	draw_set_transform(Vector2.ZERO)
	if slash > 0 and data.job == "Mage":
		if bolt != Vector2.ZERO:
			draw_circle(bolt * (1.0 - slash / SLASH_TIME), 7, Color("ff9a3d"))
	elif slash > 0:
		# Sword swings from up to down on the side you face.
		var angle := lerpf(-1.4, 1.4, 1.0 - slash / SLASH_TIME)
		draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1))
		draw_arc(Vector2.ZERO, 30, -1.4, angle, 16, Color(1, 1, 1, 0.7), 6)
		draw_line(Vector2.from_angle(angle) * 10, Vector2.from_angle(angle) * 36, Color("e8e8f0"), 4)
