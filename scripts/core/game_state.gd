extends Node

## Trạng thái game toàn cục (autoload "Game"): tiền, trứng, quái, nâng cấp, save/load.

const DataDB = preload("res://scripts/core/data_db.gd")
const MonsterGen = preload("res://scripts/gen/monster_gen.gd")

signal coins_changed
signal eggs_changed
signal roster_changed
signal upgrades_changed
signal navigate(screen_id: String)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

var coins: int = 0
var eggs: Dictionary = {}
var monsters: Array = []
var upgrades: Dictionary = {}
var best_wave: int = 0
var total_kills: int = 0
var total_hatched: int = 0
var runs: int = 0

var _income_buffer: float = 0.0
var _dirty := false
var _save_timer := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if not load_game():
		reset_new_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if _dirty:
			save_game()


func reset_new_game() -> void:
	coins = 80
	monsters = []
	eggs = {}
	upgrades = {}
	for t: Dictionary in DataDB.egg_tiers():
		eggs[String(t["id"])] = 0
	for u: Dictionary in DataDB.upgrades():
		upgrades[String(u["id"])] = 0
	eggs["common"] = 2
	best_wave = 0
	total_kills = 0
	total_hatched = 0
	runs = 0
	_income_buffer = 0.0
	_dirty = true
	save_game()
	coins_changed.emit()
	eggs_changed.emit()
	roster_changed.emit()
	upgrades_changed.emit()


func _process(delta: float) -> void:
	var rate := income_per_sec()
	if rate > 0.0:
		_income_buffer += rate * delta
		if _income_buffer >= 1.0:
			var add := int(floor(_income_buffer))
			_income_buffer -= float(add)
			coins += add
			coins_changed.emit()
	if _dirty:
		_save_timer += delta
		if _save_timer >= 4.0:
			save_game()


# ---------------------------------------------------------------- kinh tế

func income_per_sec() -> float:
	var total := 0.0
	for m: Dictionary in monsters:
		total += float(m.get("income", 0))
	return total


func add_coins(amount: int) -> void:
	if amount == 0:
		return
	coins += amount
	_dirty = true
	coins_changed.emit()


func spend_coins(amount: int) -> bool:
	if amount <= 0 or coins < amount:
		return false
	coins -= amount
	_dirty = true
	coins_changed.emit()
	return true


# ---------------------------------------------------------------- trứng

func egg_count(tier_id: String) -> int:
	return int(eggs.get(tier_id, 0))


func add_egg(tier_id: String, amount: int = 1) -> void:
	if not eggs.has(tier_id):
		eggs[tier_id] = 0
	eggs[tier_id] = int(eggs[tier_id]) + amount
	_dirty = true
	eggs_changed.emit()


func hatch(tier_id: String) -> Dictionary:
	if egg_count(tier_id) <= 0:
		return {}
	eggs[tier_id] = egg_count(tier_id) - 1
	var m := MonsterGen.generate(tier_id, _rng)
	monsters.append(m)
	total_hatched += 1
	_dirty = true
	eggs_changed.emit()
	roster_changed.emit()
	coins_changed.emit()
	return m


# ---------------------------------------------------------------- nâng cấp

func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func upgrade_def(id: String) -> Dictionary:
	return DataDB.upgrade(id)


func upgrade_cost(id: String) -> int:
	var d := upgrade_def(id)
	if d.is_empty():
		return 0
	return int(round(float(d["base_cost"]) * pow(float(d["growth"]), upgrade_level(id))))


func upgrade_maxed(id: String) -> bool:
	var d := upgrade_def(id)
	if d.is_empty():
		return true
	return upgrade_level(id) >= int(d["max"])


func buy_upgrade(id: String) -> bool:
	if upgrade_maxed(id):
		return false
	var cost := upgrade_cost(id)
	if not spend_coins(cost):
		return false
	upgrades[id] = upgrade_level(id) + 1
	_dirty = true
	upgrades_changed.emit()
	save_game()
	return true


func hero_damage() -> float:
	return 8.0 + float(upgrade_level("damage")) * 4.0


func hero_attack_cd() -> float:
	return maxf(0.18, 0.65 - float(upgrade_level("speed")) * 0.03)


func hero_max_hp() -> int:
	return 100 + upgrade_level("vitality") * 25


func luck_bonus() -> float:
	return float(upgrade_level("luck")) * 0.04


# ---------------------------------------------------------------- save / load

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"coins": coins,
		"eggs": eggs,
		"monsters": monsters,
		"upgrades": upgrades,
		"best_wave": best_wave,
		"total_kills": total_kills,
		"total_hatched": total_hatched,
		"runs": runs,
	}


func save_game() -> void:
	_dirty = false
	_save_timer = 0.0
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Không ghi được file save.")
		return
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed

	coins = int(d.get("coins", 0))
	monsters = []
	for m in d.get("monsters", []):
		if typeof(m) == TYPE_DICTIONARY:
			monsters.append(m)

	eggs = {}
	for t: Dictionary in DataDB.egg_tiers():
		eggs[String(t["id"])] = 0
	var saved_eggs = d.get("eggs", {})
	if typeof(saved_eggs) == TYPE_DICTIONARY:
		for k in saved_eggs.keys():
			eggs[String(k)] = int(saved_eggs[k])

	upgrades = {}
	for u: Dictionary in DataDB.upgrades():
		upgrades[String(u["id"])] = 0
	var saved_up = d.get("upgrades", {})
	if typeof(saved_up) == TYPE_DICTIONARY:
		for k in saved_up.keys():
			upgrades[String(k)] = int(saved_up[k])

	best_wave = int(d.get("best_wave", 0))
	total_kills = int(d.get("total_kills", 0))
	total_hatched = int(d.get("total_hatched", 0))
	runs = int(d.get("runs", 0))
	_income_buffer = 0.0
	return true
