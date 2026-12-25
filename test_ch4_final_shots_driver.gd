extends Node
## v0.23.0 screenshots: player path of levels 32-40 + map + ending,
## 1920x1080 landscape, saved to ch4-shots/ beside the project.
var g: Node

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ch4-shots"))
	img.save_png(ProjectSettings.globalize_path("res://ch4-shots/" + n + ".png"))
	print("SHOT ", n, " ", img.get_width(), "x", img.get_height())

func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x)
	g.set("_feet", feet)
	g.set("_on_floor", true)
	g.set("_vy", 0.0)
	g.set("_vx", 0.0)
	g.set("_alive", true)
	var world_w := float((Data.LEVELS[int(g.get("_level_idx"))] as Dictionary)["world_w"])
	(g.get("_cam") as Camera2D).position = Vector2(clampf(x, 960.0, world_w - 960.0), 540.0)
	(g.get("_hero") as Node2D).position = Vector2(x, feet)

func _park() -> void:
	for key in ["_spiders", "_ghosts", "_walkers", "_bats", "_lurkers", "_droppers", "_eagles"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false

func _level(idx: int, x: float, feet := 980.0) -> void:
	g.call("start_level", idx)
	await _wait(0.7)
	_park()
	_place(x, feet)
	await _wait(0.5)
	_place(x, feet)

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.unlocked = 39
	Save.dog_unlocked = true
	Save.story_seen = true
	Save.intro_seen = true
	Save.has_weapon = true
	Save.fate_answers = {}
	Save.hearts = 5
	Save.clear_resume()
	g = get_parent()
	await _wait(0.4)

	await _level(31, 1550.0)
	var dog: Dictionary = g.get("_dog")
	dog["x"] = 1440.0
	dog["y"] = 980.0
	g.call("_play_bark")
	await _wait(0.45)
	_place(1550.0)
	await _shot("32_echo_platforms")

	await _level(32, 2050.0, 660.0)
	await _shot("33_false_voices")

	await _level(33, 1450.0, 940.0)
	g.set("_support", "boat")
	g.set("_aboard", true)
	var boat: Dictionary = g.get("_boat")
	boat["x"] = 2300.0
	_place(2300.0, 940.0)
	await _wait(0.5)
	boat = g.get("_boat")
	_place(float(boat["x"]), 940.0)
	await _shot("34_underground_river")

	await _level(34, 2450.0)
	await _shot("35_crystal_wall")

	await _level(35, 2600.0, 520.0)
	await _shot("36_stalactite_well")

	await _level(36, 2450.0)
	await _wait(0.6)
	await _shot("37_dog_burrow")

	await _level(37, 2700.0, 660.0)
	await _wait(0.8)
	_place(2700.0, 660.0)
	await _shot("38_rising_water_routes")

	await _level(38, 2250.0)
	g.call("_strike")
	await _wait(0.7)
	_place(2250.0)
	await _shot("39_quiet_butterflies")

	await _level(39, 6450.0, 660.0)
	await _wait(0.6)
	_place(6450.0, 660.0)
	await _shot("40_final_nest")

	# ending screen (dawn): escape state + gate pass
	Save.fate_light = 30
	Save.mercy_choice = "mercy"
	g.call("_load_level", 39, 7300.0, true)
	await _wait(0.7)
	_park()
	_place(8600.0, 800.0)
	await _wait(0.4)
	_place(8600.0, 800.0)
	await _shot("40_collapse_escape_dawn")
	g.call("_show_ending")
	await _wait(0.5)
	await _shot("41_ending_dawn")

	# map at chapter 4 (level 40 frontier) with house ad card
	(g.get("_gate_layer") as CanvasLayer).visible = false
	if g.get("_cave_dark") != null:
		(g.get("_cave_dark") as ColorRect).visible = false
		(g.get("_cave_glow") as Sprite2D).visible = false
	Save.unlocked = 39
	Save.chapter4_done = false
	g.visible = false
	for c in g.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	var m := Node2D.new()
	m.set_script(load("res://map.gd"))
	add_child(m)
	await _wait(0.9)
	await _shot("42_map_chapter4_house_ad")
	print("CH4 FINAL SHOTS DONE")
	get_tree().quit()
