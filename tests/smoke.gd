extends Node
# Uji: godot --headless --path . res://tests/smoke.tscn
# Menimpa data simpanan lokal.

const FP = preload("res://scripts/fp_minigame.gd")
var fails = 0
var last_score = -1.0

func check(ok, what):
	print(("OK    " if ok else "GAGAL ") + what)
	if not ok:
		fails += 1

func scr(g, p3):
	return g.cam.unproject_position(p3) * g.size / Vector2(g.vp.size)

func click(g, p3, pressed = true):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = scr(g, p3)
	g._gui_input(e)

func move(g, p3):
	var e = InputEventMouseMotion.new()
	var np = scr(g, p3)
	e.relative = np - g.pos
	e.position = np
	g._gui_input(e)

func make(kind):
	last_score = -1.0
	var g = FP.new()
	g.setup(kind, 1.0, true, Color("c9b48a"), "mesin_manual")
	add_child(g)
	g.size = Vector2(860, 480)
	g.done.connect(func(s): last_score = s)
	return g

func frames(g, n):
	for i in n:
		g._process(0.03)

func solve_all():
	var g = make("potong")
	frames(g, 2)
	click(g, Vector3(g.path[0].x, 0.014, g.path[0].y))
	frames(g, 1)
	for p in g.path:
		move(g, Vector3(p.x, 0.014, p.y))
		frames(g, 1)
	click(g, Vector3(0, 0.014, 0), false)
	check(last_score > 85, "potong selesai: %.0f idx=%d started=%s" % [last_score, g.idx, g.started])
	g.queue_free()

	g = make("ukur")
	frames(g, 2)
	click(g, Vector3(-0.6, 0.014, 0.0))
	move(g, Vector3(-0.6 + g.target * 0.01, 0.014, 0.0))
	click(g, Vector3(-0.6 + g.target * 0.01, 0.014, 0.0), false)
	check(last_score > 85, "ukur selesai: %.0f" % last_score)
	g.queue_free()

	g = make("benang")
	frames(g, 2)
	click(g, Vector3(g.pts[0].x, 0.12, g.pts[0].y))
	for i in range(1, g.pts.size()):
		move(g, Vector3(g.pts[i].x, 0.12, g.pts[i].y))
		frames(g, 1)
	check(last_score > 85, "benang selesai: %.0f" % last_score)
	g.queue_free()

	g = make("kancing")
	frames(g, 2)
	click(g, Vector3(g.centre.x, 0.03, g.centre.y))
	check(g.phase == 1, "kancing terpasang")
	for i in 12:
		var h = g.centre + g.holes[i % 4]
		click(g, Vector3(h.x, 0.03, h.y))
		frames(g, 1)
	check(last_score > 80, "kancing selesai: %.0f" % last_score)
	g.queue_free()

	g = make("resleting")
	frames(g, 2)
	click(g, Vector3(g.ox, 0.02, 0.0))
	move(g, Vector3(0.0, 0.02, 0.0))
	frames(g, 1)
	click(g, Vector3(0.0, 0.02, 0.0), false)
	check(g.phase == 1, "resleting sejajar")
	for ph in [1, 2]:
		var lx = (-0.036 if ph == 1 else 0.036)
		click(g, Vector3(lx, 0.02, -0.27))
		frames(g, 1)
		for i in 24:
			move(g, Vector3(lx, 0.02, -0.27 + i * 0.024))
			frames(g, 1)
		move(g, Vector3(lx, 0.02, 0.28))
		frames(g, 1)
		click(g, Vector3(lx, 0.02, 0.28), false)
	check(g.phase == 3, "resleting dijahit")
	click(g, Vector3(0.0, 0.02, -0.2))
	move(g, Vector3(0.0, 0.02, 0.26))
	frames(g, 1)
	move(g, Vector3(0.0, 0.02, -0.26))
	frames(g, 1)
	check(last_score > 80, "resleting selesai: %.0f" % last_score)
	g.queue_free()

	g = make("pola")
	frames(g, 2)
	for p in g.pts.duplicate():
		click(g, Vector3(p.x, 0.014, p.y))
		frames(g, 1)
	check(last_score > 85, "pola selesai: %.0f" % last_score)
	g.queue_free()

	g = make("periksa")
	frames(g, 2)
	for d in g.defects.duplicate():
		click(g, Vector3(d.p.x, 0.02, d.p.y))
		frames(g, 1)
	check(last_score > 85, "periksa selesai: %.0f" % last_score)
	g.queue_free()

	for kind in ["jahit", "obras"]:
		g = make(kind)
		frames(g, 2)
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = Vector2(g.size.x - 60, g.size.y * 0.55)
		g._gui_input(e)
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = false
		g._gui_input(e)
		check(g.pedal > 0.1, "pedal %s: %.2f" % [kind, g.pedal])
		var n = 0
		while not g.finished and n < 2000:
			g.steer = -g.seam(-g.FAB_LEN * 0.5 + g.trav)
			g._process(0.03)
			n += 1
		check(last_score > 70, "%s selesai: %.0f" % [kind, last_score])
		g.queue_free()

func _ready():
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	Game.new_game("Normal")
	Game.running = false
	main.close()
	var o = Game.spawn_customer()
	o.job = "tambal_jeans"
	o.budget = 200000
	Game.accept(o)
	check(Game.stock("mesin_manual") > 0 and Game.stock("mesin_listrik") > 0, "mesin jahit ada dari awal")
	var o2 = Game.spawn_customer()
	o2.job = "tambal_jeans"
	Game.accept(o2, true)
	check(o2.later and Game.block_reason(o2) != "" and int(o2.deadline) > Game.now(), "order besok tertunda")
	Game.s.minute = 20 * 60 + 59
	Game.tick()
	check(not o2.later and Game.block_reason(o2) == "", "order besok bisa dikerjakan hari berikutnya")
	Game.s.broken = false
	Game.s.money = 100
	for i in 60:
		Game._random_event()
	check(not Game.s.broken, "mesin tidak rusak saat uang kurang")
	Game.s.money = 500000
	var lv = Game.s.mesin_lv
	Game.upgrade_machine()
	check(Game.s.mesin_lv == lv + 1, "mesin bisa di-upgrade")
	var denim = Game.stock("denim")
	check(Game.consume(o) and Game.stock("denim") == denim - 1, "bahan berkurang")
	for step in Data.JOBS[o.job][5]:
		Game.finish_step(o, 95, 10)
	check(o.status == "Selesai", "tiket selesai")
	check(o.get("final_q", 0) > 0 and o.rep_gain > 0, "reputasi hasil jahit tercatat")
	var before = Game.s.money
	check(Game.offer(o, Game.price(o, 1)).ok and Game.s.money > before, "pembayaran masuk")
	Game.add_cart("denim", 0, "Polos")
	before = Game.s.money
	var stock = Game.stock("denim")
	check(Game.checkout("Instant") == "" and Game.s.money < before and Game.stock("denim") == stock, "checkout, barang belum tiba")
	for i in 60:
		Game.tick()
	check(Game.stock("denim") == stock + 1, "kiriman tiba")
	Game.save_game()
	var money = Game.s.money
	Game.s = {}
	check(Game.load_game() and Game.s.money == money, "simpan dan muat")
	Game.running = false
	for view in [main.show_customers, main.show_bench, main.show_mart, main.show_cart, main.show_history, main.show_inventory, main.show_staff, main.show_upgrades, main.show_finance, main.show_settings]:
		main.open(view)
		await get_tree().process_frame
	# toko penuh: pelanggan, pegawai, mesin
	Game.s.money = 50000000
	Game.s.level = 6
	for m in ["mesin_listrik", "mesin_obras", "mesin_bordir", "kursi", "lemari", "rak", "meja_jahit", "lampu"]:
		Game.s.inv[m] = 2
	for u in Data.UPGRADES:
		Game.s.upgrades.append(u)
	for r in Data.ROLES:
		Game.hire(r)
	for i in 8:
		Game.spawn_customer()
	for i in 20:
		await get_tree().process_frame
	check(true, "toko penuh dirender")
	var sh = main.shop
	var wsum = 0
	var stuck = 0
	for i in 600:
		await get_tree().process_frame
	for id in sh.people:
		var pp = sh.people[id].node.position
		if not sh._free(pp) and pp.x > -sh.width / 2 + 0.3:
			stuck += 1
	check(stuck == 0, "pelanggan tidak menembus benda (%d)" % stuck)
	for w in sh.workers:
		check(sh._free(w.position) or w.position.x < -sh.width / 2 + 0.4, "pegawai tidak menembus benda")
	var fo = Game.spawn_customer()
	fo.job = "tambal_jeans"
	Game.accept(fo)
	fo.status = "Menunggu"
	main.start_step(fo.id)
	await get_tree().process_frame
	check(main.fs != null and Game.speed == 0.0, "mini-game fullscreen aktif")
	var fsg = null
	for c in main.fs.get_children():
		if c.has_signal("done"):
			fsg = c
	check(fsg != null and fsg.size.x >= 1200, "mini-game memenuhi layar")
	fsg.done.emit(90.0)
	await get_tree().create_timer(1.2).timeout
	check(fo.scores.size() == 1, "skor langkah tercatat")
	main._leave_fullscreen()
	check(main.fs == null and Game.speed > 0.0, "kembali ke isometrik")
	solve_all()
	for p in Data.ITEMS:
		var m = load("res://scripts/models.gd").product(p)
		check(m.get_child_count() > 0, "model produk " + p)
		m.free()
	Game.end_day()
	check(Game.s.day >= 3, "ganti hari")
	print("SELESAI, gagal: %d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
