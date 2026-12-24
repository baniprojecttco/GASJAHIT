extends Node
# Studio foto: merender model 3D tiap produk menjadi gambar untuk GASS MART.

const Models = preload("res://scripts/models.gd")
const SIZE = 192

var cache = {}
var waiting = {}
var queue = []
var busy = false
var vp
var stage

func _ready():
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("e9e2d2")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff6e8")
	env.environment.ambient_light_energy = 0.7
	vp.add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 140, 0)
	fill.light_energy = 0.35
	vp.add_child(fill)
	var cam = Camera3D.new()
	cam.position = Vector3(1.25, 1.05, 1.6)
	vp.add_child(cam)
	cam.look_at(Vector3.ZERO)
	cam.fov = 32

func request(ids):
	for id in ids:
		if not cache.has(id) and id not in queue:
			queue.append(id)
	if not busy and queue.size() > 0:
		_run()

# Pasang foto ke TextureRect; terisi otomatis bila belum siap.
func attach(id, rect):
	if cache.has(id):
		rect.texture = cache[id]
		return
	if not waiting.has(id):
		waiting[id] = []
	waiting[id].append(rect)
	request([id])

func _run():
	busy = true
	while queue.size() > 0:
		var id = queue.pop_front()
		var m = Models.product(id)
		Models.fit(m, 1.0)
		m.rotation_degrees.y = 25
		stage.add_child(m)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img = vp.get_texture().get_image()
		stage.remove_child(m)
		m.queue_free()
		if img != null and not img.is_empty():
			cache[id] = ImageTexture.create_from_image(img)
			for r in waiting.get(id, []):
				if is_instance_valid(r):
					r.texture = cache[id]
		waiting.erase(id)
	busy = false
