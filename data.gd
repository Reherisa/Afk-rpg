extends RefCounted

var path := "user://save_v4.json"
var gold := 100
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
const ARMORS := {"Armor A": "red", "Armor B": "blue"} # name -> sprite
var armor := ""
var gifted7 := false
const SKILLS := {"phys": "Power Strike", "magic": "Arcane Bolt"}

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

func req_level(name: String) -> int:
	return WEAPONS[name].level if WEAPONS.has(name) else 1

func equip(name: String) -> bool:
	if level < req_level(name) or not use_item(name):
		return false
	if ARMORS.has(name):
		if armor != "":
			add_item(armor, "equipment")
		armor = name
	else:
		add_item(weapon, "equipment")
		weapon = name
	return true

# Armor comes off; a sword is swapped back to the Wooden Sword.
func unequip(name: String) -> void:
	if name == armor and add_item(armor, "equipment"):
		armor = ""
	elif name == weapon and name != "Wooden Sword":
		if count_of("Wooden Sword") > 0:
			equip("Wooden Sword")
		elif add_item(weapon, "equipment"):
			weapon = "Wooden Sword"

func give_starter() -> void:
	if gifted:
		return
	gifted = true
	items.append({"name": "HP Potion", "type": "potion", "count": 50})
	items.append({"name": "MP Potion", "type": "potion", "count": 50})
	add_item("Sword A", "equipment")
	add_item("Sword B", "equipment")

func damage() -> int:
	return roundi(physical() + magic())

# Physical and magic defense: 40, plus 1 per DEX above 10.
func defense() -> int:
	return 40 + stats.DEX - 10

func damage_taken(base: int, penalty: float) -> int:
	return maxi(1, roundi(base * 100.0 / (100 + defense()) * penalty))

# kind "" is the basic attack.
func damage_to(m, kind: String, penalty: float) -> int:
	var p := physical()
	var g := magic()
	if kind == "phys":
		p = (p + skill_flat(kind)) * (1.0 + skill_pct(kind) / 100.0)
	elif kind == "magic":
		g = (g + skill_flat(kind)) * (1.0 + skill_pct(kind) / 100.0)
	return maxi(1, roundi((p * 100.0 / (100 + m.defense) + g * 100.0 / (100 + m.magic_defense)) * penalty))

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
func add_item(name: String, type: String, amount := 1) -> bool:
	for it in items:
		if it.name == name and it.count < STACK[type]:
			it.count = mini(it.count + amount, STACK[type])
			return true
	if items.size() >= 49:
		return false
	items.append({"name": name, "type": type, "count": mini(amount, STACK[type])})
	return true

const KEYS := ["level", "exp", "stats", "points", "items", "potion_at", "mp_at", "weapon", "potion_slots", "skill_slots", "skill_lv", "gifted", "gold", "armor", "gifted7"]

func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		var out := {}
		for k in KEYS:
			out[k] = get(k)
		f.store_string(JSON.stringify(out))

func load_game() -> void:
	if FileAccess.file_exists(path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			for k in KEYS:
				if d.has(k):
					set(k, d[k])
			# JSON reads every number back as a decimal.
			for k in stats:
				stats[k] = int(stats[k])
			for k in skill_lv:
				skill_lv[k] = int(skill_lv[k])
			gold = int(gold)
			for it in items:
				it.count = int(it.count)
			hp = max_hp()
	give_starter()
	if not gifted7:
		gifted7 = true
		add_item("Armor A", "equipment")
		add_item("Armor B", "equipment")
