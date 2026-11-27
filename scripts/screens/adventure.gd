extends Control

## Màn phiêu lưu: anh hùng tự đánh, quái lao vào, click chuột để tung đòn mạnh.
## Hạ quái -> nhặt trứng -> về thị trấn ấp.

const UiKit = preload("res://scripts/ui/ui_kit.gd")
const Art = preload("res://scripts/gen/art.gd")
const DataDB = preload("res://scripts/core/data_db.gd")
const MonsterGen = preload("res://scripts/gen/monster_gen.gd")
const MonsterActor = preload("res://scripts/game/monster_actor.gd")

const GROUND_Y := 600.0
const HERO_X := 250.0
const SPAWN_X := 1240.0
const STRIKE_CD := 4.0
const STRIKE_RADIUS := 130.0

var world: Node2D
var fx: Node2D
var hud: Control
var overlay: Control
var overlay_title: Label
var overlay_body: Label

var hero_node: Node2D
var hero_sprite: Sprite2D
var hp_bar: Control
var hp_text: Label
var wave_label: Label
var wave_sub: Label
var strike_label: Label
var egg_label: Label
var coin_label: Label

var monsters: Array = []
var projectiles: Array = []
var rng := RandomNumberGenerator.new()

var running := false
var wave := 0
var spawn_left := 0
var spawn_timer := 0.0
var wave_break := 0.0
var wave_active := false
var hero_hp := 0.0
var hero_max_hp := 100.0
var attack_timer := 0.0
var strike_cd := 0.0
var kills := 0
var eggs_earned := 0
var coins_earned := 0
var _t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	_build()


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = Art.bg_arena()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	world = Node2D.new()
	add_child(world)

	fx = Node2D.new()
	add_child(fx)

	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)

	_build_hud()
	_build_overlay()


func _build_hud() -> void:
	wave_label = UiKit.label("Đợt 1", 34, UiKit.TEXT, true)
	wave_label.position = Vector2(40, 84)
	hud.add_child(wave_label)

	wave_sub = UiKit.label("Kẻ địch: 0", 15, UiKit.MUTED)
	wave_sub.position = Vector2(42, 126)
	hud.add_child(wave_sub)

	hp_bar = UiKit.bar(340, 26, UiKit.GREEN)
	hp_bar.position = Vector2(470, 90)
	hud.add_child(hp_bar)

	hp_text = UiKit.label("100 / 100", 15, UiKit.TEXT, true)
	hp_text.position = Vector2(470, 93)
	hp_text.custom_minimum_size = Vector2(340, 20)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(hp_text)

	var retreat := UiKit.ghost_button("Rút lui", 16, UiKit.RED, Vector2(136, 44))
	retreat.position = Vector2(1104, 86)
	retreat.pressed.connect(_on_retreat)
	hud.add_child(retreat)

	egg_label = UiKit.label("Trứng: 0", 18, UiKit.PURPLE, true)
	egg_label.position = Vector2(40, 566)
	hud.add_child(egg_label)

	coin_label = UiKit.label("Vàng: +0", 18, UiKit.GOLD, true)
	coin_label.position = Vector2(180, 566)
	hud.add_child(coin_label)

	strike_label = UiKit.label("Chuột trái: Đòn mạnh", 15, UiKit.MUTED)
	strike_label.position = Vector2(40, 596)
	hud.add_child(strike_label)


func _build_overlay() -> void:
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var card := UiKit.panel(Color("#171724"), 14, 2, Color("#4a3a5a"))
	card.custom_minimum_size = Vector2(520, 400)
	center.add_child(card)

	var m := UiKit.margin(null, 30, 26, 30, 26)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)

	overlay_title = UiKit.label("KẾT THÚC", 30, UiKit.TEXT, true)
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(overlay_title)

	overlay_body = UiKit.label("", 18, UiKit.MUTED)
	overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_body.custom_minimum_size = Vector2(0, 170)
	v.add_child(overlay_body)

	var again := UiKit.button("ĐI LẠI", 22, UiKit.GOLD, Vector2(0, 60))
	again.pressed.connect(func(): start_run())
	v.add_child(again)

	var home := UiKit.ghost_button("Về thị trấn", 17, UiKit.BLUE, Vector2(0, 48))
	home.pressed.connect(func(): Game.navigate.emit("town"))
	v.add_child(home)


# ------------------------------------------------------------ vòng lặp

func on_show() -> void:
	if not running:
		start_run()


func start_run() -> void:
	_clear_all()
	wave = 0
	kills = 0
	eggs_earned = 0
	coins_earned = 0
	hero_max_hp = float(Game.hero_max_hp())
	hero_hp = hero_max_hp
	attack_timer = 0.0
	strike_cd = 0.0
	wave_active = false
	wave_break = 1.0
	spawn_left = 0
	running = true
	overlay.visible = false
	Game.runs += 1
	Game.save_game()
	_create_hero()
	wave_label.text = "Đợt 1"
	wave_sub.text = "Chuẩn bị..."
	_update_hud()


func _create_hero() -> void:
	hero_node = Node2D.new()
	hero_node.position = Vector2(HERO_X, GROUND_Y)
	hero_sprite = Sprite2D.new()
	hero_sprite.texture = Art.hero_texture()
	hero_sprite.centered = true
	hero_sprite.offset = Vector2(0, -14)
	hero_sprite.scale = Vector2(6, 6)
	hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero_node.add_child(hero_sprite)
	world.add_child(hero_node)


func _process(delta: float) -> void:
	if not running or not is_visible_in_tree():
		return
	_t += delta
	strike_cd = maxf(0.0, strike_cd - delta)

	if hero_sprite != null:
		hero_sprite.position.y = sin(_t * 3.0) * 2.0

	_update_waves(delta)
	_update_hero_attack(delta)
	_update_monsters(delta)
	_update_projectiles(delta)
	_update_hud()


func _update_waves(delta: float) -> void:
	if wave_active:
		if spawn_left > 0:
			spawn_timer -= delta
			if spawn_timer <= 0.0:
				_spawn_monster(false)
				spawn_left -= 1
				spawn_timer = maxf(0.32, 1.15 - float(wave) * 0.045)
		elif monsters.is_empty():
			wave_active = false
			wave_break = 1.4
			hero_hp = minf(hero_max_hp, hero_hp + hero_max_hp * 0.06)
	else:
		wave_break -= delta
		if wave_break <= 0.0:
			_next_wave()


func _next_wave() -> void:
	wave += 1
	if wave > Game.best_wave:
		Game.best_wave = wave
	spawn_left = mini(3 + int(float(wave) * 0.7), 9)
	spawn_timer = 0.5
	wave_active = true
	wave_label.text = "Đợt %d" % wave
	wave_sub.text = "Kẻ địch: %d" % (spawn_left + (1 if wave % 5 == 0 else 0))
	if wave % 5 == 0:
		_spawn_monster(true)


func _spawn_monster(boss: bool) -> void:
	var ti := 0
	if boss:
		ti = 3
	elif wave >= 8 and rng.randf() < 0.12:
		ti = 2
	elif wave >= 3 and rng.randf() < 0.35:
		ti = 1
	var tier_id := String(DataDB.egg_tiers()[ti]["id"])
	var data := MonsterGen.generate(tier_id, rng)

	var hp := 18.0 * pow(1.16, float(wave - 1))
	var dmg := 4.0 + float(wave) * 1.2
	var speed := rng.randf_range(38.0, 58.0) + float(wave) * 0.6
	var sm := 4.0
	if boss:
		hp *= 8.0
		dmg *= 2.0
		speed *= 0.8
		sm = 6.0

	var m := MonsterActor.new()
	m.setup(data, sm, hp, dmg, speed, boss)
	m.position = Vector2(SPAWN_X + rng.randf_range(0.0, 60.0), GROUND_Y + rng.randf_range(-6.0, 6.0))
	world.add_child(m)
	monsters.append(m)


func _update_hero_attack(delta: float) -> void:
	attack_timer -= delta
	if attack_timer > 0.0:
		return
	var target := _nearest_monster()
	if target == null:
		return
	attack_timer = Game.hero_attack_cd()
	_fire_projectile(target)
	_punch_hero()


func _nearest_monster() -> Node2D:
	var best: Node2D = null
	var best_d := 99999.0
	for m in monsters:
		if m.dead:
			continue
		var d: float = absf(m.position.x - HERO_X)
		if d < best_d:
			best_d = d
			best = m
	return best


func _fire_projectile(target: Node2D) -> void:
	var node := Node2D.new()
	node.position = Vector2(HERO_X + 34.0, GROUND_Y - 110.0)
	var sp := Sprite2D.new()
	sp.texture = Art.orb_texture(Color("#ffd06a"))
	sp.scale = Vector2(4, 4)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_child(sp)
	fx.add_child(node)

	var dir: Vector2 = (target.center_point() - node.position).normalized()
	projectiles.append({
		"node": node,
		"vel": dir * 820.0,
		"dmg": Game.hero_damage(),
		"life": 1.8,
	})


func _punch_hero() -> void:
	if hero_node == null:
		return
	var tw := create_tween()
	tw.tween_property(hero_node, "position:x", HERO_X + 12.0, 0.06)
	tw.tween_property(hero_node, "position:x", HERO_X, 0.12)


func _update_monsters(delta: float) -> void:
	for m in monsters.duplicate():
		if m.dead:
			_kill_monster(m)
			continue
		var gap: float = HERO_X - m.position.x
		if gap > 78.0:
			m.position.x += m.speed * delta
		else:
			m.attack_timer -= delta
			if m.attack_timer <= 0.0:
				m.attack_timer = m.attack_cd
				_damage_hero(m.dmg)


func _update_projectiles(delta: float) -> void:
	for p in projectiles.duplicate():
		var node: Node2D = p["node"]
		if not is_instance_valid(node):
			projectiles.erase(p)
			continue
		node.position += p["vel"] * delta
		p["life"] = float(p["life"]) - delta

		var hit_done := false
		for m in monsters:
			if m.dead:
				continue
			if node.position.distance_to(m.center_point()) < 34.0:
				m.hit(float(p["dmg"]))
				_float_text(str(int(round(float(p["dmg"])))), m.center_point() + Vector2(0, -18), Color.WHITE, 18)
				_spawn_burst(node.position, Color("#ffd06a"), 4, 26.0)
				hit_done = true
				break

		if hit_done or float(p["life"]) <= 0.0 or node.position.x > 1320.0:
			node.queue_free()
			projectiles.erase(p)


func _damage_hero(amount: float) -> void:
	if not running:
		return
	hero_hp -= amount
	_float_text("-" + str(int(round(amount))), Vector2(HERO_X, GROUND_Y - 170.0), UiKit.RED, 20)
	if hero_sprite != null:
		hero_sprite.modulate = Color(2.4, 0.5, 0.5)
		var tw := create_tween()
		tw.tween_property(hero_sprite, "modulate", Color.WHITE, 0.2)
	if hero_hp <= 0.0:
		hero_hp = 0.0
		end_run("dead")


func _kill_monster(m: Node2D) -> void:
	if not monsters.has(m):
		return
	monsters.erase(m)
	var pos := m.position + Vector2(0, -70)
	var boss: bool = m.is_boss
	var color := Color("#c46bff") if boss else Color("#ff8a6a")
	_spawn_burst(pos, color, 10 if boss else 7, 60.0)
	m.queue_free()

	kills += 1
	Game.total_kills += 1
	var gold := 2 + int(float(wave) * 0.5)
	coins_earned += gold
	Game.add_coins(gold)

	var tier := _roll_egg(boss)
	if tier != "":
		Game.add_egg(tier)
		eggs_earned += 1
		var td := DataDB.egg_tier(tier)
		_float_text("+1 " + String(td.get("name", "Trứng")), pos + Vector2(0, -26), DataDB.color_of(String(td.get("color", "#9bd35a"))), 19)


func _roll_egg(boss: bool) -> String:
	if boss:
		return "legendary" if rng.randf() < 0.4 else "epic"
	var chance := 0.35 + Game.luck_bonus()
	if rng.randf() > chance:
		return ""
	var w := float(wave)
	var weights := {
		"common": maxf(15.0, 100.0 - w * 6.0),
		"rare": 22.0 + w * 2.0,
		"epic": maxf(0.0, (w - 2.0) * 2.5),
		"legendary": maxf(0.0, (w - 7.0) * 1.2),
	}
	var total := 0.0
	for k in weights.keys():
		total += float(weights[k])
	var r := rng.randf() * total
	for k in ["common", "rare", "epic", "legendary"]:
		r -= float(weights[k])
		if r <= 0.0:
			return k
	return "common"


# ------------------------------------------------------------ đòn mạnh

func _gui_input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_try_strike(mb.position)


func _try_strike(pos: Vector2) -> void:
	if strike_cd > 0.0:
		return
	strike_cd = STRIKE_CD

	var ring := Sprite2D.new()
	ring.texture = Art.ring_texture(Color("#ffd06a"))
	ring.position = pos
	ring.scale = Vector2(0.45, 0.45)
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.add_child(ring)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(3.4, 3.4), 0.32)
	tw.tween_property(ring, "modulate:a", 0.0, 0.32)
	tw.chain().tween_callback(ring.queue_free)

	var dmg := Game.hero_damage() * 3.5
	var hits := 0
	for m in monsters:
		if m.dead:
			continue
		if pos.distance_to(m.center_point()) <= STRIKE_RADIUS:
			m.hit(dmg)
			hits += 1
			_float_text(str(int(round(dmg))), m.center_point() + Vector2(0, -20), UiKit.GOLD, 22)
	if hits == 0:
		_spawn_burst(pos, Color("#ffd06a"), 5, 30.0)


# ------------------------------------------------------------ kết thúc

func _on_retreat() -> void:
	if running:
		end_run("retreat")


func end_run(reason: String) -> void:
	if not running:
		return
	running = false
	Game.save_game()
	_clear_all()
	overlay.visible = true
	if reason == "dead":
		overlay_title.text = "BẠN ĐÃ GỤC NGÃ"
		overlay_title.add_theme_color_override("font_color", UiKit.RED)
	else:
		overlay_title.text = "KẾT THÚC CHUYẾN ĐI"
		overlay_title.add_theme_color_override("font_color", UiKit.TEXT)
	overlay_body.text = "Đợt đạt được: %d\nQuái hạ gục: %d\nTrứng nhặt được: %d\nVàng kiếm được: %d\n\nTổng thu nhập hiện tại: +%s/giây" % [
		wave, kills, eggs_earned, coins_earned, UiKit.fmt(Game.income_per_sec())
	]


func _clear_all() -> void:
	for m in monsters:
		if is_instance_valid(m):
			m.queue_free()
	monsters.clear()
	for p in projectiles:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	projectiles.clear()
	if hero_node != null:
		hero_node.queue_free()
		hero_node = null
		hero_sprite = null


# ------------------------------------------------------------ hiệu ứng

func _update_hud() -> void:
	if hp_bar == null:
		return
	UiKit.set_bar(hp_bar, hero_hp / maxf(1.0, hero_max_hp))
	hp_text.text = "%d / %d" % [int(ceil(hero_hp)), int(hero_max_hp)]
	egg_label.text = "Trứng: %d" % eggs_earned
	coin_label.text = "Vàng: +%d" % coins_earned
	if strike_cd <= 0.0:
		strike_label.text = "Chuột trái: Đòn mạnh (sẵn sàng)"
		strike_label.add_theme_color_override("font_color", UiKit.GOLD)
	else:
		strike_label.text = "Đòn mạnh hồi %.1fs" % strike_cd
		strike_label.add_theme_color_override("font_color", UiKit.MUTED)
	if wave_active:
		wave_sub.text = "Kẻ địch còn lại: %d" % (spawn_left + monsters.size())
	else:
		wave_sub.text = "Đợt tiếp theo sau %.1fs" % maxf(0.0, wave_break)


func _float_text(text: String, pos: Vector2, color: Color, size: int = 20) -> void:
	if hud == null:
		return
	var l := UiKit.label(text, size, color, true)
	l.position = pos - Vector2(60, 16)
	l.custom_minimum_size = Vector2(120, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 54.0, 0.75)
	tw.tween_property(l, "modulate:a", 0.0, 0.75)
	tw.chain().tween_callback(l.queue_free)


func _spawn_burst(pos: Vector2, color: Color, count: int, dist: float) -> void:
	for i in range(count):
		var dot := Sprite2D.new()
		dot.texture = Art.dot_texture()
		dot.modulate = color
		dot.position = pos
		dot.scale = Vector2(3, 3)
		dot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fx.add_child(dot)
		var ang := rng.randf() * TAU
		var d := rng.randf_range(dist * 0.4, dist)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", pos + Vector2(cos(ang), sin(ang)) * d, 0.45)
		tw.tween_property(dot, "modulate:a", 0.0, 0.45)
		tw.chain().tween_callback(dot.queue_free)
