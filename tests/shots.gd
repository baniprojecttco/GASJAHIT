extends Node
# Screenshot asli: xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/shots.tscn
const FP = preload("res://scripts/fp_minigame.gd")
var out = "/tmp/shots/"

func shot(name):
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("shot ", name)

func wait(sec):
	await get_tree().create_timer(sec).timeout

func _ready():
	DirAccess.make_dir_recursive_absolute(out)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.5)
	await shot("00_title")
	Game.new_game("Normal")
	main.close()
	Game.s.open = true
	Game.s.level = 4
	Game.s.money = 9000000
	Game.s.rep = 4.2
	for m in ["mesin_listrik", "mesin_obras", "kursi", "lemari", "lampu"]:
		Game.s.inv[m] = 1
	for u in ["lantai", "dinding", "interior"]:
		Game.s.upgrades.append(u)
	for r in ["Penjahit", "Kasir", "Pemotong Kain", "Petugas Toko"]:
		Game.hire(r)
	var types = Data.CUSTOMERS.keys()
	for i in 8:
		var o = Game.spawn_customer()
		o.type = types[i % types.size()]
		o.patience = 5000
		if i < 5:
			Game.accept(o)
		if i == 2:
			o.status = "Selesai"
	Game.s.orders[0].who = "x"
	await wait(9.0)
	await shot("01_shop")
	var done_o = Game.s.orders[2]
	done_o.scores = [95, 88, 100, 72]
	done_o.step = 4
	for e in Game.s.employees.duplicate():
		if e.role == "Kasir":
			Game.s.employees.erase(e)
	done_o.status = "Selesai"
	var wins = [["20_ticket", main.show_ticket.bind(Game.s.orders[1].id)], ["21_report", main.show_report.bind(done_o.id)], ["22_pay", main.show_payment.bind(done_o.id)],
		["23_mart", main.show_mart], ["24_product", main.show_product.bind("mesin_listrik", 0)], ["25_inv", main.show_inventory], ["26_staff", main.show_staff],
		["27_upgrade", main.show_upgrades], ["28_fin", main.show_finance], ["29_customers", main.show_customers]]
	Game.add_cart("denim", 0, "Polos")
	Game.add_cart("kancing", 1, "Standar")
	wins.append(["30_cart", main.show_cart])
	for w in wins:
		main.open(w[1])
		await wait(1.6)
		await shot(w[0])
	main.close()
	var fo = Game.spawn_customer()
	fo.job = "jahit_celana"
	if not Data.JOBS.has("jahit_celana"):
		fo.job = Data.JOBS.keys()[0]
	Game.accept(fo)
	fo.step = Data.JOBS[fo.job][5].size() - 2
	var si = Data.JOBS[fo.job][5][fo.step]
	fo.scores = [90, 80]
	main.start_step(fo.id)
	await wait(1.2)
	await shot("40_fullscreen")
	var fg = null
	for c in main.fs.get_children():
		if c.has_signal("done"):
			fg = c
	fg.done.emit(87.0)
	await wait(1.6)
	await shot("41_step_result")
	main._leave_fullscreen()
	fo.status = "Menunggu"
	main.start_step(fo.id)
	await wait(0.8)
	var fg2 = null
	for c in main.fs.get_children():
		if c.has_signal("done"):
			fg2 = c
	fg2.done.emit(93.0)
	await wait(1.6)
	await shot("42_job_result")
	main._leave_fullscreen()
	main.open(main.show_ticket.bind(Game.s.orders[1].id))
	await wait(0.8)
	var nw = Game.spawn_customer()
	main.open(main.show_ticket.bind(nw.id))
	await wait(0.8)
	await shot("43_order_choice")
	main.close()
	main.show_start()
	await wait(0.8)
	await shot("03_title")
	main.close()
	for kind in ["potong", "ukur", "benang", "kancing", "resleting", "pola", "periksa", "jahit", "obras"]:
		var g = FP.new()
		g.setup(kind, 1.0, true, Color("3d5a8c") if kind in ["jahit", "kancing"] else Color("c9b48a"), "mesin_listrik")
		g.position = Vector2(110, 80)
		main.ui.add_child(g)
		g.size = Vector2(1060, 560)
		await wait(0.6)
		if kind == "benang":
			g.idx = 2
			g.down = true
		g.hit = Vector2(0.0, 0.0)
		g.pos = Vector2(530, 300)
		if kind in ["jahit", "obras"]:
			g.pedal = 0.5
			await wait(2.0)
		await shot("10_" + kind)
		g.queue_free()
	print("SELESAI")
	get_tree().quit()
