extends Node
## Screenshot driver for v0.18.0 chapter 3 (run under xvfb, not headless).

var g: Node

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/luli-shots/" + name + ".png")
	print("SHOT ", name, " ", img.get_size())

func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x)
	g.set("_feet", feet)
	g.set("_on_floor", true)
	g.set("_vy", 0.0)
	var cam := g.get("_cam") as Camera2D
	cam.position.x = clampf(x, 960.0, float(g.get("_world_w")) - 960.0)

func _park() -> void:
	for key in ["_spiders", "_ghosts", "_walkers", "_bats", "_lurkers", "_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			var ed := e as Dictionary
			ed["alive"] = false
			if ed.get("spr") != null:
				(ed["spr"] as Node2D).visible = false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/luli-shots")
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.dog_unlocked = true
	Save.unlocked = 29
	g = get_parent()
	await _wait(0.3)
	# level 21 foothills ascent + eagle
	g.call("_load_level", 20)
	await _wait(0.4)
	_park()
	_place(3900.0)
	await _wait(0.5)
	await _shot("ch3_l21_eagle")
	# level 23 rising water mid-valley
	g.call("_load_level", 22)
	await _wait(0.4)
	_park()
	_place(2400.0)
	await _wait(0.3)
	var r: Dictionary = g.get("_rise")
	r["active"] = true
	r["y"] = 880.0
	_place(2850.0, 660.0)
	await _wait(0.5)
	await _shot("ch3_l23_rise")
	# level 25 rockfall + eagle
	g.call("_load_level", 24)
	await _wait(0.4)
	_park()
	var rock: Dictionary = (g.get("_rocks") as Array)[1]
	rock["state"] = "warn"
	rock["t"] = 0.7
	_place(2600.0)
	await _wait(0.35)
	await _shot("ch3_l25_rockfall")
	# level 27 wind gust streaks
	g.call("_load_level", 26)
	await _wait(0.4)
	_park()
	var wz: Dictionary = (g.get("_winds") as Array)[0]
	g.set("_time", 3.8 - float(wz["phase_off"]))
	_place(2350.0, 660.0)
	await _wait(0.4)
	await _shot("ch3_l27_wind")
	# level 30 summit nest finale
	g.call("_load_level", 29)
	await _wait(0.4)
	_park()
	_place(3100.0)
	await _wait(0.5)
	await _shot("ch3_l30_finale")
	print("SHOTS DONE")
	get_tree().quit()
