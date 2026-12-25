extends Node
var g: Node
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/hatch/workspace/luli-shots-v0190/" + n + ".png")
	print("SHOT ", n)
func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x); g.set("_feet", feet); g.set("_on_floor", true)
	g.set("_vy", 0.0); g.set("_vx", 0.0)
	(g.get("_cam") as Camera2D).position = Vector2(clampf(x, 960.0, 5840.0), 540.0)
func _ready() -> void:
	Save.lang = "ar"; Save.difficulty = "easy"; Save.unlocked = 30
	Save.dog_unlocked = true; Save.story_seen = true; Save.intro_seen = true
	Save.has_weapon = true; Save.fate_answers = {}; Save.clear_resume()
	g = get_parent()
	await _wait(0.4)
	g.call("start_level", 30)
	await _wait(0.8)
	# 1 summit + shaft mouth
	_place(1050.0)
	await _wait(0.6)
	await _shot("01_summit_shaft")
	# 2 descent mid-rope (scripted state for the shot)
	g.call("_start_descent")
	g.set("_px", 1565.0); g.set("_feet", 1240.0)
	g.set("_ch4_dark", true)
	g.call("_set_lantern", true, true)
	(g.get("_cam") as Camera2D).position = Vector2(1565.0, 820.0)
	await _wait(0.25)
	g.set("_px", 1565.0); g.set("_feet", 1240.0)
	(g.get("_hero") as Node2D).position = Vector2(1565.0, 1240.0)
	await _shot("02_descent_rope")
	g.set("_descent", {})
	for key in ["_ghosts", "_walkers", "_bats", "_lurkers"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
			((e as Dictionary)["spr"] as Node2D).visible = false
	# 3 lantern darkness in the cave
	_place(3000.0)
	await _wait(0.7)
	await _shot("03_lantern_darkness")
	# 4 echo pulse revealing platforms over the chasm
	_place(4020.0)
	var dog: Dictionary = g.get("_dog")
	dog["x"] = 3920.0; dog["y"] = 980.0
	await _wait(0.4)
	g.call("_play_bark")
	await _wait(0.55)
	await _shot("04_echo_platforms")
	# 5 gate at the end
	_place(6320.0)
	await _wait(0.6)
	await _shot("05_cave_gate")
	(g.get("_cave_dark") as ColorRect).visible = false
	(g.get("_cave_glow") as Sprite2D).visible = false
	# 6 map chapter 4 beginning
	var m := Node2D.new()
	m.set_script(load("res://map.gd"))
	add_child(m)
	await _wait(0.8)
	await _shot("06_map_chapter4")
	print("CH4 SHOTS DONE")
	get_tree().quit()
