extends RefCounted

const SAVE := "user://save_v4.json"
const STACK := {"material": 1000, "equipment": 1}

var level := 1
var exp := 0
var stats := {"STR": 10, "VIT": 10, "DEX": 10, "INT": 10, "AGI": 10}
var points := 0
var skill_points := 0
var items := [] # {name, type, count}
var potion_at := 50
var hp := 100

# VIT, DEX, INT and AGI numbers are still undecided, so they have no effect yet.
func max_hp() -> int:
	return 100

const WEAPON := "Wooden Sword"
const WEAPON_BASE := 10.0
const DEFENSE := 40

# Character 10 + weapon 10, plus 0.1 for each STR above the starting 10.
func base_damage() -> float:
	return 10.0 + WEAPON_BASE + 0.1 * (stats.STR - 10)

func bonus() -> float:
	return 0.005 * stats.STR

# 1 Base Damage = 37.5 physical and 37.5 magic. Elements can multiply these later.
func physical() -> float:
	return (37.5 * base_damage() + 10.0 * stats.STR) * (1.0 + bonus())

func magic() -> float:
	return (37.5 * base_damage() + 10.0 * stats.STR) * (1.0 + bonus())

func damage() -> int:
	return roundi(physical() + magic())

func damage_taken(base: int) -> int:
	return base

func exp_needed() -> int:
	return 50 * level

func gain_exp(amount: int) -> bool:
	exp += amount
	var up := false
	while exp >= exp_needed():
		exp -= exp_needed()
		level += 1
		skill_points += 1
		up = true
		for k in stats:
			stats[k] += 1
		points += 10
		hp = max_hp()
	return up

# Materials stack to 1000, equipment takes one slot each. The bag holds 49 slots.
func add_item(name: String, type: String) -> bool:
	for it in items:
		if it.name == name and it.type == type and it.count < STACK[type]:
			it.count += 1
			return true
	if items.size() >= 49:
		return false
	items.append({"name": name, "type": type, "count": 1})
	return true

func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"level": level, "exp": exp, "stats": stats, "points": points, "skill_points": skill_points, "items": items, "potion_at": potion_at}))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if d is Dictionary:
		level = int(d.level)
		exp = int(d.exp)
		points = int(d.points)
		skill_points = int(d.skill_points)
		potion_at = int(d.potion_at)
		for k in stats:
			stats[k] = int(d.stats[k])
		items = d.items
		for it in items:
			it.count = int(it.count)
		hp = max_hp()
