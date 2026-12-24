extends RefCounted
# Alat bantu UI: tema, tombol bergaya, panel kertas, ikon, bintang.

static var _icons = {}
static var _fonts = {}

const INK = Color("2b2620")
const CREAM = Color("f6ecd2")
const PAPER = Color("f7efd9")
const TEAL = Color("3f6f6a")
const GOLD = Color("d49a3a")
const RED = Color("b8503f")
const GREEN = Color("5a9a68")
const BLUE = Color("5a7fa8")
const GLASS = Color(0.13, 0.10, 0.08, 0.88)

const KINDS = {
	"primary": [Color("3f6f6a"), Color.WHITE],
	"gold": [Color("d49a3a"), Color("2b2620")],
	"danger": [Color("b8503f"), Color.WHITE],
	"success": [Color("4f8f5f"), Color.WHITE],
	"blue": [Color("5a7fa8"), Color.WHITE],
	"ghost": [Color(0.32, 0.27, 0.22, 0.9), Color.WHITE],
	"paper": [Color("efe2bf"), Color("2b2620")],
	"dock": [Color(0.2, 0.16, 0.13, 0.95), Color.WHITE],
	"mart": [Color("c8643a"), Color.WHITE],
}

static func font(w = "Medium"):
	if _fonts.has(w):
		return _fonts[w]
	var path = "res://assets/fonts/Poppins-%s.ttf" % w
	var f = load(path) if ResourceLoader.exists(path) else null
	if f != null:
		f.fallbacks = [ThemeDB.fallback_font]
	_fonts[w] = f
	return f

static func icon(name):
	if _icons.has(name):
		return _icons[name]
	var path = "res://assets/icons/%s.png" % name
	var t = load(path) if ResourceLoader.exists(path) else null
	_icons[name] = t
	return t

static func sb(color, radius = 12, border = 0, border_col = Color.TRANSPARENT, shadow = 0, pad = 10, bottom = 0):
	var b = StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	if border > 0:
		b.set_border_width_all(border)
		b.border_color = border_col
	if bottom > 0:
		b.border_width_bottom = bottom
		b.border_color = border_col
	if shadow > 0:
		b.shadow_size = shadow
		b.shadow_color = Color(0, 0, 0, 0.35)
		b.shadow_offset = Vector2(0, 3)
	b.set_content_margin_all(pad)
	b.content_margin_bottom = pad + bottom
	b.anti_aliasing = true
	return b

static func make_theme():
	var t = Theme.new()
	t.default_font = font("Medium")
	t.default_font_size = 18
	t.set_font("font", "Label", font("Medium"))
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_font("font", "Button", font("Bold"))
	t.set_font_size("font_size", "Button", 17)
	for st in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(st, "Button", button_style("primary", st))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.5))
	t.set_stylebox("panel", "PanelContainer", sb(GLASS, 16, 2, Color(1, 1, 1, 0.12), 10, 12))
	t.set_stylebox("normal", "LineEdit", sb(Color("fffaf0"), 10, 2, Color("c9b88a"), 0, 10))
	t.set_stylebox("focus", "LineEdit", sb(Color("fffaf0"), 10, 3, Color("c8643a"), 0, 10))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.2, 0.17, 0.12, 0.5))
	t.set_color("caret_color", "LineEdit", INK)
	var grab = sb(Color(0.35, 0.3, 0.2, 0.55), 8, 0, Color.TRANSPARENT, 0, 5)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb(Color(0.35, 0.3, 0.2, 0.8), 8, 0, Color.TRANSPARENT, 0, 5))
	t.set_stylebox("grabber_pressed", "VScrollBar", sb(Color(0.2, 0.17, 0.1, 0.9), 8, 0, Color.TRANSPARENT, 0, 5))
	t.set_stylebox("scroll", "VScrollBar", sb(Color(0, 0, 0, 0.08), 8, 0, Color.TRANSPARENT, 0, 5))
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("h_separation", "HFlowContainer", 8)
	t.set_constant("v_separation", "HFlowContainer", 8)
	t.set_constant("h_separation", "GridContainer", 10)
	t.set_constant("v_separation", "GridContainer", 10)
	t.set_stylebox("background", "ProgressBar", sb(Color(0, 0, 0, 0.18), 8, 0, Color.TRANSPARENT, 0, 4))
	t.set_stylebox("fill", "ProgressBar", sb(GREEN, 8, 0, Color.TRANSPARENT, 0, 4))
	return t

static func button_style(kind, state):
	var k = KINDS.get(kind, KINDS.primary)
	var base = k[0]
	var c = base
	var bottom = 4
	match state:
		"hover":
			c = base.lightened(0.14)
		"pressed":
			c = base.darkened(0.12)
			bottom = 1
		"disabled":
			c = Color(0.55, 0.55, 0.52, 0.8)
			bottom = 2
	var st = sb(c, 12, 0, base.darkened(0.38) if state != "disabled" else Color(0.35, 0.35, 0.33), 0, 10, bottom)
	if state == "pressed":
		st.content_margin_top += 3
	return st

# Tombol bergaya. ic = nama ikon (assets/icons).
static func btn(parent, text, action, kind = "primary", ic = "", enabled = true, h = 48):
	var b = Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(0, h)
	style_button(b, kind, ic)
	b.pressed.connect(func():
		Sfx.play("klik")
		action.call())
	parent.add_child(b)
	return b

static func restyle(b, kind):
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, button_style(kind, st))
	var tc = KINDS.get(kind, KINDS.primary)[1]
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, tc)
	b.add_theme_color_override("icon_normal_color", tc)
	b.add_theme_color_override("icon_hover_color", tc)
	b.add_theme_color_override("icon_pressed_color", tc)
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.5))

static func style_button(b, kind, ic = ""):
	restyle(b, kind)
	if ic != "":
		b.icon = icon(ic)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 26)
		b.add_theme_constant_override("h_separation", 8)
	b.mouse_entered.connect(func():
		if b.disabled:
			return
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2(1.04, 1.04), 0.08))
	b.mouse_exited.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.08))

static func dock_button(parent, text, ic, action):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(98, 74)
	style_button(b, "dock", ic)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 30)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(func():
		Sfx.play("klik")
		action.call())
	parent.add_child(b)
	return b

static func label(parent, text, size = 18, color = Color.WHITE, bold = false):
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font("Bold"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

static func chip(parent, ic, text, col = Color.WHITE, size = 17):
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	parent.add_child(h)
	var t = TextureRect.new()
	t.texture = icon(ic)
	t.custom_minimum_size = Vector2(size + 7, size + 7)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.modulate = col
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_font_override("font", font("Bold"))
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(l)
	return l

static func pill(parent, text, col, size = 14, ink = Color.WHITE):
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(col, 20, 0, Color.TRANSPARENT, 0, 6))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(p)
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_font_override("font", font("Bold"))
	l.add_theme_color_override("font_color", ink)
	p.add_child(l)
	return l

static func card(parent, col = Color("fff8e6"), border = Color("d8c79a"), pad = 12):
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(col, 14, 2, border, 4, pad))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	return p

static func stars(parent, value, px = 16, col = Color("f2b52e")):
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 1)
	parent.add_child(h)
	for i in 5:
		var t = TextureRect.new()
		t.texture = icon("bintang")
		t.custom_minimum_size = Vector2(px, px)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.modulate = col if value >= i + 0.5 else Color(0, 0, 0, 0.2)
		h.add_child(t)
	return h

static func status_color(st):
	match st:
		"Baru":
			return Color("6c8bb3")
		"Menunggu":
			return Color("d49a3a")
		"Sedang dikerjakan":
			return Color("5a7fa8")
		"Menunggu bahan":
			return Color("b8503f")
		"Selesai":
			return Color("4f8f5f")
		"Menunggu pembayaran":
			return Color("e07a2a")
		"Sudah diambil":
			return Color("3f6f6a")
	return Color("8a8a85")

static func grade_color(g):
	match g:
		"SEMPURNA":
			return Color("4f8f5f")
		"BAGUS":
			return Color("5a7fa8")
		"CUKUP":
			return Color("d49a3a")
	return Color("b8503f")

static func bar(parent, value, col = GREEN, h = 12):
	var b = ProgressBar.new()
	b.min_value = 0
	b.max_value = 1
	b.value = clampf(value, 0.0, 1.0)
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_stylebox_override("fill", sb(col, 8, 0, Color.TRANSPARENT, 0, 4))
	parent.add_child(b)
	return b
