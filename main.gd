extends Node2D

const INK := Color("4a3326")
const NPCS := {"Shop": Vector2(400, 140), "Quest": Vector2(240, 140), "Smith": Vector2(400, 250), "Healer": Vector2(240, 250)}
const NAMES := {"village": "Fox Village", "slime": "Slime Field", "wolf": "Wolf Forest"}
# Portals per map: position -> [destination, arrival point]
const PORTALS := {
	"village": {Vector2(-80, 180): ["slime", Vector2(440, 180)], Vector2(720, 180): ["wolf", Vector2(210, 180)]},
	"slime": {Vector2(510, 180): ["village", Vector2(-20, 180)]},
	"wolf": {Vector2(140, 180): ["village", Vector2(660, 180)]},
}
# Level penalty by level gap 0..5 (index 6 = six or more)
const HIGH := {"dealt": [1, .95, .9, .8, .65, .5, .1], "taken": [1, 1.05, 1.1, 1.2, 1.35, 1.5, 2], "exp": [1, 1.05, 1.1, 1, .75, .5, .1], "drop": [1, 1.05, 1.1, 1, .75, .5, .1]}
const LOW := {"dealt": [1, 1.05, 1.1, 1.15, 1.2, 1.25, 1.5], "taken": [1, .95, .9, .85, .8, .75, .5], "exp": [1, .95, .85, .7, .5, .25, 0], "drop": [1, .95, .85, .7, .5, .25, .1]}

var map := "village"
var chosen: Node2D
var near := ""
var player: Node2D
var hud: CanvasLayer
var monsters := []
var data = preload("res://data.gd").new()
var auto_on := false # auto is running (starts with one hit)
var anchor := Vector2.ZERO
var skill_wait := {"phys": 0.0, "magic": 0.0}
var potion_wait := {"HP Potion": 0.0, "MP Potion": 0.0}

func _ready() -> void:
	data.load_game()
	hud = preload("res://hud.gd").new()
	hud.data = data
	add_child(hud)
	player = preload("res://player.gd").new()
	player.stick = hud.stick
	player.data = data
	player.position = Vector2(320, 180)
	player.bounds = Rect2(-100, -55, 840, 470)
	for kind in ["slime", "wolf"]:
		var pack := []
		for offset in [Vector2(0, 0), Vector2(-70, -70), Vector2(-80, 70), Vector2(20, -100), Vector2(10, 100)]:
			var m := preload("res://monster.gd").new()
			m.kind = kind
			m.home = (Vector2(230, 180) if kind == "slime" else Vector2(470, 180)) + offset
			m.prey = player
			m.pack = pack
			m.aggressive = pack.is_empty()
			m.bite.connect(_bitten)
			m.spawn()
			m.hide()
			add_child(m)
			pack.append(m)
			monsters.append(m)
	player.reach = 150.0 if data.job == "Mage" else 70.0
	add_child(player)
	hud.talk.pressed.connect(_talk)
	hud.tgt.pressed.connect(_next_target)
	hud.ab.pressed.connect(_swap_bank)
	hud.atk.pressed.connect(_attack)
	for i in 6:
		hud.skill_buttons[i].pressed.connect(_skill.bind(i))
	for i in 2:
		hud.potion_buttons[i].pressed.connect(func(): _drink(data.potion_slots[i]))
	hud.refresh()

func _float(at: Vector2, text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.z_index = 10
	l.position = at + Vector2(-14, -48)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 13)
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 28, 0.7)
	t.tween_callback(l.queue_free)

func _penalty(m: Node2D, what: String) -> float:
	var gap: int = m.level - data.level
	return (HIGH if gap > 0 else LOW)[what][mini(absi(gap), 6)]

func _talk() -> void:
	if near == "Healer":
		data.hp = data.max_hp()
		data.mp = data.max_mp()
		hud.log_box.text = "Healed"
		hud.refresh()
	else:
		hud.talk_to(near)

func _next_target() -> void:
	var list := monsters.filter(func(m): return m.alive() and player.position.distance_to(m.position) < 320)
	list.sort_custom(func(a, b): return player.position.distance_to(a.position) < player.position.distance_to(b.position))
	if list.is_empty():
		hud.log_box.text = "No target"
		return
	chosen = list[(list.find(chosen) + 1) % list.size()]
	hud.log_box.text = "Target: %s Lv%d" % [chosen.kind, chosen.level]
	queue_redraw()

func _swap_bank() -> void:
	var other: Array = data.slots_b
	data.slots_b = data.skill_slots
	data.skill_slots = other
	data.bank = "B" if data.bank == "A" else "A"
	hud.log_box.text = "Skill set " + data.bank
	data.save()
	hud.refresh()

func _pick():
	if chosen != null and chosen.alive() and player.position.distance_to(chosen.position) <= player.reach:
		return chosen
	return player.nearest(monsters)

func _attack() -> void:
	if player.cooldown > 0:
		return
	var m = player.attack([chosen] if chosen != null and _pick() == chosen else monsters)
	hud.cool(hud.atk, 0.5)
	if m != null:
		_strike(m, "")

func _skill(index: int) -> bool:
	var kind: String = data.skill_slots[index]
	if kind == "" or data.skill_lv[kind] == 0 or skill_wait[kind] > 0:
		return false
	var m = _pick()
	if m == null or data.mp < 10:
		hud.log_box.text = "No target" if m == null else "Not enough MP"
		return false
	skill_wait[kind] = 1.0
	for i in 6:
		if data.skill_slots[i] == kind:
			hud.cool(hud.skill_buttons[i], 1.0)
	data.mp -= 10
	player.swing(m)
	_float(player.position + Vector2(0, -16), data.SKILLS[kind], Color("7ec8ff"))
	_strike(m, kind)
	return true

func _strike(m: Node2D, kind: String) -> void:
	if hud.auto_enabled and not auto_on:
		auto_on = true
		anchor = player.position
	var damage: int = data.damage_to(m, kind, _penalty(m, "dealt"))
	m.hit(damage)
	_float(m.position, str(damage), Color.WHITE)
	var base: int = 1
	if m.hp == 0:
		base += m.bonus_exp
		_loot(m)
	var rate := _penalty(m, "exp")
	var gain := 0 if rate == 0 else maxi(1, roundi(base * rate))
	_float(player.position, "+%d EXP" % gain, Color("ffe27a"))
	if data.gain_exp(gain):
		hud.log_box.text = "Level up! Now level %d" % data.level
	if m.hp == 0:
		data.event(m.kind)
		if m.leader:
			data.event("leader")
		data.save()
	hud.refresh()

func _loot(m: Node2D) -> void:
	var got := []
	var main_drop := "Slime Gel" if m.kind == "slime" else "Wolf Fang"
	for drop in [[main_drop, "material", 1.0], ["HP Potion", "potion", 0.2], ["MP Potion", "potion", 0.15]]:
		var count := 0
		for i in (3 if m.leader else 1):
			if randf() < drop[2] * _penalty(m, "drop"):
				count += 1
		if count > 0 and data.add_item(drop[0], drop[1], count):
			got.append("%s x%d" % [drop[0].replace(" Potion", ""), count])
	if randf() < (0.15 if m.leader else 0.03) * _penalty(m, "drop"):
		var piece: String = data.PIECES.keys().pick_random()
		if data.add_item(piece, "equipment"):
			got.append(piece)
	if not got.is_empty():
		hud.log_box.text = ", ".join(got)

func _bitten(m: Node2D) -> void:
	var damage: int = data.damage_taken(m.damage, _penalty(m, "taken"))
	data.hp -= damage
	_float(player.position, "-%d" % damage, Color("ff6b63"))
	if data.hp <= 0:
		data.hp = data.max_hp()
		data.mp = data.max_mp()
		_travel("village", Vector2(320, 180))
		hud.log_box.text = "You fell. Back in the village"
	hud.refresh()

func _drink(name: String) -> void:
	var is_hp := name == "HP Potion"
	if name == "" or potion_wait[name] > 0 or (data.hp >= data.max_hp() if is_hp else data.mp >= data.max_mp()):
		return
	if not data.use_item(name):
		hud.log_box.text = "No %s left" % name
		return
	potion_wait[name] = 2.0
	for i in 2:
		if data.potion_slots[i] == name:
			hud.cool(hud.potion_buttons[i], 2.0)
	if is_hp:
		data.hp = mini(data.hp + 30, data.max_hp())
	else:
		data.mp = mini(data.mp + 30, data.max_mp())
	_float(player.position, "+30 " + name.left(2), Color("7dff8a"))
	data.save()
	hud.refresh()

func _auto() -> void:
	# Moving by hand stops auto until you hit a monster again.
	var manual: bool = hud.stick.dir != Vector2.ZERO or player.tapped or Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") != Vector2.ZERO
	if manual:
		if not player.tapped:
			player.target = Vector2.INF
		player.tapped = false
		player.auto_moving = false
		auto_on = false
		return
	if not hud.auto_enabled:
		auto_on = false
	if auto_on and data.hp * 100 < data.potion_at * data.max_hp():
		_drink("HP Potion")
	if auto_on and data.mp * 100 < data.mp_at * data.max_mp():
		_drink("MP Potion")
	var best = null
	if auto_on and map != "village" and hud.stick.dir == Vector2.ZERO:
		for m in monsters:
			if m.alive() and m.position.distance_to(anchor) < 400 and best != chosen:
				if m == chosen or best == null or player.position.distance_to(m.position) < player.position.distance_to(best.position):
					best = m
	var walking: bool = best != null and player.position.distance_to(best.position) > player.reach - 20
	if walking:
		player.target = best.position
	elif player.auto_moving:
		player.target = Vector2.INF
	player.auto_moving = walking
	if best != null and not walking:
		for i in 6:
			if data.mp >= 10 and _skill(i):
				return
		_attack()

func _process(delta: float) -> void:
	for waits in [skill_wait, potion_wait]:
		for k in waits:
			waits[k] -= delta
	_auto()
	near = ""
	for n in NPCS:
		if map == "village" and player.position.distance_to(NPCS[n]) < 50:
			near = n
	hud.talk.visible = near != "" and hud.win == null
	hud.talk.text = "Talk: " + near
	hud.quest_button.text = data.quest_text()
	queue_redraw()
	for portal in PORTALS[map]:
		if player.position.distance_to(portal) < 24:
			_travel(PORTALS[map][portal][0], PORTALS[map][portal][1])
			break

func _travel(to: String, arrive: Vector2) -> void:
	map = to
	auto_on = false
	chosen = null
	if to == "slime":
		data.event("enter")
	for m in monsters:
		m.active = m.kind == map
		m.visible = m.alive()
		m.position = m.home
	player.position = arrive
	player.target = Vector2.INF
	player.auto_moving = false
	hud.place.text = NAMES[map]
	hud.log_box.text = "Entered " + NAMES[map]
	data.save()
	queue_redraw()

func _draw() -> void:
	if map == "village":
		_draw_village()
		for n in NPCS:
			var at: Vector2 = NPCS[n]
			var color := Color({"Shop": "9c763a", "Quest": "3d7a52", "Smith": "6b6b75", "Healer": "d9d9e8"}[n])
			draw_circle(at, 12, Color("f2c9a0"))
			draw_rect(Rect2(at + Vector2(-11, 10), Vector2(22, 22)), color)
			draw_string(ThemeDB.fallback_font, at + Vector2(-30, -18), n, HORIZONTAL_ALIGNMENT_CENTER, 60, 11)
	else:
		_draw_field()
		if map == "wolf":
			draw_rect(Rect2(-600, -300, 1840, 960), Color(0, 0, 0.15, 0.3))
	if chosen != null and chosen.alive() and chosen.active:
		draw_arc(chosen.position, 32, 0, TAU, 32, Color("ff3b30"), 3)
	for portal in PORTALS[map]:
		draw_circle(portal, 24, Color("8a5a9e"))
		draw_circle(portal, 14, Color("c9a0e0"))
		draw_string(ThemeDB.fallback_font, portal + Vector2(-45, -30), NAMES[PORTALS[map][portal][0]], HORIZONTAL_ALIGNMENT_CENTER, 90, 11)

func _draw_field() -> void:
	draw_rect(Rect2(-600, -300, 1840, 960), Color("6f9e55"))
	draw_rect(Rect2(230, 160, 1010, 40), Color("b89a68"))
	draw_circle(Vector2(250, 180), 90, Color("b89a68"))
	for t in [Vector2(-40,0), Vector2(60,60), Vector2(130,-20), Vector2(40,320), Vector2(180,380), Vector2(420,40), Vector2(520,320), Vector2(600,60), Vector2(380,330), Vector2(-60,230)]:
		draw_circle(t, 26, Color("3d6b3a"))
		draw_arc(t, 26, 0, TAU, 24, INK, 2)
	for r in [Vector2(120,270), Vector2(450,110), Vector2(330,40)]:
		draw_circle(r, 14, Color("8d8a82"))

func _draw_village() -> void:
	draw_rect(Rect2(-600, -300, 1840, 960), Color("8fbf6a"))
	var road := Color("d9b77e")
	draw_rect(Rect2(300, -300, 40, 960), road)
	draw_rect(Rect2(-600, 160, 1840, 40), road)
	for p in [Vector2(140, 40), Vector2(140, 230), Vector2(420, 40), Vector2(-70, 40), Vector2(630, 250)]:
		_house(p, Color("b94a32") if p.x == 420 or p.x == -70 else Color("d5662f"))
	draw_set_transform(Vector2(480, 280), 0, Vector2(1, 0.63))
	draw_circle(Vector2.ZERO, 60, Color("6fb4d6"))
	draw_arc(Vector2.ZERO, 60, 0, TAU, 40, INK, 2)
	draw_set_transform(Vector2.ZERO)
	for t in [Vector2(40,40), Vector2(80,100), Vector2(260,20), Vector2(600,40), Vector2(560,120), Vector2(40,320), Vector2(600,320), Vector2(380,340), Vector2(-60,-20), Vector2(160,-30), Vector2(460,-20), Vector2(710,30), Vector2(-70,280), Vector2(90,390), Vector2(540,395)]:
		draw_circle(t, 21, Color("4f8a4b"))
		draw_arc(t, 21, 0, TAU, 24, INK, 2)

func _house(p: Vector2, roof: Color) -> void:
	var wall := Rect2(p + Vector2(0, 35), Vector2(80, 55))
	draw_rect(wall, Color("f0dcb4"))
	draw_rect(wall, INK, false, 2)
	var tri := PackedVector2Array([p + Vector2(-8, 40), p + Vector2(40, 0), p + Vector2(88, 40)])
	draw_colored_polygon(tri, roof)
	tri.append(tri[0])
	draw_polyline(tri, INK, 2)
	draw_rect(Rect2(p + Vector2(30, 56), Vector2(20, 34)), Color("7a4b2b"))
