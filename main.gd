extends Node2D

const INK := Color("4a3326")

const VILLAGE_PORTAL := Vector2(-80, 180)
const FIELD_PORTAL := Vector2(510, 180)

var in_field := false
var player: Node2D
var hud: CanvasLayer

var slimes := []
var data = preload("res://data.gd").new()
var auto_on := false # auto is running (starts with one hit)
var anchor := Vector2.ZERO
var skill_wait := {"phys": 0.0, "magic": 0.0}

func _ready() -> void:
	data.load_game()
	hud = preload("res://hud.gd").new()
	hud.data = data
	add_child(hud)
	player = preload("res://player.gd").new()
	player.stick = hud.stick
	player.position = Vector2(320, 180)
	player.bounds = Rect2(-100, -55, 840, 470)
	for offset in [Vector2(0, 0), Vector2(-70, -60), Vector2(-80, 60), Vector2(10, -85), Vector2(0, 85)]:
		var slime := preload("res://monster.gd").new()
		slime.home = Vector2(230, 180) + offset
		slime.position = slime.home
		slime.prey = player
		slime.aggressive = slimes.is_empty()
		slime.bite.connect(_bitten)
		slime.hide()
		add_child(slime)
		slimes.append(slime)
	add_child(player)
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

func _attack() -> void:
	var slime = player.attack(slimes)
	if slime != null:
		_strike(slime, data.damage())

func _skill(index: int) -> void:
	var kind: String = data.skill_slots[index]
	if kind == "" or data.skill_lv[kind] == 0 or skill_wait[kind] > 0:
		return
	var slime = player.nearest(slimes)
	if slime == null or data.mp < 10:
		hud.log_box.text = "No target" if slime == null else "Not enough MP"
		return
	skill_wait[kind] = 1.0
	data.mp -= 10
	player.swing(slime)
	_float(player.position + Vector2(0, -16), data.SKILLS[kind], Color("7ec8ff"))
	_strike(slime, data.skill_damage(kind))

func _strike(slime: Node2D, damage: int) -> void:
	if hud.auto_enabled and not auto_on:
		auto_on = true
		anchor = player.position
	slime.hit(damage)
	_float(slime.position, str(damage), Color.WHITE)
	var gain := 1
	if slime.hp == 0:
		gain += 5
		if data.add_item("Slime Gel", "material"):
			hud.log_box.text = "Got Slime Gel"
		else:
			hud.log_box.text = "Bag is full"
	_float(player.position, "+%d EXP" % gain, Color("ffe27a"))
	if data.gain_exp(gain):
		hud.log_box.text = "Level up! Now level %d" % data.level
	if gain > 1:
		data.save()
	hud.refresh()

func _bitten() -> void:
	var damage: int = data.damage_taken(10)
	data.hp -= damage
	_float(player.position, "-%d" % damage, Color("ff6b63"))
	if data.hp <= 0:
		data.hp = data.max_hp()
		data.mp = 100
		if in_field:
			_travel()
		hud.log_box.text = "You fell. Back in the village"
	hud.refresh()

func _drink(name: String) -> void:
	var is_hp := name == "HP Potion"
	if name == "" or (data.hp >= data.max_hp() if is_hp else data.mp >= 100):
		return
	if not data.use_item(name):
		hud.log_box.text = "No %s left" % name
		return
	if is_hp:
		data.hp = mini(data.hp + 30, data.max_hp())
	else:
		data.mp = mini(data.mp + 30, 100)
	_float(player.position, "+30 " + name.left(2), Color("7dff8a"))
	data.save()
	hud.refresh()

func _auto() -> void:
	if not hud.auto_enabled:
		auto_on = false
	if auto_on and data.hp * 100 < data.potion_at * data.max_hp():
		_drink("HP Potion")
	if auto_on and data.mp < data.mp_at:
		_drink("MP Potion")
	var best = null
	if auto_on and in_field and hud.stick.dir == Vector2.ZERO:
		for s in slimes:
			if s.alive() and s.position.distance_to(anchor) < 400:
				if best == null or player.position.distance_to(s.position) < player.position.distance_to(best.position):
					best = s
	var walking: bool = best != null and player.position.distance_to(best.position) > 50
	if walking:
		player.target = best.position
	elif player.auto_moving:
		player.target = Vector2.INF
	player.auto_moving = walking
	if best != null and not walking:
		_attack()

func _process(delta: float) -> void:
	for k in skill_wait:
		skill_wait[k] -= delta
	_auto()
	var portal := FIELD_PORTAL if in_field else VILLAGE_PORTAL
	if player.position.distance_to(portal) < 24:
		_travel()

func _travel() -> void:
	in_field = not in_field
	auto_on = false
	for s in slimes:
		s.active = in_field
		s.visible = s.alive()
		s.position = s.home
	# Arrive a little away from the return portal so you do not bounce back.
	player.position = Vector2(440 if in_field else -20, 180)
	player.target = Vector2.INF
	player.auto_moving = false
	hud.place.text = "Slime Field" if in_field else "Fox Village"
	hud.log_box.text = "Entered " + hud.place.text
	data.save()
	queue_redraw()

func _draw() -> void:
	if in_field:
		_draw_field()
	else:
		_draw_village()
	var portal := FIELD_PORTAL if in_field else VILLAGE_PORTAL
	draw_circle(portal, 24, Color("8a5a9e"))
	draw_circle(portal, 14, Color("c9a0e0"))
	draw_string(ThemeDB.fallback_font, portal + Vector2(-30, -30), "Village" if in_field else "Exit", HORIZONTAL_ALIGNMENT_CENTER, 60, 11)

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
