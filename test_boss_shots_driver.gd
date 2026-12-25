extends Node
## v0.20.0 boss screenshots (xvfb, not headless) -> ~/workspace/luli-v0200-shots
## (outside the project): arena, weak point, dog captured, victory flight.

var g: Node
const OUT := "/home/hatch/workspace/luli-v0200-shots/"

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + name + ".png")
	print("SHOT ", name)

func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x)
	g.set("_feet", feet)
	g.set("_on_floor", true)
	g.set("_vy", 0.0)
	g.set("_vx", 0.0)
	(g.get("_hero") as Node2D).position = Vector2(x, feet)
	var cam := g.get("_cam") as Camera2D
	cam.position.x = clampf(x + 260.0, 960.0, float(g.get("_world_w")) - 960.0)

func _park() -> void:
	for key in ["_spiders", "_ghosts", "_walkers", "_bats", "_lurkers", "_chargers", "_spitters", "_eagles"]:
		for e in g.get(key):
			var ed := e as Dictionary
			ed["alive"] = false
			if ed.get("spr") != null:
				(ed["spr"] as Node2D).visible = false

func _poll(sec: float, fn: Callable) -> bool:
	var t := 0.0
	while t < sec:
		if bool(fn.call()):
			return true
		await _wait(0.05)
		t += 0.05
	return bool(fn.call())

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.dog_unlocked = true
	Save.unlocked = 29
	Save.boss_gate_done = true
	Save.chapter3_done = false
	g = get_parent()
	await _wait(0.3)
	g.call("_load_level", 29)
	await _wait(0.3)
	_park()
	# 1 arena: boss guarding the nest, Luli in the cocoon
	_place(4080.0)
	await _poll(4.0, func() -> bool:
		return String((g.get("_boss") as Dictionary).get("state", "")) == "stalk")
	_place(4080.0)
	await _wait(0.5)
	await _shot("01_boss_arena")
	# 2 weak point: crashed into the pillar, glowing sac exposed
	var b: Dictionary = g.get("_boss")
	b["x"] = 4705.0
	b["face"] = 1.0
	b["bait_pillar"] = 4920.0
	g.call("_boss_crash")
	b["t"] = 30.0
	_place(4240.0)
	g.set("_face", 1.0)
	await _wait(0.5)
	await _shot("02_boss_weak_point")
	# 3 dog captured in the web
	b["state"] = "stalk"
	(b["weak"] as Node2D).visible = false
	b["tilt"] = 0.0
	var dog: Dictionary = g.get("_dog")
	dog["x"] = 4480.0
	dog["y"] = 980.0
	g.call("_boss_capture_dog")
	_place(4080.0)
	g.set("_face", 1.0)
	await _wait(0.5)
	await _shot("03_boss_dog_captured")
	# 4 victory flight: wounded spider snatches Luli, silk wings out
	g.call("_boss_free_dog")
	b["hp"] = 1
	b["state"] = "stuck"
	b["t"] = 30.0
	(b["weak"] as Node2D).visible = true
	_place(float(b["x"]) - 380.0)
	g.set("_face", 1.0)
	g.call("_strike")
	await _poll(30.0, func() -> bool: return int(g.get("_boss_cut")) >= 5)
	await _wait(1.1)
	await _shot("04_boss_victory_flight")
	print("BOSS SHOTS DONE")
	get_tree().quit()
