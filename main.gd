extends Node2D

const INK := Color("4a3326")

const VILLAGE_PORTAL := Vector2(-80, 180)
const FIELD_PORTAL := Vector2(720, 180)

var in_field := false
var player: Node2D
var hud: CanvasLayer
var slime: Node2D

func _ready() -> void:
	hud = preload("res://hud.gd").new()
	add_child(hud)
	slime = preload("res://monster.gd").new()
	slime.position = Vector2(250, 180)
	slime.hide()
	add_child(slime)
	player = preload("res://player.gd").new()
	player.stick = hud.stick
	player.position = Vector2(320, 180)
	player.bounds = Rect2(-100, -55, 840, 470)
	add_child(player)
	hud.atk.pressed.connect(_attack)

func _attack() -> void:
	if player.attack(slime):
		hud.log_box.text = "Slime HP %d/%d" % [slime.hp, slime.MAX_HP] if slime.hp > 0 else "Slime defeated!"

func _process(_delta: float) -> void:
	var portal := FIELD_PORTAL if in_field else VILLAGE_PORTAL
	if player.position.distance_to(portal) < 24:
		_travel()

func _travel() -> void:
	in_field = not in_field
	slime.active = in_field
	# Arrive a little away from the return portal so you do not bounce back.
	player.position = Vector2(660 if in_field else -20, 180)
	player.target = Vector2.INF
	hud.place.text = "Slime Field" if in_field else "Fox Village"
	hud.log_box.text = "Entered " + hud.place.text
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
	draw_rect(Rect2(250, 160, 990, 40), Color("b89a68"))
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
