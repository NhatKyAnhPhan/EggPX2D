extends RefCounted

## Sinh quái ngẫu nhiên theo tier trứng.
## Chỉ lưu seed + parts + element; phần vẽ nằm ở art.gd.

const DataDB = preload("res://scripts/core/data_db.gd")


static func generate(tier_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var ti := DataDB.tier_index(tier_id)
	var tier := DataDB.egg_tier(tier_id)
	if tier.is_empty():
		tier = DataDB.egg_tier("common")
		ti = 0

	var elems := DataDB.elements()
	var el: Dictionary = elems[rng.randi_range(0, elems.size() - 1)]

	var body := rng.randi_range(0, 4)
	var eyes := rng.randi_range(0, 3)
	var horn := 0
	var wing := false
	var aura := false
	match ti:
		0:
			horn = rng.randi_range(0, 1)
		1:
			horn = rng.randi_range(0, 2)
			wing = rng.randf() < 0.2
		2:
			horn = rng.randi_range(1, 3)
			wing = true
		_:
			horn = rng.randi_range(2, 4)
			wing = true
			aura = true

	var income := rng.randi_range(int(tier["income"][0]), int(tier["income"][1]))
	var power := rng.randi_range(int(tier["power"][0]), int(tier["power"][1]))

	var suffix: String = String(DataDB.suffixes()[rng.randi_range(0, DataDB.suffixes().size() - 1)])
	var prefix := ""
	if ti >= 2:
		var titles := DataDB.titles()
		if not titles.is_empty():
			prefix = String(titles[rng.randi_range(0, titles.size() - 1)])

	return {
		"seed": rng.randi(),
		"tier": tier_id,
		"tier_index": ti,
		"element": String(el.get("id", "fire")),
		"name": prefix + String(el.get("name", "Hỏa")) + " " + suffix,
		"parts": {
			"body": body,
			"eyes": eyes,
			"horn": horn,
			"wing": wing,
			"aura": aura,
			"tail": rng.randi_range(0, 2),
			"feet": rng.randi_range(0, 1),
		},
		"income": income,
		"power": power,
	}
