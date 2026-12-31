extends RefCounted

const SAVE := "user://save_v4.json"
const STACK := {"material": 1000, "potion": 1000, "equipment": 1}

var level := 1
var exp := 0
var stats := {"STR": 10, "VIT": 10, "DEX": 10, "INT": 10, "AGI": 10}
var points := 0
var weapon := "Wooden Sword"
var mp := 100
var mp_at := 50
var potion_slots := ["", ""]
var skill_slots := ["", "", "", "", "", ""] # "phys" or "magic"
var skill_lv := {"phys": 0, "magic": 0}
var gifted := false
var items := [] # {name, type, count}
var potion_at := 50
var hp := 100

# VIT, DEX, INT and AGI numbers are still undecided, so they have no effect yet.
func max_hp() -> int:
	return 100

const WEAPONS := {
	"Wooden Sword": {"level": 1, "base": 10.0, "phys": 0.0, "magic": 0.0, "phys_pct": 0.0, "magic_pct": 0.0},
	"Sword A": {"level": 5, "base": 10.0, "phys": 100.0, "magic": 0.0, "phys_pct": 0.10, "magic_pct": 0.0},
	"Sword B": {"level": 5, "base": 10.0, "phys": 0.0, "magic": 100.0, "phys_pct": 0.0, "magic_pct": 0.10},
}
const SKILLS := {"phys": "Power Strike", "magic": "Arcane Bolt"}
const DEFENSE := 40

# Character 10 + weapon base, plus 0.1 for each STR above the starting 10.
func base_damage() -> float:
	return 10.0 + WEAPONS[weapon].base + 0.1 * (stats.STR - 10)

func bonus() -> float:
	return 0.005 * stats.STR

func phys_bonus() -> float:
	return bonus() + WEAPONS[weapon].phys_pct

func magic_bonus() -> float:
	return bonus() + WEAPONS[weapon].magic_pct

# 1 Base Damage = 37.5 physical and 37.5 magic. Elements can multiply these later.
func physical() -> float:
	return (37.5 * base_damage() + 10.0 * stats.STR + WEAPONS[weapon].phys) * (1.0 + phys_bonus())

func magic() -> float:
	return (37.5 * base_damage() + 10.0 * stats.STR + WEAPONS[weapon].magic) * (1.0 + magic_bonus())

# One point at level 5 and each level after.
func skill_points() -> int:
	return maxi(0, level - 4) - skill_lv.phys - skill_lv.magic

func skill_flat(kind: String) -> int:
	return 100 + 50 * (skill_lv[kind] - 1)

func skill_pct(kind: String) -> int:
	return 20 + 5 * (skill_lv[kind] - 1)

# Physical + magic, with the skill bonus only on its own type.
func skill_damage(kind: String) -> int:
	var own := physical() if kind == "phys" else magic()
	var other := magic() if kind == "phys" else physical()
	return roundi((own + skill_flat(kind)) * (1.0 + skill_pct(kind) / 100.0) + other)

func count_of(name: String) -> int:
	for it in items:
		if it.name == name:
			return it.count
	return 0

func use_item(name: String) -> bool:
	for it in items:
		if it.name == name:
			it.count -= 1
			if it.count <= 0:
				items.erase(it)
			return true
	return false

func equip(name: String) -> bool:
	if level < WEAPONS[name].level or not use_item(name):
		return false
	add_item(weapon, "equipment")
	weapon = name
	return true

func give_starter() -> void:
	if gifted:
		return
	gifted = true
	items.append({"name": "HP Potion", "type": "potion", "count": 1000})
	items.append({"name": "MP Potion", "type": "potion", "count": 1000})
	add_item("Sword A", "equipment")
	add_item("Sword B", "equipment")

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

const KEYS := ["level", "exp", "stats", "points", "items", "potion_at", "mp_at", "weapon", "potion_slots", "skill_slots", "skill_lv", "gifted"]

func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		var out := {}
		for k in KEYS:
			out[k] = get(k)
		f.store_string(JSON.stringify(out))

func load_game() -> void:
	if FileAccess.file_exists(SAVE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			for k in KEYS:
				if d.has(k):
					set(k, d[k])
			# JSON reads every number back as a decimal.
			for k in stats:
				stats[k] = int(stats[k])
			for k in skill_lv:
				skill_lv[k] = int(skill_lv[k])
			for it in items:
				it.count = int(it.count)
			hp = max_hp()
	give_starter()
