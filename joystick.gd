extends Control

const RADIUS := 55.0

var dir := Vector2.ZERO
var finger := -1
var knob := Vector2.ZERO

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var local: Vector2 = event.position - global_position
		if event.pressed and finger == -1 and local.distance_to(size / 2) < RADIUS * 1.4:
			finger = event.index
			_move(local)
		elif not event.pressed and event.index == finger:
			finger = -1
			dir = Vector2.ZERO
			knob = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == finger:
		_move(event.position - global_position)

func _move(local: Vector2) -> void:
	knob = (local - size / 2).limit_length(RADIUS)
	dir = knob.normalized() if knob.length() > 12 else Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	draw_circle(size / 2, RADIUS, Color(0.17, 0.14, 0.13, 0.55))
	draw_arc(size / 2, RADIUS, 0, TAU, 48, Color("e8d3a2"), 2)
	draw_circle(size / 2 + knob, 24, Color("e8d3a2"))

func reset() -> void:
	finger = -1
	dir = Vector2.ZERO
	knob = Vector2.ZERO
	queue_redraw()
