extends Control

## Điều phối toàn game: top bar, thanh điều hướng, chuyển màn hình.

const UiKit = preload("res://scripts/ui/ui_kit.gd")
const Art = preload("res://scripts/gen/art.gd")
const TownScreen = preload("res://scripts/screens/town.gd")
const AdventureScreen = preload("res://scripts/screens/adventure.gd")
const HatcheryScreen = preload("res://scripts/screens/hatchery.gd")
const UpgradesScreen = preload("res://scripts/screens/upgrades.gd")
const CollectionScreen = preload("res://scripts/screens/collection.gd")

const NAV_ITEMS := [
	["town", "Thị Trấn"],
	["adventure", "Phiêu Lưu"],
	["hatchery", "Ấp Trứng"],
	["upgrades", "Nâng Cấp"],
	["collection", "Bộ Sưu Tập"],
]

var screens: Dictionary = {}
var screen_root: Control
var coins_label: Label
var income_label: Label
var nav_buttons: Dictionary = {}
var current := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	Game.coins_changed.connect(_refresh_top)
	Game.eggs_changed.connect(_refresh_top)
	Game.roster_changed.connect(_refresh_top)
	Game.navigate.connect(show_screen)
	show_screen("town")
	_refresh_top()
	if OS.get_cmdline_user_args().has("--smoke"):
		_run_smoke_test.call_deferred()
	if OS.get_cmdline_user_args().has("--shot"):
		_capture_shots.call_deferred()


func _build() -> void:
	var base := ColorRect.new()
	base.color = UiKit.BG
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	screen_root = Control.new()
	screen_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen_root)

	screens["town"] = TownScreen.new()
	screens["adventure"] = AdventureScreen.new()
	screens["hatchery"] = HatcheryScreen.new()
	screens["upgrades"] = UpgradesScreen.new()
	screens["collection"] = CollectionScreen.new()
	for key in screens.keys():
		var s: Control = screens[key]
		s.visible = false
		s.set_anchors_preset(Control.PRESET_FULL_RECT)
		screen_root.add_child(s)

	_build_topbar()
	_build_nav()


func _build_topbar() -> void:
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 68
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.035, 0.065, 0.94)
	sb.border_color = UiKit.BORDER
	sb.border_width_bottom = 2
	top.add_theme_stylebox_override("panel", sb)
	add_child(top)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 26)
	m.add_theme_constant_override("margin_right", 26)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(m)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)

	var coin := TextureRect.new()
	coin.texture = Art.coin_texture()
	coin.custom_minimum_size = Vector2(30, 30)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(coin)

	coins_label = UiKit.label("0", 26, UiKit.GOLD, true)
	coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(coins_label)

	income_label = UiKit.label("+0/giây", 16, UiKit.GREEN)
	income_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(income_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(spacer)

	var title := UiKit.label("EGG PIXEL", 22, UiKit.MUTED, true)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(title)


func _build_nav() -> void:
	var nav := PanelContainer.new()
	nav.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav.offset_top = -86
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.035, 0.065, 0.94)
	sb.border_color = UiKit.BORDER
	sb.border_width_top = 2
	nav.add_theme_stylebox_override("panel", sb)
	add_child(nav)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_child(m)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)

	for item in NAV_ITEMS:
		var id: String = item[0]
		var b := UiKit.ghost_button(item[1], 18, UiKit.GOLD, Vector2(0, 54))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(show_screen.bind(id))
		h.add_child(b)
		nav_buttons[id] = b


func show_screen(id: String) -> void:
	if not screens.has(id):
		return
	for key in screens.keys():
		screens[key].visible = key == id
	current = id
	for key in nav_buttons.keys():
		UiKit.apply_style(nav_buttons[key], UiKit.GOLD, key != id)
	var s: Control = screens[id]
	if s.has_method("on_show"):
		s.on_show()


func _refresh_top() -> void:
	if coins_label == null:
		return
	coins_label.text = UiKit.fmt(Game.coins)
	income_label.text = "+%s/giây" % UiKit.fmt(Game.income_per_sec())
	var total_eggs := 0
	for k in Game.eggs.keys():
		total_eggs += int(Game.eggs[k])
	var hb: Button = nav_buttons.get("hatchery")
	if hb != null:
		hb.text = "Ấp Trứng (%d)" % total_eggs if total_eggs > 0 else "Ấp Trứng"


# ------------------------------------------------------------ kiểm thử tự động

func _run_smoke_test() -> void:
	await get_tree().process_frame
	print("[SMOKE] start | coins=", Game.coins, " income=", Game.income_per_sec())
	for tid in ["common", "rare", "epic", "legendary"]:
		Game.eggs[tid] = 2
	Game.eggs_changed.emit()
	for tid in ["common", "rare", "epic", "legendary"]:
		var m := Game.hatch(tid)
		assert(not m.is_empty(), "hatch that bai: " + tid)
		print("[SMOKE] hatch ", tid, " -> ", m.get("name", "?"), " income=", m.get("income", 0), " power=", m.get("power", 0))
	print("[SMOKE] roster=", Game.monsters.size(), " income=", Game.income_per_sec())

	Game.add_coins(5000)
	for uid in ["damage", "speed", "vitality", "luck"]:
		var ok := Game.buy_upgrade(uid)
		print("[SMOKE] upgrade ", uid, " ok=", ok, " lvl=", Game.upgrade_level(uid))
	assert(Game.hero_damage() > 8.0, "nang cap sat thuong khong co tac dung")
	assert(Game.hero_max_hp() > 100, "nang cap mau khong co tac dung")

	for sid in screens.keys():
		show_screen(sid)
		await get_tree().process_frame
		print("[SMOKE] screen ok: ", sid)

	show_screen("adventure")
	var adv = screens["adventure"]
	adv.start_run()
	for i in range(1500):
		await get_tree().process_frame
	print("[SMOKE] adventure | wave=", adv.wave, " alive=", adv.monsters.size(), " kills=", adv.kills, " eggs=", adv.eggs_earned, " hp=", adv.hero_hp)
	adv._try_strike(Vector2(1100.0, 500.0))
	assert(adv.strike_cd > 0.0, "don manh khong kich hoat")
	adv.end_run("retreat")
	assert(adv.overlay.visible, "khong hien bang ket thuc")
	adv.start_run()
	assert(not adv.overlay.visible, "bang ket thuc khong an di")
	print("[SMOKE] strike + end/restart ok")

	Game.save_game()
	var before := Game.monsters.size()
	var loaded := Game.load_game()
	assert(loaded, "load save that bai")
	assert(Game.monsters.size() == before, "so quai sau load khong khop")
	print("[SMOKE] save/load ok | monsters=", Game.monsters.size())
	print("[SMOKE] DONE")
	get_tree().quit(0)


func _capture_shots() -> void:
	var dir := "C:/Users/Admin/AppData/Local/Temp/opencode/egg_shots"
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().process_frame

	show_screen("town")
	await _wait_seconds(0.3)
	await _save_shot(dir + "/01_town.png")

	show_screen("adventure")
	await _wait_seconds(4.0)
	await _save_shot(dir + "/02_adventure.png")

	for tid in ["common", "rare", "epic", "legendary"]:
		Game.eggs[tid] = 1
	Game.eggs_changed.emit()
	show_screen("hatchery")
	await _wait_seconds(0.3)
	await _save_shot(dir + "/03_hatchery.png")

	var hat: Control = screens["hatchery"]
	hat._hatch("epic")
	await _wait_seconds(1.6)
	await _save_shot(dir + "/04_hatch_result.png")

	show_screen("upgrades")
	await _wait_seconds(0.3)
	await _save_shot(dir + "/05_upgrades.png")

	show_screen("collection")
	await _wait_seconds(0.3)
	await _save_shot(dir + "/06_collection.png")

	print("[SHOT] done")
	get_tree().quit(0)


func _wait_seconds(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("[SHOT] ", path, " err=", err)
