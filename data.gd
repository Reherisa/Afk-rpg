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
var job := "Warrior"
var new_job := "Warrior" # used only for a new save
var upgrades := {} # item name -> +level
var slots_b := ["", "", "", "", "", ""]
var bank := "A"
var quest := 0
var qcount := 0
const MAX_UP := 12
# text, event, needed, gold, exp
const QUESTS := [["Go to Slime Field", "enter", 1, 50, 20], ["Defeat 5 slimes", "slime", 5, 100, 60], ["Upgrade an item", "upgrade", 1, 100, 60], ["Defeat 10 wolves", "wolf", 10, 300, 200], ["Defeat a pack leader", "leader", 1, 500, 300]]

func event(kind: String) -> void:
	if quest < QUESTS.size() and QUESTS[quest][1] == kind:
		qcount = mini(qcount + 1, QUESTS[quest][2])

func quest_text() -> String:
	if quest >= QUESTS.size():
		return "All quests done"
	return "%s\n%d/%d" % [QUESTS[quest][0], qcount, QUESTS[quest][2]]

func claim() -> bool:
	if quest >= QUESTS.size() or qcount < QUESTS[quest][2]:
		return false
	gold += QUESTS[quest][3]
	gain_exp(QUESTS[quest][4])
	quest += 1
	qcount = 0
	return true

# Each + level adds 10% of the item's own stats.
func mult(name: String) -> float:
	return 1.0 + 0.1 * upgrades.get(name, 0)

func weapon_value(key: String) -> float:
	return WEAPONS[weapon][key] * mult(weapon)

# gold, material, amount for the next + level
func upgrade_cost(name: String) -> Array:
	var n: int = upgrades.get(name, 0) + 1
	return [50 * n, "Slime Gel", 5 * n] if n <= 6 else [50 * n, "Wolf Fang", 3 * (n - 6)]

func upgrade(name: String) -> bool:
	var c := upgrade_cost(name)
	if upgrades.get(name, 0) >= MAX_UP or gold < c[0] or count_of(c[1]) < c[2]:
		return false
	gold -= c[0]
	for i in c[2]:
		use_item(c[1])
	upgrades[name] = upgrades.get(name, 0) + 1
	event("upgrade")
	return true

func main_stat() -> String:
	return "INT" if job == "Mage" else "STR"

func basic_weapon() -> String:
	return "Wooden Staff" if job == "Mage" else "Wooden Sword"

func sheet() -> String:
	return ("mage_" if job == "Mage" else "hero_") + ("plain" if look() == "" else look())
var items := [] # {name, type, count}
var potion_at := 50
var hp := 100

# VIT, DEX, INT and AGI numbers are still undecided, so they have no effect yet.
func max_hp() -> int:
	var n := stat("VIT") - 10
	return roundi((100 + 10 * n + extra("hp")) * (1.0 + 0.01 * n))

const WEAPONS := {
	"Wooden Sword": {"level": 1, "base": 10.0, "phys": 0.0, "magic": 0.0, "phys_pct": 0.0, "magic_pct": 0.0},
	"Sword A": {"level": 5, "base": 10.0, "phys": 100.0, "magic": 0.0, "phys_pct": 0.10, "magic_pct": 0.0},
	"Sword B": {"level": 5, "base": 10.0, "phys": 0.0, "magic": 100.0, "phys_pct": 0.0, "magic_pct": 0.10},
	"Wooden Staff": {"level": 1, "base": 10.0, "phys": 0.0, "magic": 0.0, "phys_pct": 0.0, "magic_pct": 0.0},
	"Staff A": {"level": 5, "base": 10.0, "phys": 100.0, "magic": 0.0, "phys_pct": 0.10, "magic_pct": 0.0},
	"Staff B": {"level": 5, "base": 10.0, "phys": 0.0, "magic": 100.0, "phys_pct": 0.0, "magic_pct": 0.10},
}
const ARMORS := {"Armor A": "red", "Armor B": "blue"} # name -> sprite
var armor := ""
var gifted7 := false
var gifted8 := false
var gear := {} # slot -> item name (weapon is kept separately)
const SLOTS := ["Sword", "Head", "Armor", "Pants", "Gloves", "Shoes", "L Ring", "R Ring", "Neck", "Cape"]
const PIECES := {
	"Helmet A": ["Head", {"def": 20, "mdef": 10}], "Helmet B": ["Head", {"def": 10, "mdef": 20}],
	"Armor A": ["Armor", {"def": 30, "mdef": 20, "hp": 50}], "Armor B": ["Armor", {"def": 20, "mdef": 30, "mp": 50}],
	"Pants A": ["Pants", {"def": 20, "mdef": 15, "hp": 30}], "Pants B": ["Pants", {"def": 15, "mdef": 20, "mp": 30}],
	"Gloves A": ["Gloves", {"phys": 50}], "Gloves B": ["Gloves", {"magic": 50}],
	"Shoes A": ["Shoes", {"def": 10, "mdef": 10}], "Shoes B": ["Shoes", {"def": 10, "mdef": 10}],
	"L Ring A": ["L Ring", {"STR": 5}], "L Ring B": ["L Ring", {"INT": 5}],
	"R Ring A": ["R Ring", {"VIT": 5}], "R Ring B": ["R Ring", {"DEX": 5}],
	"Necklace A": ["Neck", {"phys_pct": 0.05}], "Necklace B": ["Neck", {"magic_pct": 0.05}],
	"Cape A": ["Cape", {"def": 10, "mdef": 10, "hp": 20, "mp": 20}], "Cape B": ["Cape", {"def": 10, "mdef": 10, "hp": 20, "mp": 20}],
}

func extra(key: String) -> float:
	var total := 0.0
	for slot in gear:
		total += PIECES[gear[slot]][1].get(key, 0) * mult(gear[slot])
	return total

# A stat including ring bonuses.
func stat(key: String) -> int:
	return stats[key] + int(extra(key))

func max_mp() -> int:
	var n := stat("INT") - 10
	return roundi((100 + 5 * n + extra("mp")) * (1.0 + 0.01 * n))

func look() -> String:
	return {"Armor A": "red", "Armor B": "blue"}.get(gear.get("Armor", ""), "")

func describe(name: String) -> String:
	var values: Dictionary = WEAPONS[name] if WEAPONS.has(name) else PIECES[name][1]
	var parts := []
	var labels := {"base": "Base", "phys": "Physical", "magic": "Magic", "phys_pct": "Physical %", "magic_pct": "Magic %", "def": "Def", "mdef": "M.Def", "hp": "HP", "mp": "MP"}
	for k in values:
		if k != "level" and values[k] != 0:
			var v: float = values[k] * mult(name) * (100 if k.ends_with("pct") else 1)
			parts.append("+%d %s" % [roundi(v), labels.get(k, k)])
	var text := ""
	for i in parts.size():
		text += parts[i] + (", " if i % 2 == 0 and i < parts.size() - 1 else "\n")
	return text.strip_edges()
var SKILLS := {"phys": "Power Strike", "magic": "Arcane Bolt"}

# Character 10 + weapon base, plus 0.1 for each STR above the starting 10.
func base_damage() -> float:
	return 10.0 + weapon_value("base") + 0.1 * (stat(main_stat()) - 10)

func bonus() -> float:
	return 0.005 * stat(main_stat())

func phys_bonus() -> float:
	return bonus() + weapon_value("phys_pct") + extra("phys_pct")

func magic_bonus() -> float:
	return bonus() + weapon_value("magic_pct") + extra("magic_pct")

# 1 Base Damage = 37.5 physical and 37.5 magic.
func physical() -> float:
	return (37.5 * base_damage() + 10.0 * stat(main_stat()) + weapon_value("phys") + extra("phys")) * (1.0 + phys_bonus())

func magic() -> float:
	return (37.5 * base_damage() + 10.0 * stat(main_stat()) + weapon_value("magic") + extra("magic")) * (1.0 + magic_bonus())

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
	return WEAPONS[name].level if WEAPONS.has(name) else 5

func equip(name: String) -> bool:
	if level < req_level(name) or not use_item(name):
		return false
	if PIECES.has(name):
		var slot: String = PIECES[name][0]
		if gear.has(slot):
			add_item(gear[slot], "equipment")
		gear[slot] = name
	else:
		add_item(weapon, "equipment")
		weapon = name
	hp = mini(hp, max_hp())
	mp = mini(mp, max_mp())
	return true

# Gear comes off; a sword is swapped back to the Wooden Sword.
func unequip(name: String) -> void:
	if PIECES.has(name):
		if add_item(name, "equipment"):
			gear.erase(PIECES[name][0])
	elif name != basic_weapon():
		if count_of(basic_weapon()) > 0:
			equip(basic_weapon())
		elif add_item(weapon, "equipment"):
			weapon = basic_weapon()
	hp = mini(hp, max_hp())
	mp = mini(mp, max_mp())

func give_starter() -> void:
	if gifted:
		return
	gifted = true
	items.append({"name": "HP Potion", "type": "potion", "count": 50})
	items.append({"name": "MP Potion", "type": "potion", "count": 50})
	var kind := "Staff" if job == "Mage" else "Sword"
	add_item(kind + " A", "equipment")
	add_item(kind + " B", "equipment")

func damage() -> int:
	return roundi(physical() + magic())

# 40, plus 1 per DEX above 10, plus gear.
func defense() -> int:
	return 40 + stat("DEX") - 10 + int(extra("def"))

func magic_defense() -> int:
	return 40 + stat("DEX") - 10 + int(extra("mdef"))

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

const KEYS := ["level", "exp", "stats", "points", "items", "potion_at", "mp_at", "weapon", "potion_slots", "skill_slots", "skill_lv", "gifted", "gold", "armor", "gifted7", "gifted8", "gear", "job", "upgrades", "slots_b", "bank", "quest", "qcount"]

func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		var out := {}
		for k in KEYS:
			out[k] = get(k)
		f.store_string(JSON.stringify(out))

func load_game() -> void:
	if not FileAccess.file_exists(path):
		job = new_job
		weapon = basic_weapon()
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
			quest = int(quest)
			qcount = int(qcount)
			for k in upgrades:
				upgrades[k] = int(upgrades[k])
			for it in items:
				it.count = int(it.count)
			hp = max_hp()
	give_starter()
	if not gifted7:
		gifted7 = true
		add_item("Armor A", "equipment")
		add_item("Armor B", "equipment")
	if armor != "":
		gear["Armor"] = armor
		armor = ""
	if not gifted8:
		gifted8 = true
		for piece in PIECES:
			if not piece.begins_with("Armor"):
				add_item(piece, "equipment")
	if job == "Mage":
		SKILLS = {"phys": "Force Wave", "magic": "Fireball"}
	hp = max_hp()
	mp = max_mp()
