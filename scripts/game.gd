extends Node
# State permainan: waktu, pelanggan, tiket, uang, stok, pengiriman, pegawai, simpan/muat.

signal changed
signal notify(text)
signal day_ended(report)

const SAVE_PATH = "user://save.json"
var s = {}
var running = false
var speed = 1.0
var accum = 0.0

func new_game(diff):
	var d = Data.DIFF[diff]
	s = {"diff": diff, "money": d.capital, "day": 1, "minute": 8 * 60, "open": false, "level": 1,
		"rep": 3.0, "done": 0, "next_ticket": 1, "orders": [], "deliveries": [], "cart": {}, "history": [],
		"ledger": [], "employees": [], "upgrades": [], "reviews": [], "blackout": 0, "broken": false,
		"spawn_in": 20, "rush": 0, "next_po": 1,
		"mesin_lv": 1, "inv": {"benang_hitam": 8, "benang_putih": 6, "benang_biru": 4, "benang_merah": 4, "denim": 4, "katun": 4, "polyester": 2, "kancing": 20, "resleting": 6, "jarum": 10, "pola": 2, "mesin_manual": 1}}
	if diff != "Hard":
		s.inv["mesin_listrik"] = 1
	running = true
	save_game()
	changed.emit()

func rp(v):
	var n = str(int(abs(v)))
	var out = ""
	while n.length() > 3:
		out = "." + n.right(3) + out
		n = n.left(n.length() - 3)
	return ("-" if v < 0 else "") + "Rp" + n + out

func diff():
	return Data.DIFF[s.diff]

func now():
	return (int(s.day) - 1) * 1440 + int(s.minute)

func stock(id):
	return int(s.inv.get(id, 0))

func money(amount, category, note):
	s.money += int(amount)
	s.ledger.append({"day": s.day, "amount": int(amount), "cat": category, "note": note})
	if s.ledger.size() > 1500:
		s.ledger.pop_front()

func summary(from_day, to_day):
	var r = {"income": 0, "expense": 0, "cats": {}}
	for t in s.ledger:
		if t.day >= from_day and t.day <= to_day:
			if t.amount >= 0:
				r.income += t.amount
			else:
				r.expense -= t.amount
			r.cats[t.cat] = r.cats.get(t.cat, 0) + t.amount
	return r

# ---------- waktu ----------
func _process(delta):
	if not running or s.is_empty():
		return
	accum += delta * speed * 2.0
	while accum >= 1.0 and running:
		accum -= 1.0
		tick()

func tick():
	s.minute += 1
	if s.blackout > 0:
		s.blackout -= 1
		if s.blackout == 0:
			notify.emit("Listrik menyala kembali.")
	if s.rush > 0:
		s.rush -= 1
	_tick_customers()
	_tick_deliveries()
	_tick_employees()
	if int(s.minute) % 60 == 0:
		_random_event()
	if s.minute >= 21 * 60:
		end_day()
	if int(s.minute) % 10 == 0:
		save_game()
	changed.emit()

func capacity():
	return 3 + int(s.level) + (2 if "ruang" in s.upgrades else 0)

func active_orders():
	return s.orders.filter(func(o): return o.status not in ["Sudah diambil", "Dibatalkan"])

func _tick_customers():
	if s.open and s.minute >= 8 * 60 and s.minute < 20 * 60:
		s.spawn_in -= 1
		if s.spawn_in <= 0:
			if active_orders().size() < capacity():
				spawn_customer()
			var gap = 130.0 / (0.5 + s.rep / 4.0) / (1.0 + 0.15 * s.level)
			s.spawn_in = int(gap * randf_range(0.7, 1.3) * (0.35 if s.rush > 0 else 1.0))
	for o in active_orders():
		if o.status == "Baru":
			o.patience -= 1.0
			if o.patience <= 0:
				cancel(o, "%s bosan menunggu dan pergi." % o.name, 0.08)
		elif o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"]:
			if now() == int(o.deadline) + 1:
				notify.emit("%s mengeluh: \"Pesanan saya kok belum selesai?\"" % o.name)
				rate(-0.05)
			if now() > int(o.deadline) + int(o.grace):
				cancel(o, "%s membatalkan tiket #%03d." % [o.name, o.id], 0.25)
				add_review(2, o.name, "Pesanan terlalu lama selesai.")
		elif o.status in ["Selesai", "Menunggu pembayaran"] and s.open:
			if _has_role("Kasir"):
				var r = offer(o, price(o, 1))
				if not r.ok:
					offer(o, mini(price(o, 0), int(o.budget)))

func spawn_customer(rush_order = false):
	var types = Data.CUSTOMERS.keys()
	if s.level < 4:
		types.erase("Pelanggan Kaya")
	var type = "Pelanggan Terburu-buru" if rush_order else types.pick_random()
	var jobs = Data.JOBS.keys().filter(func(k): return Data.JOBS[k][2] <= s.level)
	if not has_machine("mesin_obras"):
		jobs = jobs.filter(func(k): return "obras" not in Data.JOBS[k][5])
	var job = jobs.pick_random()
	var j = Data.JOBS[job]
	var c = Data.CUSTOMERS[type]
	var comfort = 1.0 + 0.05 * stock("kursi") + (0.1 if "interior" in s.upgrades else 0.0) + (0.15 if _has_role("Petugas Toko") else 0.0)
	var o = {"id": s.next_ticket, "name": Data.NAMES.pick_random(), "type": type, "job": job, "status": "Baru",
		"patience": 120.0 * c[1] * diff().patience * comfort, "hours": (6 if rush_order or type == "Pelanggan Terburu-buru" else 12) + j[4] * 4,
		"step": 0, "scores": [], "secs": 0.0, "deadline": 0, "grace": int(360 * diff().patience), "used": false, "who": "", "progress": 0.0,
		"later": false, "budget": int(base_price(job) * c[0] * randf_range(0.95, 1.3) / 500) * 500, "haggled": false,
		"color": [randf(), randf(), randf()]}
	s.next_ticket += 1
	s.orders.append(o)
	Sfx.play("pintu")
	notify.emit("%s (%s) datang ke toko." % [o.name, type])
	return o

func base_price(job):
	var j = Data.JOBS[job]
	var mat = 0
	for k in j[6]:
		mat += Data.ITEMS[k][2] * j[6][k]
	return j[3] + mat

func price(o, tier):
	var p = base_price(o.job) * [0.85, 1.1, 1.5][tier]
	return int(p / 500) * 500

func get_order(id):
	for o in s.orders:
		if int(o.id) == int(id):
			return o
	return null

func accept(o, later = false):
	if o.status != "Baru":
		return
	o.status = "Menunggu"
	o.later = later
	if later:
		o.deadline = int(s.day) * 1440 + 8 * 60 + int(o.hours) * 60
		notify.emit("%s akan kembali besok pagi." % o.name)
	else:
		o.deadline = now() + int(o.hours) * 60
	Sfx.play("bicara")
	changed.emit()
	save_game()

func postpone(o):
	if o.status != "Menunggu" or o.get("later", false) or o.get("used", false):
		return
	o.later = true
	o.deadline = int(s.day) * 1440 + 8 * 60 + int(o.hours) * 60
	notify.emit("%s akan kembali besok pagi." % o.name)
	changed.emit()
	save_game()

func cancel(o, msg, rep_loss):
	o.status = "Dibatalkan"
	o.who = ""
	rate(-rep_loss)
	notify.emit(msg)

# ---------- pengerjaan ----------
func missing_materials(o):
	var out = []
	var need = Data.JOBS[o.job][6]
	for k in need:
		if stock(k) < need[k]:
			out.append("%s x%d" % [Data.ITEMS[k][0], need[k] - stock(k)])
	return out

# Alasan tidak bisa mengerjakan langkah saat ini, "" jika bisa.
func block_reason(o):
	if o.get("later", false):
		return "Pelanggan kembali besok pagi. Kerjakan besok."
	if not o.used:
		var m = missing_materials(o)
		if m.size() > 0:
			return "Bahan kurang: " + ", ".join(m)
	var step = Data.JOBS[o.job][5][int(o.step)]
	if step in ["jahit", "resleting", "kancing", "obras"] and stock("jarum") < 1:
		return "Jarum habis. Beli di GASS MART."
	if step == "obras":
		if not has_machine("mesin_obras"):
			return "Butuh mesin obras."
		if s.blackout > 0:
			return "Listrik padam, mesin obras mati."
	if step in ["jahit", "resleting"]:
		if not has_machine("mesin_manual") and not has_machine("mesin_listrik"):
			return "Belum punya mesin jahit. Beli di GASS MART."
		if s.broken:
			return "Mesin jahit rusak. Servis dulu di menu Upgrade."
		if not has_machine("mesin_manual") and s.blackout > 0:
			return "Listrik padam dan tidak ada mesin manual."
	return ""

func has_machine(id):
	return stock(id) > 0

func consume(o):
	if o.used:
		return true
	if missing_materials(o).size() > 0:
		o.status = "Menunggu bahan"
		changed.emit()
		return false
	for k in Data.JOBS[o.job][6]:
		s.inv[k] = stock(k) - Data.JOBS[o.job][6][k]
		if stock(k) <= 2:
			notify.emit("Stok menipis: %s tinggal %d." % [Data.ITEMS[k][0], stock(k)])
	o.used = true
	o.status = "Sedang dikerjakan"
	return true

func finish_step(o, score, secs):
	var step = Data.JOBS[o.job][5][int(o.step)]
	o.scores.append(int(clampf(score, 0, 100)))
	o.secs += secs
	o.step += 1
	if score < 40 and step in ["jahit", "resleting", "obras", "kancing"] and randf() < 0.5 * diff().penalty:
		s.inv["jarum"] = maxi(0, stock("jarum") - 1)
		notify.emit("Jarum patah!")
	if o.step >= Data.JOBS[o.job][5].size():
		o.status = "Selesai"
		o.who = ""
		o.final_q = quality(o)
		o.rep_gain = snappedf((float(o.final_q) - 60.0) / 500.0, 0.01)
		rate(o.rep_gain)
		Sfx.play("notif")
	changed.emit()
	save_game()

func quality(o):
	if o.scores.is_empty():
		return 0
	var total = 0.0
	for v in o.scores:
		total += v
	var q = total / o.scores.size()
	if now() > int(o.deadline):
		q -= 10
	return int(clampf(q, 0, 100))

func grade(v):
	return "SEMPURNA" if v >= 90 else "BAGUS" if v >= 75 else "CUKUP" if v >= 55 else "BURUK"

# ---------- pembayaran ----------
func offer(o, amount):
	o.status = "Menunggu pembayaran"
	var limit = o.budget * (0.6 + quality(o) / 220.0 + (s.rep - 3.0) * 0.05)
	if amount <= limit:
		pay(o, amount)
		return {"ok": true, "text": "\"Oke, ini uangnya. Terima kasih!\""}
	return {"ok": false, "limit": int(limit / 500) * 500,
		"text": "\"Wah, mahal juga ya, Kak. Bisa kurang sedikit?\"" if amount < limit * 1.3 else "\"Kemahalan, Kak! Di tempat lain tidak segitu.\""}

func pay(o, amount):
	var q = quality(o)
	o.status = "Sudah diambil"
	var cat = "Pakaian baru" if Data.JOBS[o.job][2] >= 3 else "Perbaikan"
	money(amount, cat, "Tiket #%03d %s" % [o.id, o.name])
	var ratio = float(amount) / base_price(o.job)
	var sat = q + (8 if ratio < 1.0 else -10 if ratio > 1.3 else 0)
	sat += (3 if "lantai" in s.upgrades else 0) + (3 if "dinding" in s.upgrades else 0) - (10 if now() > int(o.deadline) else 0)
	var stars = clampi(int(round(sat / 20.0)), 1, 5)
	rate((stars - 3) * 0.04)
	var texts = ["Hasilnya mengecewakan.", "Kurang rapi, semoga lebih baik.", "Lumayan lah.", "Bagus, saya puas.", "Jahitannya rapi banget, harganya juga sesuai!"]
	add_review(stars, o.name, texts[stars - 1])
	s.done += 1
	Sfx.play("kasir")
	changed.emit()
	save_game()

func rate(delta):
	s.rep = clampf(s.rep + delta, 1.0, 5.0)

func add_review(stars, who, text):
	s.reviews.push_front({"stars": stars, "who": who, "text": text})
	if s.reviews.size() > 30:
		s.reviews.pop_back()

# ---------- GASS MART ----------
func unit_price(id, seller):
	var p = Data.ITEMS[id][2] * Data.SELLERS[seller][1]
	if (hash(id) + int(s.day)) % 5 == 0:
		p *= 0.8
	if "gudang" in s.upgrades:
		p *= 0.95
	return int(p / 100) * 100

func is_promo(id):
	return (hash(id) + int(s.day)) % 5 == 0

func seller_stock(id, seller):
	var bought = 0
	for h in s.history:
		if h.day == s.day:
			for line in h.lines:
				if line.id == id and line.seller == seller:
					bought += line.qty
	var base = 2 if Data.ITEMS[id][1] == "Mesin" else 60
	return maxi(0, base - bought)

func add_cart(id, seller, variant):
	var key = "%s|%d|%s" % [id, seller, variant]
	var in_cart = 0
	for k in s.cart:
		if k.begins_with("%s|%d|" % [id, seller]):
			in_cart += s.cart[k]
	if in_cart >= seller_stock(id, seller):
		notify.emit("Stok penjual tidak cukup.")
		return
	s.cart[key] = s.cart.get(key, 0) + 1
	changed.emit()

func cart_lines():
	var out = []
	for k in s.cart:
		var p = k.split("|")
		out.append({"key": k, "id": p[0], "seller": int(p[1]), "variant": p[2], "qty": int(s.cart[k]), "price": unit_price(p[0], int(p[1]))})
	return out

func ship_cost(method):
	return int(Data.SHIPPING[method][0] * diff().ship)

func checkout(method):
	var lines = cart_lines()
	if lines.is_empty():
		return "Keranjang kosong."
	var goods = 0
	var slow = 0.0
	for l in lines:
		goods += l.price * l.qty
		slow = maxf(slow, Data.SELLERS[l.seller][3])
		if l.id == "mesin_obras" and s.level < 3:
			return "Mesin obras terbuka di level 3."
		if l.id == "mesin_bordir" and s.level < 4:
			return "Mesin bordir terbuka di level 4."
	var ship = ship_cost(method)
	if goods + ship > s.money:
		return "Uang tidak cukup."
	var mins = int(Data.SHIPPING[method][1] * slow)
	var po = {"po": s.next_po, "day": s.day, "lines": lines, "start": now(), "eta": now() + mins, "status": "Pesanan dibuat", "goods": goods, "ship": ship}
	s.next_po += 1
	money(-goods, "Bahan & alat", "GASS MART #%d" % po.po)
	money(-ship, "Pengiriman", method)
	s.deliveries.append(po)
	s.history.append(po.duplicate(true))
	if s.history.size() > 60:
		s.history.pop_front()
	s.cart = {}
	Sfx.play("kasir")
	changed.emit()
	save_game()
	return ""

func _tick_deliveries():
	for d in s.deliveries.duplicate():
		var f = float(now() - int(d.start)) / maxf(1.0, int(d.eta) - int(d.start))
		d.status = "Pesanan dibuat" if f < 0.15 else "Sedang dikemas" if f < 0.45 else "Dalam perjalanan"
		if now() >= int(d.eta):
			for l in d.lines:
				s.inv[l.id] = stock(l.id) + l.qty
			for h in s.history:
				if h.po == d.po:
					h.status = "Sampai di toko"
			s.deliveries.erase(d)
			Sfx.play("kirim")
			notify.emit("Paket GASS MART #%d sampai di toko!" % d.po)
			for o in s.orders:
				if o.status == "Menunggu bahan" and missing_materials(o).is_empty():
					o.status = "Menunggu"

# ---------- pegawai ----------
func _has_role(role):
	return s.employees.any(func(e): return e.role == role)

func max_employees():
	return [0, 1, 2, 4, 7, 12][int(s.level) - 1]

func hire(role):
	if s.employees.size() >= max_employees():
		return "Batas pegawai level ini: %d." % max_employees()
	var skill = randi_range(55, 75)
	s.employees.append({"name": Data.NAMES.pick_random(), "role": role, "skill": skill, "speed": snappedf(randf_range(0.8, 1.2), 0.01),
		"xp": 0, "salary": int(Data.ROLES[role] * skill / 65.0 / 1000) * 1000, "color": [randf(), randf(), randf()]})
	changed.emit()
	save_game()
	return ""

func assign(o, index):
	o.who = s.employees[index].name + "#" + str(index)
	o.progress = 0.0
	changed.emit()

func _tick_employees():
	for i in s.employees.size():
		var e = s.employees[i]
		if e.role != "Penjahit":
			continue
		for o in s.orders:
			if o.who != e.name + "#" + str(i) or o.status not in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"]:
				continue
			if block_reason(o) != "" or not consume(o):
				break
			var rate_per_min = e.speed * (1.0 + e.xp / 500.0) * (1.15 if "ruang_pegawai" in s.upgrades else 1.0) * (1.0 + 0.05 * stock("meja_jahit"))
			if _has_role("Pemotong Kain"):
				rate_per_min *= 1.25
			o.progress += rate_per_min
			if o.progress >= 25.0:
				o.progress = 0.0
				e.xp += 1
				finish_step(o, e.skill + e.xp / 10.0 + randf_range(-8, 8), 25)
			break

# ---------- toko ----------
func buy_upgrade(id):
	var u = Data.UPGRADES[id]
	if id in s.upgrades or s.level < u[3] or s.money < u[1]:
		return
	money(-u[1], "Upgrade", u[0])
	s.upgrades.append(id)
	changed.emit()
	save_game()

func level_up():
	if s.level >= 6:
		return "Sudah level maksimum."
	var r = Data.LEVEL_REQ[int(s.level) - 1]
	if s.done < r[0] or s.rep < r[1] or s.money < r[2]:
		return "Syarat belum terpenuhi."
	money(-r[2], "Upgrade", "Naik level")
	s.level += 1
	if s.level == 3 and stock("mesin_obras") < 1:
		s.inv["mesin_obras"] = 1
		notify.emit("Hadiah level: Mesin Obras!")
	if s.level == 4 and stock("mesin_bordir") < 1:
		s.inv["mesin_bordir"] = 1
		notify.emit("Hadiah level: Mesin Bordir!")
	notify.emit("Selamat! Toko naik ke level %d." % s.level)
	changed.emit()
	save_game()
	return ""

func repair_cost():
	return int(75000 * diff().cost)

func machine_upgrade_cost():
	var lv = int(s.get("mesin_lv", 1))
	if lv >= Data.MACHINE_LV.size():
		return -1
	return int(Data.MACHINE_LV[lv][1] * diff().cost)

func machine_bonus():
	return float(Data.MACHINE_LV[int(s.get("mesin_lv", 1)) - 1][2])

func upgrade_machine():
	var c = machine_upgrade_cost()
	if c < 0 or s.money < c:
		return
	money(-c, "Upgrade", "Mesin: " + Data.MACHINE_LV[int(s.mesin_lv)][0])
	s.mesin_lv = int(s.mesin_lv) + 1
	notify.emit("Mesin jahit di-upgrade: " + Data.MACHINE_LV[int(s.mesin_lv) - 1][0])
	changed.emit()
	save_game()

func repair():
	var cost = repair_cost()
	if s.broken and s.money >= cost:
		money(-cost, "Perawatan mesin", "Servis mesin")
		s.broken = false
		changed.emit()
		save_game()

func _random_event():
	if not s.open or randf() > 0.12:
		return
	match randi_range(0, 4):
		0:
			s.blackout = 90
			notify.emit("Listrik padam! Mesin listrik mati sementara.")
		1:
			# Mesin hanya rusak kalau pemain sudah punya uang untuk servis.
			var safe = randf() < 0.15 * (int(s.get("mesin_lv", 1)) - 1)
			if not s.broken and not safe and s.money >= repair_cost() * 3 and int(s.day) >= 2:
				s.broken = true
				notify.emit("Mesin jahit rusak! Servis di menu Upgrade.")
		2:
			if active_orders().size() < capacity():
				spawn_customer(true)
				notify.emit("Pesanan mendadak!")
		3:
			s.rush = 120
			notify.emit("Toko sedang ramai!")
		4:
			for d in s.deliveries:
				d.eta = int(d.eta) + 120
			if s.deliveries.size() > 0:
				notify.emit("Pengiriman terlambat 2 jam.")

func end_day():
	var power = int((15000 + 5000 * int(s.level) + 8000 * (stock("mesin_listrik") + stock("mesin_obras") + stock("mesin_bordir"))) * diff().cost)
	money(-power, "Listrik", "Tagihan harian")
	for e in s.employees.duplicate():
		if s.money >= e.salary:
			money(-e.salary, "Gaji", e.name)
		else:
			s.employees.erase(e)
			rate(-0.2)
			notify.emit("%s berhenti karena gaji tidak terbayar." % e.name)
	for o in s.orders:
		o.who = ""
		o.later = false
		if o.status == "Baru":
			o.status = "Dibatalkan"
	s.orders = active_orders()
	var report = summary(s.day, s.day)
	report.day = s.day
	s.day += 1
	s.minute = 7 * 60
	# Kiriman yang masih di jalan tiba lebih cepat keesokan hari.
	_tick_deliveries()
	s.open = false
	s.blackout = 0
	save_game()
	day_ended.emit(report)
	changed.emit()

# ---------- simpan / muat ----------
func save_game():
	if s.is_empty():
		return
	var f = FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(s))
	f.close()
	var dir = DirAccess.open("user://")
	if dir.file_exists("save.json"):
		dir.copy("user://save.json", "user://save.bak")
		dir.remove("save.json")
	dir.rename("save.json.tmp", "save.json")

func has_save():
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists("user://save.bak")

func load_game():
	for path in [SAVE_PATH, "user://save.bak"]:
		if not FileAccess.file_exists(path):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.has("money"):
			s = _ints(data)
			running = true
			changed.emit()
			return true
	return false

# JSON mengubah semua angka menjadi float; kembalikan bilangan bulat ke int.
func _ints(v):
	if v is Dictionary:
		for k in v:
			v[k] = _ints(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _ints(v[i])
	elif v is float and v == floor(v):
		return int(v)
	return v

func _notification(what):
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_GO_BACK_REQUEST]:
		save_game()
