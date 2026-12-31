extends Node2D

const INK := Color("4a3326")

func _ready() -> void:
	var player := preload("res://player.gd").new()
	player.position = Vector2(320, 180)
	player.bounds = Rect2(-100, -55, 840, 470)
	var hud := preload("res://hud.gd").new()
	add_child(hud)
	player.stick = hud.stick
	add_child(player)

func _draw() -> void:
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
