extends CanvasLayer

const VERSION := "0.0.9"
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
var talk: Button
var tgt: Button
var ab: Button
var quest_button: Button
var amount := 1
var skill_buttons: Array[Button] = []
var potion_buttons: Array[Button] = []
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
	talk = _hud(270, 44, 100, 30, "Talk", 0.5, 0, GREEN)
	talk.hide()
	# Minimap
	_hud(542, 8, 90, 68, "", 1, 0).pressed.connect(_popup.bind("Map"))
	for r in [Rect2(548, 40, 78, 4), Rect2(585, 14, 4, 56), Rect2(584, 39, 6, 6)]:
		var line := ColorRect.new()
		line.color = Color("d9b77e")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_add(self, line, 0, 0, r.size.x, r.size.y)
		_anchor(line, r.position.x, r.position.y, 1, 0)
	place = _hud(542, 81, 90, 24, "Fox Village", 1, 0)
	quest_button = _hud(542, 110, 90, 34, "Quest", 1, 0)
	quest_button.pressed.connect(_popup.bind("Quests"))
	stick = preload("res://joystick.gd").new()
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(self, stick, 0, 0, 110, 110)
	_anchor(stick, 25, 225, 0, 1)
	# Bottom right
	for i in 6:
		skill_buttons.append(_hud(424 + i % 3 * 44, 268 + (i / 3) * 44, 40, 40, str(i + 1), 1, 1))
	for i in 2:
		potion_buttons.append(_hud(334 + i * 44, 312, 40, 40, "P%d" % (i + 1), 1, 1, GREEN))
	atk = _hud(562, 282, 70, 70, "ATK", 1, 1, RED, 35)
	atk.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	ab = _hud(576, 230, 44, 44, "A⇄B", 1, 1, BLUE, 22)
	tgt = _hud(576, 180, 44, 44, "TGT", 1, 1, Color("8a5a9e"), 22)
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
		_text(body, data.quest_text() + "\n\nTalk to the Quest NPC to claim.", 10, 60, 280, 100)
	else:
		_btn(body, 80, 90, 140, 36, "Go to title").pressed.connect(func():
			data.save()
			get_tree().reload_current_scene())

func _slider(parent: Control, kind: String, y: float) -> void:
	var label := _text(parent, "Drink %s potion below 50%%" % kind, 40, y, 220, 16)
	var s := HSlider.new()
	s.min_value = 10
	s.max_value = 90
	s.value = data.potion_at if kind == "HP" else data.mp_at
	if kind == "MP":
		label.text = "Drink MP potion below %d%%" % data.mp_at
		s.value_changed.connect(func(v):
			data.mp_at = int(v)
			data.save())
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
	_text(win, "Gold %d" % data.gold, 240, 4, 70, 24)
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
		_skills()
	else:
		var info := _text(page, data.job, 0, 160, 304, 20)
		for i in 6:
			_btn(page, 39 + i % 3 * 76, (i / 3) * 28, 74, 26, CLASSES[i]).pressed.connect(func(): info.text = CLASSES[i] + " preview")
		_btn(page, 112, 68, 80, 30, "Basic Attack", RED)
		_btn(page, 59, 118, 90, 36, "%s\nLv %d" % [data.SKILLS.magic, data.skill_lv.magic], GOLD)
		_btn(page, 155, 118, 90, 36, "%s\nLv %d" % [data.SKILLS.phys, data.skill_lv.phys], GOLD)

func _equipment() -> void:
	var slots: Array = data.SLOTS
	for i in slots.size():
		var worn: String = data.weapon if i == 0 else data.gear.get(slots[i], "")
		var label: String = slots[i] if worn == "" else worn.replace("Wooden ", "W. ").replace("Necklace", "Neck").replace("Helmet", "Helm")
		var b := _btn(page, 0 if i < 5 else 140, (i % 5) * 22, 44, 21, label, DARK if worn == "" else GOLD)
		b.add_theme_font_size_override("font_size", 8)
		b.pressed.connect(func():
			if worn == "":
				log_box.text = "Empty slot"
			else:
				_popup_item(worn))
	_btn(page, 48, 0, 88, 118, "")
	var art := AtlasTexture.new()
	art.atlas = load("res://Sprites/%s.png" % data.sheet())
	art.region = Rect2(0, 192, 48, 64)
	var preview := TextureRect.new()
	preview.texture = art
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(page, preview, 48, 4, 88, 110)
	var s := {}
	for k in data.stats:
		s[k] = data.stat(k)
	var left := _text(page, "Phys %.1f\nMagic %.1f\nDef %d  MDef %d\nBase %.1f" % [data.physical(), data.magic(), data.defense(), data.magic_defense(), data.base_damage()], 0, 122, 104, 60)
	var right := _text(page, "STR %d  INT %d\nVIT %d  DEX %d\nAGI %d" % [s.STR, s.INT, s.VIT, s.DEX, s.AGI], 108, 122, 76, 60)
	for l in [left, right]:
		l.add_theme_font_size_override("font_size", 8)
		l.add_theme_constant_override("line_spacing", -1)
	var info := _btn(page, 188, 0, 116, 182, "Information\n\nPhys. Damage: %.1f%%\nMagic Damage: %.1f%%\nPhys. Resist: 0%%\nMagic Resist: 0%%\nCritical Rate: 0%%\nDodge: 0%%\nReflection: 0%%\nPiercing: 0%%" % [data.phys_bonus() * 100, data.magic_bonus() * 100])
	info.add_theme_font_size_override("font_size", 8)

func _skills() -> void:
	var row := 0
	for kind in ["phys", "magic"]:
		var y := row * 92
		var lv: int = data.skill_lv[kind]
		var detail := "locked" if lv == 0 else "+%d, +%d%%, hits %d" % [data.skill_flat(kind), data.skill_pct(kind), data.skill_damage(kind)]
		_text(page, "%s  Lv %d/10\n%s\n%s hit, 10 MP, 1s cooldown" % [data.SKILLS[kind], lv, detail, "Physical" if kind == "phys" else "Magic"], 0, y - 2, 240, 42)
		if data.skill_points() > 0 and lv < 10:
			_btn(page, 250, y + 4, 44, 28, "+1", GREEN).pressed.connect(func():
				data.skill_lv[kind] += 1
				_changed(3))
		if lv > 0:
			for i in 6:
				_btn(page, 14 + i * 47, y + 40, 42, 32, "Slot %d" % (i + 1), GOLD if data.skill_slots[i] == kind else DARK).pressed.connect(func():
					data.skill_slots[i] = kind
					_changed(3))
		row += 1
	_text(page, "Skill points: %d" % data.skill_points(), 0, 168, 304, 14)

func _changed(tab: int) -> void:
	data.save()
	refresh()
	_tab.call_deferred(tab)

func _popup_item(name: String) -> void:
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", _style(Color("3a302a"), 6))
	_add(page, box, 52, 8, 200, 166)
	var type: String = data.PIECES[name][0] if data.PIECES.has(name) else "Sword"
	_text(box, "%s\n%s - Level %d\n\n%s" % [name, type, data.req_level(name), data.describe(name)], 8, 8, 184, 110)
	_btn(box, 170, 4, 26, 22, "X", RED).pressed.connect(func(): _tab.call_deferred(0))
	if name != data.basic_weapon():
		_btn(box, 50, 128, 100, 30, "Unequip", GREEN).pressed.connect(func():
			data.unequip(name)
			_changed(0))

func _attributes() -> void:
	var names := ["STR", "INT", "VIT", "DEX", "AGI"]
	for i in names.size():
		var key: String = names[i]
		_btn(page, 40, i * 30, 90, 28, "%s  %d" % [key, data.stats[key]])
		if data.points > 0:
			_btn(page, 134, i * 30, 28, 28, "+", GREEN).pressed.connect(_spend.bind(key))
	_text(page, "Free points: %d\nSkill points: %d" % [data.points, data.skill_points()], 170, 40, 130, 60)

func _bag() -> void:
	var info := _text(page, "Tap an item", 188, 0, 116, 60)
	var actions := Control.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(page, actions, 188, 64, 116, 110)
	for i in 49:
		var slot := _btn(page, i % 7 * 26, (i / 7) * 26, 24, 24, "")
		if i < data.items.size():
			var it: Dictionary = data.items[i]
			var short: String = {"HP Potion": "HP", "MP Potion": "MP", "Sword A": "SwA", "Sword B": "SwB", "Wooden Sword": "WS", "Slime Gel": "Gel", "Wolf Fang": "Fang", "Armor A": "ArA", "Armor B": "ArB"}.get(it.name, it.name.left(2) + it.name.right(1))
			slot.text = short
			slot.add_theme_font_size_override("font_size", 7)
			slot.pressed.connect(_select.bind(it, info, actions))

func _select(it: Dictionary, info: Label, actions: Control) -> void:
	var about: String = {"HP Potion": "Restores 30 HP\n2s cooldown", "MP Potion": "Restores 30 MP\n2s cooldown", "Slime Gel": "Sell for 2 gold", "Wolf Fang": "Sell for 6 gold"}.get(it.name, "")
	if it.type == "equipment":
		about = data.describe(it.name)
	info.text = "%s (%d/%d)\n%s\n%s" % [it.name, it.count, data.STACK[it.type], it.type, about]
	for c in actions.get_children():
		c.hide()
		c.queue_free()
	if it.type == "potion":
		for i in 2:
			_btn(actions, 8, i * 34, 100, 30, "Put in P%d" % (i + 1), GREEN).pressed.connect(func():
				data.potion_slots[i] = it.name
				_changed(2))
	elif it.type == "equipment":
		var need: int = data.req_level(it.name)
		_btn(actions, 8, 0, 100, 30, "Equip (Lv %d)" % need, GREEN).pressed.connect(func():
			if data.equip(it.name):
				_changed(0)
			else:
				log_box.text = "Needs level %d" % need)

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

func cool(button: Button, seconds: float) -> void:
	var c = button.get_node_or_null("Cool")
	if c == null:
		c = preload("res://cooldown.gd").new()
		c.name = "Cool"
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(c)
		c.size = button.size
	c.left = seconds
	c.total = seconds

func _shop() -> void:
	_window("Shop")
	_text(win, "Gold %d" % data.gold, 100, 4, 100, 24)
	var i := 0
	for n in [1, 10, 100, 1000]:
		_btn(win, 8 + i * 90, 32, 84, 24, "All" if n == 1000 else "x%d" % n, GOLD if amount == n else DARK).pressed.connect(func():
			amount = n
			_shop.call_deferred())
		i += 1
	var rows := [["Buy HP Potion", "HP Potion", -5], ["Buy MP Potion", "MP Potion", -5], ["Sell Slime Gel", "Slime Gel", 2], ["Sell Wolf Fang", "Wolf Fang", 6], ["Sell Sword A", "Sword A", 50], ["Sell Sword B", "Sword B", 50], ["Sell " + data.basic_weapon(), data.basic_weapon(), 50]]
	if data.job == "Mage":
		for r in [4, 5]:
			rows[r] = ["Sell Staff " + "AB"[r - 4], "Staff " + "AB"[r - 4], 50]
	for r in rows.size():
		var row: Array = rows[r]
		var b := _btn(win, 8 + (r % 2) * 180, 62 + (r / 2) * 38, 174, 34, "%s (%dg)\nHave %d" % [row[0], absi(row[2]), data.count_of(row[1])])
		b.pressed.connect(func():
			if row[2] == 50 and not b.text.begins_with("Sure"):
				b.text = "Sure? Tap again"
			else:
				_trade(row[1], row[2]))

func _trade(item: String, price: int) -> void:
	if price < 0:
		var n := mini(amount, mini(data.gold / -price, 1000 - data.count_of(item)))
		if n > 0 and data.add_item(item, "potion", n):
			data.gold += n * price
	else:
		for k in mini(amount, data.count_of(item)):
			data.use_item(item)
			data.gold += price
	data.save()
	refresh()
	_shop.call_deferred()

func refresh() -> void:
	for i in 6:
		var kind: String = data.skill_slots[i]
		skill_buttons[i].text = str(i + 1) if kind == "" else data.SKILLS[kind].replace(" ", "\n")
	for i in 2:
		var item: String = data.potion_slots[i]
		potion_buttons[i].text = "P%d" % (i + 1) if item == "" else "%s\n%d" % [item.left(2), data.count_of(item)]
	bars[1][0].size.x = 138.0 * data.mp / data.max_mp()
	bars[1][1].text = "MP %d/%d" % [data.mp, data.max_mp()]
	bars[0][0].size.x = 138.0 * data.hp / data.max_hp()
	bars[0][1].text = "HP %d/%d" % [data.hp, data.max_hp()]
	var percent := minf(100.0 * data.exp / data.exp_needed(), 99.9)
	bars[2][0].size.x = 138.0 * percent / 100
	bars[2][1].text = "Lv %d  EXP %s%%" % [data.level, ("%.1f" % percent).replace(".", ",")]

func talk_to(who: String) -> void:
	if who == "Shop":
		_shop()
	elif who == "Quest":
		_window("Quest Giver")
		_text(win, data.quest_text(), 40, 60, 290, 50)
		if data.quest < data.QUESTS.size():
			var q: Array = data.QUESTS[data.quest]
			_text(win, "Reward: %d gold, %d EXP" % [q[3], q[4]], 40, 115, 290, 20)
			_btn(win, 125, 150, 120, 36, "Claim", GREEN).pressed.connect(func():
				log_box.text = "Reward claimed" if data.claim() else "Not finished yet"
				data.save()
				refresh()
				talk_to.call_deferred("Quest"))
	elif who == "Smith":
		_smith()

func _smith() -> void:
	_window("Blacksmith")
	_text(win, "Gold %d  Gel %d  Fang %d" % [data.gold, data.count_of("Slime Gel"), data.count_of("Wolf Fang")], 90, 4, 230, 24)
	var worn: Array = [data.weapon] + data.gear.values()
	for i in worn.size():
		var name: String = worn[i]
		var lv: int = data.upgrades.get(name, 0)
		var c: Array = data.upgrade_cost(name)
		var price: String = "MAX" if lv >= data.MAX_UP else "%dg, %d %s" % [c[0], c[2], c[1].get_slice(" ", 1)]
		_btn(win, 8 + (i % 2) * 180, 32 + (i / 2) * 37, 174, 34, "%s +%d\n%s" % [name, lv, price]).pressed.connect(func():
			log_box.text = "Upgraded " + name if data.upgrade(name) else "Not enough materials"
			data.save()
			refresh()
			_smith.call_deferred())
