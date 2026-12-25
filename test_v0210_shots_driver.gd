extends Node
## v0.21.0 screenshots (xvfb) -> ~/workspace/luli-v0210-shots
var g: Node
const OUT := "/home/hatch/workspace/luli-v0210-shots/"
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
	Save.hearts = 7
	g = get_parent()
	await _wait(0.3)
	# 1 HUD hearts inventory x7 in a swamp level
	g.call("_load_level", 10)
	await _wait(0.3)
	_park()
	_place(1500.0)
	await _wait(0.4)
	await _shot("01_hud_hearts")
	# 2 heart collect: dog digs the heart mound, heart floats, count rises
	var spot: Dictionary = {}
	for d in g.get("_digs"):
		if String((d as Dictionary)["kind"]) == "heart":
			spot = d
	var dog: Dictionary = g.get("_dog")
	dog["x"] = float(spot["x"])
	dog["mode"] = "dig_work"
	dog["t"] = 0.6
	dog["dig_spot"] = spot
	_place(float(spot["x"]) + 300.0)
	g.set("_face", -1.0)
	await _poll(3.0, func() -> bool: return Save.hearts == 8)
	await _wait(0.25)
	_place(float(spot["x"]) + 300.0)
	await _shot("02_heart_collect")
	# 3 boss arena with sourced spider stalking
	g.call("_load_level", 29)
	await _wait(0.3)
	_park()
	_place(4080.0)
	await _poll(4.0, func() -> bool:
		return String((g.get("_boss") as Dictionary).get("state", "")) == "stalk")
	var bb: Dictionary = g.get("_boss")
	bb["x"] = 4750.0
	bb["face"] = -1.0
	bb["atk_cd"] = 99.0
	bb["bait_cd"] = 99.0
	_place(4050.0)
	g.set("_face", 1.0)
	await _wait(0.6)
	await _shot("03_boss_arena_sourced_spider")
	# 4 weak point exposed while stuck
	var b: Dictionary = g.get("_boss")
	b["x"] = 4705.0
	b["face"] = 1.0
	b["bait_pillar"] = 4920.0
	g.call("_boss_crash")
	b["t"] = 30.0
	_place(4240.0)
	g.set("_face", 1.0)
	await _wait(0.5)
	await _shot("04_boss_weak_point")
	Save.hearts = 3
	Save.save_game()
	print("V0210 SHOTS DONE")
	get_tree().quit()
