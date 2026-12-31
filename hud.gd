extends CanvasLayer

const DARK := Color("2b2420")
const RED := Color("b83a36")
const BLUE := Color("2f62b0")
const GREEN := Color("3d7a52")

var log_box: Button

var stick: Control
var buttons: Array[Button] = []

func _ready() -> void:
	# Top left
	_box(8, 8, 150, 66, "", 0, 0)
	_bar(14, 14, "HP 100/100", RED)
	_bar(14, 32, "MP 100/100", BLUE)
	_bar(14, 50, "EXP 0,0%", Color("55504a"))
	_box(8, 78, 150, 34, "Inventory", 0, 0)
	_box(8, 116, 90, 34, "Menu ▾", 0, 0)
	# Top middle
	log_box = _box(220, 8, 200, 30, "Message log", 0.5, 0)
	# Top right: minimap
	_box(542, 8, 90, 68, "", 1, 0)
	_rect(548, 40, 78, 4, Color("d9b77e"), 1, 0)
	_rect(585, 14, 4, 56, Color("d9b77e"), 1, 0)
	_rect(584, 39, 6, 6, Color.WHITE, 1, 0)
	_box(542, 81, 90, 24, "Fox Village", 1, 0)
	_box(542, 110, 90, 34, "Quest: move\nand attack", 1, 0)
	# Bottom left
	stick = preload("res://joystick.gd").new()
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(stick, 25, 225, 110, 110, 0, 1)
	# Bottom right
	for i in 6:
		_box(424 + i % 3 * 44, 268 + (i / 3) * 44, 40, 40, str(i + 1), 1, 1)
	_box(334, 312, 40, 40, "P1", 1, 1, GREEN)
	_box(378, 312, 40, 40, "P2", 1, 1, GREEN)
	_box(562, 282, 70, 70, "ATK", 1, 1, RED, 35)
	_box(576, 230, 44, 44, "A⇄B", 1, 1, BLUE, 22)
	_box(576, 180, 44, 44, "TGT", 1, 1, Color("8a5a9e"), 22)

# Lets a second finger press buttons while the first holds the joystick.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and event.index > 0:
		for b in buttons:
			if b.get_global_rect().has_point(event.position):
				b.pressed.emit()

# x, y use the 640x360 layout; ax, ay pick the screen corner to stick to.
func _place(c: Control, x: float, y: float, w: float, h: float, ax: float, ay: float) -> void:
	add_child(c)
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = x - ax * 640
	c.offset_top = y - ay * 360
	c.offset_right = c.offset_left + w
	c.offset_bottom = c.offset_top + h

func _box(x: float, y: float, w: float, h: float, text: String, ax: float, ay: float, color := DARK, radius := 5) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("e8d3a2")
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, style)
	b.add_theme_font_size_override("font_size", 11)
	buttons.append(b)
	b.pressed.connect(func(): if text != "": log_box.text = "Pressed: " + text.replace("\n", " "))
	_place(b, x, y, w, h, ax, ay)
	return b

func _rect(x: float, y: float, w: float, h: float, color: Color, ax: float, ay: float) -> void:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(r, x, y, w, h, ax, ay)

func _bar(x: float, y: float, text: String, color: Color) -> void:
	_rect(x, y, 115, 16, color, 0, 0)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(l, x, y, 115, 16, 0, 0)
