extends RefCounted

## Nạp toàn bộ dữ liệu cân bằng game từ res://data/*.json và cache lại.

static var _eggs: Array = []
static var _upgrades: Array = []
static var _monsters: Dictionary = {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_eggs = _read_json("res://data/eggs.json").get("tiers", [])
	_upgrades = _read_json("res://data/upgrades.json").get("upgrades", [])
	_monsters = _read_json("res://data/monsters.json")


static func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Không mở được file dữ liệu: " + path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON không hợp lệ: " + path)
		return {}
	return parsed


static func egg_tiers() -> Array:
	_load()
	return _eggs


static func egg_tier(id: String) -> Dictionary:
	for t: Dictionary in egg_tiers():
		if String(t.get("id", "")) == id:
			return t
	return {}


static func tier_index(id: String) -> int:
	var tiers := egg_tiers()
	for i in range(tiers.size()):
		if String(tiers[i].get("id", "")) == id:
			return i
	return 0


static func upgrades() -> Array:
	_load()
	return _upgrades


static func upgrade(id: String) -> Dictionary:
	for u: Dictionary in upgrades():
		if String(u.get("id", "")) == id:
			return u
	return {}


static func elements() -> Array:
	_load()
	return _monsters.get("elements", [])


static func element(id: String) -> Dictionary:
	for e: Dictionary in elements():
		if String(e.get("id", "")) == id:
			return e
	return elements()[0] if not elements().is_empty() else {}


static func suffixes() -> Array:
	_load()
	return _monsters.get("suffixes", ["Tinh"])


static func titles() -> Array:
	_load()
	return _monsters.get("titles", [""])


static func color_of(hex: String, fallback: Color = Color.MAGENTA) -> Color:
	return Color.from_string(hex, fallback)
