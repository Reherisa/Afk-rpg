extends Node2D

const MAX_HP := 10
const RESPAWN := 3.0

var hp := MAX_HP
var wait := 0.0
var active := false # true while the player is on this map

func alive() -> bool:
	return active and hp > 0

func hit(damage: int) -> void:
	hp = max(hp - damage, 0)
	if hp == 0:
		wait = RESPAWN
	queue_redraw()

func _process(delta: float) -> void:
	if hp == 0:
		wait -= delta
		if wait <= 0:
			hp = MAX_HP
			queue_redraw()
	visible = alive()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 18, Color("7ad15a"))
	draw_circle(Vector2(-6, -4), 3, Color.BLACK)
	draw_circle(Vector2(6, -4), 3, Color.BLACK)
	draw_rect(Rect2(-22, -32, 44, 8), Color("2b2420"))
	draw_rect(Rect2(-22, -32, 44.0 * hp / MAX_HP, 8), Color("b83a36"))
	draw_string(ThemeDB.fallback_font, Vector2(-22, -36), "%d/%d" % [hp, MAX_HP], HORIZONTAL_ALIGNMENT_CENTER, 44, 10)
