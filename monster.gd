extends Node2D

const MAX_HP := 10000
const DAMAGE := 10

var hp := MAX_HP
var wait := 0.0
var cooldown := 0.0
var active := false # true while the player is on this map
var home := Vector2.ZERO
var prey: Node2D
var aggressive := false
signal bite

func alive() -> bool:
	return active and hp > 0

func hit(damage: int) -> void:
	hp = max(hp - damage, 0)
	if hp == 0:
		wait = 3.0
	queue_redraw()

func _process(delta: float) -> void:
	if hp == 0:
		wait -= delta
		if wait <= 0:
			hp = MAX_HP
			position = home
			queue_redraw()
	visible = alive()
	if not visible:
		return
	cooldown -= delta
	var dist := position.distance_to(prey.position)
	if aggressive and dist < 130 or hp < MAX_HP and dist < 260:
		if dist > 36:
			position = position.move_toward(prey.position, 60 * delta)
		elif cooldown <= 0:
			cooldown = 2.0
			bite.emit()
	else:
		position = position.move_toward(home, 60 * delta)

func _draw() -> void:
	draw_circle(Vector2.ZERO, 18, Color("7ad15a"))
	draw_circle(Vector2(-6, -4), 3, Color.BLACK)
	draw_circle(Vector2(6, -4), 3, Color.BLACK)
	draw_rect(Rect2(-22, -32, 44, 8), Color("2b2420"))
	draw_rect(Rect2(-22, -32, 44.0 * hp / MAX_HP, 8), Color("b83a36"))
	draw_string(ThemeDB.fallback_font, Vector2(-40, -36), "%d/%d" % [hp, MAX_HP], HORIZONTAL_ALIGNMENT_CENTER, 80, 10)
