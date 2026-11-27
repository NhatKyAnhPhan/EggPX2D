extends Control

## Màn nâng cấp: mua cấp bằng vàng, cập nhật chỉ số anh hùng.

const UiKit = preload("res://scripts/ui/ui_kit.gd")
const DataDB = preload("res://scripts/core/data_db.gd")

var rows: Dictionary = {}
var coins_label: Label
var power_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	Game.coins_changed.connect(_refresh)
	Game.upgrades_changed.connect(_refresh)
	_refresh()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#101019")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 90)
	margin.add_theme_constant_override("margin_right", 90)
	margin.add_theme_constant_override("margin_top", 92)
	margin.add_theme_constant_override("margin_bottom", 104)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)
	var htext := VBoxContainer.new()
	htext.add_theme_constant_override("separation", 0)
	htext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htext.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(htext)
	htext.add_child(UiKit.label("NÂNG CẤP", 34, UiKit.TEXT, true))
	htext.add_child(UiKit.label("Vàng do quái kiếm được sẽ tự động cộng dồn, kể cả khi bạn đang ở màn khác.", 16, UiKit.MUTED))
	coins_label = UiKit.label("0 vàng", 18, UiKit.GOLD, true)
	coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(coins_label)

	for u: Dictionary in DataDB.upgrades():
		root.add_child(_build_row(u))


func _build_row(u: Dictionary) -> Control:
	var id := String(u.get("id", ""))
	var color := DataDB.color_of(String(u.get("color", "#ffc93c")))
	var p := UiKit.panel(Color(0.09, 0.09, 0.14, 0.94), 10, 2, Color(color.r, color.g, color.b, 0.35))
	p.custom_minimum_size = Vector2(0, 104)

	var m := UiKit.margin(null, 16, 12, 16, 12)
	p.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)

	var icon := UiKit.panel(Color(color.r, color.g, color.b, 0.16), 10, 2, color)
	icon.custom_minimum_size = Vector2(60, 60)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var il := UiKit.label(String(u.get("tag", "?")), 20, color, true)
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(il)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_row)
	name_row.add_child(UiKit.label(String(u.get("name", "?")), 20, UiKit.TEXT, true))
	var lvl := UiKit.label("Cấp 0", 14, color, true)
	lvl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_row.add_child(lvl)

	var desc := UiKit.label(String(u.get("desc", "")), 14, UiKit.MUTED)
	v.add_child(desc)

	var effect := UiKit.label("", 13, UiKit.GREEN)
	v.add_child(effect)

	var cost := UiKit.label("", 16, UiKit.GOLD, true)
	cost.custom_minimum_size = Vector2(120, 0)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(cost)

	var btn := UiKit.button("Mua", 18, color, Vector2(110, 52))
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_buy.bind(id))
	h.add_child(btn)

	rows[id] = {"level": lvl, "effect": effect, "cost": cost, "btn": btn, "def": u}
	return p


func _effect_text(id: String) -> String:
	match id:
		"damage":
			return "Hiện tại: %s sát thương" % UiKit.fmt(Game.hero_damage())
		"speed":
			return "Hiện tại: đánh mỗi %.2fs" % Game.hero_attack_cd()
		"vitality":
			return "Hiện tại: %d máu" % Game.hero_max_hp()
		"luck":
			return "Hiện tại: +%d%% tỉ lệ rơi trứng" % int(round(Game.luck_bonus() * 100.0))
	return ""


func _buy(id: String) -> void:
	if Game.buy_upgrade(id):
		_refresh()


func _refresh() -> void:
	if coins_label == null:
		return
	coins_label.text = "%s vàng" % UiKit.fmt(Game.coins)
	for id in rows.keys():
		var row: Dictionary = rows[id]
		var def: Dictionary = row["def"]
		var lvl := Game.upgrade_level(id)
		var maxed := Game.upgrade_maxed(id)
		row["level"].text = "Cấp %d / %d" % [lvl, int(def.get("max", 0))]
		row["effect"].text = _effect_text(id)
		var btn: Button = row["btn"]
		if maxed:
			row["cost"].text = "TỐI ĐA"
			btn.text = "Max"
			btn.disabled = true
		else:
			var cost := Game.upgrade_cost(id)
			row["cost"].text = "%s vàng" % UiKit.fmt(cost)
			btn.text = "Mua"
			btn.disabled = Game.coins < cost


func on_show() -> void:
	_refresh()
