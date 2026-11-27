extends Control

## Màn hình thị trấn: anh hùng, tổng quan, nút đi phiêu lưu.

const UiKit = preload("res://scripts/ui/ui_kit.gd")
const Art = preload("res://scripts/gen/art.gd")

var hero_node: Node2D
var hero_base_y := 0.0
var _t := 0.0

var income_value: Label
var roster_value: Label
var hatched_value: Label
var kills_value: Label
var best_value: Label
var dmg_value: Label
var hp_value: Label
var spd_value: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	Game.coins_changed.connect(_refresh)
	Game.roster_changed.connect(_refresh)
	Game.upgrades_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	if hero_node == null:
		return
	_t += delta
	hero_node.position.y = hero_base_y + sin(_t * 2.2) * 5.0


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = Art.bg_town()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 92)
	margin.add_theme_constant_override("margin_bottom", 104)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(root)

	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)
	head.add_child(UiKit.label("THỊ TRẤN TRỨNG", 34, UiKit.TEXT, true))
	head.add_child(UiKit.label("Thu thập trứng, ấp ra quái, kiếm vàng rồi nâng cấp nhà thám hiểm.", 16, UiKit.MUTED))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hbox)

	hbox.add_child(_build_hero_card())
	hbox.add_child(_build_cta_card())
	hbox.add_child(_build_stats_card())

	var foot := UiKit.label("Mẹo: trứng cấp càng cao, quái nở ra càng mạnh và càng kiếm nhiều vàng mỗi giây.", 15, UiKit.MUTED)
	root.add_child(foot)


func _build_hero_card() -> Control:
	var card := UiKit.panel(Color(0.09, 0.09, 0.14, 0.92))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.15

	var m := UiKit.margin(null, 22, 18, 22, 18)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)

	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 240)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.resized.connect(_layout_hero.bind(stage))
	v.add_child(stage)

	hero_node = Node2D.new()
	var sp := Sprite2D.new()
	sp.texture = Art.hero_texture()
	sp.centered = true
	sp.offset = Vector2(0, -14)
	sp.scale = Vector2(7, 7)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero_node.add_child(sp)
	stage.add_child(hero_node)

	var name_l := UiKit.label("Nhà Thám Hiểm", 26, UiKit.TEXT, true)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_l)
	var sub := UiKit.label("Cấp %d  •  Đợt cao nhất: %d" % [Game.upgrade_level("damage") + 1, Game.best_wave], 15, UiKit.MUTED)
	sub.name = "Sub"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(stats)
	stats.add_child(_mini_stat("Sát thương", "0", "dmg"))
	stats.add_child(_mini_stat("Máu", "0", "hp"))
	stats.add_child(_mini_stat("Tốc đánh", "0", "spd"))

	return card


func _mini_stat(caption: String, value: String, key: String) -> Control:
	var p := UiKit.panel(UiKit.PANEL_2, 8, 1)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := UiKit.margin(null, 8, 6, 8, 6)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var val := UiKit.label(value, 18, UiKit.TEXT, true)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	var cap := UiKit.label(caption, 12, UiKit.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	match key:
		"dmg":
			dmg_value = val
		"hp":
			hp_value = val
		"spd":
			spd_value = val
	return p


func _build_cta_card() -> Control:
	var card := UiKit.panel(Color(0.11, 0.09, 0.16, 0.94), 10, 2, Color(0.45, 0.35, 0.55))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.0

	var m := UiKit.margin(null, 24, 22, 24, 22)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)

	var tag := UiKit.label("SẴN SÀNG CHƯA?", 15, UiKit.MUTED, true)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag)

	var title := UiKit.label("Đi phiêu lưu", 32, UiKit.TEXT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var desc := UiKit.label("Đánh bại quái vật để nhặt trứng. Trứng càng hiếm, quái nở ra càng xịn.", 15, UiKit.MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(0, 46)
	v.add_child(desc)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(spacer)

	var go := UiKit.button("ĐI PHIÊU LƯU", 26, UiKit.GOLD, Vector2(0, 78))
	go.pressed.connect(func(): Game.navigate.emit("adventure"))
	v.add_child(go)

	var hatch := UiKit.ghost_button("Ấp trứng ngay", 17, UiKit.PURPLE, Vector2(0, 46))
	hatch.pressed.connect(func(): Game.navigate.emit("hatchery"))
	v.add_child(hatch)

	var best := UiKit.label("", 14, UiKit.MUTED)
	best.name = "BestLabel"
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(best)

	return card


func _build_stats_card() -> Control:
	var card := UiKit.panel(Color(0.09, 0.09, 0.14, 0.92))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 0.9

	var m := UiKit.margin(null, 22, 20, 22, 20)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)

	var title := UiKit.label("TỔNG QUAN", 14, UiKit.MUTED, true)
	v.add_child(title)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gap)

	income_value = _stat_row(v, "Thu nhập", UiKit.GREEN)
	roster_value = _stat_row(v, "Quái sở hữu", UiKit.TEXT)
	hatched_value = _stat_row(v, "Tổng đã ấp", UiKit.TEXT)
	kills_value = _stat_row(v, "Quái đã hạ", UiKit.TEXT)
	best_value = _stat_row(v, "Đợt cao nhất", UiKit.GOLD)

	return card


func _stat_row(parent: VBoxContainer, caption: String, color: Color) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var l := UiKit.label(caption, 15, UiKit.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var val := UiKit.label("-", 17, color, true)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	return val


func _layout_hero(stage: Control) -> void:
	if hero_node == null:
		return
	hero_base_y = stage.size.y - 20.0
	hero_node.position = Vector2(stage.size.x * 0.5, hero_base_y)


func on_show() -> void:
	_refresh()


func _refresh() -> void:
	if income_value == null:
		return
	income_value.text = "+%s/giây" % UiKit.fmt(Game.income_per_sec())
	roster_value.text = str(Game.monsters.size())
	hatched_value.text = str(Game.total_hatched)
	kills_value.text = str(Game.total_kills)
	best_value.text = str(Game.best_wave)
	dmg_value.text = UiKit.fmt(Game.hero_damage())
	hp_value.text = str(Game.hero_max_hp())
	spd_value.text = "%.2fs" % Game.hero_attack_cd()

	var sub: Label = find_child("Sub", true, false)
	if sub != null:
		sub.text = "Cấp %d  •  Đợt cao nhất: %d" % [Game.upgrade_level("damage") + 1, Game.best_wave]
	var best: Label = find_child("BestLabel", true, false)
	if best != null:
		best.text = "Kỷ lục: đợt %d  •  Tổng %d lượt đi" % [Game.best_wave, Game.runs]
