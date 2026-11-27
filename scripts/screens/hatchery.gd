extends Control

## Màn ấp trứng: chọn trứng -> lắc -> nở ra quái ngẫu nhiên.

const UiKit = preload("res://scripts/ui/ui_kit.gd")
const Art = preload("res://scripts/gen/art.gd")
const DataDB = preload("res://scripts/core/data_db.gd")

var rows: Dictionary = {}
var stage: Control
var total_label: Label
var stage_hint: Label
var _busy := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	Game.eggs_changed.connect(_refresh)
	Game.roster_changed.connect(_refresh)
	_refresh()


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
	root.add_theme_constant_override("separation", 14)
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
	htext.add_child(UiKit.label("ẤP TRỨNG", 34, UiKit.TEXT, true))
	htext.add_child(UiKit.label("Mỗi quả trứng nở ra một con quái ngẫu nhiên. Trứng càng hiếm, quái càng mạnh.", 16, UiKit.MUTED))
	total_label = UiKit.label("0 trứng", 18, UiKit.PURPLE, true)
	total_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(total_label)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(body)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.1
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(left)
	var tiers := DataDB.egg_tiers()
	for i in range(tiers.size()):
		left.add_child(_build_tier_row(tiers[i], i))

	var right := UiKit.panel(Color(0.08, 0.08, 0.13, 0.96), 12, 2, Color(0.28, 0.24, 0.4))
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)

	var rm := UiKit.margin(null, 20, 18, 20, 18)
	right.add_child(rm)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rm.add_child(rv)

	var rtitle := UiKit.label("KẾT QUẢ", 14, UiKit.MUTED, true)
	rtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rtitle)

	stage = Control.new()
	stage.custom_minimum_size = Vector2(0, 430)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv.add_child(stage)

	stage_hint = UiKit.label("Chọn một quả trứng bên trái để ấp", 16, UiKit.MUTED)
	stage_hint.set_anchors_preset(Control.PRESET_CENTER)
	stage_hint.offset_left = -180
	stage_hint.offset_right = 180
	stage_hint.offset_top = -20
	stage_hint.offset_bottom = 20
	stage_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(stage_hint)


func _build_tier_row(tier: Dictionary, index: int) -> Control:
	var color := DataDB.color_of(String(tier.get("color", "#9bd35a")))
	var p := UiKit.panel(Color(0.09, 0.09, 0.14, 0.94), 10, 2, Color(color.r, color.g, color.b, 0.45))
	p.custom_minimum_size = Vector2(0, 100)

	var m := UiKit.margin(null, 14, 10, 14, 10)
	p.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)

	var egg := TextureRect.new()
	egg.texture = Art.egg_texture(tier, index)
	egg.custom_minimum_size = Vector2(52, 66)
	egg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	egg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	egg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	egg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(egg)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(UiKit.label(String(tier.get("name", "Trứng")), 19, color, true))
	v.add_child(UiKit.label("Thu nhập %s-%s vàng/giây" % [UiKit.fmt(tier["income"][0]), UiKit.fmt(tier["income"][1])], 13, UiKit.MUTED))

	var count := UiKit.label("x0", 20, UiKit.TEXT, true)
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.custom_minimum_size = Vector2(52, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(count)

	var btn := UiKit.button("Nở", 18, color, Vector2(88, 48))
	btn.pressed.connect(_hatch.bind(String(tier.get("id", "common"))))
	h.add_child(btn)

	rows[String(tier.get("id", "common"))] = {"count": count, "btn": btn}
	return p


func _refresh() -> void:
	if total_label == null:
		return
	var total := 0
	for k in Game.eggs.keys():
		total += int(Game.eggs[k])
	total_label.text = "%d trứng" % total
	for tier_id in rows.keys():
		var row: Dictionary = rows[tier_id]
		var n := Game.egg_count(tier_id)
		row["count"].text = "x%d" % n
		var btn: Button = row["btn"]
		btn.disabled = n <= 0 or _busy
		btn.text = "Nở" if n > 0 else "Hết"


func _set_enabled(enabled: bool) -> void:
	for tier_id in rows.keys():
		var btn: Button = rows[tier_id]["btn"]
		btn.disabled = (not enabled) or Game.egg_count(tier_id) <= 0


func _stage_clear() -> void:
	for c in stage.get_children():
		if c == stage_hint:
			c.visible = false
			continue
		stage.remove_child(c)
		c.queue_free()


func _hatch(tier_id: String) -> void:
	if _busy or Game.egg_count(tier_id) <= 0:
		return
	_busy = true
	_set_enabled(false)
	var tier := DataDB.egg_tier(tier_id)
	var color := DataDB.color_of(String(tier.get("color", "#9bd35a")))

	_stage_clear()
	var egg := TextureRect.new()
	egg.texture = Art.egg_texture(tier, 0)
	egg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	egg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	egg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	egg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	egg.set_anchors_preset(Control.PRESET_CENTER)
	egg.offset_left = -80
	egg.offset_right = 80
	egg.offset_top = -100
	egg.offset_bottom = 100
	egg.pivot_offset = Vector2(80, 100)
	stage.add_child(egg)

	var tw := create_tween()
	for i in range(3):
		tw.tween_property(egg, "rotation", 0.16, 0.09)
		tw.tween_property(egg, "rotation", -0.16, 0.09)
	tw.tween_property(egg, "scale", Vector2(1.3, 1.3), 0.13)
	tw.tween_callback(func(): _burst(stage.size * 0.5, color, 14))
	await tw.finished
	if not is_inside_tree():
		return

	var m := Game.hatch(tier_id)
	if m.is_empty():
		_busy = false
		_set_enabled(true)
		_refresh()
		return
	_show_monster(m, tier)
	_busy = false
	_set_enabled(true)
	_refresh()


func _show_monster(m: Dictionary, tier: Dictionary) -> void:
	_stage_clear()
	var color := DataDB.color_of(String(tier.get("color", "#9bd35a")))
	var el := DataDB.element(String(m.get("element", "fire")))
	var el_color := DataDB.color_of(String(el.get("main", "#ff7a3c")))

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -210
	box.offset_right = 210
	box.offset_top = -215
	box.offset_bottom = 215
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(box)

	var sprite := TextureRect.new()
	sprite.texture = Art.monster_texture(m)
	sprite.custom_minimum_size = Vector2(192, 192)
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sprite)

	var name_l := UiKit.label(String(m.get("name", "???")), 26, UiKit.TEXT, true)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_l)

	var badges := HBoxContainer.new()
	badges.alignment = BoxContainer.ALIGNMENT_CENTER
	badges.add_theme_constant_override("separation", 8)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(badges)
	badges.add_child(UiKit.badge(String(tier.get("short", "?")), color, 13))
	badges.add_child(UiKit.badge(String(el.get("name", "?")), el_color, 13))

	var stats := UiKit.label("Thu nhập: +%s vàng/giây     Sức mạnh: %s" % [
		UiKit.fmt(m.get("income", 0)), UiKit.fmt(m.get("power", 0))
	], 16, UiKit.GREEN, true)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(stats)

	var flavor := UiKit.label("Đã thêm vào bộ sưu tập và bắt đầu kiếm vàng cho bạn.", 13, UiKit.MUTED)
	flavor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(flavor)

	box.modulate.a = 0.0
	box.pivot_offset = Vector2(210, 215)
	box.scale = Vector2(0.85, 0.85)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(box, "modulate:a", 1.0, 0.22)
	tw.tween_property(box, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_burst(stage.size * 0.5, color, 18)


func _burst(center: Vector2, color: Color, count: int) -> void:
	for i in range(count):
		var dot := ColorRect.new()
		dot.color = color
		dot.size = Vector2(8, 8)
		dot.position = center - Vector2(4, 4)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(dot)
		var ang := randf() * TAU
		var d := randf_range(60.0, 170.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", center - Vector2(4, 4) + Vector2(cos(ang), sin(ang)) * d, 0.55)
		tw.tween_property(dot, "modulate:a", 0.0, 0.55)
		tw.chain().tween_callback(dot.queue_free)


func on_show() -> void:
	_refresh()
