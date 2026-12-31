extends CanvasLayer

const VERSION := "0.0.2"
const DARK := Color("2b2420")
const RED := Color("b83a36")
const BLUE := Color("2f62b0")
const GREEN := Color("3d7a52")
const GOLD := Color("9c763a")
const CLASSES := ["Warrior", "Assassin", "Mage", "Archer", "Saint", "Samurai"]

var stick: Control
var buttons: Array[Button] = []
var log_box: Button
var inv_button: Button
var atk: Button
var place: Button
var menu: Control
var win: Control
var page: Control

func _ready() -> void:
	# Top left
	_hud(8, 8, 150, 66, "", 0, 0)
	_bar(14, "HP 100/100", RED)
	_bar(32, "MP 100/100", BLUE)
	_bar(50, "EXP 0,0%", Color("55504a"))
	inv_button = _hud(8, 78, 150, 34, "Inventory", 0, 0)
	inv_button.pressed.connect(_inventory)
	_hud(8, 116, 90, 34, "Menu ▾", 0, 0).pressed.connect(func(): _toggle_menu())
	_text(self, "v" + VERSION, 0, 0, 40, 14)
	_anchor(get_child(-1), 168, 344, 0, 1)
	log_box = _hud(220, 8, 200, 30, "Message log", 0.5, 0)
	# Minimap
	_hud(542, 8, 90, 68, "", 1, 0).pressed.connect(_popup.bind("Map"))
	for r in [Rect2(548, 40, 78, 4), Rect2(585, 14, 4, 56), Rect2(584, 39, 6, 6)]:
		var line := ColorRect.new()
		line.color = Color("d9b77e")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_add(self, line, 0, 0, r.size.x, r.size.y)
		_anchor(line, r.position.x, r.position.y, 1, 0)
	place = _hud(542, 81, 90, 24, "Fox Village", 1, 0)
	_hud(542, 110, 90, 34, "Quest: move\nand attack", 1, 0).pressed.connect(_popup.bind("Quests"))
	stick = preload("res://joystick.gd").new()
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(self, stick, 0, 0, 110, 110)
	_anchor(stick, 25, 225, 0, 1)
	# Bottom right
	for i in 6:
		_hud(424 + i % 3 * 44, 268 + (i / 3) * 44, 40, 40, str(i + 1), 1, 1)
	_hud(334, 312, 40, 40, "P1", 1, 1, GREEN)
	_hud(378, 312, 40, 40, "P2", 1, 1, GREEN)
	atk = _hud(562, 282, 70, 70, "ATK", 1, 1, RED, 35)
	atk.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_hud(576, 230, 44, 44, "A⇄B", 1, 1, BLUE, 22)
	_hud(576, 180, 44, 44, "TGT", 1, 1, Color("8a5a9e"), 22)
	# Menu list, placed beside the Menu button so it covers no HUD
	menu = Control.new()
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(self, menu, 166, 116, 0, 0)
	var names := ["Quests", "Settings", "Auto Gameplay", "Movement Switch", "Exit to Title"]
	for i in names.size():
		var b := _btn(menu, 0, i * 30, 120, 28, names[i])
		b.pressed.connect(_switch_movement if i == 3 else _popup.bind(names[i]))
	menu.hide()

# Lets a second finger press buttons while the first holds the joystick.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and event.index > 0:
		for b in buttons:
			if is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().has_point(event.position):
				b.pressed.emit()
				return

func _toggle_menu() -> void:
	var show := not menu.visible
	_close()
	menu.visible = show

func _switch_movement() -> void:
	stick.visible = not stick.visible
	stick.reset()
	menu.hide()
	log_box.text = "Movement: " + ("Joystick" if stick.visible else "Tap to move")

func _close() -> void:
	menu.hide()
	inv_button.show()
	if win:
		win.hide()
		win.queue_free()
		win = null

# The window fits between the side HUD, below the log and above the skills.
func _window(title: String) -> void:
	_close()
	win = Panel.new()
	win.add_theme_stylebox_override("panel", _style(DARK, 6))
	_add(self, win, 0, 0, 300, 220)
	_anchor(win, 170, 42, 0.5, 0)
	_text(win, title, 8, 4, 90, 24)
	_btn(win, 270, 4, 26, 24, "X", RED).pressed.connect(_close)

func _popup(title: String) -> void:
	_window(title)
	if title == "Settings":
		var items := ["Sound", "Display", "Controls", "Account", "Language"]
		for i in items.size():
			_btn(win, 60, 36 + i * 34, 180, 30, items[i])
	elif title == "Auto Gameplay":
		var items := ["Choose skills", "Item pickup filter", "Return to start spot"]
		for i in items.size():
			_btn(win, 60, 32 + i * 30, 180, 27, items[i]).toggle_mode = true
		_slider("HP", 126)
		_slider("MP", 170)
	elif title == "Map":
		var info := _text(win, "Fox Village (not designed yet)", 10, 80, 280, 60)
		_btn(win, 30, 36, 115, 30, "Current area").pressed.connect(func(): info.text = "Fox Village (not designed yet)")
		_btn(win, 155, 36, 115, 30, "World map").pressed.connect(func(): info.text = "World map (not designed yet)")
	elif title == "Quests":
		_text(win, "Tutorial: move and attack", 10, 80, 280, 40)
	else:
		_text(win, "Title screen is not designed yet.", 10, 80, 280, 40)

func _slider(kind: String, y: float) -> void:
	var label := _text(win, "Drink %s potion below 50%%" % kind, 40, y, 220, 16)
	var s := HSlider.new()
	s.min_value = 10
	s.max_value = 90
	s.value = 50
	s.value_changed.connect(func(v): label.text = "Drink %s potion below %d%%" % [kind, v])
	_add(win, s, 40, y + 18, 220, 22)

func _inventory() -> void:
	_window("Inventory")
	inv_button.hide()
	_text(win, "Moon Jade 0", 98, 4, 90, 24)
	_text(win, "Gold 100", 192, 4, 70, 24)
	var tabs := ["Bag", "Gear", "Stats", "Skills"]
	for i in 4:
		_btn(win, 6, 34 + i * 46, 56, 42, tabs[i]).pressed.connect(_tab.bind(i))
	_tab(0)

func _tab(index: int) -> void:
	if page:
		if is_instance_valid(page):
			page.hide()
			page.queue_free()
	page = Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(win, page, 68, 32, 226, 182)
	for i in 4:
		var y := 34 + i * 46
		for c in win.get_children():
			if c is Button and c.position == Vector2(6, y):
				c.modulate = Color(1.6, 1.4, 0.9) if i == index else Color.WHITE
	if index == 0:
		for i in 49:
			_btn(page, 23 + i % 7 * 26, (i / 7) * 26, 24, 24, "")
	elif index == 1:
		_btn(page, 0, 0, 226, 90, "Character preview")
		var gear := ["Weapon", "L ring", "R ring", "Neck", "Cape", "Head", "Clothes", "Pants", "Gloves", "Shoes"]
		for i in 10:
			_btn(page, i % 5 * 46, 94 + (i / 5) * 45, 42, 42, gear[i])
	elif index == 2:
		var stats := ["STR", "VIT", "DEX", "INT", "AGI"]
		for i in 5:
			_btn(page, 0, i * 30, 58, 28, stats[i] + " 10")
		_btn(page, 62, 0, 164, 148, "Physical damage\nMagic damage\nDefense\nStrength\nVitality\nDexterity\nIntelligence\nAgility")
		_btn(page, 0, 152, 226, 30, "Buffs / debuffs")
	else:
		var info := _text(page, "Warrior preview", 0, 160, 226, 20)
		for i in 6:
			_btn(page, i % 3 * 76, (i / 3) * 28, 74, 26, CLASSES[i]).pressed.connect(func(): info.text = CLASSES[i] + " preview")
		_btn(page, 73, 68, 80, 30, "Basic Attack", RED)
		_btn(page, 20, 118, 90, 36, "Skill A (magic)\nLv 5", GOLD)
		_btn(page, 116, 118, 90, 36, "Skill B (physical)\nLv 5", GOLD)

func _add(parent: Node, c: Control, x: float, y: float, w: float, h: float) -> void:
	parent.add_child(c)
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)

# x, y use the 640x360 layout; ax, ay pick the screen edge to stick to.
func _anchor(c: Control, x: float, y: float, ax: float, ay: float) -> void:
	var s := c.size
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = x - ax * 640
	c.offset_top = y - ay * 360
	c.offset_right = c.offset_left + s.x
	c.offset_bottom = c.offset_top + s.y

func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("e8d3a2")
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

func _btn(parent: Node, x: float, y: float, w: float, h: float, text: String, color := DARK, radius := 4) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, _style(color, radius))
	b.add_theme_stylebox_override("pressed", _style(GOLD, radius))
	b.add_theme_font_size_override("font_size", 9)
	_add(parent, b, x, y, w, h)
	buttons.append(b)
	return b

func _hud(x: float, y: float, w: float, h: float, text: String, ax: float, ay: float, color := DARK, radius := 5) -> Button:
	var b := _btn(self, 0, 0, w, h, text, color, radius)
	_anchor(b, x, y, ax, ay)
	if text != "" and text != "Inventory":
		b.pressed.connect(func(): log_box.text = "Pressed: " + b.text.replace("\n", " "))
	return b

func _text(parent: Node, text: String, x: float, y: float, w: float, h: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add(parent, l, x, y, w, h)
	return l

func _bar(y: float, text: String, color: Color) -> void:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(self, r, 14, y, 138, 16)
	_text(self, text, 14, y, 138, 16)
