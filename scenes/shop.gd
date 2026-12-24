extends Node3D
# Toko 3D isometrik. Pemain bisa berjalan (klik lantai / WASD), pelanggan dan pegawai bergerak nyata.

const Models = preload("res://scripts/models.gd")

signal picked(what)

# id, posisi, label, titik berdiri pemain
const STATIONS = [
	["kasir", Vector3(-3.7, 0, 2.0), "Kasir", Vector3(-3.7, 0, 1.2)],
	["meja", Vector3(-1.6, 0, -1.0), "Meja Kerja", Vector3(-1.6, 0, -0.1)],
	["rak", Vector3(-4.0, 0, -4.3), "Rak Benang", Vector3(-4.0, 0, -3.3)],
	["lemari", Vector3(-2.0, 0, -4.2), "Lemari Kain", Vector3(-2.0, 0, -3.3)],
	["perlengkapan", Vector3(-0.3, 0, -4.2), "Lemari Perlengkapan", Vector3(-0.3, 0, -3.3)],
	["potong", Vector3(2.6, 0, -2.2), "Meja Potong", Vector3(2.6, 0, -0.85)],
	["gudang", Vector3(3.7, 0, -4.2), "Gudang Bahan", Vector3(3.7, 0, -3.3)],
	["pegawai", Vector3(4.3, 0, 1.9), "Ruang Pegawai", Vector3(3.3, 0, 1.2)],
	["ambil", Vector3(-1.4, 0, 2.7), "Ambil Pesanan", Vector3(-1.4, 0, 1.9)],
	["tunggu", Vector3(3.0, 0, 3.4), "Ruang Tunggu", Vector3(2.4, 0, 2.7)],
]
const SLOTS = [Vector3(-2.4, 0, -1.0), Vector3(-0.8, 0, -1.0), Vector3(0.8, 0, -1.0), Vector3(-2.4, 0, 1.0), Vector3(-0.8, 0, 1.0), Vector3(0.8, 0, 1.0)]

var cam
var room
var built = ""
var width = 10.5
var t = 0.0
var people = {}
var leaving = []
var workers = []
var wst = []
var seat_slots = []
var player
var target = Vector3(-0.8, 0, 0.0)
var obstacles = []
var grid
var gx0 = 0.0
var gz0 = 0.0
var gw = 0
var gh = 0
const CELL = 0.25
const PAD = 0.22
var pst = {}
var patrol = [Vector3(-3.2, 0, 0.0), Vector3(0.0, 0, 0.0), Vector3(-0.2, 0, 3.9), Vector3(1.5, 0, 2.6), Vector3(-3.0, 0, 3.7)]
var pending = ""
var clock
var door_sign
var machine_nodes = []
var lamp_nodes = []

func _ready():
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 11.0
	add_child(cam)
	cam.position = Vector3(10, 10, 10)
	cam.look_at(Vector3(0, 0, 0.3))
	cam.h_offset = -1.7
	cam.v_offset = 0.2
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_color = Color("ffd9a8")
	sun.light_energy = 0.72
	sun.shadow_enabled = not OS.has_feature("mobile") and not OS.has_feature("web")
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("2a2420")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("f0dcc0")
	env.environment.ambient_light_energy = 0.4
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.adjustment_enabled = true
	env.environment.adjustment_saturation = 0.82
	env.environment.adjustment_contrast = 1.08
	env.environment.adjustment_brightness = 0.95
	add_child(env)
	player = Models.character({"type": "Pemain", "skin": "e0ac84", "hair": "1b1512", "female": false})
	add_child(player)
	player.position = Vector3(-0.8, 0, 0.0)
	var pl = Models.label(player, Vector3(0, 1.95, 0), "Kamu", 0.006, Color("ffd966"))
	pl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pl.no_depth_test = true

func put(node, p, yaw = 0.0):
	node.position = p
	node.rotation_degrees.y = yaw
	room.add_child(node)
	return node

func rebuild():
	var s = Game.s
	var key = str(s.upgrades) + str(s.level)
	for m in ["mesin_manual", "mesin_listrik", "mesin_obras", "mesin_bordir", "kursi", "lemari", "rak", "meja_jahit", "lampu"]:
		key += "," + str(Game.stock(m))
	if key == built:
		return
	built = key
	_gen += 1
	if room:
		room.queue_free()
	room = Node3D.new()
	add_child(room)
	machine_nodes = []
	lamp_nodes = []
	obstacles = []
	pst = {}
	var big = "ruang" in s.upgrades
	width = 12.0 if big else 10.5
	var w = width
	var floor_color = Color("8a6a48") if "lantai" in s.upgrades else Color("9a8f80")
	var wall = Color("a3b09a") if "dinding" in s.upgrades else Color("d9c9a8")
	Models.tbox(room, Vector3(0, -0.1, 0), Vector3(w, 0.2, 9), "wood_floor" if "lantai" in s.upgrades else "tile_floor", 1.4, Color.WHITE, 0.55)
	Models.box(room, Vector3(w / 2 + 2.5, -0.12, 0), Vector3(5, 0.2, 14), "4f4a44", Vector3.ZERO, 0.9)
	Models.box(room, Vector3(-w / 2 - 2.5, -0.12, 0), Vector3(5, 0.2, 14), "625b52", Vector3.ZERO, 0.9)
	Models.tbox(room, Vector3(0, 1.4, -4.55), Vector3(w + 0.2, 2.8, 0.1), "plaster", 1.2, wall)
	Models.box(room, Vector3(0, 0.12, -4.48), Vector3(w, 0.24, 0.04), wall.darkened(0.2))
	# dinding kiri dengan pintu di z 2.6..3.8
	Models.tbox(room, Vector3(-w / 2 - 0.05, 1.4, -0.95), Vector3(0.1, 2.8, 7.1), "plaster", 1.2, wall.darkened(0.06))
	Models.box(room, Vector3(-w / 2 - 0.05, 1.4, 4.15), Vector3(0.1, 2.8, 0.7), wall.darkened(0.06))
	Models.box(room, Vector3(-w / 2 - 0.05, 2.5, 3.2), Vector3(0.1, 0.6, 1.2), wall.darkened(0.06))
	var door = put(Models.door(), Vector3(-w / 2 + 0.02, 0, 3.8), 90)
	door_sign = door.get_meta("sign")
	var board = put(Models.sign_board(), Vector3(-w / 2 + 0.12, 2.9 - 0.15, 3.2), 90)
	board.scale = Vector3.ONE * 0.8
	# dinding belakang
	put(Models.thread_rack(), Vector3(-4.0, 0, -4.38))
	put(Models.fabric_cabinet(), Vector3(-2.0, 0, -4.2))
	put(Models.supply_cabinet(), Vector3(-0.3, 0, -4.3))
	put(Models.window_frame(1.5, 1.2), Vector3(1.6, 1.7, -4.47))
	clock = put(Models.wall_clock(), Vector3(-0.3, 2.3, -4.46))
	put(Models.stock_shelf(9), Vector3(3.2, 0, -4.25))
	put(Models.stock_shelf(7), Vector3(4.4, 0, -4.25))
	if "gudang" in s.upgrades:
		put(Models.stock_shelf(8), Vector3(5.5 if w > 11 else 2.0, 0, -4.25))
	# dinding kiri
	put(Models.window_frame(1.4, 1.1), Vector3(-w / 2 + 0.03, 1.6, -2.0), 90)
	put(Models.poster("6f8aa8"), Vector3(-w / 2 + 0.05, 1.7, 0.2), 90)
	put(Models.mannequin("cbb994"), Vector3(-4.7, 0, 0.5))
	var dress = Models.box(room, Vector3(-4.7, 1.0, 0.5), Vector3(0.42, 0.5, 0.3), "9a5a5a", Vector3.ZERO, 0.8)
	Models.cyl(room, Vector3(-4.7, 0.62, 0.5), 0.2, 0.4, "9a5a5a", Vector3.ZERO, 0.8, 0.0, 0.0, 0.36)
	# kasir dan pengambilan
	put(Models.kasir_desk(), Vector3(-3.7, 0, 2.0))
	put(Models.pickup_counter(), Vector3(-1.4, 0, 2.7))
	# meja potong dan gudang
	put(Models.cutting_table(), Vector3(2.6, 0, -2.2))
	# ruang pegawai (dinding kanan)
	var lk = put(Models.lockers(), Vector3(4.95, 0, 0.5), -90)
	put(Models.table(0.9, 0.6, 0.7, "7a5a40"), Vector3(4.3, 0, 2.0))
	put(Models.chair("4d6f70"), Vector3(4.3, 0, 1.45), 0)
	if "ruang_pegawai" in s.upgrades:
		put(Models.sofa("86666a"), Vector3(4.6, 0, -0.9), -90).scale = Vector3.ONE * 0.8
	put(Models.rug(2.6, 1.6, "9a5a52"), Vector3(2.4, 0, 3.4))
	# meja mesin
	var owned = []
	for m in ["mesin_manual", "mesin_listrik", "mesin_obras", "mesin_bordir"]:
		for i in mini(3, Game.stock(m)):
			owned.append(m)
	for i in mini(owned.size(), SLOTS.size()):
		var p = SLOTS[i]
		put(Models.table(1.3, 0.8, 0.75, "9c7650", true), p)
		_ob(p.x, p.z, 1.3, 0.8)
		var mc = put(Models.sewing_machine(owned[i]), p + Vector3(0, 0.78, -0.05))
		machine_nodes.append(mc)
		put(Models.chair("4d6f70"), p + Vector3(0, 0, 0.78), 180)
		put(Models.foot_pedal(), p + Vector3(0.3, 0, 0.35))
		var th = Models.spool(["b45a50", "5a78a8", "d1b05a", "5f9070"][i % 4])
		th.scale = Vector3.ONE * 0.55
		put(th, p + Vector3(-0.5, 0.82, 0.15))
	if Game.stock("meja_jahit") > 0:
		for i in mini(2, Game.stock("meja_jahit")):
			_ob(2.3, -0.4 + i * 1.5, 1.1, 0.7)
			var tp = put(Models.table(1.1, 0.7, 0.75, "b09a74"), Vector3(2.3, 0, -0.4 + i * 1.5))
			Models.fabric(tp, Vector3(0, 0.79, 0), 0.6, 0.4, ["4a5f80", "e0d6bf"][i], 0.04)
			var sc = Models.scissors()
			sc.position = Vector3(0.35, 0.8, 0.1)
			tp.add_child(sc)
	for i in mini(3, Game.stock("lampu")):
		if i < owned.size():
			put(Models.work_lamp(), SLOTS[i] + Vector3(0.5, 0.78, -0.25)).scale = Vector3.ONE * 0.7
	for i in mini(2, Game.stock("lemari")):
		_ob(-w / 2 + 0.45, -2.6 + i * 1.5, 0.6, 1.2)
		put(Models.fabric_cabinet(), Vector3(-w / 2 + 0.45, 0, -2.6 + i * 1.5), 90).scale = Vector3.ONE * 0.9
	for i in mini(3, Game.stock("rak")):
		_ob(w / 2 - 0.3, -3.0 + i * 1.0, 0.6, 0.9)
		put(Models.shelf_unit(), Vector3(w / 2 - 0.3, 0, -3.0 + i * 1.0), -90)
	# area tunggu
	put(Models.sofa("5f7480"), Vector3(3.6, 0, 3.55))
	seat_slots = [[Vector3(3.14, 0, 3.55), 0.0], [Vector3(3.6, 0, 3.55), 0.0], [Vector3(4.06, 0, 3.55), 0.0]]
	var chairs = 2 + mini(3, Game.stock("kursi"))
	for i in chairs:
		var cx = 2.0 - i * 0.6
		put(Models.chair("a8644f"), Vector3(cx, 0, 3.55))
		seat_slots.append([Vector3(cx, 0, 3.55), 0.0])
	var ct = put(Models.table(0.7, 0.5, 0.4, "60442e"), Vector3(3.6, 0, 2.75))
	_ob(3.6, 2.75, 0.7, 0.5)
	if "interior" in s.upgrades:
		put(Models.plant(1.2), Vector3(-w / 2 + 0.5, 0, -3.9))
		put(Models.plant(1.0), Vector3(w / 2 - 0.5, 0, 2.6))
		put(Models.plant(1.1), Vector3(-w / 2 + 0.5, 0, 4.2))
		put(Models.poster("c9955f"), Vector3(1.5, 2.45, -4.47))
		put(Models.poster("7fa58a"), Vector3(-2.5, 2.45, -4.47))
	else:
		put(Models.plant(0.8), Vector3(w / 2 - 0.5, 0, 2.6))
	for i in 3:
		var lamp = put(Models.hanging_lamp(), Vector3(-2.4 + i * 2.4, 2.55, 0.0))
		var ol = OmniLight3D.new()
		ol.position = Vector3(-2.4 + i * 2.4, 2.2, 0.0)
		ol.light_color = Color("ffc98a")
		ol.light_energy = 0.38
		ol.omni_range = 5.0
		room.add_child(ol)
	# rintangan tetap
	_ob(0, -4.25, w, 0.7)
	_ob(-3.7, 2.0, 1.8, 0.8)
	_ob(-1.4, 2.7, 1.4, 0.6)
	_ob(2.6, -2.2, 2.2, 0.95)
	_ob(4.95, 0.5, 0.7, 1.4)
	_ob(4.3, 2.0, 0.9, 0.6)
	_ob(-4.7, 0.5, 0.7, 0.7)
	if "ruang_pegawai" in s.upgrades:
		_ob(4.6, -0.9, 0.8, 1.8)
	_ob(w / 2 - 0.5, 2.6, 0.4, 0.4)
	if "interior" in s.upgrades:
		_ob(-w / 2 + 0.5, -3.9, 0.4, 0.4)
		_ob(w / 2 - 0.5, 2.6, 0.4, 0.4)
		_ob(-w / 2 + 0.5, 4.2, 0.4, 0.4)
	_build_nav()
	if not _free(player.position):
		player.position = _near_free(player.position)
		target = player.position
	# luar toko
	put(Models.plant(1.5), Vector3(-w / 2 - 1.5, 0, 1.2))
	put(Models.plant(1.3), Vector3(-w / 2 - 1.4, 0, 5.2))

func _ob(x, z, w, d):
	obstacles.append(Rect2(x - w / 2, z - d / 2, w, d))

func _walkable(x, z):
	var w = width
	if z >= 2.75 and z <= 3.65 and x >= -w / 2 - 3.6 and x <= w / 2 - 0.3:
		return true
	return x >= -w / 2 + 0.3 and x <= w / 2 - 0.3 and z >= -3.95 and z <= 4.2

func _blocked_xz(x, z, pad):
	if not _walkable(x, z):
		return true
	for r in obstacles:
		if r.grow(pad).has_point(Vector2(x, z)):
			return true
	return false

func _free(p):
	return not _blocked_xz(p.x, p.z, PAD - 0.04)

func _cell_pos(c):
	return Vector3(gx0 + (c.x + 0.5) * CELL, 0, gz0 + (c.y + 0.5) * CELL)

func _build_nav():
	gx0 = -width / 2 - 3.8
	gz0 = -4.6
	gw = int(ceil((width + 4.4) / CELL))
	gh = int(ceil(9.8 / CELL))
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, gw, gh)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in gw:
		for y in gh:
			var p = _cell_pos(Vector2i(x, y))
			if _blocked_xz(p.x, p.z, PAD):
				grid.set_point_solid(Vector2i(x, y), true)

func _to_cell(p):
	return Vector2i(clampi(int(floor((p.x - gx0) / CELL)), 0, gw - 1), clampi(int(floor((p.z - gz0) / CELL)), 0, gh - 1))

func _near_cell(c):
	if not grid.is_point_solid(c):
		return c
	for r in range(1, 14):
		var best = Vector2i(-1, -1)
		var bd = 1e9
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var n = c + Vector2i(dx, dy)
				if n.x < 0 or n.y < 0 or n.x >= gw or n.y >= gh or grid.is_point_solid(n):
					continue
				var d = dx * dx + dy * dy
				if d < bd:
					bd = d
					best = n
		if best.x >= 0:
			return best
	return c

func _near_free(p):
	return _cell_pos(_near_cell(_to_cell(p)))

# Jalan dengan pathfinding. st = status pergerakan milik satu karakter.
func walk(st, node, goal, spd, delta):
	if grid == null:
		return step_to(node, goal, spd, delta)
	if not st.has("goal") or Vector2(st.goal.x - goal.x, st.goal.z - goal.z).length() > 0.3 or st.get("gen", -1) != _gen:
		st.goal = goal
		st.gen = _gen
		var a = _near_cell(_to_cell(node.position))
		var gc = _near_cell(_to_cell(goal))
		var ids = grid.get_id_path(a, gc) if not grid.is_point_solid(a) and not grid.is_point_solid(gc) else []
		var pts = []
		for i in ids.size():
			if i == 0 and ids.size() > 1:
				continue
			pts.append(_cell_pos(ids[i]))
		if not pts.is_empty() and _free(goal) and _to_cell(goal) == gc:
			pts[pts.size() - 1] = goal
		st.path = pts
	while st.path.size() > 0:
		var tgt = st.path[0]
		if step_to(node, tgt, spd, delta):
			return true
		st.path.pop_front()
		if st.path.size() == 0:
			return false
	return false

var _gen = 0

func door_out():
	return Vector3(-width / 2 - 2.2, 0, 3.2)

func door_in():
	return Vector3(-width / 2 + 1.1, 0, 3.2)

func step_to(node, goal, spd, delta):
	var d = goal - node.position
	d.y = 0
	if d.length() < 0.06:
		return false
	var dir = d.normalized()
	node.position += dir * minf(spd * delta, d.length())
	node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 10.0))
	return true

func _process(delta):
	t += delta
	if Game.s.is_empty():
		return
	rebuild()
	if is_instance_valid(clock):
		var m = int(Game.s.minute)
		clock.get_meta("hour").rotation.z = -((m / 60) % 12 + (m % 60) / 60.0) / 12.0 * TAU
		clock.get_meta("minute").rotation.z = -(m % 60) / 60.0 * TAU
	if is_instance_valid(door_sign):
		door_sign.text = "BUKA" if Game.s.open else "TUTUP"
	_customers(delta)
	_workers(delta)
	_player(delta)

func _customers(delta):
	var act = Game.active_orders().filter(func(o): return not o.get("later", false))
	var seen = {}
	var seated = 0
	var stand = 0
	for o in act:
		var id = int(o.id)
		seen[id] = true
		if not people.has(id):
			var ch = Models.character(Models.customer_opts(o.type, id))
			add_child(ch)
			ch.position = door_out()
			var lb = Models.label(ch, Vector3(0, 1.95, 0), o.name, 0.006)
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.no_depth_test = true
			people[id] = {"node": ch, "st": {}}
		var pr = people[id]
		var node = pr.node
		var goal = Vector3.ZERO
		var yaw = 0.0
		var sit = false
		if o.status in ["Selesai", "Menunggu pembayaran"]:
			goal = Vector3(-1.9 + (stand % 3) * 0.5, 0, 3.45 + (stand / 3) * 0.5)
			yaw = PI
			stand += 1
		elif seated < seat_slots.size():
			goal = seat_slots[seated][0]
			yaw = seat_slots[seated][1]
			sit = true
			seated += 1
		else:
			goal = Vector3(-3.0 + (stand % 4) * 0.6, 0, 3.95)
			stand += 1
		var moving = walk(pr.st, node, goal, 2.4, delta)
		if moving:
			node.position.y = absf(sin(t * 9.0)) * 0.03
			Models.animate(node, t, "walk")
		else:
			node.position.y = 0.0
			node.rotation.y = lerp_angle(node.rotation.y, yaw, minf(1.0, delta * 6.0))
			Models.animate(node, t, "sit" if sit else ("talk" if o.status == "Baru" else "idle"))
	for id in people.keys():
		if not seen.has(id):
			leaving.append({"node": people[id].node, "st": {}})
			people.erase(id)
	for l in leaving.duplicate():
		if l.node.position.distance_to(door_out()) < 0.35:
			l.node.queue_free()
			leaving.erase(l)
			continue
		walk(l.st, l.node, door_out(), 2.6, delta)
		l.node.position.y = absf(sin(t * 9.0)) * 0.03
		Models.animate(l.node, t, "walk")

func _workers(delta):
	while workers.size() > Game.s.employees.size():
		workers.pop_back().queue_free()
		wst.pop_back()
	var next_seat = 0
	for i in Game.s.employees.size():
		var e = Game.s.employees[i]
		if i >= workers.size():
			var ch = Models.character(Models.role_opts(e.role, i * 31 + e.name.length()))
			add_child(ch)
			ch.position = Vector3(3.4, 0, 0.8)
			var lb = Models.label(ch, Vector3(0, 1.95, 0), "%s (%s)" % [e.name, e.role], 0.005, Color("9ae8d0"))
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.no_depth_test = true
			workers.append(ch)
			wst.append({})
		var ch = workers[i]
		var goal = Vector3(3.2 + (i % 3) * 0.5, 0, 0.8 + (i / 3) * 0.5)
		var yaw = 0.0
		var mode = "idle"
		var busy = Game.s.orders.any(func(o): return o.who == e.name + "#" + str(i) and o.status == "Sedang dikerjakan")
		match e.role:
			"Kasir":
				goal = Vector3(-4.1 + (i % 2) * 0.4, 0, 1.15)
				mode = "talk"
			"Pemotong Kain":
				goal = Vector3(2.6 + (i % 2) * 0.6 - 0.3, 0, -0.95)
				yaw = PI
				mode = "cut"
			"Petugas Toko":
				goal = patrol[(int(t / 7.0) + i) % patrol.size()]
				mode = "walk"
			_:
				if busy and machine_nodes.size() > 0:
					var slot = SLOTS[next_seat % mini(machine_nodes.size(), SLOTS.size())]
					goal = slot + Vector3(0, 0, 0.78)
					yaw = PI
					mode = "sew"
					next_seat += 1
		var moving = walk(wst[i], ch, goal, 2.0, delta)
		if moving:
			Models.animate(ch, t, "walk")
			ch.position.y = absf(sin(t * 9.0)) * 0.03
		else:
			ch.position.y = 0.0
			if mode != "walk":
				ch.rotation.y = lerp_angle(ch.rotation.y, yaw, minf(1.0, delta * 6.0))
			Models.animate(ch, t, mode)

func _player(delta):
	var v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		v.y += 1.0
	var moving = false
	if v.length() > 0.1 and not _modal_open():
		pending = ""
		var dir = (Vector3(1, 0, 1) * v.x + Vector3(-1, 0, 1) * v.y).normalized()
		var stepv = dir * 3.4 * delta
		var np = player.position
		# geser per sumbu supaya bisa meluncur di sisi benda
		if _free(np + Vector3(stepv.x, 0, 0)):
			np.x += stepv.x
		if _free(np + Vector3(0, 0, stepv.z)):
			np.z += stepv.z
		moving = np.distance_to(player.position) > 0.0005
		player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 10.0))
		player.position = np
		target = np
		pst = {}
	else:
		moving = walk(pst, player, target, 3.4, delta)
	if moving:
		player.position.y = absf(sin(t * 9.0)) * 0.03
		Models.animate(player, t, "walk")
	else:
		player.position.y = 0.0
		Models.animate(player, t, "idle")
		if pending != "":
			var p = pending
			pending = ""
			picked.emit(p)

func _modal_open():
	return false

func _unhandled_input(e):
	if Game.s.is_empty():
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var best = ""
		var best_d = 75.0
		var front = Vector3.ZERO
		for st in STATIONS:
			var d = cam.unproject_position(st[1] + Vector3(0, 0.9, 0)).distance_to(e.position)
			if d < best_d:
				best_d = d
				best = st[0]
				front = st[3]
		if best != "":
			pending = best
			target = front
			return
		var o = cam.project_ray_origin(e.position)
		var n = cam.project_ray_normal(e.position)
		if absf(n.y) > 0.001:
			var k = -o.y / n.y
			target = o + n * k
			pending = ""
