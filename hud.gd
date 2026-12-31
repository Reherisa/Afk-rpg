extends CanvasLayer

const DARK := Color("2b2420")
const RED := Color("b83a36")
const BLUE := Color("2f62b0")
const GREEN := Color("3d7a52")

var log_box: Button

func _ready() -> void:
	# Top left
	_box(8, 8, 127, 60, "", 0, 0)
	_bar(14, 14, "HP 100/100", RED)
	_bar(14, 30, "MP 100/100", BLUE)
	_bar(14, 46, "EXP 0,0%", Color("55504a"))
	_box(8, 73, 127, 23, "Inventory", 0, 0)
	_box(8, 102, 60, 21, "Menu ▾", 0, 0)
	# Top right: minimap
	_box(542, 8, 90, 68, "", 1, 0)
	_rect(548, 40, 78, 4, Color("d9b77e"), 1, 0)
	_rect(585, 14, 4, 56, Color("d9b77e"), 1, 0)
	_rect(584, 39, 6, 6, Color.WHITE, 1, 0)
	_box(542, 81, 90, 21, "Fox Village", 1, 0)
	_box(542, 106, 90, 30, "Quest: move\nand attack", 1, 0)
	# Bottom left
	log_box = _box(8, 300, 150, 52, "Message log", 0, 1)
	# Bottom right
	for i in 6:
		_box(486 + i % 3 * 30, 291 + (i / 3) * 31, 27, 27, str(i + 1), 1, 1)
	_box(420, 322, 27, 27, "P1", 1, 1, GREEN)
	_box(450, 322, 27, 27, "P2", 1, 1, GREEN)
	_box(581, 301, 50, 50, "ATK", 1, 1, RED, 25)
	_box(591, 266, 30, 30, "A⇄B", 1, 1, BLUE, 15)
	_box(591, 231, 30, 30, "TGT", 1, 1, Color("8a5a9e"), 15)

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
	b.add_theme_font_size_override("font_size", 9)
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
