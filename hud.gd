extends CanvasLayer

const VERSION := "0.0.4"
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
var p1: Button
var data
var auto_enabled := false
var bars := []
var place: Button
var menu: Control
var win: Control
var page: Control
var tab_buttons := []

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
	p1 = _hud(334, 312, 40, 40, "P1", 1, 1, GREEN)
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
	_add(self, win, 0, 0, 370, 220)
	_anchor(win, 168, 42, 0.5, 0)
	_text(win, title, 8, 4, 90, 24)
	_btn(win, 340, 4, 26, 24, "X", RED).pressed.connect(_close)

func _popup(title: String) -> void:
	_window(title)
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(win, body, 35, 0, 300, 220)
	if title == "Settings":
		var items := ["Sound", "Display", "Controls", "Account", "Language"]
		for i in items.size():
			_btn(body, 60, 36 + i * 34, 180, 30, items[i])
	elif title == "Auto Gameplay":
		var auto := _btn(body, 60, 40, 180, 30, "Auto: " + ("ON" if auto_enabled else "OFF"))
		auto.pressed.connect(func():
			auto_enabled = not auto_enabled
			auto.text = "Auto: " + ("ON" if auto_enabled else "OFF"))
		_text(body, "Turn on, then hit a slime once", 40, 80, 220, 20)
		_slider(body, "HP", 126)
		_slider(body, "MP", 170)
	elif title == "Map":
		var info := _text(body, "Fox Village (not designed yet)", 10, 80, 280, 60)
		_btn(body, 30, 36, 115, 30, "Current area").pressed.connect(func(): info.text = "Fox Village (not designed yet)")
		_btn(body, 155, 36, 115, 30, "World map").pressed.connect(func(): info.text = "World map (not designed yet)")
	elif title == "Quests":
		_text(body, "Tutorial: move and attack", 10, 80, 280, 40)
	else:
		_text(body, "Title screen is not designed yet.", 10, 80, 280, 40)

func _slider(parent: Control, kind: String, y: float) -> void:
	var label := _text(parent, "Drink %s potion below 50%%" % kind, 40, y, 220, 16)
	var s := HSlider.new()
	s.min_value = 10
	s.max_value = 90
	s.value = data.potion_at if kind == "HP" else 50
	if kind == "HP":
		label.text = "Drink HP potion below %d%%" % data.potion_at
		s.value_changed.connect(func(v):
			data.potion_at = int(v)
			data.save())
	s.value_changed.connect(func(v): label.text = "Drink %s potion below %d%%" % [kind, v])
	_add(parent, s, 40, y + 18, 220, 22)

func _inventory() -> void:
	_window("Inventory")
	inv_button.hide()
	_text(win, "Moon Jade 0", 130, 4, 90, 24)
	_text(win, "Gold 100", 240, 4, 70, 24)
	var tabs := ["Equip", "Attr", "Bag", "Skills", "Tree"]
	tab_buttons = []
	for i in tabs.size():
		var b := _btn(win, 6, 34 + i * 36, 50, 34, tabs[i])
		b.pressed.connect(_tab.bind(i))
		tab_buttons.append(b)
	_tab(2)

func _tab(index: int) -> void:
	if is_instance_valid(page):
		page.hide()
		page.queue_free()
	page = Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(win, page, 62, 32, 304, 182)
	for i in tab_buttons.size():
		tab_buttons[i].modulate = Color(1.6, 1.4, 0.9) if i == index else Color.WHITE
	if index == 0:
		_equipment()
	elif index == 1:
		_attributes()
	elif index == 2:
		_bag()
	elif index == 3:
		_btn(page, 92, 10, 120, 34, "Basic Attack", RED)
		for i in 6:
			_btn(page, 14 + i * 47, 70, 42, 42, str(i + 1))
		_text(page, "No skills yet", 0, 130, 304, 20)
	else:
		var info := _text(page, "Warrior preview", 0, 160, 304, 20)
		for i in 6:
			_btn(page, 39 + i % 3 * 76, (i / 3) * 28, 74, 26, CLASSES[i]).pressed.connect(func(): info.text = CLASSES[i] + " preview")
		_btn(page, 112, 68, 80, 30, "Basic Attack", RED)
		_btn(page, 59, 118, 90, 36, "Skill A (magic)\nLv 5", GOLD)
		_btn(page, 155, 118, 90, 36, "Skill B (physical)\nLv 5", GOLD)

func _equipment() -> void:
	var slots := ["Sword", "Head", "Armor", "Robe", "Pants", "Gloves", "Boots", "L Ring", "R Ring", "Neck", "Cape"]
	for i in slots.size():
		var b := _btn(page, 0 if i < 6 else 140, (i if i < 6 else i - 6) * 22, 44, 21, slots[i], GOLD if i == 0 else DARK)
		if i == 0:
			b.pressed.connect(func(): log_box.text = "%s (equipment) +10 Base" % data.WEAPON)
	_btn(page, 48, 0, 88, 130, "Warrior")
	_text(page, "Physical Damage: %.1f\nMagic Damage: %.1f\nDefense: %d\nBase Damage: %.1f" % [data.physical(), data.magic(), data.DEFENSE, data.base_damage()], 0, 132, 184, 50)
	var percent: float = data.bonus() * 100
	var info := _btn(page, 188, 0, 116, 182, "Information\n\nPhys. Damage: %.1f%%\nMagic Damage: %.1f%%\nPhys. Resist: 0%%\nMagic Resist: 0%%\nCritical Rate: 0%%\nDodge: 0%%\nReflection: 0%%\nPiercing: 0%%" % [percent, percent])
	info.add_theme_font_size_override("font_size", 8)

func _attributes() -> void:
	var names := ["STR", "INT", "VIT", "DEX", "AGI"]
	for i in names.size():
		var key: String = names[i]
		_btn(page, 40, i * 30, 90, 28, "%s  %d" % [key, data.stats[key]])
		if data.points > 0:
			_btn(page, 134, i * 30, 28, 28, "+", GREEN).pressed.connect(_spend.bind(key))
	_text(page, "Free points: %d\nSkill points: %d" % [data.points, data.skill_points], 170, 40, 130, 60)

func _bag() -> void:
	for i in 49:
		var slot := _btn(page, 62 + i % 7 * 26, (i / 7) * 26, 24, 24, "")
		if i < data.items.size():
			var it: Dictionary = data.items[i]
			slot.text = str(it.count)
			slot.add_theme_color_override("font_color", Color("7ad15a"))
			slot.pressed.connect(func(): log_box.text = "%s (%s) %d/%d" % [it.name, it.type, it.count, data.STACK[it.type]])

func _spend(key: String) -> void:
	if data.points <= 0:
		return
	data.points -= 1
	data.stats[key] += 1
	data.save()
	_tab.call_deferred(1)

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
	bars.append([r, _text(self, text, 14, y, 138, 16)])

func refresh() -> void:
	bars[0][0].size.x = 138.0 * data.hp / data.max_hp()
	bars[0][1].text = "HP %d/%d" % [data.hp, data.max_hp()]
	var percent := minf(100.0 * data.exp / data.exp_needed(), 99.9)
	bars[2][0].size.x = 138.0 * percent / 100
	bars[2][1].text = "Lv %d  EXP %s%%" % [data.level, ("%.1f" % percent).replace(".", ",")]
