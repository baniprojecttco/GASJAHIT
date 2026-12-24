extends RefCounted
# Pustaka model 3D low-poly prosedural. Semua bentuk dibuat dari primitif.
# Karakter menghadap +Z. Mesin jahit menghadap +Z (operator di +Z).

static var _mats = {}

const SKINS = ["f1c9a5", "e0ac84", "c68863", "a46b45", "7d4a2e"]
const HAIRS = ["1b1512", "3a2518", "5a3a22", "8a5a30", "c9a45a", "2a2a2e", "7a2a20"]

# ---------------------------------------------------------------- primitif

static func mat(c, rough = 0.8, metal = 0.0, emit = 0.0):
	var col = Color(c)
	var key = "%s|%s|%s|%s" % [col.to_html(), rough, metal, emit]
	if _mats.has(key):
		return _mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m

static func add(parent, mesh, p, col, rot, rough, metal, emit):
	var m = MeshInstance3D.new()
	mesh.material = mat(col, rough, metal, emit)
	m.mesh = mesh
	m.position = p
	m.rotation_degrees = rot
	parent.add_child(m)
	return m

static func box(parent, p, size, col, rot = Vector3.ZERO, rough = 0.8, metal = 0.0, emit = 0.0):
	var mesh = BoxMesh.new()
	mesh.size = size
	return add(parent, mesh, p, col, rot, rough, metal, emit)

static func cyl(parent, p, r, h, col, rot = Vector3.ZERO, rough = 0.8, metal = 0.0, emit = 0.0, r2 = -1.0):
	var mesh = CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r if r2 < 0.0 else r2
	mesh.height = h
	mesh.radial_segments = 12
	mesh.rings = 1
	return add(parent, mesh, p, col, rot, rough, metal, emit)

static func ball(parent, p, r, col, scl = Vector3.ONE, rough = 0.8, metal = 0.0, emit = 0.0):
	var mesh = SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var m = add(parent, mesh, p, col, Vector3.ZERO, rough, metal, emit)
	m.scale = scl
	return m

static func caps(parent, p, r, h, col, rot = Vector3.ZERO, rough = 0.8):
	var mesh = CapsuleMesh.new()
	mesh.radius = r
	mesh.height = maxf(h, r * 2.0 + 0.001)
	mesh.radial_segments = 10
	mesh.rings = 3
	return add(parent, mesh, p, col, rot, rough, 0.0, 0.0)

static func torus(parent, p, inner, outer, col, rot = Vector3.ZERO, rough = 0.6, metal = 0.0):
	var mesh = TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 14
	mesh.ring_segments = 6
	return add(parent, mesh, p, col, rot, rough, metal, 0.0)

static func label(parent, p, text, size = 0.01, col = Color.WHITE):
	var l = Label3D.new()
	l.text = text
	l.position = p
	l.pixel_size = size
	l.font_size = 48
	l.modulate = col
	l.outline_size = 8
	l.double_sided = false
	parent.add_child(l)
	return l

# Batang tipis di antara dua titik (untuk benang, garis, jahitan).
static func new_seg(parent, col, th = 0.006, emit = 0.0):
	var m = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3(th, th, 1.0)
	mesh.material = mat(col, 0.9, 0.0, emit)
	m.mesh = mesh
	parent.add_child(m)
	return m

static func seg(node, a, b):
	var d = b - a
	var l = d.length()
	if l < 0.0005:
		node.visible = false
		return
	node.visible = true
	var up = Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	node.transform = Transform3D(Basis.looking_at(d.normalized(), up).scaled(Vector3(1, 1, l)), (a + b) * 0.5)

static var _tex = {}

static func texture(name):
	if _tex.has(name):
		return _tex[name]
	var path = "res://assets/textures/%s.png" % name
	var t = load(path) if ResourceLoader.exists(path) else null
	_tex[name] = t
	return t

# Material bertekstur, dipetakan dalam koordinat dunia (per_m = ukuran 1 ulangan dalam meter).
static func tmat(name, per_m = 1.0, col = Color.WHITE, rough = 0.85):
	var key = "T|%s|%s|%s" % [name, per_m, Color(col).to_html()]
	if _mats.has(key):
		return _mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.albedo_texture = texture(name)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / per_m
	m.roughness = rough
	_mats[key] = m
	return m

static func tbox(parent, p, size, name, per_m = 1.0, col = Color.WHITE, rough = 0.85):
	var mesh = BoxMesh.new()
	mesh.size = size
	mesh.material = tmat(name, per_m, col, rough)
	var m = MeshInstance3D.new()
	m.mesh = mesh
	m.position = p
	parent.add_child(m)
	return m

static var _weave = null

static func weave_texture():
	if _weave != null:
		return _weave
	var img = Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y in 16:
		for x in 16:
			var v = 0.86 + 0.14 * (1.0 if (x / 2 + y / 2) % 2 == 0 else 0.0) - 0.05 * (y % 2)
			img.set_pixel(x, y, Color(v, v, v))
	_weave = ImageTexture.create_from_image(img)
	return _weave

static func fabric(parent, p, w, d, col, th = 0.012, kind = ""):
	if kind != "" and texture(kind) != null:
		var tm = BoxMesh.new()
		tm.size = Vector3(w, th, d)
		var m2 = StandardMaterial3D.new()
		m2.albedo_texture = texture(kind)
		m2.uv1_triplanar = true
		m2.uv1_world_triplanar = true
		m2.uv1_scale = Vector3.ONE / 0.28
		m2.roughness = 0.3 if kind == "satin" else 0.95
		tm.material = m2
		var tmi = MeshInstance3D.new()
		tmi.mesh = tm
		tmi.position = p
		parent.add_child(tmi)
		return tmi
	var mesh = BoxMesh.new()
	mesh.size = Vector3(w, th, d)
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.albedo_texture = weave_texture()
	m.uv1_scale = Vector3(w * 40.0, d * 40.0, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.95
	mesh.material = m
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = p
	parent.add_child(mi)
	return mi

# ---------------------------------------------------------------- karakter

static func customer_opts(type, seed_id):
	var r = RandomNumberGenerator.new()
	r.seed = int(seed_id) * 7919 + 13
	var female = r.randf() < 0.5
	if type == "Ibu Rumah Tangga":
		female = true
	return {"type": type, "skin": SKINS[r.randi() % SKINS.size()], "hair": HAIRS[r.randi() % HAIRS.size()], "female": female,
		"scale": r.randf_range(0.94, 1.06), "style": r.randi() % 3, "variant": r.randi() % 4}

static func role_opts(role, seed_id):
	var o = customer_opts(role, seed_id + 500)
	if role == "Kasir":
		o.female = true
	return o

static func character(o):
	var root = Node3D.new()
	var P = {}
	var type = o.get("type", "Pelanggan Biasa")
	var female = o.get("female", false)
	var v = int(o.get("variant", 0))
	var skin = Color(o.get("skin", "e0ac84"))
	var hair = Color(o.get("hair", "2a2a2e"))
	var top = Color("4a7fbf")
	var bottom = Color("2f3a52")
	var shoes = Color("262626")
	var hair_style = int(o.get("style", 0))
	var skirt = false
	var short_legs = false
	var long_sleeve = false
	match type:
		"Pelajar":
			top = Color("f4f4f0")
			bottom = Color("e04a4a") if female else Color("39485f")
			skirt = female
			shoes = Color("f0f0f0")
			short_legs = false
		"Pekerja Kantoran":
			top = [Color("a9c8e8"), Color("f0ecdf"), Color("c9b3d9"), Color("9fd0c0")][v]
			bottom = Color("3b3f4a")
			long_sleeve = true
			skirt = female and v % 2 == 0
		"Ibu Rumah Tangga":
			top = [Color("d8708c"), Color("6aa88a"), Color("e0a050"), Color("8a78c8")][v]
			bottom = top.darkened(0.15)
			skirt = true
			long_sleeve = true
			hair_style = 2
		"Mahasiswa":
			top = [Color("8a8f98"), Color("3f6b4f"), Color("b04a3a"), Color("34506e")][v]
			bottom = Color("3d5f93")
			long_sleeve = true
			shoes = Color("f2f2f2")
		"Pengusaha":
			top = Color("23283a")
			bottom = Color("23283a")
			long_sleeve = true
			hair_style = 4
		"Pelanggan Kaya":
			top = [Color("7a2040"), Color("203a6a"), Color("d6b04a"), Color("2a2a2e")][v]
			bottom = Color("f0ece0")
			long_sleeve = true
			shoes = Color("d6b04a")
			skirt = female and v % 2 == 1
		"Pelanggan Terburu-buru":
			top = Color("e0543a")
			bottom = Color("26262a")
			hair_style = 3
			short_legs = true
		"Penjahit":
			top = Color("2f7f84")
			bottom = Color("2f3a52")
		"Kasir":
			top = Color("f4f0e8")
			bottom = Color("2b2f3c")
			long_sleeve = true
			skirt = true
		"Pemotong Kain":
			top = Color("6a6f78")
			bottom = Color("3a3f48")
			long_sleeve = true
			hair_style = 4
		"Petugas Toko":
			top = Color("2f7f84")
			bottom = Color("2b2f3c")
		"Pemain":
			top = Color("f2ead8")
			bottom = Color("3b4a66")
			hair_style = 0
			hair = Color("1b1512")
		_:
			top = [Color("e8c34a"), Color("5ab08a"), Color("c76a8a"), Color("6a8ad8")][v]
			bottom = Color("3d5f93")
			short_legs = v % 2 == 0
	# kaki
	for s in [-1, 1]:
		var leg = Node3D.new()
		leg.position = Vector3(0.1 * s, 0.52, 0)
		root.add_child(leg)
		if short_legs:
			caps(leg, Vector3(0, -0.14, 0), 0.078, 0.3, bottom)
			caps(leg, Vector3(0, -0.38, 0), 0.062, 0.28, skin)
		else:
			caps(leg, Vector3(0, -0.26, 0), 0.075, 0.54, bottom)
		box(leg, Vector3(0, -0.49, 0.04), Vector3(0.14, 0.08, 0.25), shoes)
		P["leg_l" if s < 0 else "leg_r"] = leg
	# badan
	var torso = caps(root, Vector3(0, 0.83, 0), 0.17, 0.62, top)
	torso.scale = Vector3(1.12, 1.0, 0.78)
	P["torso"] = torso
	if skirt:
		cyl(root, Vector3(0, 0.46, 0), 0.19, 0.5 if type == "Ibu Rumah Tangga" else 0.3, bottom, Vector3.ZERO, 0.8, 0.0, 0.0, 0.3 if type == "Ibu Rumah Tangga" else 0.26).position.y = 0.4 if type == "Ibu Rumah Tangga" else 0.5
	else:
		box(root, Vector3(0, 0.56, 0), Vector3(0.38, 0.14, 0.22), bottom)
	cyl(root, Vector3(0, 1.17, 0), 0.05, 0.1, skin)
	# kepala
	var head = Node3D.new()
	head.position = Vector3(0, 1.33, 0)
	root.add_child(head)
	P["head"] = head
	ball(head, Vector3.ZERO, 0.15, skin, Vector3(1, 1.1, 1))
	for s in [-1, 1]:
		ball(head, Vector3(0.055 * s, 0.02, 0.13), 0.019, "1a1a1a")
		box(head, Vector3(0.055 * s, 0.06, 0.135), Vector3(0.05, 0.01, 0.01), hair.darkened(0.2))
		ball(head, Vector3(0.15 * s, 0, 0), 0.03, skin)
	ball(head, Vector3(0, -0.02, 0.145), 0.02, skin.darkened(0.08))
	box(head, Vector3(0, -0.07, 0.138), Vector3(0.05, 0.01, 0.01), "a0524a")
	var hijab = type == "Ibu Rumah Tangga" and v % 2 == 1
	if hijab:
		head.get_child(0).visible = true
		ball(head, Vector3(0, 0.0, -0.01), 0.175, top.lightened(0.1), Vector3(1, 1.14, 1.0))
		box(head, Vector3(0, -0.2, 0.0), Vector3(0.3, 0.16, 0.22), top.lightened(0.1))
		ball(head, Vector3(0, -0.01, 0.1), 0.11, skin, Vector3(1, 1.2, 0.6))
		for s in [-1, 1]:
			ball(head, Vector3(0.05 * s, 0.02, 0.165), 0.017, "1a1a1a")
		box(head, Vector3(0, -0.06, 0.168), Vector3(0.045, 0.01, 0.01), "a0524a")
	else:
		match hair_style:
			0:
				ball(head, Vector3(0, 0.05, -0.02), 0.16, hair, Vector3(1, 0.75, 1.02))
			1:
				ball(head, Vector3(0, 0.05, -0.02), 0.16, hair, Vector3(1, 0.75, 1.02))
				box(head, Vector3(0, -0.12, -0.12), Vector3(0.3, 0.4, 0.08), hair)
			2:
				ball(head, Vector3(0, 0.05, -0.02), 0.16, hair, Vector3(1, 0.75, 1.02))
				ball(head, Vector3(0, 0.2, -0.06), 0.07, hair)
			3:
				ball(head, Vector3(0, 0.05, -0.02), 0.155, hair, Vector3(1, 0.7, 1.0))
				for i in 5:
					cyl(head, Vector3((i - 2) * 0.06, 0.18, -0.01), 0.0, 0.12, hair, Vector3(0, 0, (i - 2) * -14), 0.8, 0.0, 0.0, 0.035)
			4:
				ball(head, Vector3(0, 0.06, -0.03), 0.158, hair, Vector3(1, 0.62, 1.05))
				box(head, Vector3(0, 0.12, 0.06), Vector3(0.28, 0.03, 0.1), hair)
			_:
				pass
	# lengan
	for s in [-1, 1]:
		var arm = Node3D.new()
		arm.position = Vector3(0.245 * s, 1.07, 0)
		root.add_child(arm)
		caps(arm, Vector3(0, -0.13, 0), 0.058, 0.3, top)
		caps(arm, Vector3(0, -0.37, 0), 0.05, 0.26, top if long_sleeve else skin)
		ball(arm, Vector3(0, -0.53, 0), 0.05, skin)
		P["arm_l" if s < 0 else "arm_r"] = arm
	# aksesori tiap tipe
	match type:
		"Pelajar":
			box(root, Vector3(0, 0.95, 0.12), Vector3(0.05, 0.22, 0.02), "c93a3a")
			box(root, Vector3(0, 0.88, -0.2), Vector3(0.3, 0.42, 0.14), ["3a6ad6", "d6a03a", "3aa06a", "9a4ad6"][v])
			box(root, Vector3(0, 0.78, -0.285), Vector3(0.2, 0.14, 0.03), "ffffff")
		"Pekerja Kantoran":
			box(root, Vector3(0, 0.98, 0.125), Vector3(0.06, 0.28, 0.02), "7a2a2a")
			box(root, Vector3(0.09, 0.9, 0.13), Vector3(0.07, 0.1, 0.01), "ffffff")
			if v % 2 == 1:
				torus(head, Vector3(0, 0.02, 0.14), 0.045, 0.06, "222222", Vector3(90, 0, 0)).scale = Vector3(1.6, 1.6, 1)
		"Ibu Rumah Tangga":
			box(P.arm_r, Vector3(0, -0.66, 0.02), Vector3(0.22, 0.24, 0.1), ["d6a05a", "6aa0d6", "d66a8a", "8ac07a"][v])
			torus(P.arm_r, Vector3(0, -0.52, 0.02), 0.055, 0.07, "6b4a2a", Vector3(0, 90, 0))
		"Mahasiswa":
			box(root, Vector3(0, 0.88, -0.2), Vector3(0.3, 0.44, 0.14), "2a2f3a")
			ball(root, Vector3(0, 1.17, -0.12), 0.1, top.darkened(0.1), Vector3(1.2, 0.7, 0.8))
			torus(head, Vector3(0, 0.02, 0), 0.15, 0.17, "202020", Vector3(0, 0, 90)).scale = Vector3(1, 1, 0.9)
			for s in [-1, 1]:
				cyl(head, Vector3(0.165 * s, 0, 0), 0.045, 0.04, "202020", Vector3(0, 0, 90))
		"Pengusaha":
			box(root, Vector3(0, 0.96, 0.12), Vector3(0.1, 0.3, 0.01), "ffffff")
			box(root, Vector3(0, 0.95, 0.13), Vector3(0.05, 0.28, 0.01), "b02a2a")
			box(P.arm_l, Vector3(0, -0.64, 0.03), Vector3(0.1, 0.24, 0.34), "6b4a2a")
			box(P.arm_l, Vector3(0, -0.52, 0.03), Vector3(0.04, 0.03, 0.12), "d6b04a")
		"Pelanggan Kaya":
			cyl(root, Vector3(0, 1.15, 0), 0.19, 0.07, "f4f0e8", Vector3.ZERO, 0.95, 0.0, 0.0, 0.16)
			torus(root, Vector3(0, 1.12, 0.03), 0.11, 0.125, "e8c34a", Vector3(80, 0, 0), 0.2, 0.9)
			box(head, Vector3(0, 0.02, 0.14), Vector3(0.2, 0.045, 0.02), "0a0a0a", Vector3.ZERO, 0.2)
			box(P.arm_r, Vector3(0, -0.6, 0.03), Vector3(0.18, 0.14, 0.07), "b02a5a")
			torus(P.arm_r, Vector3(0.12, -0.52, 0), 0.01, 0.025, "e8c34a", Vector3(0, 0, 0), 0.2, 0.9)
		"Pelanggan Biasa":
			if v % 3 == 0:
				cyl(head, Vector3(0, 0.14, 0), 0.16, 0.06, top.darkened(0.2), Vector3.ZERO, 0.8, 0.0, 0.0, 0.17)
				box(head, Vector3(0, 0.11, 0.17), Vector3(0.2, 0.02, 0.12), top.darkened(0.2))
		"Pelanggan Terburu-buru":
			box(P.arm_r, Vector3(0, -0.6, 0.04), Vector3(0.07, 0.12, 0.015), "1a1a1a", Vector3.ZERO, 0.3)
			ball(head, Vector3(0.17, 0.12, 0.05), 0.022, "6ac0f0", Vector3(0.7, 1.2, 0.7), 0.2)
			box(P.arm_l, Vector3(0, -0.45, 0), Vector3(0.1, 0.03, 0.1), "d6d6d6", Vector3.ZERO, 0.3, 0.8)
		"Penjahit":
			box(root, Vector3(0, 0.78, 0.13), Vector3(0.34, 0.56, 0.02), "f0e6c8")
			torus(root, Vector3(0, 1.1, 0), 0.1, 0.125, "e8c34a", Vector3(70, 0, 0))
			ball(P.arm_l, Vector3(0.04, -0.5, 0), 0.04, "c93a3a")
		"Kasir":
			box(root, Vector3(0.09, 0.95, 0.125), Vector3(0.08, 0.05, 0.01), "ffffff")
			torus(head, Vector3(0, 0.05, 0), 0.16, 0.175, "202020", Vector3(0, 0, 90))
			box(head, Vector3(0.12, -0.08, 0.1), Vector3(0.015, 0.015, 0.1), "202020")
			box(root, Vector3(0, 1.05, 0.12), Vector3(0.18, 0.06, 0.02), "c93a3a")
		"Pemotong Kain":
			box(root, Vector3(0, 0.85, 0.13), Vector3(0.38, 0.5, 0.03), "e07a2a")
			box(head, Vector3(0, 0.03, 0.14), Vector3(0.22, 0.05, 0.02), "bfe8f0", Vector3.ZERO, 0.1)
			box(root, Vector3(-0.2, 0.55, 0.1), Vector3(0.04, 0.16, 0.03), "c0c0c0", Vector3.ZERO, 0.3, 0.8)
		"Petugas Toko":
			cyl(head, Vector3(0, 0.14, 0), 0.16, 0.06, "2f7f84", Vector3.ZERO, 0.8, 0.0, 0.0, 0.17)
			box(head, Vector3(0, 0.11, 0.17), Vector3(0.2, 0.02, 0.1), "2f7f84")
			box(root, Vector3(0.09, 0.95, 0.125), Vector3(0.08, 0.05, 0.01), "ffffff")
		"Pemain":
			box(root, Vector3(0, 0.74, 0.13), Vector3(0.36, 0.62, 0.02), "c0463c")
			box(root, Vector3(0, 0.98, 0.1), Vector3(0.05, 0.3, 0.01), "c0463c")
			var gl = label(root, Vector3(0, 0.8, 0.145), "GASS", 0.004, Color("f6ecd2"))
			gl.outline_size = 0
			torus(root, Vector3(0, 1.1, 0), 0.1, 0.125, "e8c34a", Vector3(70, 0, 0))
			for s in [-1, 1]:
				torus(head, Vector3(0.06 * s, 0.02, 0.14), 0.025, 0.036, "202020", Vector3(90, 0, 0))
			box(head, Vector3(0, 0.1, 0.0), Vector3(0.33, 0.03, 0.3), "c0463c")
	root.scale = Vector3.ONE * float(o.get("scale", 1.0))
	root.set_meta("p", P)
	return root

static func animate(ch, t, mode):
	# mode: "idle", "walk", "sit", "sew", "cut", "talk"
	var P = ch.get_meta("p")
	var a = 0.0
	P.leg_l.rotation.x = 0.0
	P.leg_r.rotation.x = 0.0
	P.arm_l.rotation.x = 0.0
	P.arm_r.rotation.x = 0.0
	P.arm_l.rotation.z = 0.05
	P.arm_r.rotation.z = -0.05
	P.torso.rotation.x = 0.0
	P.head.rotation.x = 0.0
	P.head.rotation.y = 0.0
	match mode:
		"walk":
			a = sin(t * 9.0) * 0.7
			P.leg_l.rotation.x = a
			P.leg_r.rotation.x = -a
			P.arm_l.rotation.x = -a * 0.8
			P.arm_r.rotation.x = a * 0.8
		"sit":
			P.leg_l.rotation.x = -1.45
			P.leg_r.rotation.x = -1.45
			P.arm_l.rotation.x = -0.5
			P.arm_r.rotation.x = -0.5
			P.head.rotation.y = sin(t * 0.7) * 0.4
		"sew":
			P.leg_l.rotation.x = -1.45
			P.leg_r.rotation.x = -1.45
			P.arm_l.rotation.x = -1.2 + sin(t * 14.0) * 0.05
			P.arm_r.rotation.x = -1.2 - sin(t * 14.0) * 0.05
			P.torso.rotation.x = 0.12
			P.head.rotation.x = 0.35
		"cut":
			P.arm_l.rotation.x = -1.1
			P.arm_r.rotation.x = -1.2 + sin(t * 6.0) * 0.25
			P.head.rotation.x = 0.3
		"talk":
			P.arm_r.rotation.x = -0.6 + sin(t * 5.0) * 0.3
			P.head.rotation.y = sin(t * 1.5) * 0.2
		_:
			P.arm_l.rotation.x = sin(t * 1.5) * 0.04
			P.arm_r.rotation.x = -sin(t * 1.5) * 0.04
			P.torso.scale.y = 1.0 + sin(t * 2.0) * 0.012
			P.head.rotation.y = sin(t * 0.6) * 0.25

# ---------------------------------------------------------------- tangan first-person

static func hand(skin, sleeve, left = false):
	var n = Node3D.new()
	var s = -1.0 if left else 1.0
	box(n, Vector3(0, 0, 0), Vector3(0.075, 0.026, 0.08), skin)
	for i in 4:
		var f = box(n, Vector3((i - 1.5) * 0.019, -0.002, -0.063), Vector3(0.017, 0.016, 0.05), skin, Vector3(-18, 0, 0))
		f.scale.z = 1.0 - absf(i - 1.5) * 0.08
	box(n, Vector3(0.05 * s, -0.004, -0.02), Vector3(0.02, 0.018, 0.05), skin, Vector3(0, -28 * s, 0))
	box(n, Vector3(0, 0.03, 0.24), Vector3(0.062, 0.058, 0.38), skin, Vector3(-14, 0, 0))
	box(n, Vector3(0, 0.05, 0.3), Vector3(0.082, 0.078, 0.2), sleeve, Vector3(-14, 0, 0))
	return n

# ---------------------------------------------------------------- alat kecil

static func scissors():
	var n = Node3D.new()
	var jaws = []
	for s in [-1, 1]:
		var j = Node3D.new()
		n.add_child(j)
		box(j, Vector3(0.0, 0, -0.1), Vector3(0.012, 0.006, 0.2), "d8dce2", Vector3.ZERO, 0.2, 0.9)
		box(j, Vector3(0.0, 0, 0.03), Vector3(0.016, 0.008, 0.08), "c93a3a")
		torus(j, Vector3(0.0, 0, 0.1), 0.014, 0.028, "c93a3a", Vector3(90, 0, 0), 0.5)
		jaws.append(j)
	cyl(n, Vector3(0, 0.005, 0), 0.01, 0.014, "888888", Vector3.ZERO, 0.3, 0.9)
	n.set_meta("jaws", jaws)
	return n

static func set_scissors_open(n, ang):
	var jaws = n.get_meta("jaws")
	jaws[0].rotation.y = -ang
	jaws[1].rotation.y = ang

static func chalk():
	var n = Node3D.new()
	box(n, Vector3(0, 0, 0), Vector3(0.05, 0.012, 0.09), "f2eec8", Vector3(0, 20, 0), 0.95)
	box(n, Vector3(0, 0.0, -0.045), Vector3(0.03, 0.012, 0.02), "d6d0a0", Vector3(0, 20, 0), 0.95)
	return n

static func needle(long = 0.14, col = "dfe3e8"):
	var n = Node3D.new()
	cyl(n, Vector3(0, long * 0.5, 0), 0.0035, long, col, Vector3.ZERO, 0.2, 0.9)
	torus(n, Vector3(0, long - 0.01, 0), 0.002, 0.006, col, Vector3(0, 90, 0), 0.2, 0.9)
	cyl(n, Vector3(0, 0, 0), 0.0, 0.012, col, Vector3.ZERO, 0.2, 0.9, 0.0, 0.0035)
	return n

static func magnifier():
	var n = Node3D.new()
	torus(n, Vector3(0, 0, 0), 0.04, 0.052, "2a2a2e", Vector3.ZERO, 0.4, 0.5)
	cyl(n, Vector3(0, 0, 0), 0.045, 0.004, Color(0.7, 0.9, 1.0, 0.35), Vector3.ZERO, 0.05)
	box(n, Vector3(0, 0, 0.1), Vector3(0.016, 0.016, 0.1), "6b4a2a", Vector3.ZERO, 0.6)
	return n

static func button_model(col = "e8e0cc", r = 0.045):
	var n = Node3D.new()
	cyl(n, Vector3.ZERO, r, 0.012, col, Vector3.ZERO, 0.4)
	cyl(n, Vector3(0, 0.0065, 0), r * 0.72, 0.004, Color(col).darkened(0.12), Vector3.ZERO, 0.4)
	for i in 4:
		cyl(n, Vector3(((i % 2) * 2 - 1) * r * 0.32, 0.009, (int(i / 2) * 2 - 1) * r * 0.32), r * 0.14, 0.006, "2a2a2e")
	return n

static func spool(col, big = false, multi = false):
	var n = Node3D.new()
	var k = 1.35 if big else 1.0
	cyl(n, Vector3(0, -0.05 * k, 0), 0.05 * k, 0.008, "c9a56b", Vector3.ZERO, 0.7)
	cyl(n, Vector3(0, 0.05 * k, 0), 0.05 * k, 0.008, "c9a56b", Vector3.ZERO, 0.7)
	cyl(n, Vector3(0, 0, 0), 0.037 * k, 0.095 * k, col, Vector3.ZERO, 0.9)
	if multi:
		for i in 3:
			cyl(n, Vector3(0, (i - 1) * 0.03, 0), 0.039, 0.022, [Color("e84a4a"), Color("f0c43a"), Color("3a8ae8")][i], Vector3.ZERO, 0.9)
	else:
		for i in 3:
			cyl(n, Vector3(0, (i - 1) * 0.028 * k, 0), 0.0375 * k, 0.003, Color(col).darkened(0.18), Vector3.ZERO, 0.9)
	cyl(n, Vector3(0, 0.055 * k, 0), 0.01, 0.004, "3a2a1a")
	if big:
		cyl(n, Vector3(0, 0, 0), 0.04 * k, 0.02, "e8c34a", Vector3.ZERO, 0.4, 0.6)
	return n

static func fabric_roll(col, kind = "plain"):
	var n = Node3D.new()
	var c = Color(col)
	var rough = 0.3 if kind == "satin" else 0.95
	cyl(n, Vector3.ZERO, 0.095, 0.5, c, Vector3(0, 0, 90), rough)
	cyl(n, Vector3(0, 0, 0), 0.03, 0.56, "b89a6a", Vector3(0, 0, 90), 0.9)
	for s in [-1, 1]:
		cyl(n, Vector3(0.251 * s, 0, 0), 0.09, 0.003, c.lightened(0.18), Vector3(0, 0, 90), rough)
		cyl(n, Vector3(0.253 * s, 0, 0), 0.055, 0.003, c.darkened(0.15), Vector3(0, 0, 90), rough)
		cyl(n, Vector3(0.255 * s, 0, 0), 0.034, 0.003, "b89a6a", Vector3(0, 0, 90), 0.9)
	box(n, Vector3(0, -0.092, 0.07), Vector3(0.5, 0.006, 0.12), c.lightened(0.08), Vector3(25, 0, 0), rough)
	match kind:
		"denim":
			for i in 6:
				box(n, Vector3(-0.2 + i * 0.08, 0.0, 0.0), Vector3(0.006, 0.192, 0.192), c.darkened(0.12), Vector3.ZERO, 0.95)
		"wol":
			for i in 8:
				ball(n, Vector3(-0.22 + i * 0.062, 0.093, (i % 3 - 1) * 0.02), 0.014, c.lightened(0.3))
		"linen":
			for i in 5:
				box(n, Vector3(-0.2 + i * 0.1, 0.0, 0.0), Vector3(0.004, 0.194, 0.194), c.lightened(0.2), Vector3.ZERO, 0.95)
		"katun":
			for i in 6:
				ball(n, Vector3(-0.2 + i * 0.08, 0.094, (i % 2) * 0.03 - 0.015), 0.012, "e87a9a")
		"polyester":
			box(n, Vector3(0, 0.0, 0.0), Vector3(0.5, 0.196, 0.04), c.lightened(0.25), Vector3.ZERO, 0.6)
	return n

static func scissors_prop():
	return scissors()

static func tape_measure():
	var n = Node3D.new()
	cyl(n, Vector3.ZERO, 0.07, 0.03, "e8c34a", Vector3.ZERO, 0.5)
	cyl(n, Vector3(0, 0.017, 0), 0.045, 0.006, "f6ecd2", Vector3.ZERO, 0.5)
	cyl(n, Vector3(0, 0.02, 0), 0.012, 0.008, "c93a3a")
	return n

static func zipper_model(length = 0.5, col = "2a2a2e"):
	var n = Node3D.new()
	for s in [-1, 1]:
		box(n, Vector3(0.026 * s, 0, 0), Vector3(0.034, 0.004, length), col)
		var cnt = int(length / 0.014)
		for i in cnt:
			box(n, Vector3(0.0075 * s, 0.004, -length * 0.5 + 0.007 + i * 0.014), Vector3(0.011, 0.006, 0.0075), "d8dce2", Vector3.ZERO, 0.2, 0.9)
	var slider = Node3D.new()
	slider.position = Vector3(0, 0.01, -length * 0.5 + 0.03)
	n.add_child(slider)
	box(slider, Vector3.ZERO, Vector3(0.04, 0.014, 0.05), "c9ccd1", Vector3.ZERO, 0.2, 0.9)
	box(slider, Vector3(0, 0.01, 0.02), Vector3(0.016, 0.006, 0.05), "e8c34a", Vector3(-10, 0, 0), 0.2, 0.9)
	n.set_meta("slider", slider)
	return n

# ---------------------------------------------------------------- mesin jahit

static func sewing_machine(id):
	var n = Node3D.new()
	var body = Color("25252b")
	var accent = Color("d4a64a")
	var rough = 0.35
	var metal = 0.5
	match id:
		"mesin_listrik":
			body = Color("f2f0ea")
			accent = Color("3f7fd6")
			rough = 0.4
			metal = 0.0
		"mesin_obras":
			body = Color("4f8a56")
			accent = Color("c9ccd1")
			rough = 0.45
			metal = 0.1
		"mesin_bordir":
			body = Color("7a5ea8")
			accent = Color("e8d9ff")
			rough = 0.4
			metal = 0.1
	var wide = id == "mesin_bordir"
	box(n, Vector3(0.02, 0.025, 0), Vector3(0.62 if not wide else 0.7, 0.05, 0.24), body, Vector3.ZERO, rough, metal)
	box(n, Vector3(0.0, 0.052, 0.0), Vector3(0.14, 0.004, 0.1), "d8dce2", Vector3.ZERO, 0.2, 0.9)
	var round_arm = id == "mesin_listrik" or id == "mesin_bordir"
	if round_arm:
		caps(n, Vector3(0.2, 0.19, -0.02), 0.075, 0.3, body, Vector3.ZERO, rough)
		caps(n, Vector3(0.1, 0.34, -0.02), 0.07, 0.3, body, Vector3(0, 0, 90), rough)
		ball(n, Vector3(-0.03, 0.3, 0), 0.085, body, Vector3(1, 1.1, 1), rough)
	else:
		box(n, Vector3(0.2, 0.2, -0.02), Vector3(0.14, 0.3, 0.17), body, Vector3.ZERO, rough, metal)
		box(n, Vector3(0.06, 0.345, -0.02), Vector3(0.38, 0.1, 0.16), body, Vector3.ZERO, rough, metal)
		box(n, Vector3(-0.01, 0.29, 0.0), Vector3(0.12, 0.17, 0.17), body, Vector3.ZERO, rough, metal)
	var needle_node = Node3D.new()
	needle_node.position = Vector3(0, 0.2, 0.09)
	n.add_child(needle_node)
	cyl(needle_node, Vector3(0, 0.03, 0), 0.006, 0.16, "d8dce2", Vector3.ZERO, 0.2, 0.9)
	cyl(needle_node, Vector3(0, -0.05, 0), 0.0025, 0.07, "f0f0f0", Vector3.ZERO, 0.1, 1.0)
	box(n, Vector3(0, 0.07, 0.09), Vector3(0.05, 0.018, 0.045), "c9ccd1", Vector3.ZERO, 0.3, 0.8)
	cyl(n, Vector3(0, 0.12, 0.09), 0.01, 0.1, "c9ccd1", Vector3.ZERO, 0.3, 0.8)
	var wheel = Node3D.new()
	wheel.position = Vector3(0.31, 0.3, -0.02)
	n.add_child(wheel)
	cyl(wheel, Vector3.ZERO, 0.075 if id == "mesin_manual" else 0.05, 0.03, "1a1a1e" if id == "mesin_manual" else accent, Vector3(0, 0, 90), 0.4, 0.3)
	cyl(wheel, Vector3(0.02, 0, 0), 0.025, 0.03, accent, Vector3(0, 0, 90), 0.3, 0.6)
	box(wheel, Vector3(0.035, 0.0, 0.0), Vector3(0.012, 0.1, 0.012), "888888", Vector3.ZERO, 0.3, 0.8)
	match id:
		"mesin_manual":
			box(n, Vector3(0.04, 0.347, 0.062), Vector3(0.3, 0.014, 0.004), accent, Vector3.ZERO, 0.3, 0.8)
			box(n, Vector3(0.2, 0.3, 0.066), Vector3(0.1, 0.014, 0.004), accent, Vector3.ZERO, 0.3, 0.8)
			cyl(n, Vector3(0.12, 0.42, -0.02), 0.006, 0.1, "d8dce2", Vector3.ZERO, 0.2, 0.9)
			var sp = spool("c93a3a")
			sp.scale = Vector3.ONE * 0.5
			sp.position = Vector3(0.12, 0.44, -0.02)
			n.add_child(sp)
			ball(n, Vector3(-0.07, 0.37, 0.04), 0.014, accent, Vector3.ONE, 0.3, 0.8)
		"mesin_listrik":
			box(n, Vector3(0.2, 0.2, 0.055), Vector3(0.1, 0.12, 0.01), accent, Vector3.ZERO, 0.4)
			for i in 3:
				ball(n, Vector3(0.17 + i * 0.03, 0.2, 0.065), 0.009, Color("f4f4f4"), Vector3.ONE, 0.3, 0.0, 0.6)
			ball(n, Vector3(0, 0.22, 0.09), 0.01, "fff3c0", Vector3.ONE, 0.2, 0.0, 2.5)
			cyl(n, Vector3(0.1, 0.43, -0.02), 0.006, 0.05, "d8dce2", Vector3.ZERO, 0.2, 0.9)
		"mesin_obras":
			box(n, Vector3(-0.02, 0.4, -0.06), Vector3(0.22, 0.06, 0.1), accent, Vector3.ZERO, 0.3, 0.7)
			cyl(n, Vector3(0.14, 0.48, -0.08), 0.007, 0.28, "d8dce2", Vector3.ZERO, 0.2, 0.9)
			for i in 4:
				cyl(n, Vector3(-0.1 + i * 0.07, 0.62, -0.08), 0.014, 0.075, [Color("e84a4a"), Color("f0c43a"), Color("3a8ae8"), Color("f4f4f4")][i], Vector3.ZERO, 0.9, 0.0, 0.0, 0.03)
			box(n, Vector3(0, 0.1, 0.12), Vector3(0.12, 0.06, 0.02), accent, Vector3.ZERO, 0.3, 0.8)
		"mesin_bordir":
			box(n, Vector3(0.2, 0.22, 0.055), Vector3(0.12, 0.1, 0.01), "5ab0ff", Vector3.ZERO, 0.2, 0.0, 1.6)
			torus(n, Vector3(0, 0.062, 0.13), 0.085, 0.1, "e8c34a", Vector3.ZERO, 0.4, 0.4)
			box(n, Vector3(0, 0.058, 0.13), Vector3(0.18, 0.006, 0.18), "f4efe4")
			cyl(n, Vector3(0, 0.42, -0.02), 0.012, 0.1, accent, Vector3.ZERO, 0.4, 0.5)
	n.set_meta("needle", needle_node)
	n.set_meta("needle_rest", needle_node.position.y)
	n.set_meta("wheel", wheel)
	n.set_meta("contact", Vector3(0, 0.052, 0.09))
	n.set_meta("plate_y", 0.052)
	return n

static func foot_pedal(col = "2a2a2e"):
	var n = Node3D.new()
	box(n, Vector3(0, 0.02, 0), Vector3(0.2, 0.04, 0.14), col, Vector3.ZERO, 0.5, 0.2)
	box(n, Vector3(0, 0.05, 0.0), Vector3(0.18, 0.015, 0.12), "c0463c", Vector3(-8, 0, 0))
	return n

# ---------------------------------------------------------------- perabot

static func table(w = 1.2, d = 0.8, h = 0.75, col = "a9764b", drawers = false):
	var n = Node3D.new()
	tbox(n, Vector3(0, h, 0), Vector3(w, 0.06, d), "wood_dark", 0.8, Color(col).lightened(0.35), 0.6)
	box(n, Vector3(0, h - 0.045, 0), Vector3(w - 0.08, 0.03, d - 0.08), Color(col).darkened(0.25), Vector3.ZERO, 0.7)
	for x in [-1, 1]:
		for z in [-1, 1]:
			box(n, Vector3((w / 2 - 0.05) * x, h / 2 - 0.02, (d / 2 - 0.05) * z), Vector3(0.06, h - 0.04, 0.06), Color(col).darkened(0.3), Vector3.ZERO, 0.7)
	if drawers:
		for i in 2:
			box(n, Vector3(w / 2 - 0.2, h - 0.15 - i * 0.12, d / 2 - 0.06), Vector3(0.3, 0.1, 0.02), Color(col).darkened(0.15))
			ball(n, Vector3(w / 2 - 0.2, h - 0.15 - i * 0.12, d / 2 - 0.045), 0.012, "d6b04a", Vector3.ONE, 0.3, 0.8)
	return n

static func chair(col = "c0463c", wood = "8a5a3b"):
	var n = Node3D.new()
	box(n, Vector3(0, 0.45, 0), Vector3(0.46, 0.07, 0.46), col, Vector3.ZERO, 0.7)
	box(n, Vector3(0, 0.75, -0.21), Vector3(0.46, 0.5, 0.05), col, Vector3(-6, 0, 0), 0.7)
	for x in [-1, 1]:
		for z in [-1, 1]:
			cyl(n, Vector3(0.19 * x, 0.21, 0.19 * z), 0.022, 0.42, wood, Vector3.ZERO, 0.6)
	return n

static func sofa(c = "3a6a8a"):
	var n = Node3D.new()
	var col = Color(c)
	box(n, Vector3(0, 0.3, 0), Vector3(1.5, 0.28, 0.65), col, Vector3.ZERO, 0.9)
	box(n, Vector3(0, 0.62, -0.27), Vector3(1.5, 0.5, 0.15), col.darkened(0.1), Vector3(-6, 0, 0), 0.9)
	for s in [-1, 1]:
		box(n, Vector3(0.7 * s, 0.45, 0), Vector3(0.12, 0.4, 0.65), col.darkened(0.15), Vector3.ZERO, 0.9)
	for i in 3:
		box(n, Vector3((i - 1) * 0.46, 0.47, 0.03), Vector3(0.44, 0.1, 0.5), col.lightened(0.1), Vector3.ZERO, 0.95)
	for s in [-1, 1]:
		box(n, Vector3(0.6 * s, 0.1, 0.25), Vector3(0.06, 0.2, 0.06), "3a2a1a")
		box(n, Vector3(0.6 * s, 0.1, -0.25), Vector3(0.06, 0.2, 0.06), "3a2a1a")
	return n

static func kasir_desk():
	var n = Node3D.new()
	box(n, Vector3(0, 0.45, 0), Vector3(1.7, 0.9, 0.7), "6e4a2f", Vector3.ZERO, 0.6)
	box(n, Vector3(0, 0.92, 0), Vector3(1.8, 0.06, 0.8), "d8cdb8", Vector3.ZERO, 0.4)
	for i in 3:
		box(n, Vector3(-0.5 + i * 0.5, 0.5, 0.355), Vector3(0.4, 0.6, 0.02), "5a3a22")
		ball(n, Vector3(-0.5 + i * 0.5, 0.5, 0.375), 0.015, "d6b04a", Vector3.ONE, 0.3, 0.8)
	box(n, Vector3(-0.4, 1.0, 0.0), Vector3(0.36, 0.12, 0.3), "2f3440", Vector3.ZERO, 0.4)
	box(n, Vector3(-0.4, 1.16, -0.1), Vector3(0.34, 0.24, 0.03), "1a1e28", Vector3(-12, 0, 0), 0.2)
	box(n, Vector3(-0.4, 1.16, -0.08), Vector3(0.3, 0.2, 0.01), "5ab0ff", Vector3(-12, 0, 0), 0.2, 0.0, 1.2)
	for i in 6:
		box(n, Vector3(-0.5 + (i % 3) * 0.06, 1.07, 0.06 + (i / 3) * 0.05), Vector3(0.045, 0.02, 0.04), "e8e8e8")
	box(n, Vector3(0.3, 0.97, 0.0), Vector3(0.28, 0.04, 0.2), "d6b04a", Vector3.ZERO, 0.3, 0.7)
	cyl(n, Vector3(0.55, 0.99, 0.15), 0.05, 0.03, "c0c0c0", Vector3.ZERO, 0.2, 0.9)
	ball(n, Vector3(0.55, 1.03, 0.15), 0.014, "d6b04a", Vector3.ONE, 0.2, 0.9)
	box(n, Vector3(0.65, 0.97, -0.15), Vector3(0.22, 0.04, 0.16), "f6ecd2")
	return n

static func cutting_table():
	var n = Node3D.new()
	n.add_child(table(2.2, 0.95, 0.85, "c99f6b"))
	box(n, Vector3(0, 0.89, 0), Vector3(1.9, 0.015, 0.75), "2f8a66", Vector3.ZERO, 0.8)
	for i in 11:
		box(n, Vector3(-0.9 + i * 0.18, 0.9, 0), Vector3(0.004, 0.002, 0.75), "f0f0f0")
	for i in 5:
		box(n, Vector3(0, 0.9, -0.3 + i * 0.15), Vector3(1.9, 0.002, 0.004), "f0f0f0")
	fabric(n, Vector3(-0.2, 0.905, 0.0), 0.9, 0.5, "c9b48a", 0.01)
	var sc = scissors()
	sc.position = Vector3(0.55, 0.915, 0.1)
	sc.rotation_degrees = Vector3(0, 60, 0)
	sc.scale = Vector3.ONE * 1.2
	n.add_child(sc)
	var ch = chalk()
	ch.position = Vector3(0.75, 0.91, -0.15)
	n.add_child(ch)
	var tp = tape_measure()
	tp.position = Vector3(0.7, 0.915, 0.25)
	n.add_child(tp)
	return n

static func thread_rack():
	var n = Node3D.new()
	box(n, Vector3(0, 0.95, 0), Vector3(1.5, 1.9, 0.12), "7a5233", Vector3.ZERO, 0.7)
	var cols = ["222222", "f2f2f0", "d63b3b", "2f64d6", "e8c34a", "3aa06a", "d66aa0", "8a5ad6", "e8883a", "3ad0d0"]
	for r in 5:
		box(n, Vector3(0, 0.22 + r * 0.38, 0.06), Vector3(1.46, 0.03, 0.16), "5e3f29")
		for c in 8:
			var sp = spool(cols[(r * 3 + c) % cols.size()])
			sp.scale = Vector3.ONE * 0.62
			sp.position = Vector3(-0.6 + c * 0.17, 0.22 + r * 0.38 + 0.06, 0.08)
			n.add_child(sp)
	return n

static func fabric_cabinet():
	var n = Node3D.new()
	box(n, Vector3(0, 0.9, 0), Vector3(1.4, 1.8, 0.6), "5e3f29", Vector3.ZERO, 0.7)
	var kinds = ["denim", "katun", "satin", "wol", "linen", "polyester"]
	var cols = ["3d5a8c", "efe6d2", "b0405a", "6b5a4a", "d8c9a3", "5a6a7a"]
	for r in 3:
		box(n, Vector3(0, 0.15 + r * 0.6, 0.02), Vector3(1.3, 0.04, 0.55), "7a5233")
		for c in 2:
			var i = r * 2 + c
			var roll = fabric_roll(cols[i], kinds[i])
			roll.position = Vector3(-0.32 + c * 0.64, 0.32 + r * 0.6, 0.05)
			roll.scale = Vector3.ONE * 1.1
			n.add_child(roll)
	return n

static func supply_cabinet():
	var n = Node3D.new()
	box(n, Vector3(0, 0.8, 0), Vector3(1.2, 1.6, 0.5), "8d949c", Vector3.ZERO, 0.4, 0.4)
	for s in [-1, 1]:
		box(n, Vector3(0.29 * s, 1.0, 0.255), Vector3(0.55, 1.1, 0.02), "aab2bb", Vector3.ZERO, 0.4, 0.4)
		box(n, Vector3(0.06 * s, 1.0, 0.28), Vector3(0.015, 0.25, 0.02), "2a2a2e")
	for i in 3:
		box(n, Vector3(0, 0.22 + i * 0.15, 0.255), Vector3(1.1, 0.12, 0.02), "aab2bb", Vector3.ZERO, 0.4, 0.4)
		box(n, Vector3(0, 0.22 + i * 0.15, 0.28), Vector3(0.2, 0.025, 0.02), "2a2a2e")
	return n

static func stock_shelf(boxes = 8):
	var n = Node3D.new()
	for x in [-1, 1]:
		box(n, Vector3(0.55 * x, 0.9, 0), Vector3(0.05, 1.8, 0.5), "4a5a6a", Vector3.ZERO, 0.4, 0.6)
	for r in 4:
		box(n, Vector3(0, 0.1 + r * 0.55, 0), Vector3(1.1, 0.04, 0.5), "6a7a8a", Vector3.ZERO, 0.4, 0.6)
	for i in boxes:
		var r = i / 3
		box(n, Vector3(-0.35 + (i % 3) * 0.35, 0.28 + r * 0.55, 0), Vector3(0.3, 0.3 + (i % 2) * 0.1, 0.4), ["b88a55", "c9a070", "a87a45"][i % 3], Vector3.ZERO, 0.9)
		box(n, Vector3(-0.35 + (i % 3) * 0.35, 0.28 + r * 0.55, 0.205), Vector3(0.12, 0.06, 0.005), "f0f0f0")
	return n

static func lockers():
	var n = Node3D.new()
	for i in 3:
		box(n, Vector3(i * 0.42, 0.95, 0), Vector3(0.4, 1.9, 0.45), ["3a6a8a", "3a8a6a", "8a6a3a"][i], Vector3.ZERO, 0.4, 0.4)
		box(n, Vector3(i * 0.42, 1.55, 0.23), Vector3(0.3, 0.04, 0.005), "1a1a1a")
		ball(n, Vector3(i * 0.42 + 0.12, 1.0, 0.235), 0.015, "d8dce2", Vector3.ONE, 0.2, 0.9)
	return n

static func mannequin(col = "d8c9a3"):
	var n = Node3D.new()
	cyl(n, Vector3(0, 0.02, 0), 0.2, 0.04, "2a2a2e")
	cyl(n, Vector3(0, 0.5, 0), 0.015, 0.95, "888888", Vector3.ZERO, 0.3, 0.8)
	caps(n, Vector3(0, 1.1, 0), 0.15, 0.5, col, Vector3.ZERO, 0.9).scale = Vector3(1.1, 1, 0.75)
	cyl(n, Vector3(0, 1.45, 0), 0.04, 0.1, col)
	ball(n, Vector3(0, 1.55, 0), 0.05, col)
	return n

static func pickup_counter():
	var n = Node3D.new()
	n.add_child(table(1.4, 0.6, 0.95, "8a5a3b"))
	for i in 3:
		var g = Node3D.new()
		g.position = Vector3(-0.45 + i * 0.45, 1.6, -0.3)
		n.add_child(g)
		cyl(g, Vector3(0, 0, 0), 0.008, 0.2, "888888", Vector3(0, 0, 90))
		box(g, Vector3(0, -0.3, 0), Vector3(0.38, 0.6, 0.06), [Color("3d5a8c"), Color("b0405a"), Color("efe6d2")][i], Vector3.ZERO, 0.9)
		box(g, Vector3(0, -0.3, 0.04), Vector3(0.4, 0.62, 0.01), Color(1, 1, 1, 0.25), Vector3.ZERO, 0.1)
	box(n, Vector3(0, 1.62, -0.3), Vector3(1.5, 0.02, 0.03), "888888", Vector3.ZERO, 0.3, 0.8)
	for x in [-1, 1]:
		box(n, Vector3(0.74 * x, 0.9, -0.3), Vector3(0.03, 1.7, 0.03), "888888", Vector3.ZERO, 0.3, 0.8)
	return n

static func plant(size = 1.0):
	var n = Node3D.new()
	cyl(n, Vector3(0, 0.2, 0), 0.2, 0.4, "a85d3b", Vector3.ZERO, 0.8, 0.0, 0.0, 0.14)
	for i in 7:
		var a = i * TAU / 7.0
		ball(n, Vector3(cos(a) * 0.14, 0.65 + (i % 3) * 0.12, sin(a) * 0.14), 0.15, Color("3f8f4f").lightened(0.06 * (i % 3)), Vector3(0.7, 1.5, 0.7))
	n.scale = Vector3.ONE * size
	return n

static func hanging_lamp(col = "ffd99a"):
	var n = Node3D.new()
	cyl(n, Vector3(0, 0.3, 0), 0.006, 0.6, "2a2a2e")
	cyl(n, Vector3(0, 0, 0), 0.04, 0.2, "2f7f84", Vector3.ZERO, 0.5, 0.0, 0.0, 0.2)
	ball(n, Vector3(0, -0.04, 0), 0.06, col, Vector3.ONE, 0.2, 0.0, 3.0)
	return n

static func work_lamp():
	var n = Node3D.new()
	cyl(n, Vector3(0, 0.02, 0), 0.1, 0.04, "2a2a2e", Vector3.ZERO, 0.4, 0.5)
	cyl(n, Vector3(0, 0.3, 0), 0.012, 0.56, "888888", Vector3(0, 0, 8), 0.3, 0.8)
	cyl(n, Vector3(0.06, 0.58, 0), 0.01, 0.3, "888888", Vector3(0, 0, -70), 0.3, 0.8)
	cyl(n, Vector3(0.2, 0.62, 0), 0.02, 0.12, "e8c34a", Vector3(0, 0, -80), 0.4, 0.2, 0.0, 0.08)
	ball(n, Vector3(0.24, 0.6, 0), 0.04, "fff3c0", Vector3.ONE, 0.2, 0.0, 3.0)
	return n

static func shelf_unit():
	var n = Node3D.new()
	for x in [-1, 1]:
		box(n, Vector3(0.45 * x, 0.8, 0), Vector3(0.04, 1.6, 0.35), "6e4a2f")
	for r in 4:
		box(n, Vector3(0, 0.1 + r * 0.5, 0), Vector3(0.94, 0.04, 0.35), "8a5a3b")
	for r in 3:
		for i in 3:
			box(n, Vector3(-0.28 + i * 0.28, 0.2 + r * 0.5 + 0.1, 0), Vector3(0.2, 0.2 + (i % 2) * 0.06, 0.25), ["c9b48a", "3d5a8c", "b0405a"][(i + r) % 3], Vector3.ZERO, 0.9)
	return n

static func door(open = true):
	var n = Node3D.new()
	box(n, Vector3(0, 1.1, 0), Vector3(0.08, 2.2, 0.06), "3a2a1a")
	box(n, Vector3(1.2, 1.1, 0), Vector3(0.08, 2.2, 0.06), "3a2a1a")
	box(n, Vector3(0.6, 2.2, 0), Vector3(1.28, 0.08, 0.06), "3a2a1a")
	var leaf = Node3D.new()
	leaf.position = Vector3(0.04, 0, 0)
	n.add_child(leaf)
	box(leaf, Vector3(0.28, 1.05, 0), Vector3(0.56, 2.1, 0.04), Color(0.6, 0.85, 0.95, 0.35), Vector3.ZERO, 0.05)
	box(leaf, Vector3(0.28, 1.05, 0), Vector3(0.6, 0.04, 0.05), "3a2a1a")
	leaf.set_meta("hinge", true)
	var s = Node3D.new()
	s.position = Vector3(0.6, 1.6, 0.04)
	n.add_child(s)
	box(s, Vector3.ZERO, Vector3(0.34, 0.14, 0.01), "c0463c")
	n.set_meta("sign", label(s, Vector3(0, 0, 0.01), "BUKA", 0.0035))
	return n

static func window_frame(w = 1.4, h = 1.1):
	var n = Node3D.new()
	box(n, Vector3.ZERO, Vector3(w, h, 0.03), Color(0.75, 0.9, 1.0, 0.45), Vector3.ZERO, 0.05, 0.0, 0.3)
	for p in [[0, h / 2, w, 0.06], [0, -h / 2, w, 0.06], [w / 2, 0, 0.06, h], [-w / 2, 0, 0.06, h], [0, 0, 0.04, h], [0, 0, w, 0.04]]:
		box(n, Vector3(p[0], p[1], 0), Vector3(p[2], p[3], 0.07), "f0ece0")
	return n

static func wall_clock():
	var n = Node3D.new()
	cyl(n, Vector3.ZERO, 0.22, 0.04, "f6ecd2", Vector3(90, 0, 0), 0.5)
	torus(n, Vector3.ZERO, 0.2, 0.235, "3a2a1a", Vector3(90, 0, 0))
	for i in 12:
		var a = i * TAU / 12.0
		box(n, Vector3(sin(a) * 0.17, cos(a) * 0.17, 0.025), Vector3(0.015, 0.03, 0.005), "2a2a2e", Vector3(0, 0, -rad_to_deg(a)))
	var hh = Node3D.new()
	hh.position = Vector3(0, 0, 0.03)
	n.add_child(hh)
	box(hh, Vector3(0, 0.05, 0), Vector3(0.02, 0.12, 0.006), "2a2a2e")
	var mh = Node3D.new()
	mh.position = Vector3(0, 0, 0.038)
	n.add_child(mh)
	box(mh, Vector3(0, 0.08, 0), Vector3(0.012, 0.17, 0.006), "c0463c")
	n.set_meta("hour", hh)
	n.set_meta("minute", mh)
	return n

static func poster(col, w = 0.7, h = 0.95):
	var n = Node3D.new()
	box(n, Vector3.ZERO, Vector3(w + 0.06, h + 0.06, 0.03), "3a2a1a")
	box(n, Vector3(0, 0, 0.02), Vector3(w, h, 0.01), col)
	cyl(n, Vector3(0, 0.1, 0.03), 0.12, 0.01, Color(col).lightened(0.35), Vector3(90, 0, 0))
	box(n, Vector3(0, -0.22, 0.03), Vector3(w * 0.6, 0.04, 0.005), Color(col).lightened(0.5))
	box(n, Vector3(0, -0.3, 0.03), Vector3(w * 0.4, 0.03, 0.005), Color(col).lightened(0.5))
	return n

static func rug(w = 2.4, d = 1.5, col = "b0405a"):
	var n = Node3D.new()
	box(n, Vector3(0, 0.006, 0), Vector3(w, 0.012, d), col, Vector3.ZERO, 1.0)
	box(n, Vector3(0, 0.013, 0), Vector3(w - 0.2, 0.004, d - 0.2), Color(col).lightened(0.25), Vector3.ZERO, 1.0)
	box(n, Vector3(0, 0.016, 0), Vector3(w - 0.5, 0.004, d - 0.5), Color(col).darkened(0.1), Vector3.ZERO, 1.0)
	return n

static func box_parcel(col = "b88a55"):
	var n = Node3D.new()
	box(n, Vector3(0, 0.12, 0), Vector3(0.34, 0.24, 0.26), col, Vector3.ZERO, 0.9)
	box(n, Vector3(0, 0.243, 0), Vector3(0.06, 0.004, 0.26), "e8d9b0")
	box(n, Vector3(0.1, 0.12, 0.131), Vector3(0.1, 0.06, 0.004), "ffffff")
	return n

static func sign_board(text = "GASS JAHIT"):
	var n = Node3D.new()
	box(n, Vector3.ZERO, Vector3(2.3, 0.5, 0.08), "2f6f73", Vector3.ZERO, 0.5)
	box(n, Vector3(0, 0, 0.045), Vector3(2.2, 0.4, 0.01), "f6ecd2")
	var l = label(n, Vector3(0, 0.02, 0.055), text, 0.0055, Color("2b2620"))
	l.outline_size = 0
	label(n, Vector3(0, -0.14, 0.055), "Tailor Shop", 0.0028, Color("c0463c")).outline_size = 0
	cyl(n, Vector3(-0.95, 0.0, 0.07), 0.12, 0.02, "c0463c", Vector3(90, 0, 0))
	return n

# ---------------------------------------------------------------- produk GASS MART

static func product(id):
	var n = Node3D.new()
	var thread_cols = {"benang_hitam": "2a2a2e", "benang_putih": "f2f2f0", "benang_merah": "d63b3b", "benang_biru": "2f64d6"}
	var fab = {"katun": ["efe6d2", "katun"], "denim": ["3d5a8c", "denim"], "satin": ["b0405a", "satin"], "wol": ["6b5a4a", "wol"], "polyester": ["5a6a7a", "polyester"], "linen": ["d8c9a3", "linen"]}
	if thread_cols.has(id):
		n.add_child(spool(thread_cols[id]))
		var s2 = spool(thread_cols[id])
		s2.position = Vector3(0.12, -0.02, 0.05)
		s2.scale = Vector3.ONE * 0.8
		n.add_child(s2)
	elif id == "benang_warna":
		for i in 4:
			var sp = spool(["e84a4a", "f0c43a", "3a8ae8", "3aa06a"][i], false, i == 0)
			sp.position = Vector3((i % 2) * 0.11 - 0.055, 0, (i / 2) * 0.11 - 0.055)
			n.add_child(sp)
	elif id == "benang_khusus":
		n.add_child(spool("c9a45a", true))
	elif fab.has(id):
		n.add_child(fabric_roll(fab[id][0], fab[id][1]))
		if id != "satin":
			var cut = fabric(n, Vector3(0.1, -0.098, 0.2), 0.3, 0.2, fab[id][0], 0.01)
			cut.rotation_degrees.y = 20
	elif id == "jarum":
		box(n, Vector3.ZERO, Vector3(0.2, 0.01, 0.12), "f6ecd2")
		for i in 5:
			var nd = needle(0.15)
			nd.position = Vector3(-0.07 + i * 0.035, 0.01, 0.055)
			nd.rotation_degrees = Vector3(-90, 0, 0)
			n.add_child(nd)
		box(n, Vector3(0, 0.007, -0.03), Vector3(0.16, 0.002, 0.03), "c0463c")
	elif id == "kancing":
		for i in 7:
			var b = button_model(["e8e0cc", "c0463c", "3a6ad6", "2a2a2e", "e8c34a", "3aa06a", "f4f4f4"][i], 0.04 + (i % 3) * 0.008)
			b.position = Vector3((i % 3 - 1) * 0.09 + (i / 3) * 0.02, (i / 3) * 0.014, (i / 3 - 1) * 0.08)
			b.rotation_degrees.y = i * 40
			n.add_child(b)
	elif id == "resleting":
		var z = zipper_model(0.4, "c0463c")
		z.rotation_degrees.y = 90
		n.add_child(z)
		var z2 = zipper_model(0.3, "2a2a2e")
		z2.position = Vector3(0, 0.0, 0.1)
		z2.rotation_degrees.y = 80
		n.add_child(z2)
	elif id == "kapur":
		for i in 3:
			var c = chalk()
			c.position = Vector3((i - 1) * 0.07, i * 0.012, 0)
			c.rotation_degrees.y = i * 50
			c.scale = Vector3.ONE * 1.8
			n.add_child(c)
	elif id == "peniti":
		ball(n, Vector3.ZERO, 0.08, "c93a3a", Vector3(1, 0.6, 1), 0.9)
		for i in 10:
			var a = i * 0.7
			cyl(n, Vector3(cos(a) * 0.04, 0.05, sin(a) * 0.04), 0.002, 0.12, "d8dce2", Vector3(sin(a) * 20, 0, cos(a) * -20), 0.2, 0.9)
			ball(n, Vector3(cos(a) * 0.055, 0.1, sin(a) * 0.055), 0.01, ["f0c43a", "3a8ae8", "f4f4f4"][i % 3])
	elif id == "pola":
		var sheet = box(n, Vector3.ZERO, Vector3(0.3, 0.004, 0.4), "f1ead6")
		for i in 6:
			box(n, Vector3(-0.1 + (i % 3) * 0.1, 0.004, -0.12 + (i / 3) * 0.2), Vector3(0.06 + (i % 2) * 0.03, 0.002, 0.008), "3a6ad6", Vector3(0, i * 25, 0))
			box(n, Vector3(0, 0.005, -0.15 + i * 0.06), Vector3(0.26, 0.001, 0.002), "c0463c")
		cyl(n, Vector3(0.18, 0.04, 0), 0.04, 0.3, "e8dcc0", Vector3(90, 0, 0), 0.9)
	elif id == "gunting":
		var sc = scissors()
		sc.scale = Vector3.ONE * 1.6
		sc.rotation_degrees = Vector3(0, 90, 0)
		set_scissors_open(sc, 0.18)
		n.add_child(sc)
	elif id == "meteran":
		var tp = tape_measure()
		tp.scale = Vector3.ONE * 1.5
		n.add_child(tp)
		box(n, Vector3(0.2, 0.0, 0.0), Vector3(0.3, 0.003, 0.03), "e8c34a")
		for i in 10:
			box(n, Vector3(0.07 + i * 0.03, 0.002, 0), Vector3(0.002, 0.002, 0.016), "2a2a2e")
	elif id.begins_with("mesin_"):
		n.add_child(sewing_machine(id))
	elif id == "meja_jahit":
		var t = table(1.0, 0.6, 0.7, "a9764b", true)
		n.add_child(t)
		var m = sewing_machine("mesin_listrik")
		m.position = Vector3(0, 0.73, 0)
		m.scale = Vector3.ONE * 0.8
		n.add_child(m)
	elif id == "kursi":
		n.add_child(chair())
	elif id == "lemari":
		var c = fabric_cabinet()
		n.add_child(c)
	elif id == "rak":
		n.add_child(shelf_unit())
	elif id == "lampu":
		n.add_child(work_lamp())
	else:
		box(n, Vector3.ZERO, Vector3(0.2, 0.2, 0.2), "c9b48a")
	return n

# Sesuaikan ukuran/posisi model agar pas di bingkai foto.
static func fit(node, size = 1.0):
	var bb = _bounds(node, Transform3D.IDENTITY)
	if bb == null:
		return
	var m = maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
	if m < 0.001:
		return
	var k = size / m
	node.scale = Vector3.ONE * k
	node.position = -bb.get_center() * k

static func _bounds(n, xf):
	var res = null
	if n is MeshInstance3D and n.mesh != null:
		res = xf * n.transform * n.mesh.get_aabb()
	for c in n.get_children():
		if c is Node3D:
			var b = _bounds(c, xf * n.transform if n is Node3D and n != null else xf)
			if b != null:
				res = b if res == null else res.merge(b)
	return res
