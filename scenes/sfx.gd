extends Node
# Efek suara dan musik. File .ogg di assets/audio dipakai bila ada; sisanya disintesis.

var bank = {}
var players = []
var muted = false
var music_on = true
var music
var loop_player
const DEFS = {"mesin": [110, 90, 0.09, 0.5], "gunting": [2500, 900, 0.12, 0.8], "jarum": [1800, 2200, 0.06, 0.0],
	"bicara": [300, 450, 0.18, 0.1], "pintu": [660, 520, 0.35, 0.0], "kasir": [900, 1500, 0.3, 0.0],
	"notif": [780, 1040, 0.25, 0.0], "kirim": [400, 800, 0.4, 0.05], "salah": [200, 120, 0.2, 0.2], "klik": [520, 700, 0.08, 0.0]}

func _ready():
	for k in DEFS:
		var path = "res://assets/audio/%s.ogg" % k
		bank[k] = load(path) if ResourceLoader.exists(path) else _make(DEFS[k])
	for i in 6:
		var p = AudioStreamPlayer.new()
		p.volume_db = -8
		add_child(p)
		players.append(p)
	if ResourceLoader.exists("res://assets/audio/musik.ogg"):
		var ms = load("res://assets/audio/musik.ogg")
		ms.loop = true
		music = AudioStreamPlayer.new()
		music.stream = ms
		music.volume_db = -16
		add_child(music)
	if ResourceLoader.exists("res://assets/audio/mesin_loop.ogg"):
		var ls = load("res://assets/audio/mesin_loop.ogg")
		ls.loop = true
		loop_player = AudioStreamPlayer.new()
		loop_player.stream = ls
		loop_player.volume_db = -14
		add_child(loop_player)

func start_music():
	if music and music_on and not music.playing:
		music.play()

func set_music(on):
	music_on = on
	if music:
		if on:
			music.play()
		else:
			music.stop()

func machine(on):
	if loop_player == null or muted:
		return
	if on and not loop_player.playing:
		loop_player.play()
	elif not on and loop_player.playing:
		loop_player.stop()

func _make(d):
	var rate = 22050
	var n = int(rate * d[2])
	var bytes = PackedByteArray()
	bytes.resize(n * 2)
	var phase = 0.0
	for i in n:
		var t = float(i) / n
		phase += TAU * lerpf(d[0], d[1], t) / rate
		var v = sin(phase) * (1.0 - d[3]) + randf_range(-1, 1) * d[3]
		bytes.encode_s16(i * 2, int(v * (1.0 - t) * 14000))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	return w

func play(name):
	if muted or not bank.has(name):
		return
	for p in players:
		if not p.playing:
			p.stream = bank[name]
			p.play()
			return
