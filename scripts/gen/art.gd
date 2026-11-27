extends RefCounted

## Toàn bộ đồ họa placeholder được vẽ bằng code (Image -> ImageTexture).
## Mọi texture đều là pixel art thô, scale nguyên bằng nearest-neighbor.

const DataDB = preload("res://scripts/core/data_db.gd")

const OUTLINE := Color(0.07, 0.05, 0.11, 1.0)

static var _cache: Dictionary = {}


# ============================================================ primitives

static func _img(w: int, h: int) -> Image:
	var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	return im


static func _alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


static func _blend(im: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height():
		return
	if c.a >= 0.995:
		im.set_pixel(x, y, c)
		return
	var d := im.get_pixel(x, y)
	var a := c.a + d.a * (1.0 - c.a)
	if a <= 0.002:
		return
	var out := Color(
		(c.r * c.a + d.r * d.a * (1.0 - c.a)) / a,
		(c.g * c.a + d.g * d.a * (1.0 - c.a)) / a,
		(c.b * c.a + d.b * d.a * (1.0 - c.a)) / a,
		a
	)
	im.set_pixel(x, y, out)


static func _ellipse(im: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	var x0 := int(floor(cx - rx))
	var x1 := int(ceil(cx + rx))
	var y0 := int(floor(cy - ry))
	var y1 := int(ceil(cy + ry))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var nx := (float(x) + 0.5 - cx) / rx
			var ny := (float(y) + 0.5 - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				_blend(im, x, y, c)


static func _rect(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_blend(im, xx, yy, c)


static func _tri(im: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var minx := int(floor(minf(a.x, minf(b.x, c.x))))
	var maxx := int(ceil(maxf(a.x, maxf(b.x, c.x))))
	var miny := int(floor(minf(a.y, minf(b.y, c.y))))
	var maxy := int(ceil(maxf(a.y, maxf(b.y, c.y))))
	for y in range(miny, maxy + 1):
		for x in range(minx, maxx + 1):
			if _in_tri(Vector2(float(x) + 0.5, float(y) + 0.5), a, b, c):
				_blend(im, x, y, col)


static func _in_tri(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1 := _cross(p - a, b - a)
	var d2 := _cross(p - b, c - b)
	var d3 := _cross(p - c, a - c)
	var has_neg := d1 < 0.0 or d2 < 0.0 or d3 < 0.0
	var has_pos := d1 > 0.0 or d2 > 0.0 or d3 > 0.0
	return not (has_neg and has_pos)


static func _cross(a: Vector2, b: Vector2) -> float:
	return a.x * b.y - a.y * b.x


# ============================================================ quái

static func palette_for(m: Dictionary) -> Dictionary:
	var el := DataDB.element(String(m.get("element", "fire")))
	var main := DataDB.color_of(String(el.get("main", "#ff7a3c")), Color.ORANGE)
	var sub := DataDB.color_of(String(el.get("sub", "#ffd08a")), Color.WHITE)
	var dark := DataDB.color_of(String(el.get("dark", "#8c2a10")), Color.BLACK)
	var glow := DataDB.color_of(String(el.get("glow", "#ffb066")), Color.YELLOW)
	var ti := int(m.get("tier_index", 0))
	if ti >= 2:
		main = main.lightened(0.06 * float(ti - 1))
		glow = glow.lightened(0.10)
	return {"main": main, "sub": sub, "dark": dark, "glow": glow, "light": main.lightened(0.35)}


static func monster_texture(m: Dictionary) -> Texture2D:
	var key := "m%d" % int(m.get("seed", 0))
	if _cache.has(key):
		return _cache[key]

	var p := palette_for(m)
	var im := _img(32, 32)
	var parts: Dictionary = m.get("parts", {})
	var ti := int(m.get("tier_index", 0))
	var body := int(parts.get("body", 0))
	var br := _body_radius(body)
	var cx := 16.0
	var cy := 29.0 - br.y

	if bool(parts.get("aura", false)):
		_ellipse(im, cx, cy, br.x + 7.0, br.y + 7.0, _alpha(p["glow"], 0.10))
		_ellipse(im, cx, cy, br.x + 4.0, br.y + 4.0, _alpha(p["glow"], 0.14))
	if bool(parts.get("wing", false)):
		_wing(im, cx, cy, br, p, -1.0)
		_wing(im, cx, cy, br, p, 1.0)
	_tail(im, cx, cy, br, p, int(parts.get("tail", 0)))
	if body == 4:
		_spikes(im, cx, cy, br, p)

	# thân: viền tối trước, rồi màu chính
	_ellipse(im, cx, cy, br.x + 1.0, br.y + 1.0, OUTLINE)
	_ellipse(im, cx, cy, br.x, br.y, p["main"])
	# khối sáng trên-trái + bụng
	_ellipse(im, cx - br.x * 0.28, cy - br.y * 0.34, br.x * 0.46, br.y * 0.38, _alpha(p["light"], 0.55))
	_ellipse(im, cx, cy + br.y * 0.46, br.x * 0.55, br.y * 0.34, _alpha(p["sub"], 0.90))

	_feet(im, cx, cy, br, p, int(parts.get("feet", 0)))
	_horns(im, cx, cy - br.y, int(parts.get("horn", 0)), p)
	_eyes(im, cx, cy, int(parts.get("eyes", 0)), p)
	_mouth(im, cx, cy + br.y * 0.38, p, ti)
	if ti >= 3:
		_sparkles(im, p)

	var tex := ImageTexture.create_from_image(im)
	_cache[key] = tex
	return tex


static func _body_radius(body: int) -> Vector2:
	match body:
		0:
			return Vector2(9.0, 8.0)
		1:
			return Vector2(7.0, 10.0)
		2:
			return Vector2(11.0, 6.5)
		3:
			return Vector2(8.5, 8.5)
		_:
			return Vector2(8.0, 8.0)


static func _wing(im: Image, cx: float, cy: float, br: Vector2, p: Dictionary, dir: float) -> void:
	var x := cx + dir * (br.x - 1.0)
	var y := cy - br.y * 0.30
	var root := Vector2(x, y - 2.0)
	var tip := Vector2(x + dir * 9.0, y - 6.0)
	var low := Vector2(x + dir * 7.5, y + 5.0)
	var mid := Vector2(x + dir * 4.0, y - 1.0)
	_tri(im, root + Vector2(dir, 1.0), tip + Vector2(dir, 1.0), low + Vector2(dir, 1.0), OUTLINE)
	_tri(im, root, tip, low, _alpha(p["sub"], 0.95))
	_tri(im, Vector2(x, y + 1.0), mid, low + Vector2(0, -1), _alpha(p["dark"], 0.35))


static func _tail(im: Image, cx: float, cy: float, br: Vector2, p: Dictionary, variant: int) -> void:
	var base := Vector2(cx - br.x * 0.72, cy + br.y * 0.42)
	match variant:
		0:
			_tri(im, base, base + Vector2(-6.0, 3.0), base + Vector2(-2.0, 6.0), p["dark"])
		1:
			_tri(im, base, base + Vector2(-7.0, -2.0), base + Vector2(-4.0, 4.0), p["main"])
		_:
			_ellipse(im, base.x - 3.0, base.y + 1.0, 3.0, 3.0, p["dark"])
			_ellipse(im, base.x - 3.0, base.y + 0.5, 1.8, 1.8, p["sub"])


static func _spikes(im: Image, cx: float, cy: float, br: Vector2, p: Dictionary) -> void:
	for i in range(5):
		var a := PI + PI * (float(i) + 0.5) / 5.0
		var base := Vector2(cx + cos(a) * br.x * 0.85, cy + sin(a) * br.y * 0.85)
		var tip := base + Vector2(cos(a), sin(a)) * 4.5
		_tri(im, base + Vector2(-2.0, 0.0), tip, base + Vector2(2.0, 0.0), p["dark"])
		_tri(im, base + Vector2(-1.2, 0.0), tip * 0.92 + base * 0.08, base + Vector2(1.2, 0.0), p["sub"])


static func _feet(im: Image, cx: float, cy: float, br: Vector2, p: Dictionary, variant: int) -> void:
	var y := cy + br.y - 1.0
	var dx := br.x * 0.55
	for s in [-1.0, 1.0]:
		_ellipse(im, cx + s * dx, y, 3.0, 2.0, OUTLINE)
		var col: Color = p["sub"] if variant == 1 else p["main"]
		_ellipse(im, cx + s * dx, y - 0.5, 2.2, 1.3, col)


static func _horns(im: Image, cx: float, base_y: float, variant: int, p: Dictionary) -> void:
	match variant:
		0:
			pass
		1:
			for s in [-1.0, 1.0]:
				var b := Vector2(cx + s * 4.5, base_y + 1.0)
				_tri(im, b + Vector2(-1.5, 0.0), b + Vector2(1.5, 0.0), b + Vector2(s * 2.5, -5.0), p["sub"])
				_tri(im, b + Vector2(-0.8, 0.0), b + Vector2(0.8, 0.0), b + Vector2(s * 2.0, -4.0), p["light"])
		2:
			for s in [-1.0, 1.0]:
				var b := Vector2(cx + s * 5.0, base_y + 1.0)
				_tri(im, b + Vector2(-2.0, 0.0), b + Vector2(2.0, 0.0), b + Vector2(s * 4.0, -7.0), OUTLINE)
				_tri(im, b + Vector2(-1.2, 0.0), b + Vector2(1.2, 0.0), b + Vector2(s * 3.2, -6.0), p["sub"])
		3:
			var b := Vector2(cx, base_y + 1.0)
			_tri(im, b + Vector2(-3.0, 0.0), b + Vector2(3.0, 0.0), b + Vector2(0.0, -9.0), OUTLINE)
			_tri(im, b + Vector2(-2.0, 0.0), b + Vector2(2.0, 0.0), b + Vector2(0.0, -8.0), p["light"])
		_:
			for i in range(3):
				var off := float(i - 1) * 4.0
				var b := Vector2(cx + off, base_y + 1.0)
				var hh := 5.0 if i == 1 else 3.5
				_tri(im, b + Vector2(-1.8, 0.0), b + Vector2(1.8, 0.0), b + Vector2(off * 0.15, -hh), p["sub"])


static func _eyes(im: Image, cx: float, cy: float, variant: int, p: Dictionary) -> void:
	var ey := cy - 1.5
	match variant:
		0:
			_eye(im, cx - 3.8, ey, 2.7, Vector2(0.4, 0.2))
			_eye(im, cx + 3.8, ey, 2.7, Vector2(0.4, 0.2))
		1:
			_eye(im, cx, ey, 4.0, Vector2(0.6, 0.3))
		2:
			_eye(im, cx - 4.0, ey, 2.5, Vector2(0.5, 0.5))
			_eye(im, cx + 4.0, ey, 2.5, Vector2(-0.5, 0.5))
			_rect(im, int(cx) - 7, int(ey) - 4, 4, 1, OUTLINE)
			_rect(im, int(cx) + 3, int(ey) - 4, 4, 1, OUTLINE)
		_:
			for s in [-1.0, 1.0]:
				_ellipse(im, cx + s * 3.8, ey, 2.4, 2.4, _alpha(p["glow"], 0.95))
				_rect(im, int(cx + s * 3.8) - 1, int(ey) - 1, 2, 2, Color.WHITE)


static func _eye(im: Image, x: float, y: float, r: float, look: Vector2) -> void:
	_ellipse(im, x, y, r + 0.6, r + 0.6, OUTLINE)
	_ellipse(im, x, y, r, r, Color.WHITE)
	_ellipse(im, x + look.x, y + look.y, r * 0.55, r * 0.55, OUTLINE)
	_blend(im, int(x + look.x - r * 0.5), int(y + look.y - r * 0.5), Color(1, 1, 1, 0.9))


static func _mouth(im: Image, cx: float, y: float, p: Dictionary, tier: int) -> void:
	var x := int(cx) - 2
	if tier >= 2:
		_rect(im, x, int(y), 5, 1, OUTLINE)
		_rect(im, x + 1, int(y) + 1, 1, 1, Color.WHITE)
		_rect(im, x + 3, int(y) + 1, 1, 1, Color.WHITE)
	else:
		_rect(im, x, int(y), 4, 1, OUTLINE)


static func _sparkles(im: Image, p: Dictionary) -> void:
	var c := _alpha(p["glow"], 0.9)
	for pt: Vector2 in [Vector2(4, 6), Vector2(28, 9), Vector2(6, 26), Vector2(27, 25)]:
		_rect(im, int(pt.x), int(pt.y) - 1, 1, 3, c)
		_rect(im, int(pt.x) - 1, int(pt.y), 3, 1, c)


# ============================================================ trứng

static func egg_texture(tier: Dictionary, variant: int = 0) -> Texture2D:
	var key := "egg_%s_%d" % [String(tier.get("id", "common")), variant]
	if _cache.has(key):
		return _cache[key]

	var im := _img(24, 28)
	var main := DataDB.color_of(String(tier.get("color", "#9bd35a")), Color.GREEN)
	var dark := DataDB.color_of(String(tier.get("color_dark", "#4f7a24")), Color.DARK_GREEN)
	var accent := DataDB.color_of(String(tier.get("accent", "#e7ffb0")), Color.WHITE)

	_ellipse(im, 12.0, 17.0, 8.6, 9.6, OUTLINE)
	_ellipse(im, 12.0, 10.5, 6.6, 6.6, OUTLINE)
	_ellipse(im, 12.0, 17.0, 7.6, 8.6, dark)
	_ellipse(im, 12.0, 10.5, 5.6, 5.6, dark)
	_ellipse(im, 12.0, 17.0, 6.8, 7.8, main)
	_ellipse(im, 12.0, 10.5, 4.8, 4.8, main)
	_ellipse(im, 9.0, 12.0, 2.2, 3.0, _alpha(Color.WHITE, 0.42))

	match variant % 4:
		0:
			for pt: Vector2 in [Vector2(9, 16), Vector2(15, 20), Vector2(16, 13)]:
				_ellipse(im, pt.x, pt.y, 1.6, 1.6, accent)
		1:
			_rect(im, 6, 18, 12, 2, _alpha(accent, 0.85))
			_rect(im, 7, 13, 10, 1, _alpha(accent, 0.60))
		2:
			_tri(im, Vector2(12, 14), Vector2(16, 19), Vector2(8, 19), _alpha(accent, 0.85))
			_tri(im, Vector2(12, 21), Vector2(15, 24), Vector2(9, 24), _alpha(accent, 0.50))
		_:
			_ellipse(im, 12.0, 15.0, 11.0, 12.0, _alpha(accent, 0.10))
			for pt: Vector2 in [Vector2(12, 7), Vector2(18, 14), Vector2(7, 21), Vector2(17, 23)]:
				_rect(im, int(pt.x), int(pt.y) - 1, 1, 3, accent)
				_rect(im, int(pt.x) - 1, int(pt.y), 3, 1, accent)

	var tex := ImageTexture.create_from_image(im)
	_cache[key] = tex
	return tex


# ============================================================ nhân vật & fx

static func hero_texture() -> Texture2D:
	if _cache.has("hero"):
		return _cache["hero"]
	var im := _img(20, 28)
	var steel := Color("#8fa3c8")
	var steel_d := Color("#4a5a7a")
	var gold := Color("#ffc93c")
	var skin := Color("#f0c090")
	var cape := Color("#c8404a")

	_tri(im, Vector2(4, 12), Vector2(2, 24), Vector2(8, 20), cape)
	_rect(im, 7, 22, 3, 5, steel_d)
	_rect(im, 11, 22, 3, 5, steel_d)
	_rect(im, 6, 26, 4, 2, OUTLINE)
	_rect(im, 11, 26, 4, 2, OUTLINE)
	_rect(im, 6, 12, 9, 10, OUTLINE)
	_rect(im, 7, 13, 7, 8, steel)
	_rect(im, 7, 19, 7, 2, gold)
	_rect(im, 5, 12, 3, 3, gold)
	_rect(im, 13, 12, 3, 3, gold)
	_rect(im, 8, 6, 6, 6, OUTLINE)
	_rect(im, 9, 7, 4, 4, skin)
	_rect(im, 7, 3, 8, 4, OUTLINE)
	_rect(im, 8, 4, 6, 2, steel)
	_rect(im, 8, 6, 6, 1, steel_d)
	_rect(im, 11, 2, 2, 3, cape)
	_rect(im, 11, 8, 1, 2, OUTLINE)
	_rect(im, 2, 13, 4, 7, OUTLINE)
	_rect(im, 3, 14, 2, 5, Color("#5a7ab0"))
	_rect(im, 16, 8, 2, 12, OUTLINE)
	_rect(im, 16, 9, 1, 10, Color("#dfe8ff"))
	_rect(im, 15, 12, 4, 1, gold)

	var tex := ImageTexture.create_from_image(im)
	_cache["hero"] = tex
	return tex


static func coin_texture() -> Texture2D:
	if _cache.has("coin"):
		return _cache["coin"]
	var im := _img(12, 12)
	_ellipse(im, 6.0, 6.0, 5.5, 5.5, Color("#8a5a00"))
	_ellipse(im, 6.0, 6.0, 4.5, 4.5, Color("#ffc93c"))
	_ellipse(im, 5.4, 5.2, 2.8, 2.8, Color("#ffe38a"))
	_rect(im, 5, 4, 1, 5, Color("#c08a10"))
	var tex := ImageTexture.create_from_image(im)
	_cache["coin"] = tex
	return tex


static func orb_texture(color: Color = Color("#ffd06a")) -> Texture2D:
	var key := "orb_" + color.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var im := _img(10, 10)
	_ellipse(im, 5.0, 5.0, 4.6, 4.6, _alpha(color, 0.22))
	_ellipse(im, 5.0, 5.0, 2.8, 2.8, color)
	_ellipse(im, 4.2, 4.2, 1.2, 1.2, Color.WHITE)
	var tex := ImageTexture.create_from_image(im)
	_cache[key] = tex
	return tex


static func dot_texture() -> Texture2D:
	if _cache.has("dot"):
		return _cache["dot"]
	var im := _img(4, 4)
	_rect(im, 0, 0, 4, 4, Color.WHITE)
	var tex := ImageTexture.create_from_image(im)
	_cache["dot"] = tex
	return tex


static func ring_texture(color: Color = Color("#ffd06a")) -> Texture2D:
	var key := "ring_" + color.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var im := _img(64, 64)
	for y in range(64):
		for x in range(64):
			var d := Vector2(float(x) + 0.5 - 32.0, float(y) + 0.5 - 32.0).length()
			if d > 21.0 and d < 31.0:
				var a := 1.0 - absf(d - 26.0) / 5.0
				_blend(im, x, y, _alpha(color, a * 0.85))
	var tex := ImageTexture.create_from_image(im)
	_cache[key] = tex
	return tex


# ============================================================ nền

static func bg_arena() -> Texture2D:
	if _cache.has("bg_arena"):
		return _cache["bg_arena"]
	var im := _img(320, 180)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	var top := Color("#121830")
	var mid := Color("#2a2244")
	var horizon := Color("#4a3355")
	for y in range(0, 122):
		var t := float(y) / 122.0
		var c: Color
		if t < 0.55:
			c = top.lerp(mid, t / 0.55)
		else:
			c = mid.lerp(horizon, (t - 0.55) / 0.45)
		_rect(im, 0, y, 320, 1, c)

	for i in range(46):
		var x := rng.randi_range(0, 319)
		var y := rng.randi_range(2, 92)
		_blend(im, x, y, Color(1, 1, 1, rng.randf_range(0.25, 0.9)))

	_ellipse(im, 262.0, 34.0, 13.0, 13.0, Color(1, 0.96, 0.82, 0.10))
	_ellipse(im, 262.0, 34.0, 9.0, 9.0, Color("#fff3c8"))
	_ellipse(im, 259.0, 31.0, 3.0, 3.0, Color("#e8d9a8"))
	_ellipse(im, 266.0, 37.0, 2.0, 2.0, Color("#e8d9a8"))

	for x in range(320):
		var h := 108.0 + sin(float(x) * 0.031) * 9.0 + sin(float(x) * 0.011) * 6.0
		_rect(im, x, int(h), 1, 122 - int(h), Color("#2c2a4a"))
	for x in range(320):
		var h2 := 116.0 + sin(float(x) * 0.05 + 1.4) * 5.0
		_rect(im, x, int(h2), 1, 122 - int(h2), Color("#231f3d"))

	for i in range(16):
		var tx := float(rng.randi_range(0, 315))
		var base := 121.0 + rng.randf_range(-2.0, 1.0)
		var hh := rng.randf_range(14.0, 26.0)
		_tri(im, Vector2(tx, base - hh), Vector2(tx - 7.0, base), Vector2(tx + 7.0, base), Color("#151a2b"))
		_tri(im, Vector2(tx, base - hh * 0.62), Vector2(tx - 9.0, base - 1.0), Vector2(tx + 9.0, base - 1.0), Color("#1a2136"))

	_rect(im, 0, 121, 320, 59, Color("#1e2a1e"))
	for y in range(121, 180):
		for x in range(320):
			var r := rng.randf()
			if r < 0.05:
				_blend(im, x, y, Color(0, 0, 0, 0.20))
			elif r < 0.09:
				_blend(im, x, y, Color(0.55, 0.75, 0.45, 0.10))
	for i in range(140):
		var x := rng.randi_range(0, 319)
		var y := rng.randi_range(122, 178)
		_blend(im, x, y, Color(0.42, 0.62, 0.34, 0.35))

	var tex := ImageTexture.create_from_image(im)
	_cache["bg_arena"] = tex
	return tex


static func bg_town() -> Texture2D:
	if _cache.has("bg_town"):
		return _cache["bg_town"]
	var im := _img(320, 180)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242

	var top := Color("#171a36")
	var mid := Color("#3a2a4e")
	var horizon := Color("#6b4258")
	for y in range(0, 128):
		var t := float(y) / 128.0
		var c: Color
		if t < 0.5:
			c = top.lerp(mid, t / 0.5)
		else:
			c = mid.lerp(horizon, (t - 0.5) / 0.5)
		_rect(im, 0, y, 320, 1, c)

	for i in range(40):
		_blend(im, rng.randi_range(0, 319), rng.randi_range(2, 90), Color(1, 1, 1, rng.randf_range(0.2, 0.8)))

	_ellipse(im, 272.0, 30.0, 12.0, 12.0, Color(1, 0.94, 0.78, 0.10))
	_ellipse(im, 272.0, 30.0, 8.0, 8.0, Color("#ffeec0"))

	for x in range(320):
		var h := 116.0 + sin(float(x) * 0.024 + 0.8) * 8.0
		_rect(im, x, int(h), 1, 128 - int(h), Color("#332a4a"))

	_rect(im, 0, 127, 320, 53, Color("#2a2418"))
	for y in range(127, 180):
		for x in range(320):
			var r := rng.randf()
			if r < 0.05:
				_blend(im, x, y, Color(0, 0, 0, 0.18))
			elif r < 0.08:
				_blend(im, x, y, Color(0.8, 0.7, 0.45, 0.10))

	# nhà
	var hx := 40
	var hy := 78
	_rect(im, hx + 2, hy + 2, 76, 52, Color("#1a1522"))
	_rect(im, hx, hy, 76, 52, Color("#4a3550"))
	_rect(im, hx + 4, hy + 4, 68, 44, Color("#5a4158"))
	_tri(im, Vector2(hx - 8, hy + 2), Vector2(hx + 38, hy - 34), Vector2(hx + 84, hy + 2), Color("#2a1c30"))
	_tri(im, Vector2(hx - 2, hy + 1), Vector2(hx + 38, hy - 28), Vector2(hx + 78, hy + 1), Color("#8a3a4a"))
	_rect(im, hx + 34, hy + 30, 10, 22, Color("#2a1c30"))
	_rect(im, hx + 35, hy + 31, 8, 20, Color("#3a2a3a"))
	for wx in [hx + 12, hx + 52]:
		_rect(im, wx, hy + 14, 12, 12, Color("#2a1c30"))
		_rect(im, wx + 1, hy + 15, 10, 10, Color("#ffd97a"))
		_rect(im, wx + 5, hy + 15, 1, 10, Color("#2a1c30"))
		_rect(im, wx + 1, hy + 19, 10, 1, Color("#2a1c30"))
	_rect(im, hx + 62, hy - 22, 6, 14, Color("#3a2a3a"))

	# hàng rào
	for i in range(10):
		var fx := 150 + i * 17
		_rect(im, fx, 120, 3, 14, Color("#3a2c22"))
		_rect(im, fx, 122, 17, 2, Color("#4a3828"))

	# đèn lồng
	for lx in [180, 262]:
		_rect(im, lx, 104, 1, 12, Color("#2a2030"))
		_ellipse(im, float(lx) + 0.5, 118.0, 4.0, 5.0, Color("#ffb84a"))
		_ellipse(im, float(lx) + 0.5, 118.0, 6.0, 7.0, Color(1.0, 0.72, 0.29, 0.15))

	var tex := ImageTexture.create_from_image(im)
	_cache["bg_town"] = tex
	return tex
