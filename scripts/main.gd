extends Node
# HUD dan semua panel.

const Shop = preload("res://scripts/shop.gd")
const MiniGame = preload("res://scripts/fp_minigame.gd")
const UI = preload("res://scripts/ui_kit.gd")
const INK = UI.INK

var shop
var ui
var hud = {}
var dock = {}
var orders_box
var modal
var fs
var saved_speed = 1.0
var body
var scroll
var toast_box
var current = Callable()
var category = "Semua"
var search = ""
var sort_mode = 0
var min_rating = 0.0
var max_price = 0
var refresh_t = 0.0
var last_orders = ""
var last_money = -1
var last_title = ""

func _ready():
	shop = Shop.new()
	add_child(shop)
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = UI.make_theme()
	layer.add_child(ui)
	build_hud()
	shop.picked.connect(on_station)
	Game.notify.connect(toast)
	Game.day_ended.connect(func(r): show_day_report(r))
	Photos.request(Data.ITEMS.keys())
	show_start()

# ------------------------------------------------------------ pembantu

func btn(parent, text, action, kind = "primary", ic = "", enabled = true, h = 48):
	return UI.btn(parent, text, action, kind, ic, enabled, h)

func row(parent):
	var h = HFlowContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(h)
	return h

func text(t, size = 18, col = INK, bold = false):
	return UI.label(body, t, size, col, bold)

func photo(id, px):
	var r = TextureRect.new()
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Photos.attach(id, r)
	return r

func dur(m):
	if m >= 120:
		return "%.1f jam" % (m / 60.0)
	return "%d menit" % m

func fabric_color(o):
	for k in Data.JOBS[o.job][6]:
		if Data.FABRIC_COL.has(k):
			return Color(Data.FABRIC_COL[k])
	return Color("c9b48a")

func fabric_kind(o):
	for k in Data.JOBS[o.job][6]:
		if Data.FABRIC_COL.has(k):
			return k
	return "kain"

func vbox(parent, sep = 8):
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(v)
	return v

func hbox(parent, sep = 8):
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(h)
	return h

func grid(parent, cols):
	var g = GridContainer.new()
	g.columns = cols
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(g)
	return g

func cols():
	return 3 if ui.get_viewport().get_visible_rect().size.x > 1100 else 2

# ------------------------------------------------------------ HUD

func build_hud():
	var bar = HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 10
	bar.offset_right = -10
	bar.offset_top = 8
	bar.add_theme_constant_override("separation", 10)
	ui.add_child(bar)
	var status = PanelContainer.new()
	bar.add_child(status)
	var v = vbox(status, 4)
	var r1 = hbox(v, 20)
	hud.money = UI.chip(r1, "uang", "Rp0", Color("efc86e"), 21)
	hud.rep = UI.chip(r1, "bintang", "3.0", Color("f2b52e"))
	hud.lvl = UI.chip(r1, "level", "Lv 1", Color("8fd0d4"))
	var r2 = hbox(v, 18)
	hud.time = UI.chip(r2, "jam", "Hari 1  08:00", Color.WHITE, 16)
	hud.orders = UI.chip(r2, "pesanan", "0", Color("f6ecd2"), 16)
	hud.power = UI.chip(r2, "listrik", "OK", Color("8fc99a"), 16)
	var ctrl = PanelContainer.new()
	bar.add_child(ctrl)
	var ch = hbox(ctrl, 6)
	hud.speed = {}
	for s in [["pause", 0.0], ["lambat", 0.5], ["play", 1.0], ["cepat", 3.0]]:
		var b = btn(ch, "", func(): Game.speed = s[1], "ghost", s[0], true, 46)
		b.custom_minimum_size = Vector2(50, 46)
		hud.speed[s[1]] = b
	hud.open = btn(ch, "Buka Toko", toggle_open, "success", "toko", true, 46)
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(sp)
	var fin = PanelContainer.new()
	bar.add_child(fin)
	fin.mouse_filter = Control.MOUSE_FILTER_STOP
	fin.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("klik")
			open(show_finance))
	var fv = vbox(fin, 2)
	hud.in_l = UI.chip(fv, "laporan", "Masuk Rp0", Color("8fc99a"), 15)
	hud.out_l = UI.chip(fv, "laporan", "Keluar Rp0", Color("e59a84"), 15)
	hud.net_l = UI.chip(fv, "uang", "Laba Rp0", Color("efc86e"), 15)
	# panel pesanan
	var side = PanelContainer.new()
	ui.add_child(side)
	side.anchor_bottom = 1.0
	side.offset_left = 10
	side.offset_top = 124
	side.offset_right = 282
	side.offset_bottom = -96
	var sv = vbox(side, 6)
	var head = hbox(sv, 6)
	UI.chip(head, "pesanan", "PESANAN", UI.CREAM, 18)
	hud.order_n = UI.pill(head, "0", UI.RED, 13)
	var sc = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(sc)
	orders_box = vbox(sc, 8)
	# dock bawah
	var wrap = HBoxContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -92
	wrap.offset_bottom = -8
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	ui.add_child(wrap)
	var dp = PanelContainer.new()
	wrap.add_child(dp)
	var dh = hbox(dp, 8)
	for m in [["Pelanggan", "pelanggan", show_customers], ["Meja Kerja", "meja", show_bench], ["GASS MART", "mart", show_mart], ["Inventaris", "inventaris", show_inventory], ["Pegawai", "pegawai", show_staff], ["Upgrade", "upgrade", show_upgrades], ["Pengaturan", "pengaturan", show_settings]]:
		var fn = m[2]
		dock[m[0]] = UI.dock_button(dh, m[0], m[1], func(): open(fn))
	toast_box = VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(toast_box)
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_left = -250
	toast_box.offset_right = 250
	toast_box.offset_top = 112

func toast(msg):
	Sfx.play("notif")
	var good = msg.contains("sampai") or msg.contains("naik") or msg.contains("menyala") or msg.contains("Tersimpan")
	var bad = msg.contains("padam") or msg.contains("rusak") or msg.contains("menipis") or msg.contains("patah") or msg.contains("mengeluh") or msg.contains("pergi") or msg.contains("batal") or msg.contains("terlambat")
	var col = UI.GREEN if good else UI.RED if bad else UI.GOLD
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.sb(Color(0.1, 0.12, 0.16, 0.95), 12, 0, col, 8, 12))
	var h = hbox(p, 10)
	var bar = ColorRect.new()
	bar.color = col
	bar.custom_minimum_size = Vector2(6, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var l = UI.label(h, msg, 16)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_child(p)
	while toast_box.get_child_count() > 4:
		var old = toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	p.modulate.a = 0.0
	var tw = p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

func money_pop(delta):
	var l = Label.new()
	l.text = ("+" if delta > 0 else "-") + Game.rp(absf(delta))
	l.add_theme_font_override("font", UI.font("Bold"))
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color("8fc99a") if delta > 0 else Color("e59a84"))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	l.position = Vector2(60, 70)
	var tw = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", 30.0, 1.2)
	tw.tween_property(l, "modulate:a", 0.0, 1.2)
	tw.chain().tween_callback(l.queue_free)

func toggle_open():
	if Game.s.is_empty():
		return
	Game.s.open = not Game.s.open
	Sfx.play("pintu")

func _process(delta):
	refresh_t -= delta
	if refresh_t > 0 or Game.s.is_empty():
		return
	refresh_t = 0.25
	var s = Game.s
	if last_money >= 0 and int(s.money) != last_money and int(s.day) >= 1:
		var d = int(s.money) - last_money
		if absi(d) >= 1000:
			money_pop(d)
	last_money = int(s.money)
	hud.money.text = Game.rp(s.money)
	hud.rep.text = "%.1f" % s.rep
	hud.lvl.text = "Lv %d  %s" % [s.level, Data.LEVELS[int(s.level) - 1]]
	var date = Time.get_date_dict_from_unix_time(1767225600 + (int(s.day) - 1) * 86400)
	hud.time.text = "Hari %d  %02d/%02d  %02d:%02d" % [s.day, date.day, date.month, int(s.minute) / 60, int(s.minute) % 60]
	var n = Game.active_orders().size()
	hud.orders.text = "%d pesanan" % n
	hud.power.text = "PADAM" if s.blackout > 0 else "Listrik OK"
	hud.power.add_theme_color_override("font_color", Color("e59a84") if s.blackout > 0 else Color("8fc99a"))
	hud.open.text = "Tutup Toko" if s.open else "Buka Toko"
	UI.restyle(hud.open, "danger" if s.open else "success")
	for k in hud.speed:
		UI.restyle(hud.speed[k], "gold" if absf(Game.speed - k) < 0.01 else "ghost")
	var today = Game.summary(s.day, s.day)
	hud.in_l.text = "Masuk " + Game.rp(today.income)
	hud.out_l.text = "Keluar " + Game.rp(today.expense)
	hud.net_l.text = "Laba " + Game.rp(today.income - today.expense)
	hud.order_n.text = str(n)
	dock["Pelanggan"].text = "Pelanggan" if n == 0 else "Pelanggan (%d)" % n
	dock["GASS MART"].text = "GASS MART" if s.deliveries.is_empty() else "MART (%d)" % s.deliveries.size()
	var key = ""
	for o in Game.active_orders():
		key += str(o.id) + o.status
	if key != last_orders:
		last_orders = key
		for c in orders_box.get_children():
			c.queue_free()
		if Game.active_orders().is_empty():
			var e = UI.label(orders_box, "Belum ada pesanan.\nBuka toko agar pelanggan datang.", 15, Color(1, 1, 1, 0.6))
			e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for o in Game.active_orders():
			var id = o.id
			var st = UI.status_color(o.status)
			var b = Button.new()
			b.text = "#%03d  %s\n%s\n%s" % [o.id, o.name, Data.JOBS[o.job][0], o.status]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 84)
			for sname in ["normal", "hover", "pressed"]:
				var sbx = UI.sb(Color("f3e7c6") if sname != "hover" else Color("fff4d4"), 10, 0, st, 4, 10)
				sbx.border_width_left = 8
				sbx.border_color = st
				b.add_theme_stylebox_override(sname, sbx)
			for c in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(c, INK)
			b.add_theme_font_size_override("font_size", 15)
			b.pressed.connect(func():
				Sfx.play("klik")
				open(show_ticket.bind(id)))
			orders_box.add_child(b)

# ------------------------------------------------------------ jendela

func close():
	if modal:
		modal.queue_free()
		modal = null
		body = null
	current = Callable()

func window(title, ic = "", closable = true, accent = UI.TEAL):
	var keep = 0
	var same = modal != null and last_title == title and scroll != null
	if same:
		keep = scroll.scroll_vertical
	if modal:
		modal.queue_free()
	last_title = title
	modal = ColorRect.new()
	modal.color = Color(0.02, 0.04, 0.07, 0.62)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(modal)
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.sb(UI.PAPER, 22, 3, Color("b89a5a"), 20, 0))
	modal.add_child(p)
	p.anchor_left = 0.035
	p.anchor_right = 0.965
	p.anchor_top = 0.03
	p.anchor_bottom = 0.97
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var head = PanelContainer.new()
	var hs = UI.sb(accent, 19, 0, Color.TRANSPARENT, 0, 12)
	hs.corner_radius_bottom_left = 0
	hs.corner_radius_bottom_right = 0
	hs.border_width_bottom = 4
	hs.border_color = accent.darkened(0.3)
	head.add_theme_stylebox_override("panel", hs)
	v.add_child(head)
	var hh = hbox(head, 10)
	if ic != "":
		var t = TextureRect.new()
		t.texture = UI.icon(ic)
		t.custom_minimum_size = Vector2(36, 36)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hh.add_child(t)
	var tl = UI.label(hh, title, 26, Color.WHITE, true)
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if closable:
		var cb = btn(hh, "", close, "danger", "tutup", true, 44)
		cb.custom_minimum_size = Vector2(48, 44)
	var mg = MarginContainer.new()
	mg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + side, 16)
	v.add_child(mg)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mg.add_child(scroll)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	if same:
		var sc = scroll
		get_tree().process_frame.connect(func():
			if is_instance_valid(sc):
				sc.scroll_vertical = keep, CONNECT_ONE_SHOT)
	else:
		p.pivot_offset = p.size / 2.0
		p.modulate.a = 0.0
		p.scale = Vector2(0.96, 0.96)
		var tw = p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "modulate:a", 1.0, 0.15)
		tw.tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return body

func open(view):
	if Game.s.is_empty():
		return
	current = view
	view.call()

func redraw():
	if current.is_valid():
		current.call()

func on_station(what):
	if modal:
		return
	var map = {"kasir": show_customers, "ambil": show_customers, "tunggu": show_customers, "meja": show_bench, "potong": show_bench,
		"rak": show_inventory, "lemari": show_inventory, "perlengkapan": show_inventory, "gudang": show_inventory, "pegawai": show_staff}
	open(map[what])

# ------------------------------------------------------------ layar judul

func show_start():
	if modal:
		modal.queue_free()
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(modal)
	var gt = GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.colors = PackedColorArray([Color("221a14"), Color("3f6f6a"), Color("d49a3a")])
	gt.gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gt.fill_from = Vector2(0.5, 0)
	gt.fill_to = Vector2(0.5, 1)
	var bg = TextureRect.new()
	bg.texture = gt
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	modal.add_child(bg)
	for i in 14:
		var c = Panel.new()
		var d = randf_range(30, 90)
		c.custom_minimum_size = Vector2(d, d)
		c.size = Vector2(d, d)
		c.add_theme_stylebox_override("panel", UI.sb(Color(1, 1, 1, randf_range(0.04, 0.1)), int(d / 2), 0, Color.TRANSPARENT, 0, 0))
		c.position = Vector2(randf_range(0, 1200), randf_range(0, 650))
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		modal.add_child(c)
		var tw = c.create_tween().set_loops()
		tw.tween_property(c, "position:y", c.position.y - randf_range(30, 80), randf_range(3, 6)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(c, "position:y", c.position.y, randf_range(3, 6)).set_trans(Tween.TRANS_SINE)
	var cc = CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(cc)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)
	var logo = TextureRect.new()
	logo.texture = load("res://assets/logo.png")
	logo.custom_minimum_size = Vector2(560, 162)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	v.add_child(logo)
	var lt = logo.create_tween().set_loops()
	lt.tween_property(logo, "position:y", -6.0, 1.6).as_relative().set_trans(Tween.TRANS_SINE)
	lt.tween_property(logo, "position:y", 6.0, 1.6).as_relative().set_trans(Tween.TRANS_SINE)
	var tag = UI.label(v, "Jahit, urus pelanggan, belanja bahan, dan besarkan tokomu.", 19, Color("f6ecd2"))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Game.has_save():
		var cont = btn(v, "Lanjutkan Permainan", func():
			if Game.load_game():
				close()
				Sfx.start_music()
			else:
				toast("Data simpanan rusak."), "gold", "play", true, 58)
		cont.add_theme_font_size_override("font_size", 22)
	var cards = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(cards)
	var info = {
		"Mudah": [UI.GREEN, ["Modal besar", "Pelanggan sangat sabar", "Mini-game ringan + petunjuk", "Biaya & ongkir murah"]],
		"Normal": [UI.BLUE, ["Modal standar", "Kesabaran normal", "Butuh ketelitian + petunjuk", "Biaya standar"]],
		"Hard": [UI.RED, ["Modal terbatas", "Pelanggan cepat pergi", "Tanpa petunjuk, salah mahal", "Biaya tinggi"]],
	}
	for d in Data.DIFF:
		var dd = d
		var cd = PanelContainer.new()
		cd.custom_minimum_size = Vector2(270, 0)
		cd.add_theme_stylebox_override("panel", UI.sb(UI.PAPER, 18, 3, info[d][0], 12, 14, 0))
		cards.add_child(cd)
		var cv = vbox(cd, 6)
		var hp = UI.pill(cv, d.to_upper(), info[d][0], 18)
		var l1 = UI.label(cv, "Modal " + Game.rp(Data.DIFF[d].capital), 22, INK, true)
		for line in info[d][1]:
			var lr = UI.label(cv, "• " + line, 15, Color(0.25, 0.22, 0.17))
		btn(cv, "Main " + d, func():
			Game.new_game(dd)
			close()
			Sfx.start_music()
			toast("Tekan 'Buka Toko' agar pelanggan mulai datang. Klik lantai atau peralatan untuk berjalan."), "success" if d == "Mudah" else "blue" if d == "Normal" else "danger", "play", true, 50)
	var foot = UI.label(v, "Versi 0.3   |   PC: mouse + WASD   |   Android: sentuh", 14, Color(1, 1, 1, 0.55))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# ------------------------------------------------------------ pelanggan, tiket

func order_card(o):
	var id = o.id
	var c = UI.card(body, Color("fffdf4"), UI.status_color(o.status))
	var h = hbox(c, 12)
	var v = vbox(h, 4)
	var top = hbox(v, 8)
	UI.label(top, "#%03d  %s" % [o.id, o.name], 20, INK, true)
	UI.pill(top, o.status, UI.status_color(o.status), 13)
	if o.get("later", false):
		UI.pill(top, "BESOK", UI.GOLD, 13)
	UI.label(v, "%s  |  %s" % [Data.JOBS[o.job][0], o.type], 15, Color(0.3, 0.27, 0.2))
	if o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"]:
		var total = float(o.hours) * 60.0
		var left = float(int(o.deadline) - Game.now())
		UI.bar(v, left / total, UI.GREEN if left > total * 0.3 else UI.RED, 10)
	btn(h, "Buka", func(): open(show_ticket.bind(id)), "blue", "pesanan", true, 46)

func show_customers():
	window("Pelanggan & Ulasan", "pelanggan")
	var waiting = Game.active_orders()
	if waiting.is_empty():
		text("Belum ada pelanggan. Tekan Buka Toko (jam 08:00-20:00) dan tunggu mereka datang lewat pintu.", 18)
	for o in waiting:
		order_card(o)
	text("Ulasan terbaru", 24, INK, true)
	if Game.s.reviews.is_empty():
		text("Belum ada ulasan.", 16)
	for r in Game.s.reviews.slice(0, 10):
		var c = UI.card(body, Color("fffdf4"))
		var v = vbox(c, 3)
		var t = hbox(v, 8)
		UI.label(t, r.who, 17, INK, true)
		UI.stars(t, r.stars, 18)
		UI.label(v, "\"%s\"" % r.text, 16, Color(0.3, 0.27, 0.2))

func show_bench():
	window("Meja Kerja", "meja")
	var list = Game.active_orders().filter(func(o): return o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"])
	if list.is_empty():
		text("Tidak ada pekerjaan. Terima pesanan pelanggan dulu di menu Pelanggan.", 18)
	for o in list:
		order_card(o)

func show_ticket(id):
	var o = Game.get_order(id)
	if o == null:
		close()
		return
	var j = Data.JOBS[o.job]
	window("TICKET #%03d" % o.id, "pesanan")
	var c = UI.card(body, Color("fffdf4"), UI.status_color(o.status))
	var v = vbox(c, 8)
	var top = hbox(v, 10)
	UI.label(top, j[0], 26, INK, true)
	UI.pill(top, o.status, UI.status_color(o.status), 15)
	UI.label(v, "Pelanggan: %s (%s)   |   Kesulitan %d/5   |   Estimasi %s - %s" % [o.name, o.type, j[4], Game.rp(Game.price(o, 0)), Game.rp(Game.price(o, 2))], 16, Color(0.3, 0.27, 0.2))
	var q = UI.card(v, Color("fff1c9"), Color("e0c27a"))
	UI.label(q, "\"%s\"" % j[1], 20, INK)
	if o.status == "Baru":
		UI.label(v, "Waktu pengerjaan yang diminta: %d jam" % o.hours, 17, INK)
		var r = row(body)
		btn(r, "Kerjakan Sekarang", func():
			Game.accept(o)
			redraw(), "success", "centang")
		btn(r, "Kerjakan Besok", func():
			Game.accept(o, true)
			close(), "gold", "jam")
		btn(r, "Tanya Budget", func(): toast("%s: \"Kira-kira budget saya %s, Kak.\"" % [o.name, Game.rp(o.budget)]), "blue", "uang")
		btn(r, "Tolak", func():
			Game.cancel(o, "Pesanan ditolak.", 0.02)
			close(), "danger", "tutup")
		return
	var left = int(o.deadline) - Game.now()
	var total = float(o.hours) * 60.0
	UI.label(v, "Sisa waktu: %s" % ("%d jam %d menit" % [left / 60, left % 60] if left > 0 else "TERLAMBAT"), 16, UI.RED if left <= 0 else INK, true)
	UI.bar(v, left / total, UI.GREEN if left > total * 0.3 else UI.RED, 12)
	text("Bahan", 20, INK, true)
	var mr = HFlowContainer.new()
	mr.add_theme_constant_override("h_separation", 10)
	body.add_child(mr)
	for k in j[6]:
		var ok = Game.stock(k) >= j[6][k] or o.used
		var mc = UI.card(mr, Color("fffdf4") if ok else Color("ffe0d8"), Color("d8c79a") if ok else UI.RED, 6)
		var mh = hbox(mc, 6)
		mh.add_child(photo(k, 40))
		UI.label(mh, "%s x%d\nstok %d" % [Data.ITEMS[k][0], j[6][k], Game.stock(k)], 14, INK)
	text("Langkah pengerjaan", 20, INK, true)
	for i in j[5].size():
		var sc = UI.card(body, Color("fffdf4") if i != int(o.step) else Color("e6f3ee"), Color("d8c79a") if i != int(o.step) else UI.TEAL, 8)
		var sh = hbox(sc, 10)
		var done_i = i < o.scores.size()
		var num = UI.pill(sh, str(i + 1) if not done_i else "OK", UI.GREEN if done_i else UI.TEAL if i == int(o.step) else Color("9a9488"), 14)
		UI.label(sh, Data.STEP_NAMES[j[5][i]], 18, INK, i == int(o.step))
		if done_i:
			var g = Game.grade(o.scores[i])
			UI.pill(sh, "%s %d%%" % [g, o.scores[i]], UI.grade_color(g), 13)
	if o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"]:
		if o.who != "":
			text("Sedang ditangani " + o.who.get_slice("#", 0), 18, INK, true)
			btn(body, "Ambil alih", func():
				o.who = ""
				redraw(), "gold")
			return
		if not o.get("later", false) and not o.used:
			btn(body, "Tunda sampai besok", func():
				Game.postpone(o)
				close(), "ghost", "jam")
		var why = Game.block_reason(o)
		if why != "":
			var wc = UI.card(body, Color("ffe0d8"), UI.RED)
			UI.label(wc, why, 18, INK, true)
			btn(body, "Buka GASS MART", func(): open(show_mart), "mart", "mart")
		else:
			var kb = btn(body, "Kerjakan: " + Data.STEP_NAMES[j[5][int(o.step)]], func(): start_step(o.id), "gold", "gunting", true, 60)
			kb.add_theme_font_size_override("font_size", 22)
		for i in Game.s.employees.size():
			var e = Game.s.employees[i]
			if e.role == "Penjahit":
				btn(body, "Serahkan ke " + e.name, func():
					Game.assign(o, i)
					redraw(), "blue", "pegawai")
	elif o.status in ["Selesai", "Menunggu pembayaran"]:
		btn(body, "Lihat Laporan Jahit", func(): open(show_report.bind(o.id)), "gold", "laporan", true, 56)

func start_step(id):
	var o = Game.get_order(id)
	if o == null or Game.block_reason(o) != "" or not Game.consume(o):
		redraw()
		return
	var step = Data.JOBS[o.job][5][int(o.step)]
	close()
	var tool_bonus = 1.0 + 0.05 * Game.stock("lampu") + Game.machine_bonus()
	if (step == "potong" and Game.stock("gunting") > 0) or (step == "ukur" and Game.stock("meteran") > 0) or (step == "jahit" and Game.stock("mesin_listrik") > 0 and Game.s.blackout == 0):
		tool_bonus += 0.25
	var mach = "mesin_listrik" if Game.stock("mesin_listrik") > 0 and Game.s.blackout == 0 else "mesin_manual"
	saved_speed = Game.speed if fs == null else saved_speed
	Game.speed = 0.0
	if fs:
		fs.queue_free()
	# Layar penuh hitam: mini-game first-person mengisi seluruh layar.
	fs = ColorRect.new()
	fs.color = Color("14100c")
	fs.set_anchors_preset(Control.PRESET_FULL_RECT)
	fs.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(fs)
	var game = MiniGame.new()
	game.setup(step, Game.diff().tolerance * tool_bonus, Game.diff().hints, fabric_color(o), mach, fabric_kind(o))
	game.set_anchors_preset(Control.PRESET_FULL_RECT)
	fs.add_child(game)
	var bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.position = Vector2(12, 46)
	fs.add_child(bar)
	var chip = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI.sb(Color(0.1, 0.08, 0.06, 0.85), 12, 0, Color.TRANSPARENT, 0, 8))
	bar.add_child(chip)
	var cl = UI.label(chip, "%s  #%03d" % [Data.STEP_NAMES[step], o.id], 18, Color("f6ecd2"), true)
	cl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var xb = btn(bar, "Keluar", func():
		game.finished = true
		Game.speed = saved_speed
		fs.queue_free()
		fs = null
		toast("Langkah dibatalkan, bahan sudah terpakai."), "danger", "tutup", true, 44)
	xb.custom_minimum_size = Vector2(110, 40)
	game.done.connect(func(score):
		Game.finish_step(o, score, game.t)
		await get_tree().create_timer(0.9).timeout
		if fs == null:
			return
		show_step_result(o, score))

func show_step_result(o, score):
	for c in fs.get_children():
		c.queue_free()
	var g = Game.grade(o.final_q if o.status == "Selesai" else score)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	fs.add_child(center)
	var card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.sb(UI.PAPER, 22, 3, Color("b89a5a"), 26, 24))
	card.custom_minimum_size = Vector2(520, 0)
	center.add_child(card)
	var v = vbox(card, 10)
	var done_all = o.status == "Selesai"
	var head = UI.label(v, "PEKERJAAN SELESAI" if done_all else "LANGKAH SELESAI", 30, INK, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pr = hbox(v, 10)
	pr.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.pill(pr, g, UI.grade_color(g), 26)
	var pc = UI.label(v, "%d%%" % int(score) if not done_all else "Kualitas %d%%" % int(o.final_q), 54, UI.grade_color(g), true)
	pc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.bar(v, (score if not done_all else float(o.final_q)) / 100.0, UI.grade_color(g), 18)
	if done_all:
		var gain = float(o.rep_gain)
		var rl = UI.label(v, "%s%.2f reputasi" % ["+" if gain >= 0 else "", gain], 28, UI.GREEN if gain >= 0 else UI.RED, true)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sl = UI.label(v, "Hasil jahit: %d%%   |   Langkah: %d" % [o.final_q, o.scores.size()], 16, Color(0.3, 0.27, 0.2))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		var nl = UI.label(v, "Berikutnya: " + Data.STEP_NAMES[Data.JOBS[o.job][5][int(o.step)]], 18, Color(0.3, 0.27, 0.2))
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var again = Game.block_reason(o) == ""
		var nb = btn(v, "Langkah Berikutnya", func():
			var id = o.id
			fs.queue_free()
			fs = null
			start_step(id), "gold", "gunting", again, 54)
	var back = btn(v, "Kembali ke Toko", func():
		_leave_fullscreen(), "primary", "toko", true, 54)
	if done_all:
		btn(v, "Terima Pembayaran", func():
			_leave_fullscreen()
			open(show_payment.bind(o.id)), "success", "uang", true, 54)

func _leave_fullscreen():
	Game.speed = saved_speed
	if fs:
		fs.queue_free()
		fs = null

func show_report(id):
	var o = Game.get_order(id)
	if o == null:
		close()
		return
	var j = Data.JOBS[o.job]
	window("LAPORAN JAHIT", "laporan", true, UI.GOLD.darkened(0.15))
	var c = UI.card(body, Color("fffdf4"), Color("b89a5a"), 16)
	var v = vbox(c, 8)
	var top = hbox(v, 12)
	var tv = vbox(top, 2)
	UI.label(tv, "TICKET #%03d" % o.id, 18, Color(0.4, 0.35, 0.25), true)
	UI.label(tv, j[0], 28, INK, true)
	UI.label(tv, "Keluhan: " + j[1], 15, Color(0.3, 0.27, 0.2))
	var q = Game.quality(o)
	var stamp = PanelContainer.new()
	stamp.add_theme_stylebox_override("panel", UI.sb(Color(0, 0, 0, 0), 10, 4, UI.grade_color(Game.grade(q)), 0, 8))
	stamp.rotation_degrees = -8
	stamp.pivot_offset = Vector2(60, 30)
	top.add_child(stamp)
	var sl = UI.label(stamp, Game.grade(q), 30, UI.grade_color(Game.grade(q)), true)
	sl.autowrap_mode = TextServer.AUTOWRAP_OFF
	sl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in o.scores.size():
		var r = hbox(v, 10)
		UI.label(r, "%d. %s" % [i + 1, Data.STEP_NAMES[j[5][i]]], 18, INK)
		var g = Game.grade(o.scores[i])
		UI.pill(r, g + "!", UI.grade_color(g), 14)
	UI.label(v, "Kualitas Jahitan: %d%%" % q, 26, INK, true)
	UI.bar(v, q / 100.0, UI.grade_color(Game.grade(q)), 16)
	var parts = []
	for k in j[6]:
		parts.append("%s x%d" % [Data.ITEMS[k][0], j[6][k]])
	UI.label(v, "Part terpakai: %s\nWaktu pengerjaan: %02d:%02d\nStatus: SELESAI" % [", ".join(parts), int(o.secs) / 60, int(o.secs) % 60], 16, Color(0.3, 0.27, 0.2))
	if o.status != "Sudah diambil":
		btn(body, "Lanjut ke Pembayaran", func(): open(show_payment.bind(id)), "success", "uang", true, 58)

func chance_text(o, amount):
	var limit = o.budget * (0.6 + Game.quality(o) / 220.0 + (Game.s.rep - 3.0) * 0.05)
	var r = amount / maxf(limit, 1.0)
	return ["Peluang diterima: TINGGI", UI.GREEN] if r < 0.85 else ["Peluang diterima: SEDANG", UI.GOLD] if r <= 1.0 else ["Peluang diterima: RENDAH", UI.RED]

func show_payment(id, asked = 0, limit_text = ""):
	var o = Game.get_order(id)
	if o == null or o.status == "Sudah diambil":
		close()
		return
	window("PEMBAYARAN PELANGGAN", "uang", true, UI.GREEN.darkened(0.1))
	var hc = UI.card(body, Color("fffdf4"), Color("b89a5a"))
	var hv = vbox(hc, 2)
	UI.label(hv, "Ticket #%03d  |  %s" % [o.id, Data.JOBS[o.job][0]], 20, INK, true)
	UI.label(hv, "%s (%s)  |  Kualitas %d%%" % [o.name, o.type, Game.quality(o)], 16, Color(0.3, 0.27, 0.2))
	var offer = func(amount):
		var r = Game.offer(o, amount)
		if r.ok:
			window("PEMBAYARAN DITERIMA", "centang", true, UI.GREEN)
			current = Callable()
			var c = UI.card(body, Color("fffdf4"), UI.GREEN, 18)
			var v = vbox(c, 10)
			UI.label(v, o.name + ": " + r.text, 22, INK)
			var ml = UI.label(v, "+ " + Game.rp(amount), 48, UI.GREEN.darkened(0.1), true)
			ml.modulate.a = 0.0
			ml.create_tween().tween_property(ml, "modulate:a", 1.0, 0.7)
			if Game.s.reviews.size() > 0:
				var rv = Game.s.reviews[0]
				UI.stars(v, rv.stars, 26)
				UI.label(v, "\"%s\"" % rv.text, 18, Color(0.3, 0.27, 0.2))
			btn(body, "Selesai", close, "success", "centang", true, 54)
		elif o.haggled:
			Game.cancel(o, "%s pergi tanpa sepakat." % o.name, 0.15)
			close()
		else:
			o.haggled = true
			Sfx.play("bicara")
			open(show_payment.bind(id, amount, r.text))
	if asked == 0:
		var names = ["MURAH", "NORMAL", "MAHAL"]
		var descs = [["Mudah diterima", "Kepuasan naik", "Untung kecil"], ["Harga standar", "Peluang seimbang", "Untung normal"], ["Untung besar", "Pelanggan bisa keberatan", "Risiko ditolak"]]
		var kinds = ["success", "blue", "gold"]
		var cols = [UI.GREEN, UI.BLUE, UI.GOLD]
		var cr = HBoxContainer.new()
		cr.add_theme_constant_override("separation", 12)
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(cr)
		for i in 3:
			var amount = Game.price(o, i)
			var pc = PanelContainer.new()
			pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pc.add_theme_stylebox_override("panel", UI.sb(Color("fffdf4"), 16, 3, cols[i], 6, 14))
			cr.add_child(pc)
			var pv = vbox(pc, 6)
			UI.pill(pv, names[i], cols[i], 17, Color.WHITE if i != 2 else INK)
			UI.label(pv, Game.rp(amount), 30, INK, true)
			for d in descs[i]:
				UI.label(pv, "• " + d, 14, Color(0.3, 0.27, 0.2))
			if Game.diff().hints:
				var ct = chance_text(o, amount)
				UI.label(pv, ct[0], 14, ct[1], true)
			btn(pv, "Pilih " + names[i], func(): offer.call(amount), kinds[i], "uang", true, 50)
		if o.haggled:
			text("Ini kesempatan terakhir sebelum pelanggan pergi.", 17, UI.RED, true)
	else:
		var discount = int(asked * 0.9 / 500) * 500
		var lower = int(asked * 0.75 / 500) * 500
		var bc = UI.card(body, Color("fff1c9"), Color("e0c27a"), 16)
		UI.label(bc, "%s: %s" % [o.name, limit_text], 24, INK, true)
		btn(body, "Pertahankan harga " + Game.rp(asked), func(): offer.call(asked), "gold", "uang", true, 54)
		btn(body, "Beri diskon 10%: " + Game.rp(discount), func(): offer.call(discount), "blue", "uang", true, 54)
		btn(body, "Turunkan harga: " + Game.rp(lower), func(): offer.call(lower), "success", "uang", true, 54)
		btn(body, "Tolak negosiasi", func():
			Game.cancel(o, "%s membatalkan pesanan." % o.name, 0.15)
			close(), "danger", "tutup", true, 54)

# ------------------------------------------------------------ GASS MART

func show_mart():
	window("GASS MART", "mart", true, Color("ee5a2c"))
	var bar = row(body)
	var find = LineEdit.new()
	find.placeholder_text = "Cari produk, lalu Enter"
	find.text = search
	find.custom_minimum_size = Vector2(280, 48)
	find.text_submitted.connect(func(t):
		search = t
		redraw())
	bar.add_child(find)
	btn(bar, "Urut: " + ["Default", "Termurah", "Termahal"][sort_mode], func():
		sort_mode = (sort_mode + 1) % 3
		redraw(), "ghost")
	btn(bar, "Rating: " + ("Semua" if min_rating == 0 else "%.1f+" % min_rating), func():
		min_rating = 4.5 if min_rating == 0 else 4.9 if min_rating == 4.5 else 0.0
		redraw(), "ghost", "bintang")
	var limits = [0, 10000, 50000, 500000]
	btn(bar, "Harga: " + ("Semua" if max_price == 0 else "< " + Game.rp(max_price)), func():
		max_price = limits[(limits.find(max_price) + 1) % limits.size()]
		redraw(), "ghost", "uang")
	btn(bar, "Keranjang (%d)" % Game.s.cart.size(), func(): open(show_cart), "mart", "keranjang")
	btn(bar, "Kiriman", func(): open(show_history), "blue", "truk")
	var cats = row(body)
	for cname in ["Semua", "Benang", "Kain", "Perlengkapan", "Mesin", "Perlengkapan Workshop"]:
		var c = cname
		btn(cats, c, func():
			category = c
			redraw(), "mart" if category == c else "paper", "", true, 42)
	var list = []
	for id in Data.ITEMS:
		var it = Data.ITEMS[id]
		if category != "Semua" and it[1] != category:
			continue
		if search != "" and not it[0].to_lower().contains(search.to_lower()):
			continue
		for k in Data.SELLERS.size():
			if Data.SELLERS[k][2] >= min_rating and (max_price == 0 or Game.unit_price(id, k) < max_price):
				list.append([id, k, Game.unit_price(id, k)])
	if sort_mode > 0:
		list.sort_custom(func(a, b): return a[2] < b[2] if sort_mode == 1 else a[2] > b[2])
	if list.is_empty():
		text("Produk tidak ditemukan.")
	var g = grid(body, cols())
	for p in list:
		var id = p[0]
		var k = p[1]
		var it = Data.ITEMS[id]
		var c = UI.card(g, Color("fffdf4"), Color("e6d6a8"), 10)
		var h = hbox(c, 10)
		h.add_child(photo(id, 104))
		var v = vbox(h, 3)
		UI.label(v, it[0], 17, INK, true)
		var pr = hbox(v, 8)
		UI.label(pr, Game.rp(p[2]), 20, Color("ee5a2c"), true)
		if Game.is_promo(id):
			UI.pill(pr, "PROMO -20%", UI.RED, 11)
		var sr = hbox(v, 6)
		UI.stars(sr, Data.SELLERS[k][2], 13)
		UI.label(sr, "%.1f" % Data.SELLERS[k][2], 13, Color(0.35, 0.3, 0.2))
		UI.label(v, "%s  |  stok %d" % [Data.SELLERS[k][0], Game.seller_stock(id, k)], 13, Color(0.35, 0.3, 0.2))
		var br = hbox(v, 6)
		btn(br, "Detail", func(): open(show_product.bind(id, k)), "paper", "", true, 38)
		var ab = btn(br, "+ Keranjang", func():
			Game.add_cart(id, k, "Standar")
			toast(it[0] + " masuk keranjang."), "mart", "keranjang", true, 38)
		ab.disabled = Game.seller_stock(id, k) <= 0

func show_product(id, seller):
	var it = Data.ITEMS[id]
	window(it[0], "mart", true, Color("ee5a2c"))
	var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 14)
	var h = hbox(c, 16)
	h.add_child(photo(id, 220))
	var v = vbox(h, 6)
	UI.label(v, it[0], 26, INK, true)
	UI.label(v, Game.rp(Game.unit_price(id, seller)), 32, Color("ee5a2c"), true)
	var sr = hbox(v, 6)
	UI.stars(sr, Data.SELLERS[seller][2], 18)
	UI.label(sr, "%.1f  |  %s" % [Data.SELLERS[seller][2], Data.SELLERS[seller][0]], 15, Color(0.35, 0.3, 0.2))
	UI.label(v, it[3], 17, INK)
	UI.label(v, "Stok penjual: %d   |   Di inventaris: %d" % [Game.seller_stock(id, seller), Game.stock(id)], 15, Color(0.35, 0.3, 0.2))
	var variants = ["Standar"]
	if it[1] == "Kain":
		variants = ["Polos", "Gelap", "Terang"]
	elif id in ["kancing", "resleting"]:
		variants = ["Ukuran S", "Ukuran M", "Ukuran L"]
	UI.label(v, "Pilih variasi:", 17, INK, true)
	var r = row(v)
	for vn in variants:
		var vb = btn(r, "+ " + vn, func():
			Game.add_cart(id, seller, vn)
			toast(it[0] + " masuk keranjang."), "mart", "keranjang")
		vb.disabled = Game.seller_stock(id, seller) <= 0
	var r2 = row(body)
	btn(r2, "Kembali", func(): open(show_mart), "paper")
	btn(r2, "Keranjang", func(): open(show_cart), "blue", "keranjang")
	text("Ulasan pembeli", 22, INK, true)
	for i in 3:
		var rc = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 8)
		var rv = hbox(rc, 8)
		UI.stars(rv, 5 - ((abs(hash(id)) + i) % 2), 15)
		UI.label(rv, Data.REVIEWS[(abs(hash(id)) + seller + i) % Data.REVIEWS.size()], 15, INK)

func show_cart():
	window("Keranjang", "keranjang", true, Color("ee5a2c"))
	var total = 0
	for l in Game.cart_lines():
		var key = l.key
		total += l.price * l.qty
		var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 8)
		var h = hbox(c, 10)
		h.add_child(photo(l.id, 64))
		var v = vbox(h, 2)
		UI.label(v, "%s (%s)" % [Data.ITEMS[l.id][0], l.variant], 17, INK, true)
		UI.label(v, "%s x%d = %s  |  %s" % [Game.rp(l.price), l.qty, Game.rp(l.price * l.qty), Data.SELLERS[l.seller][0]], 14, Color(0.35, 0.3, 0.2))
		btn(h, "-", func():
			Game.s.cart[key] -= 1
			if Game.s.cart[key] <= 0:
				Game.s.cart.erase(key)
			redraw(), "paper", "", true, 44)
		btn(h, "+", func():
			Game.add_cart(l.id, l.seller, l.variant)
			redraw(), "mart", "", true, 44)
	if total == 0:
		text("Keranjang masih kosong.", 18)
	text("Total barang: " + Game.rp(total), 24, INK, true)
	text("Pilih pengiriman", 20, INK, true)
	var cr = HBoxContainer.new()
	cr.add_theme_constant_override("separation", 10)
	cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(cr)
	for m in Data.SHIPPING:
		var mm = m
		var pc = PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", UI.sb(Color("fffdf4"), 14, 2, Color("e6d6a8"), 4, 12))
		cr.add_child(pc)
		var pv = vbox(pc, 4)
		UI.chip(pv, "truk", m, Color("ee5a2c"), 18)
		UI.label(pv, "Ongkir " + Game.rp(Game.ship_cost(m)), 16, INK, true)
		UI.label(pv, "Tiba sekitar " + dur(Data.SHIPPING[m][1]), 14, Color(0.35, 0.3, 0.2))
		var co = btn(pv, "Checkout", func():
			var err = Game.checkout(mm)
			if err == "":
				open(show_history)
			else:
				toast(err), "mart", "centang")
		co.disabled = total <= 0
	btn(body, "Lanjut belanja", func(): open(show_mart), "paper")

func show_history():
	window("Riwayat & Status Pengiriman", "truk", true, Color("ee5a2c"))
	btn(body, "Segarkan status", redraw, "blue")
	if Game.s.deliveries.is_empty():
		text("Tidak ada paket yang sedang dikirim.", 17)
	for d in Game.s.deliveries:
		var left = maxi(0, int(d.eta) - Game.now())
		var c = UI.card(body, Color("fffdf4"), Color("ee5a2c"), 12)
		var v = vbox(c, 6)
		UI.label(v, "Pesanan #%d  -  tiba sekitar %s lagi" % [d.po, dur(left)], 18, INK, true)
		var steps = ["Pesanan dibuat", "Sedang dikemas", "Dalam perjalanan", "Sampai di toko"]
		var cur = steps.find(d.status)
		var sr = hbox(v, 6)
		for i in 4:
			UI.pill(sr, steps[i], Color("ee5a2c") if i <= cur else Color("b8b2a2"), 12)
		UI.bar(v, 1.0 - float(left) / maxf(1.0, int(d.eta) - int(d.start)), Color("ee5a2c"), 10)
	text("Riwayat pembelian", 22, INK, true)
	var list = Game.s.history.duplicate()
	list.reverse()
	for h in list:
		var items = []
		for l in h.lines:
			items.append("%s x%d" % [Data.ITEMS[l.id][0], l.qty])
		var live = h.status
		for d in Game.s.deliveries:
			if d.po == h.po:
				live = d.status
		var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 8)
		var hv = vbox(c, 2)
		var t = hbox(hv, 8)
		UI.label(t, "#%d  Hari %d  |  %s" % [h.po, h.day, Game.rp(h.goods + h.ship)], 16, INK, true)
		UI.pill(t, live, UI.GREEN if live == "Sampai di toko" else Color("ee5a2c"), 12)
		UI.label(hv, ", ".join(items), 14, Color(0.35, 0.3, 0.2))

# ------------------------------------------------------------ inventaris, pegawai, upgrade

func show_inventory():
	window("Inventaris", "inventaris")
	for cat in ["Benang", "Kain", "Perlengkapan", "Mesin", "Perlengkapan Workshop"]:
		text(cat, 22, INK, true)
		var g = grid(body, cols())
		for id in Data.ITEMS:
			if Data.ITEMS[id][1] != cat:
				continue
			var n = Game.stock(id)
			var low = n <= 2 and id not in Data.DURABLE
			var c = UI.card(g, Color("ffe0d8") if low else Color("fffdf4"), UI.RED if low else Color("e6d6a8"), 8)
			var h = hbox(c, 10)
			h.add_child(photo(id, 58))
			var v = vbox(h, 3)
			UI.label(v, Data.ITEMS[id][0], 15, INK, true)
			UI.label(v, "%d" % n if id in Data.DURABLE else "%d  %s" % [n, "STOK MENIPIS" if low else ""], 20, UI.RED if low else INK, true)
			if id not in Data.DURABLE:
				UI.bar(v, n / 10.0, UI.RED if low else UI.GREEN, 8)

func show_staff():
	window("Pegawai", "pegawai")
	text("%d / %d pegawai. Gaji dibayar setiap akhir hari." % [Game.s.employees.size(), Game.max_employees()], 17)
	var g = grid(body, cols())
	for e in Game.s.employees:
		var c = UI.card(g, Color("fffdf4"), UI.TEAL, 12)
		var v = vbox(c, 4)
		var t = hbox(v, 8)
		UI.label(t, e.name, 20, INK, true)
		UI.pill(t, e.role, UI.TEAL, 13)
		UI.label(v, "Skill %d  |  Kecepatan %.2f  |  XP %d" % [e.skill, e.speed, e.xp], 14, Color(0.3, 0.27, 0.2))
		UI.bar(v, e.skill / 100.0, UI.BLUE, 8)
		UI.label(v, "Gaji %s/hari" % Game.rp(e.salary), 15, INK, true)
		btn(v, "Berhentikan", func():
			for o in Game.s.orders:
				o.who = ""
			Game.s.employees.erase(e)
			redraw(), "danger", "", true, 40)
	text("Rekrut pegawai baru", 22, INK, true)
	var g2 = grid(body, cols())
	for role in Data.ROLES:
		var rl = role
		var c = UI.card(g2, Color("fffdf4"), Color("e6d6a8"), 12)
		var v = vbox(c, 4)
		UI.label(v, rl, 20, INK, true)
		UI.label(v, "Sekitar %s/hari" % Game.rp(Data.ROLES[rl]), 15, Color(0.3, 0.27, 0.2))
		btn(v, "Rekrut", func():
			var err = Game.hire(rl)
			if err != "":
				toast(err)
			redraw(), "success", "pegawai", true, 44)

func show_upgrades():
	window("Upgrade Toko", "upgrade")
	var s = Game.s
	var c = UI.card(body, Color("fffdf4"), UI.GOLD, 14)
	var v = vbox(c, 6)
	var t = hbox(v, 10)
	UI.chip(t, "level", "Level %d: %s" % [s.level, Data.LEVELS[int(s.level) - 1]], UI.TEAL, 22)
	if s.level < 6:
		var r = Data.LEVEL_REQ[int(s.level) - 1]
		UI.label(v, "Pesanan selesai %d/%d" % [s.done, r[0]], 15, INK)
		UI.bar(v, float(s.done) / r[0], UI.BLUE, 10)
		UI.label(v, "Reputasi %.1f/%.1f" % [s.rep, r[1]], 15, INK)
		UI.bar(v, s.rep / r[1], UI.GOLD, 10)
		UI.label(v, "Biaya %s (saldo %s)" % [Game.rp(r[2]), Game.rp(s.money)], 15, INK)
		UI.bar(v, float(s.money) / r[2], UI.GREEN, 10)
		var lb = btn(v, "Naik Level ke %d" % (int(s.level) + 1), func():
			var err = Game.level_up()
			if err != "":
				toast(err)
			redraw(), "gold", "upgrade", true, 54)
		lb.disabled = s.done < r[0] or s.rep < r[1] or s.money < r[2]
	var mc = UI.card(body, Color("fffdf4"), UI.TEAL, 14)
	var mv = vbox(mc, 6)
	var mlv = int(s.get("mesin_lv", 1))
	UI.label(mv, "Mesin Jahit Utama: %s (Lv %d/%d)" % [Data.MACHINE_LV[mlv - 1][0], mlv, Data.MACHINE_LV.size()], 20, INK, true)
	UI.label(mv, "Bonus ketelitian +%d%%. Makin tinggi level, makin jarang rusak." % int(Game.machine_bonus() * 100), 14, Color(0.3, 0.27, 0.2))
	var ucost = Game.machine_upgrade_cost()
	if ucost >= 0:
		var mb = btn(mv, "Upgrade ke %s  (%s)" % [Data.MACHINE_LV[mlv][0], Game.rp(ucost)], func():
			Game.upgrade_machine()
			redraw(), "gold", "upgrade", true, 48)
		mb.disabled = s.money < ucost
	else:
		UI.pill(mv, "LEVEL MAKSIMUM", UI.GREEN, 12)
	if s.broken:
		btn(body, "Servis mesin rusak (%s)" % Game.rp(Game.repair_cost()), func():
			Game.repair()
			redraw(), "danger", "pengaturan", true, 54)
	var g = grid(body, cols())
	for id in Data.UPGRADES:
		var uid = id
		var u = Data.UPGRADES[id]
		var owned = id in s.upgrades
		var uc = UI.card(g, Color("e6f3ee") if owned else Color("fffdf4"), UI.GREEN if owned else Color("e6d6a8"), 12)
		var uv = vbox(uc, 4)
		UI.label(uv, u[0], 19, INK, true)
		UI.label(uv, u[2], 14, Color(0.3, 0.27, 0.2))
		if owned:
			UI.pill(uv, "SUDAH DIMILIKI", UI.GREEN, 12)
		else:
			var ub = btn(uv, "%s  (Lv %d)" % [Game.rp(u[1]), u[3]], func():
				Game.buy_upgrade(uid)
				redraw(), "gold", "upgrade", true, 44)
			ub.disabled = s.level < u[3] or s.money < u[1]
	text("Mesin, meja, kursi, lemari, rak, dan lampu dibeli di GASS MART.", 15, Color(0.35, 0.3, 0.2))

# ------------------------------------------------------------ keuangan, hari, pengaturan

func finance_card(title, r):
	var c = UI.card(body, Color("fffdf4"), Color("b89a5a"), 14)
	var v = vbox(c, 6)
	UI.label(v, title, 22, INK, true)
	var h = hbox(v, 18)
	UI.chip(h, "laporan", "Masuk " + Game.rp(r.income), UI.GREEN.darkened(0.1), 17)
	UI.chip(h, "laporan", "Keluar " + Game.rp(r.expense), UI.RED, 17)
	UI.chip(h, "uang", "Laba " + Game.rp(r.income - r.expense), Color("b8780a"), 17)
	var mx = 1
	for k in r.cats:
		mx = maxi(mx, absi(int(r.cats[k])))
	for k in r.cats:
		var cr = hbox(v, 10)
		var l = UI.label(cr, k, 15, INK)
		l.custom_minimum_size = Vector2(170, 0)
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var b = UI.bar(cr, absf(r.cats[k]) / mx, UI.GREEN if r.cats[k] >= 0 else UI.RED, 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var vl = UI.label(cr, Game.rp(r.cats[k]), 15, INK, true)
		vl.custom_minimum_size = Vector2(150, 0)
		vl.size_flags_horizontal = Control.SIZE_SHRINK_END
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func show_finance():
	window("Laporan Keuangan", "laporan", true, Color("b8780a"))
	var day = int(Game.s.day)
	var month_start = (day - 1) / 30 * 30 + 1
	finance_card("Hari ini", Game.summary(day, day))
	finance_card("Bulan ini", Game.summary(month_start, day))
	text("Transaksi terakhir", 22, INK, true)
	var last = Game.s.ledger.slice(-20)
	last.reverse()
	for t in last:
		var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 6)
		var h = hbox(c, 10)
		UI.label(h, "Hari %d  %s (%s)" % [t.day, t.note, t.cat], 15, INK)
		var l = UI.label(h, Game.rp(t.amount), 16, UI.GREEN.darkened(0.15) if t.amount >= 0 else UI.RED, true)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_horizontal = Control.SIZE_SHRINK_END

func show_day_report(r):
	window("Tutup Buku Hari %d" % r.day, "laporan", true, Color("b8780a"))
	current = Callable()
	finance_card("Ringkasan hari ke-%d" % r.day, r)
	text("Toko sudah ditutup. Besok mulai pukul 07:00. Tekan Buka Toko saat siap.", 17)
	btn(body, "Lanjut", close, "success", "centang", true, 54)

func show_settings():
	window("Pengaturan", "pengaturan")
	btn(body, "Efek suara: " + ("MATI" if Sfx.muted else "NYALA"), func():
		Sfx.muted = not Sfx.muted
		redraw(), "blue", "pengaturan")
	btn(body, "Musik: " + ("NYALA" if Sfx.music_on else "MATI"), func():
		Sfx.set_music(not Sfx.music_on)
		redraw(), "blue", "pengaturan")
	btn(body, "Simpan sekarang", func():
		Game.save_game()
		toast("Tersimpan."), "success", "centang")
	btn(body, "Menu utama", func():
		Game.save_game()
		Game.running = false
		current = Callable()
		show_start(), "danger", "toko")
	var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 14)
	var v = vbox(c, 4)
	UI.label(v, "Mode: %s. Game tersimpan otomatis." % Game.s.diff, 17, INK, true)
	UI.label(v, "Kontrol: klik lantai atau peralatan untuk berjalan. PC: WASD/panah. Mini-game: mouse atau sentuh. Mesin jahit: A/D geser kain, W atau Spasi pedal, S berhenti.", 15, Color(0.3, 0.27, 0.2))
