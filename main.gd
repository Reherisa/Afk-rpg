extends Node2D

const TILE := 64
const MAP_SIZE := Vector2i(30, 20)

func _ready() -> void:
	var player := preload("res://player.gd").new()
	player.position = Vector2(MAP_SIZE * TILE) / 2
	player.bounds = Rect2(Vector2.ZERO, Vector2(MAP_SIZE * TILE)).grow(-24)
	add_child(player)

func _draw() -> void:
	for x in MAP_SIZE.x:
		for y in MAP_SIZE.y:
			var shade := Color("3f7d3a") if (x + y) % 2 == 0 else Color("478a41")
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), shade)
