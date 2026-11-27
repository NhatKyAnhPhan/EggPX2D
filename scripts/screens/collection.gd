extends Control

## Bộ sưu tập quái đã ấp.

const UiKit = preload("res://scripts/ui/ui_kit.gd")
const Art = preload("res://scripts/gen/art.gd")
const DataDB = preload("res://scripts/core/data_db.gd")

var grid: GridContainer
var empty_label: Label
var count_label: Label
var income_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	Game.roster_changed.connect(_rebuild)
	_rebuild()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#101019")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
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
	htext.add_child(UiKit.label("BỘ SƯU TẬP", 34, UiKit.TEXT, true))
	htext.add_child(UiKit.label("Tất cả quái bạn đã ấp. Mỗi con đều cộng vàng mỗi giây.", 16, UiKit.MUTED))
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(stats)
	count_label = UiKit.label("0 quái", 17, UiKit.TEXT, true)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats.add_child(count_label)
	income_label = UiKit.label("+0 vàng/giây", 15, UiKit.GREEN)
	income_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats.add_child(income_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(scroll)

	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(grid)

	empty_label = UiKit.label("Chưa có con quái nào. Hãy đi phiêu lưu để nhặt trứng!", 18, UiKit.MUTED)
	root.add_child(empty_label)


func _rebuild() -> void:
	if grid == null:
		return
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()

	count_label.text = "%d quái" % Game.monsters.size()
	income_label.text = "+%s vàng/giây" % UiKit.fmt(Game.income_per_sec())
	empty_label.visible = Game.monsters.is_empty()

	var list := Game.monsters.duplicate()
	list.sort_custom(func(a, b): return int(a.get("power", 0)) > int(b.get("power", 0)))
	for m: Dictionary in list:
		grid.add_child(_card(m))


func _card(m: Dictionary) -> Control:
	var tier := DataDB.egg_tier(String(m.get("tier", "common")))
	var color := DataDB.color_of(String(tier.get("color", "#9bd35a")))
	var el := DataDB.element(String(m.get("element", "fire")))

	var p := UiKit.panel(Color(0.09, 0.09, 0.14, 0.96), 10, 2, Color(color.r, color.g, color.b, 0.40))
	p.custom_minimum_size = Vector2(220, 232)

	var mm := UiKit.margin(null, 10, 10, 10, 10)
	p.add_child(mm)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm.add_child(v)

	var sprite := TextureRect.new()
	sprite.texture = Art.monster_texture(m)
	sprite.custom_minimum_size = Vector2(120, 120)
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sprite)

	var name_l := UiKit.label(String(m.get("name", "???")), 16, UiKit.TEXT, true)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name_l)

	var badges := HBoxContainer.new()
	badges.alignment = BoxContainer.ALIGNMENT_CENTER
	badges.add_theme_constant_override("separation", 6)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(badges)
	badges.add_child(UiKit.badge(String(tier.get("short", "?")), color, 12))
	badges.add_child(UiKit.badge(String(el.get("name", "?")), DataDB.color_of(String(el.get("main", "#ff7a3c"))), 12))

	var inc := UiKit.label("+%s vàng/giây" % UiKit.fmt(m.get("income", 0)), 14, UiKit.GREEN, true)
	inc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(inc)

	var pw := UiKit.label("Sức mạnh %s" % UiKit.fmt(m.get("power", 0)), 12, UiKit.MUTED)
	pw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pw)

	return p


func on_show() -> void:
	_rebuild()
