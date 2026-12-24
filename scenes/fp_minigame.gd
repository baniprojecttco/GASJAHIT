extends Control
# Mini-game first-person 3D. Kamera di posisi mata pemain, tangan dan alat terlihat.
# Kontrol: mouse atau sentuh. Mesin jahit juga bisa dengan keyboard (A/D, W/Spasi, S).
# Memancarkan done(skor 0-100).

const Models = preload("res://scripts/models.gd")

signal done(score)

var kind = "jahit"
var tol = 1.0
var hints = true
var fab_col = Color("c9b48a")
var machine_id = "mesin_manual"
var fkind = "kain"

var svc
var vp
var cam
var world
var overlay
var plane_y = 0.012
var down = false
var pos = Vector2.ZERO
var hit = Vector2.ZERO
var finished = false
var t = 0.0
var errors = 0.0
var samples = 0
var phase = 0
var idx = 0
var misses = 0
var info = ""
var prog = 0.0

var hand_r
var hand_l
var held
var tool_offset = Vector3.ZERO
var rt = Vector3.ZERO
var lt = Vector3(-0.38, 0.07, 0.22)
var skin = Color("e0ac84")
var sleeve = Color("9c5a48")

# data per permainan
var path = []
var marks = []
var pts = []
var markers = []
var fab
var machine
var strip
var ticks = []
var tape_label
var target = 0.0
var value = 0.0
var started = false
var segs = []
var pedal = 0.0
var steer = 0.0
var trav = 0.0
var stitch_at = 0.0
var swing = 0.0
var ox = 0.0
var trace_z = 0.0
var zslider = -0.25
var zflag = false
var dip = 0.0
var holes = []
var centre = Vector2.ZERO
var defects = []
var found = []
var align_err = 0.0
var guide_nodes = []

const FAB_LEN = 0.8

func setup(k, tolerance, show_hints, fcol = Color("c9b48a"), mach = "mesin_manual", fk = "kain"):
	kind = k
	tol = tolerance
	hints = show_hints
	fab_col = fcol
	machine_id = mach
	fkind = fk
	custom_minimum_size = Vector2(860, 480)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	svc = SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(860, 480)
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	_build_base()
	hand_r = Models.hand(skin, sleeve, false)
	hand_l = Models.hand(skin, sleeve, true)
	world.add_child(hand_r)
	world.add_child(hand_l)
	hand_r.scale = Vector3.ONE * 0.7
	hand_l.scale = Vector3.ONE * 0.7
	hand_r.position = Vector3(0.2, 0.2, 0.5)
	hand_l.position = Vector3(-0.3, 0.2, 0.5)
	match kind:
		"potong": _init_potong()
		"ukur": _init_ukur()
		"benang": _init_benang()
		"kancing": _init_kancing()
		"resleting": _init_resleting()
		"pola": _init_pola()
		"periksa": _init_periksa()
		_: _init_mesin()

func _set_cam(p, look, fov = 55.0):
	cam.fov = fov
	cam.transform = Transform3D(Basis.looking_at(look - p, Vector3.UP), p)

func _build_base():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("2a221c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("f0dcc0")
	env.environment.ambient_light_energy = 0.3
	env.environment.adjustment_enabled = true
	env.environment.adjustment_saturation = 0.85
	env.environment.adjustment_contrast = 1.06
	world.add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 25, 0)
	sun.light_energy = 0.55
	sun.shadow_enabled = not OS.has_feature("mobile") and not OS.has_feature("web")
	world.add_child(sun)
	var lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 0.9, 0.1)
	lamp.light_color = Color("ffcf94")
	lamp.light_energy = 0.35
	lamp.omni_range = 3.0
	world.add_child(lamp)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.make_current()
	_set_cam(Vector3(0, 0.6, 0.62), Vector3(0, 0, 0.0), 52.0)
	Models.tbox(world, Vector3(0, -0.03, 0.0), Vector3(2.2, 0.06, 1.3), "wood_floor", 0.9, Color.WHITE, 0.55)
	Models.box(world, Vector3(0, -0.062, 0.0), Vector3(2.2, 0.004, 1.3), "6e4a2f")
	Models.tbox(world, Vector3(0, 0.7, -0.78), Vector3(3.4, 1.9, 0.05), "plaster", 0.8, Color("a79684"), 0.9)
	Models.box(world, Vector3(0, 0.55, -0.74), Vector3(1.6, 0.03, 0.14), "5e3f29")
	for i in 7:
		var sp = Models.spool([Color("d63b3b"), Color("2f64d6"), Color("e8c34a"), Color("3aa06a"), Color("f2f2f0"), Color("8a5ad6"), Color("e8883a")][i])
		sp.position = Vector3(-0.66 + i * 0.22, 0.61, -0.72)
		world.add_child(sp)
	var win = Models.box(world, Vector3(0.9, 0.95, -0.74), Vector3(0.7, 0.55, 0.01), "ffe9b8", Vector3.ZERO, 0.5, 0.0, 1.4)
	var sc = Models.scissors()
	sc.position = Vector3(-0.8, 0.9, -0.74)
	sc.rotation_degrees = Vector3(90, 0, 0)
	world.add_child(sc)

# ------------------------------------------------------------ input

func _gui_input(e):
	if finished:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		down = e.pressed
		pos = e.position
		hit = _table_point(pos)
		if e.pressed:
			_press()
		else:
			_release()
	elif e is InputEventMouseMotion:
		pos = e.position
		hit = _table_point(pos)
		if down:
			_drag(e.relative)

func _table_point(p):
	if vp == null or cam == null or size.x <= 1.0:
		return hit
	var q = p * Vector2(vp.size) / size
	var o = cam.project_ray_origin(q)
	var n = cam.project_ray_normal(q)
	if absf(n.y) < 0.001:
		return hit
	var k = (plane_y - o.y) / n.y
	if k < 0.0:
		return hit
	var w = o + n * k
	return Vector2(w.x, w.z)

func _in_pedal(p):
	return p.x > size.x - 110.0 and p.y > 50.0

func _set_pedal(p):
	pedal = clampf(1.0 - (p.y - 70.0) / (size.y - 130.0), 0.0, 1.0)
	if pedal < 0.08:
		pedal = 0.0

func _exit_tree():
	Sfx.machine(false)

func finish(score):
	if finished:
		return
	finished = true
	Sfx.machine(false)
	Sfx.play("notif")
	done.emit(clampf(score, 0.0, 100.0))

func wrong():
	Sfx.play("salah")

func _press():
	match kind:
		"jahit", "obras":
			if _in_pedal(pos):
				_set_pedal(pos)
		"ukur":
			pass
		"benang":
			if idx == 0 and hit.distance_to(pts[0]) < 0.13:
				idx = 1
				Sfx.play("jarum")
				info = "Tarik benang melewati pengait 1, 2, 3, lalu ke lubang jarum. Jangan dilepas."
		"kancing":
			if phase == 0:
				if hit.distance_to(centre) < 0.06 * tol:
					errors += hit.distance_to(centre) / tol
					samples += 1
					_place_button()
				else:
					misses += 1
					wrong()
			else:
				var h = centre + holes[idx % 4]
				var d = hit.distance_to(h)
				if d < 0.026 * tol:
					errors += d / tol
					samples += 1
					Sfx.play("jarum")
					dip = 0.06
					var prev = centre + holes[(idx + 3) % 4]
					if idx > 0:
						var s = Models.new_seg(world, "c0463c", 0.004)
						Models.seg(s, Vector3(prev.x, 0.0255, prev.y), Vector3(h.x, 0.0255, h.y))
					idx += 1
					prog = idx / 12.0
					if idx >= 12:
						finish(100.0 - errors / samples / 0.02 * 18.0 - misses * 6.0)
				else:
					misses += 1
					wrong()
		"pola":
			if idx < pts.size():
				var d = hit.distance_to(pts[idx])
				if d < 0.055 * tol:
					errors += d / tol
					Sfx.play("jarum")
					if idx > 0:
						var s = Models.new_seg(world, "fffbe0", 0.004)
						Models.seg(s, Vector3(pts[idx - 1].x, 0.016, pts[idx - 1].y), Vector3(pts[idx].x, 0.016, pts[idx].y))
					idx += 1
					prog = idx / float(pts.size())
					if idx >= pts.size():
						var s2 = Models.new_seg(world, "fffbe0", 0.004)
						Models.seg(s2, Vector3(pts[-1].x, 0.016, pts[-1].y), Vector3(pts[0].x, 0.016, pts[0].y))
						finish(100.0 - errors / pts.size() / 0.03 * 25.0 - misses * 4.0)
				else:
					misses += 1
					wrong()
		"periksa":
			var best = -1
			for i in defects.size():
				if i not in found and hit.distance_to(defects[i].p) < 0.055 * tol:
					best = i
			if best >= 0:
				found.append(best)
				errors += hit.distance_to(defects[best].p) / tol
				Sfx.play("jarum")
				var ring = Models.torus(world, Vector3(defects[best].p.x, 0.02, defects[best].p.y), 0.035, 0.045, "4ad06a", Vector3.ZERO, 0.4)
				prog = found.size() / 3.0
				if found.size() >= 3:
					finish(100.0 - misses * 10.0 - errors / 3.0 / 0.05 * 10.0)
			else:
				misses += 1
				wrong()
		"resleting":
			if phase == 3:
				pass

func _release():
	match kind:
		"ukur":
			if value > 1.0:
				finish(100.0 - absf(value - target) * 12.0 / tol)
		"benang":
			if idx > 0 and idx < pts.size():
				idx = 0
				misses += 1
				info = "Benang terlepas, ulangi dari gelendong."
				wrong()
		"resleting":
			started = false
			if phase == 0:
				if absf(ox) < 0.03 * tol:
					align_err = absf(ox) / tol
					phase = 1
					trace_z = -0.27
					info = "Jahit sisi kiri resleting: telusuri garis dari atas (jauh) ke bawah."
					Sfx.play("jarum")
				else:
					misses += 1
					wrong()
					info = "Posisi resleting belum lurus di garis. Geser lagi lalu lepaskan."

func _drag(rel):
	match kind:
		"jahit", "obras":
			if _in_pedal(pos):
				_set_pedal(pos)
			else:
				steer = clampf(steer + rel.x * 0.0011, -0.25, 0.25)
		"ukur":
			value = clampf((hit.x + 0.6) * 100.0, 0.0, 100.0)

# ------------------------------------------------------------ jahit mesin

func seam(lz):
	if kind == "obras":
		return 0.012 * sin(lz * 9.0)
	return 0.05 * sin(lz * 7.0) + 0.02 * sin(lz * 17.0)

func _init_mesin():
	var mid = machine_id
	if kind == "obras":
		mid = "mesin_obras"
	elif mid == "mesin_obras" or mid == "mesin_bordir":
		mid = "mesin_manual"
	plane_y = 0.07
	_set_cam(Vector3(0, 0.55, 0.8), Vector3(0, 0.07, -0.03), 48.0)
	Models.box(world, Vector3(0, 0.024, 0.15), Vector3(1.3, 0.048, 0.8), "b9ab92", Vector3.ZERO, 0.4)
	machine = Models.sewing_machine(mid)
	machine.position = Vector3(0, 0, -0.09)
	world.add_child(machine)
	fab = Node3D.new()
	world.add_child(fab)
	fab.position = Vector3(0, 0.056, FAB_LEN * 0.5)
	Models.fabric(fab, Vector3.ZERO, 0.62, FAB_LEN, fab_col, 0.012, fkind)
	var n = int(FAB_LEN / 0.025)
	for i in n:
		var lz = -FAB_LEN * 0.5 + 0.0125 + i * 0.025
		var g = Models.box(fab, Vector3(seam(lz), 0.008, lz), Vector3(0.006 if hints else 0.003, 0.002, 0.016), "fff6d8" if i % 2 == 0 else "e8c34a")
		guide_nodes.append(g)
	info = "Atur pedal (kanan) lalu geser kain kiri/kanan agar jarum tepat di garis. Keyboard: A/D, W/Spasi, S."
	pedal = 0.0

func _step_mesin(delta):
	var kb = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	steer = clampf(steer + kb * 0.22 * delta, -0.25, 0.25)
	if Input.is_key_pressed(KEY_SPACE):
		pedal = 1.0
	elif Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pedal = 0.6
	elif Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pedal = 0.0
	var speed = pedal * 0.13
	Sfx.machine(speed > 0.0 and not finished)
	var lz = -FAB_LEN * 0.5 + trav
	if speed > 0.0 and not finished:
		var d = speed * delta
		var off = absf(steer + seam(lz))
		var pen = 1.0 + maxf(0.0, pedal - 0.7) * 4.0
		errors += off * pen * d
		trav += d
		samples += 1
		swing += pedal * 32.0 * delta
		stitch_at += d
		if stitch_at >= 0.016:
			stitch_at = 0.0
			var wide = 0.022 if kind == "obras" else 0.004
			var sx = -steer
			var m = Models.box(fab, Vector3(sx, 0.0075, lz), Vector3(wide, 0.002, 0.008), "2a2a2e" if kind != "obras" else "e84a4a")
		if trav >= FAB_LEN:
			var avg = errors / maxf(trav, 0.01)
			finish(100.0 - avg / (0.045 * tol) * 50.0 - maxf(0.0, t - 25.0) * 0.8)
	fab.position = Vector3(steer, 0.056, FAB_LEN * 0.5 - trav)
	var nd = machine.get_meta("needle")
	nd.position.y = machine.get_meta("needle_rest") + (sin(swing) * 0.5 + 0.5) * 0.05 - 0.04
	machine.get_meta("wheel").rotation.x = swing
	prog = trav / FAB_LEN
	rt = Vector3(steer + 0.15, 0.085, 0.2)
	lt = Vector3(steer - 0.15, 0.085, 0.2)
	hand_r.rotation_degrees.y = 12.0
	hand_l.rotation_degrees.y = -12.0

# ------------------------------------------------------------ potong

func _init_potong():
	plane_y = 0.014
	fab = Models.fabric(world, Vector3(0, 0.006, 0), 1.0, 0.56, fab_col, 0.012, fkind)
	for i in 41:
		path.append(Vector2(-0.45 + i * 0.0225, 0.11 * sin(i / 6.0)))
	for i in 41:
		var m = Models.box(world, Vector3(path[i].x, 0.014, path[i].y), Vector3(0.016, 0.003, 0.007), "2f4fd6", Vector3(0, 0, 0))
		marks.append(m)
	held = Models.scissors()
	held.rotation_degrees.y = -90.0
	held.scale = Vector3.ONE * 1.5
	hand_r.add_child(held)
	held.position = Vector3(0.0, 0.0, 0.0)
	tool_offset = Vector3(0.3, 0.0, 0.0)
	var start = Models.torus(world, Vector3(path[0].x, 0.02, path[0].y), 0.025, 0.035, "4ad06a", Vector3.ZERO, 0.4)
	markers.append(start)
	info = "Tahan di titik hijau, lalu geser gunting ke kanan mengikuti garis pola."

func _step_potong(delta):
	var opening = 0.45
	if down:
		opening = 0.3 + sin(t * 16.0) * 0.12
	Models.set_scissors_open(held, opening)
	if markers.size() > 0:
		markers[0].scale = Vector3.ONE * (1.0 + sin(t * 6.0) * 0.12)
	if down:
		if not started:
			if hit.distance_to(path[0]) < 0.07 * tol:
				started = true
				if markers.size() > 0:
					markers[0].visible = false
				info = "Ikuti garis, jangan keluar jalur."
		else:
			while idx < path.size() - 1 and hit.x >= path[idx + 1].x - 0.003:
				var d = absf(hit.y - path[idx + 1].y)
				errors += d
				samples += 1
				idx += 1
				marks[idx].material_override = Models.mat("1f9a4a" if d < 0.03 * tol else "e0574a")
				marks[idx - 1].material_override = Models.mat("2a2a2e")
				if idx % 3 == 0:
					Sfx.play("gunting")
			if idx >= path.size() - 1:
				finish(100.0 - errors / maxf(samples, 1) / (0.05 * tol) * 60.0)
	prog = idx / 40.0
	rt = Vector3(hit.x, 0.05 if not down else 0.03, hit.y) - tool_offset
	hand_r.rotation_degrees.y = 0.0

# ------------------------------------------------------------ ukur

func _init_ukur():
	plane_y = 0.014
	fab = Models.fabric(world, Vector3(0, 0.006, 0.02), 1.0, 0.5, fab_col, 0.012, fkind)
	target = randi_range(30, 70)
	var case = Models.tape_measure()
	case.position = Vector3(-0.62, 0.02, 0.0)
	world.add_child(case)
	strip = Node3D.new()
	world.add_child(strip)
	for i in 21:
		var tk = Node3D.new()
		tk.position = Vector3(-0.6 + i * 0.05, 0.026, 0.0)
		strip.add_child(tk)
		Models.box(tk, Vector3(0.025, 0, 0), Vector3(0.05, 0.004, 0.045), "e8c34a")
		Models.box(tk, Vector3(0, 0.003, 0.0), Vector3(0.002, 0.002, 0.045 if i % 2 == 0 else 0.025), "2a2a2e")
		if i % 2 == 0:
			var lb = Models.label(tk, Vector3(0, 0.006, 0.0), str(i * 5), 0.0008, Color("2a2a2e"))
			lb.rotation_degrees.x = -90
			lb.outline_size = 0
		ticks.append(tk)
	var pin = Models.ball(world, Vector3(-0.6 + target * 0.01, 0.05, -0.2), 0.012, "d63b3b")
	if hints:
		Models.box(world, Vector3(-0.6 + target * 0.01, 0.016, -0.1), Vector3(0.004, 0.002, 0.3), "4ad06a", Vector3.ZERO, 0.5, 0.0, 1.0)
	tape_label = Models.label(world, Vector3(0, 0.12, -0.28), "", 0.0016, Color.WHITE)
	tape_label.rotation_degrees.x = -50
	held = Models.box(world, Vector3.ZERO, Vector3(0.016, 0.018, 0.05), "c93a3a")
	info = "Tarik ujung meteran sampai %d cm, lalu lepaskan." % int(target)

func _step_ukur(delta):
	for i in ticks.size():
		ticks[i].visible = float(i * 5) <= value + 0.01
	var ex = -0.6 + value * 0.01
	held.position = Vector3(ex + 0.01, 0.03, 0.0)
	tape_label.text = "Pesanan %d cm  |  Terukur %d cm" % [int(target), int(value)]
	tape_label.position.x = 0.0
	rt = Vector3(ex, 0.05 if not down else 0.04, 0.02)
	prog = value / 100.0

# ------------------------------------------------------------ benang

func _init_benang():
	plane_y = 0.12
	_set_cam(Vector3(0, 0.62, 0.7), Vector3(0, 0.05, 0.02), 55.0)
	pts = [Vector2(-0.55, 0.12), Vector2(-0.3, -0.12), Vector2(-0.05, 0.12), Vector2(0.2, -0.12), Vector2(0.48, 0.04)]
	Models.box(world, Vector3(0, 0.006, 0.0), Vector3(1.4, 0.012, 0.7), "b2a388", Vector3.ZERO, 0.9)
	var sp = Models.spool("c93a3a", true)
	sp.position = Vector3(pts[0].x, 0.065, pts[0].y)
	world.add_child(sp)
	for i in range(1, 4):
		Models.cyl(world, Vector3(pts[i].x, 0.06, pts[i].y), 0.01, 0.12, "888888", Vector3.ZERO, 0.3, 0.8)
		Models.cyl(world, Vector3(pts[i].x, 0.012, pts[i].y), 0.04, 0.02, "555555", Vector3.ZERO, 0.4, 0.6)
		var ring = Models.torus(world, Vector3(pts[i].x, 0.12, pts[i].y), 0.018, 0.034, "c9ccd1", Vector3.ZERO, 0.3, 0.7)
		markers.append(ring)
	var nd = Models.needle(0.34, "dfe3e8")
	nd.scale = Vector3.ONE * 1.3
	nd.position = Vector3(pts[4].x, 0.1, pts[4].y - 0.4)
	nd.rotation_degrees = Vector3(90, 0, 0)
	world.add_child(nd)
	var eye = Models.torus(world, Vector3(pts[4].x, 0.1, pts[4].y), 0.012, 0.03, "c9ccd1", Vector3(90, 0, 0), 0.3, 0.7)
	markers.append(eye)
	for i in 5:
		segs.append(Models.new_seg(world, "d63b3b", 0.006))
	info = "Tekan gelendong merah, lalu tarik benang melewati pengait 1-3 dan ke lubang jarum."

func _step_benang(delta):
	var h3 = Vector3(hit.x, 0.12, hit.y)
	var P = []
	for p in pts:
		P.append(Vector3(p.x, 0.12, p.y))
	P[0].y = 0.1
	for i in segs.size():
		segs[i].visible = false
	if idx > 0:
		for i in range(0, idx - 1):
			Models.seg(segs[i], P[i], P[i + 1])
		if down:
			Models.seg(segs[idx - 1], P[idx - 1], h3)
	else:
		Models.seg(segs[0], P[0], P[0] + Vector3(0.0, 0.0, 0.07))
	if idx > 0 and idx < pts.size() and down:
		if hit.distance_to(pts[idx]) < 0.055 * tol:
			idx += 1
			Sfx.play("jarum")
			if idx >= pts.size():
				finish(100.0 - misses * 15.0)
	for i in markers.size():
		var m = markers[i]
		var mi = i + 1
		var col = "c9ccd1"
		var pulse = 1.0
		if idx > mi:
			col = "4ad06a"
		elif hints and (idx == mi or (idx == 0 and false)):
			col = "f0c43a"
			pulse = 1.0 + sin(t * 8.0) * 0.18
		m.material_override = Models.mat(col, 0.4, 0.3, 0.8 if col != "c9ccd1" else 0.0)
		m.scale = Vector3.ONE * pulse
	prog = idx / float(pts.size())
	var hp = hit if idx > 0 and down else (pts[0] if idx == 0 else hit)
	rt = Vector3(hp.x, 0.1, hp.y)
	hand_r.rotation_degrees.y = 0.0

# ------------------------------------------------------------ kancing

func _init_kancing():
	plane_y = 0.03
	_set_cam(Vector3(0, 0.42, 0.4), Vector3(0, 0.0, 0.0), 46.0)
	fab = Models.fabric(world, Vector3(0, 0.006, 0), 0.6, 0.45, fab_col, 0.012, fkind)
	centre = Vector2(randf_range(-0.05, 0.05), randf_range(-0.04, 0.04))
	Models.box(world, Vector3(centre.x, 0.0135, centre.y), Vector3(0.05, 0.002, 0.004), "2a2a2e")
	Models.box(world, Vector3(centre.x, 0.0135, centre.y), Vector3(0.004, 0.002, 0.05), "2a2a2e")
	var r = 0.045 * 0.32
	holes = [Vector2(-r, -r), Vector2(r, r), Vector2(r, -r), Vector2(-r, r)]
	held = Models.button_model("e8e0cc", 0.045)
	hand_r.add_child(held)
	held.position = Vector3(0, -0.02, -0.05)
	tool_offset = Vector3(0, 0, -0.05)
	info = "Ketuk tanda silang untuk memasang kancing di posisi yang benar."

func _place_button():
	hand_r.remove_child(held)
	world.add_child(held)
	held.position = Vector3(centre.x, 0.0195, centre.y)
	held.rotation = Vector3.ZERO
	phase = 1
	Sfx.play("jarum")
	var nd = Models.needle(0.22)
	hand_r.add_child(nd)
	nd.rotation_degrees = Vector3(-20, 0, 0)
	nd.position = Vector3(0, -0.1, 0.0)
	var btn = held
	held = nd
	tool_offset = Vector3(0, 0, 0)
	info = "Jahit silang: ketuk lubang yang menyala bergantian (12 tusukan)."
	markers.append(Models.ball(world, Vector3.ZERO, 0.007, "f0c43a", Vector3.ONE, 0.3, 0.0, 2.0))

func _step_kancing(delta):
	if phase == 0:
		rt = Vector3(hit.x, 0.06, hit.y) - tool_offset
	else:
		dip = maxf(0.0, dip - delta * 0.3)
		var h = centre + holes[idx % 4]
		if markers.size() > 0:
			markers[0].visible = hints
			markers[0].position = Vector3(h.x, 0.032, h.y)
			markers[0].scale = Vector3.ONE * (1.0 + sin(t * 8.0) * 0.3)
		rt = Vector3(hit.x, 0.12 - dip, hit.y)
		held.rotation_degrees = Vector3(-20, 0, 0)
		held.position = Vector3(0, -0.1, 0.0)
	hand_r.rotation_degrees.y = 0.0

# ------------------------------------------------------------ resleting

func _init_resleting():
	plane_y = 0.02
	_set_cam(Vector3(0, 0.72, 0.58), Vector3(0, 0.0, 0.0), 52.0)
	fab = Models.fabric(world, Vector3(0, 0.006, 0), 0.8, 0.66, fab_col, 0.012, fkind)
	Models.box(world, Vector3(0, 0.0135, 0), Vector3(0.012, 0.002, 0.6), "2a2a2e")
	Models.box(world, Vector3(0, 0.0145, 0), Vector3(0.003, 0.002, 0.6), "fffbe0", Vector3.ZERO, 0.5, 0.0, 0.5)
	fab = Models.zipper_model(0.56, "c0463c")
	world.add_child(fab)
	ox = randf_range(-0.12, 0.12)
	if absf(ox) < 0.05:
		ox = 0.09
	fab.position = Vector3(ox, 0.016, 0)
	info = "Geser resleting sampai tengahnya lurus di garis putih, lalu lepaskan."

func _step_resleting(delta):
	var needle_tool = phase in [1, 2]
	if phase == 0:
		if down:
			ox = clampf(hit.x, -0.25, 0.25)
		fab.position.x = ox
		rt = Vector3(ox, 0.07 if not down else 0.05, 0.1)
	elif needle_tool:
		var lx = ox + (-0.036 if phase == 1 else 0.036)
		if held == null:
			held = Models.needle(0.2)
			world.add_child(held)
			held.rotation_degrees = Vector3(180, 0, 0)
		held.position = Vector3(hit.x, 0.19, hit.y)
		held.visible = true
		if down:
			var goal = Vector2(lx, trace_z)
			if not started:
				if hit.distance_to(goal) < 0.06 * tol:
					started = true
			else:
				var e = absf(hit.x - lx)
				errors += e / tol
				samples += 1
				if hit.y > trace_z + 0.025:
					trace_z = hit.y
					var m = Models.box(world, Vector3(lx, 0.02, trace_z), Vector3(0.004, 0.002, 0.012), "2a2a2e")
					Sfx.play("mesin")
				if hit.y >= 0.27:
					phase += 1
					started = false
					trace_z = -0.27
					if phase == 2:
						info = "Jahit sisi kanan resleting dari atas ke bawah."
					else:
						info = "Uji: tarik kepala resleting ke bawah, lalu kembali ke atas."
						held.visible = false
						zslider = -0.25
		rt = Vector3(hit.x, 0.19, hit.y)
	else:
		var sl = fab.get_meta("slider")
		if down and absf(hit.x - ox) < 0.12:
			zslider = clampf(hit.y, -0.25, 0.25)
			if zslider > 0.24:
				zflag = true
			if zflag and zslider < -0.24:
				finish(100.0 - align_err * 25.0 - errors / maxf(samples, 1) / 0.02 * 22.0 - misses * 5.0)
		sl.position.z = zslider
		rt = Vector3(ox, 0.06, zslider + 0.02)
	var pp = float(phase)
	if phase in [1, 2]:
		pp += (trace_z + 0.27) / 0.54
	prog = pp / 4.0
	hand_r.rotation_degrees.y = 0.0

# ------------------------------------------------------------ pola

func _init_pola():
	plane_y = 0.014
	fab = Models.fabric(world, Vector3(0, 0.006, 0), 1.0, 0.56, fab_col, 0.012, fkind)
	for i in 6:
		var a = deg_to_rad(i * 60.0 + randf_range(-10.0, 10.0))
		var f = randf_range(0.7, 1.0)
		pts.append(Vector2(cos(a) * 0.38 * f, sin(a) * 0.18 * f))
	for i in pts.size():
		var d = Models.ball(world, Vector3(pts[i].x, 0.016, pts[i].y), 0.012, "f0c43a", Vector3(1, 0.4, 1), 0.4, 0.0, 0.6)
		markers.append(d)
		var lb = Models.label(world, Vector3(pts[i].x, 0.02, pts[i].y - 0.035), str(i + 1), 0.0012, Color("2a2a2e"))
		lb.rotation_degrees.x = -90
		lb.outline_size = 0
	held = Models.chalk()
	hand_r.add_child(held)
	held.position = Vector3.ZERO
	tool_offset = Vector3(0, 0, -0.045)
	info = "Tandai titik pola dengan kapur sesuai urutan angka 1 sampai 6."

func _step_pola(delta):
	for i in markers.size():
		markers[i].material_override = Models.mat("4ad06a" if i < idx else ("f0c43a" if i == idx and hints else "d6a030"), 0.4, 0.0, 0.8 if i == idx and hints else 0.2)
		markers[i].scale = Vector3(1, 0.4, 1) * (1.0 + (sin(t * 8.0) * 0.25 if i == idx and hints else 0.0))
	rt = Vector3(hit.x, 0.05 if not down else 0.025, hit.y) - tool_offset
	hand_r.rotation_degrees.y = 0.0

# ------------------------------------------------------------ periksa

func _init_periksa():
	plane_y = 0.02
	fab = Models.fabric(world, Vector3(0, 0.006, 0), 1.0, 0.56, fab_col, 0.012, fkind)
	var tries = 0
	while defects.size() < 3 and tries < 200:
		tries += 1
		var p = Vector2(randf_range(-0.38, 0.38), randf_range(-0.2, 0.2))
		var ok = true
		for d in defects:
			if d.p.distance_to(p) < 0.25:
				ok = false
		if ok:
			defects.append({"p": p, "type": defects.size() % 3})
	for d in defects:
		var p = d.p
		match d.type:
			0:
				Models.cyl(world, Vector3(p.x, 0.0125, p.y), 0.02, 0.003, "1a1a1e")
				for i in 7:
					var a = i * 0.9
					Models.box(world, Vector3(p.x + cos(a) * 0.026, 0.0135, p.y + sin(a) * 0.026), Vector3(0.012, 0.001, 0.002), fab_col.darkened(0.2), Vector3(0, -rad_to_deg(a), 0))
			1:
				Models.cyl(world, Vector3(p.x, 0.0125, p.y), 0.026, 0.002, "7a5a3a", Vector3.ZERO, 0.95)
				Models.cyl(world, Vector3(p.x + 0.01, 0.0128, p.y - 0.005), 0.014, 0.002, "5a3a22", Vector3.ZERO, 0.95)
			_:
				for i in 4:
					Models.box(world, Vector3(p.x - 0.03 + i * 0.02, 0.0135, p.y + sin(i * 1.7) * 0.012), Vector3(0.022, 0.0015, 0.0025), "c93a3a", Vector3(0, i * 20 - 30, 0))
	held = Models.magnifier()
	hand_r.add_child(held)
	held.position = Vector3.ZERO
	tool_offset = Vector3(0, 0, -0.0)
	info = "Cari 3 bagian bermasalah pada kain (lubang, noda, benang lepas) dan ketuk."

func _step_periksa(delta):
	rt = Vector3(hit.x, 0.12, hit.y + 0.1)
	hand_r.rotation_degrees.y = 0.0
	held.position = Vector3(0, -0.05, -0.1)

# ------------------------------------------------------------ loop

func _process(delta):
	if finished or vp == null:
		return
	t += delta
	match kind:
		"potong": _step_potong(delta)
		"ukur": _step_ukur(delta)
		"benang": _step_benang(delta)
		"kancing": _step_kancing(delta)
		"resleting": _step_resleting(delta)
		"pola": _step_pola(delta)
		"periksa": _step_periksa(delta)
		_: _step_mesin(delta)
	var k = minf(1.0, delta * 16.0)
	hand_r.position = hand_r.position.lerp(rt, k)
	hand_l.position = hand_l.position.lerp(lt if kind in ["jahit", "obras"] else Vector3(-0.38 + hit.x * 0.15, 0.07, 0.22), k)
	overlay.queue_redraw()

func _draw_overlay():
	var o = overlay
	var f = o.get_theme_default_font()
	o.draw_rect(Rect2(0, 0, size.x, 38), Color(0, 0, 0, 0.72))
	o.draw_string(f, Vector2(12, 26), info, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 17, Color.WHITE)
	o.draw_rect(Rect2(0, size.y - 8, size.x, 8), Color(0, 0, 0, 0.5))
	o.draw_rect(Rect2(0, size.y - 8, size.x * clampf(prog, 0.0, 1.0), 8), Color("7bd389"))
	if kind in ["jahit", "obras"]:
		var x0 = size.x - 96.0
		o.draw_rect(Rect2(x0, 56, 70, size.y - 100), Color(0.1, 0.1, 0.13, 0.85))
		var h = (size.y - 110.0) * pedal
		o.draw_rect(Rect2(x0 + 6, 56 + (size.y - 100) - 6 - h, 58, h), Color("e0574a") if pedal > 0.7 else Color("7bd389"))
		o.draw_string(f, Vector2(x0 + 4, size.y - 36), "PEDAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		if pedal > 0.7:
			o.draw_string(f, Vector2(x0 - 20, 50), "TERLALU CEPAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e0574a"))
