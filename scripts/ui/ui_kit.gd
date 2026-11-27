extends RefCounted

## Bộ dựng UI dùng chung: panel, label, button, badge, định dạng số.

const BG := Color("#0d0d14")
const PANEL := Color("#171724")
const PANEL_2 := Color("#202033")
const BORDER := Color("#34344d")
const TEXT := Color("#ececf4")
const MUTED := Color("#9494ad")
const GOLD := Color("#ffc93c")
const GREEN := Color("#6ee7a8")
const RED := Color("#ff6b6b")
const BLUE := Color("#5fb8ff")
const PURPLE := Color("#c46bff")

static var _font_regular: Font = null
static var _font_bold: Font = null


static func font_regular() -> Font:
	if _font_regular == null:
		_font_regular = load("res://assets/fonts/BeVietnamPro-Regular.ttf") as Font
	return _font_regular


static func font_bold() -> Font:
	if _font_bold == null:
		_font_bold = load("res://assets/fonts/BeVietnamPro-Bold.ttf") as Font
	return _font_bold


static func label(text: String, size: int = 20, color: Color = TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_bold() if bold else font_regular())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(bg: Color = PANEL, radius: int = 10, border: int = 2, border_color: Color = BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_color
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func _sb(bg: Color, radius: int, border_color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	return sb


static func apply_style(b: Button, accent: Color, ghost: bool = false) -> void:
	b.add_theme_font_override("font", font_bold())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if ghost:
		b.add_theme_color_override("font_color", TEXT)
		b.add_theme_color_override("font_hover_color", TEXT)
		b.add_theme_color_override("font_pressed_color", TEXT)
		b.add_theme_color_override("font_disabled_color", MUTED)
		b.add_theme_stylebox_override("normal", _sb(PANEL_2, 8, BORDER))
		b.add_theme_stylebox_override("hover", _sb(PANEL_2.lightened(0.08), 8, accent))
		b.add_theme_stylebox_override("pressed", _sb(PANEL_2.darkened(0.15), 8, accent))
		b.add_theme_stylebox_override("disabled", _sb(PANEL_2, 8, BORDER))
	else:
		b.add_theme_color_override("font_color", Color("#14141c"))
		b.add_theme_color_override("font_hover_color", Color("#14141c"))
		b.add_theme_color_override("font_pressed_color", Color("#14141c"))
		b.add_theme_color_override("font_disabled_color", MUTED)
		b.add_theme_stylebox_override("normal", _sb(accent, 8, accent.darkened(0.25)))
		b.add_theme_stylebox_override("hover", _sb(accent.lightened(0.12), 8, accent.lightened(0.30)))
		b.add_theme_stylebox_override("pressed", _sb(accent.darkened(0.12), 8, accent.darkened(0.35)))
		b.add_theme_stylebox_override("disabled", _sb(PANEL_2, 8, BORDER))


static func button(text: String, size: int = 20, accent: Color = GOLD, min_size: Vector2 = Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	apply_style(b, accent, false)
	return b


static func ghost_button(text: String, size: int = 20, accent: Color = GOLD, min_size: Vector2 = Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	apply_style(b, accent, true)
	return b


static func badge(text: String, color: Color, size: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(color.r, color.g, color.b, 0.16)
	sb.border_color = color
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(text, size, color, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func margin(node: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if node != null:
		m.add_child(node)
	return m


static func fmt(value) -> String:
	var v := float(value)
	if absf(v) >= 1_000_000_000.0:
		return "%.1fB" % (v / 1_000_000_000.0)
	if absf(v) >= 1_000_000.0:
		return "%.1fM" % (v / 1_000_000.0)
	if absf(v) >= 1000.0:
		return "%.1fK" % (v / 1000.0)
	return str(int(round(v)))


static func bar(width: float, height: float, color: Color) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(width, height)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.55)
	back.size = Vector2(width, height)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)
	var fill := ColorRect.new()
	fill.color = color
	fill.position = Vector2(2, 2)
	fill.size = Vector2(width - 4.0, height - 4.0)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	root.set_meta("fill", fill)
	root.set_meta("full_width", width - 4.0)
	return root


static func set_bar(root: Control, ratio: float) -> void:
	if root == null or not root.has_meta("fill"):
		return
	var fill: ColorRect = root.get_meta("fill")
	var full: float = root.get_meta("full_width")
	fill.size.x = maxf(0.0, full * clampf(ratio, 0.0, 1.0))
