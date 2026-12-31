extends Node2D

# level, hp, hit, last-hit exp, defense, magic defense
const KINDS := {
	"slime": [[1, 10000, 10, 5, 20, 10], [5, 30000, 20, 15, 20, 10]],
	"wolf": [[7, 30000, 25, 20, 60, 30], [11, 90000, 50, 60, 60, 30]],
}
var kind := "slime"
var leader := false
var level := 1
var max_hp := 1
var hp := 1
var damage := 0
var bonus_exp := 0
var defense := 0
var magic_defense := 0
var wait := 0.0
var cooldown := 0.0
var active := false # true while the player is on this map
var aggressive := false
var home := Vector2.ZERO
var prey: Node2D
var pack: Array
signal bite(monster)

func spawn() -> void:
	leader = randf() < 0.05 and not pack.any(func(m): return m != self and m.leader and m.hp > 0)
	var s: Array = KINDS[kind][1 if leader else 0]
	level = s[0]
	max_hp = s[1]
	hp = max_hp
	damage = s[2]
	bonus_exp = s[3]
	defense = s[4]
	magic_defense = s[5]
	position = home
	queue_redraw()

func alive() -> bool:
	return active and hp > 0

func hit(amount: int) -> void:
	hp = max(hp - amount, 0)
	if hp == 0:
		wait = 3.0
	queue_redraw()

func _process(delta: float) -> void:
	if hp == 0:
		wait -= delta
		if wait <= 0:
			spawn()
	visible = alive()
	if not visible:
		return
	cooldown -= delta
	var dist := position.distance_to(prey.position)
	if aggressive and dist < 130 or hp < max_hp and dist < 260:
		if dist > 36:
			position = position.move_toward(prey.position, 60 * delta)
		elif cooldown <= 0:
			cooldown = 2.0
			bite.emit(self)
	else:
		position = position.move_toward(home, 60 * delta)

func _draw() -> void:
	var r := 26.0 if leader else 18.0
	var color := Color("7ad15a") if kind == "slime" else Color("8b8b95")
	if kind == "wolf":
		for x in [-1, 1]:
			draw_colored_polygon(PackedVector2Array([Vector2(x * r, -4), Vector2(x * r * 0.8, -r - 8), Vector2(x * 4, -r + 3)]), color)
	draw_circle(Vector2.ZERO, r, color)
	draw_circle(Vector2(-6, -4), 3, Color.BLACK)
	draw_circle(Vector2(6, -4), 3, Color.BLACK)
	if leader:
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -r), Vector2(-12, -r - 14), Vector2(-5, -r - 7), Vector2(0, -r - 16), Vector2(5, -r - 7), Vector2(12, -r - 14), Vector2(12, -r)]), Color("ffd23f"))
	var top := -r - (32.0 if leader else 14.0)
	draw_rect(Rect2(-22, top, 44, 7), Color("2b2420"))
	draw_rect(Rect2(-22, top, 44.0 * hp / max_hp, 7), Color("b83a36"))
	draw_string(ThemeDB.fallback_font, Vector2(-50, top - 3), "Lv%d %d/%d" % [level, hp, max_hp], HORIZONTAL_ALIGNMENT_CENTER, 100, 10)
