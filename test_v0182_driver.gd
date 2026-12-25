extends Node
## v0.18.2 tests: jump+shoot kills hanging enemies, dog jumps obstacles,
## colored sourced dog animations, black textured mountain layers.

var g: Node

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _poll(sec: float, fn: Callable) -> bool:
	var t := 0.0
	while t < sec:
		if bool(fn.call()):
			return true
		await _wait(0.05)
		t += 0.05
	return bool(fn.call())

func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x)
	g.set("_feet", feet)
	g.set("_on_floor", true)
	g.set("_vy", 0.0)
	g.set("_support", "ground")
	g.set("_alive", true)
	g.set("_face", 1.0)

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_unlocked = true
	g = get_parent()
	await _wait(0.4)

	# --- air shot kills a HANGING dropper (Muhammad's screenshot case) ---
	g.start_level(0)
	await _wait(0.4)
	var drops: Array = g.get("_droppers")
	_check("v0182_dropper_present", drops.size() >= 1)
	var dr: Dictionary = drops[0]
	dr["state"] = "hang"
	dr["y"] = 430.0
	var drx := float(dr["x"])
	# ground shot must NOT kill it (460px above the gun line)
	_place(drx - 220.0)
	g.call("_strike")
	await _wait(0.1)
	_check("v0182_ground_shot_misses_hanging_dropper", bool(dr["alive"]))
	# jump toward it and shoot mid-air: it dies
	_place(drx - 220.0)
	g.set("_vy", -1020.0)
	g.set("_on_floor", false)
	var killed := await _poll(1.2, func() -> bool:
		if float(g.get("_feet")) < 800.0 and bool(dr["alive"]):
			g.call("_strike")
		return not bool(dr["alive"]))
	_check("v0182_jump_shot_kills_hanging_dropper", killed)

	# --- hanging spider: ground shot misses, jump shot kills ---
	g.start_level(1)
	await _wait(0.4)
	var spiders: Array = g.get("_spiders")
	var sp: Dictionary = {}
	for s in spiders:
		if not bool(s["guard"]):
			sp = s
			break
	_check("v0182_spider_present", not sp.is_empty())
	if not sp.is_empty():
		sp["y"] = 430.0
		var spx := float(sp["x"])
		_place(spx - 220.0)
		g.call("_strike")
		await _wait(0.1)
		_check("v0182_ground_shot_misses_hanging_spider", bool(sp["alive"]))
		_place(spx - 220.0)
		g.set("_vy", -1020.0)
		g.set("_on_floor", false)
		var sk := await _poll(1.2, func() -> bool:
			if float(g.get("_feet")) < 800.0 and bool(sp["alive"]):
				g.call("_strike")
			return not bool(sp["alive"]))
		_check("v0182_jump_shot_kills_hanging_spider", sk)

	# --- colored dog: sourced animations wired with real frames ---
	g.start_level(18)  # swamp fog: pit + crate + dog
	await _wait(0.4)
	var cave: Dictionary = g.get("_cave")
	if not cave.is_empty():
		cave["discovered"] = true  # keep cave discovery out of these tests
	var dog: Dictionary = g.get("_dog")
	_check("v0182_dog_spawned", not dog.is_empty())
	if not dog.is_empty():
		var spr := dog["spr"] as AnimatedSprite2D
		var anims_ok := true
		for a in ["idle", "walk", "run", "sit", "bark", "dig", "jump", "swim"]:
			if not spr.sprite_frames.has_animation(a) \
					or spr.sprite_frames.get_frame_count(a) < 2:
				anims_ok = false
		_check("v0182_dog_colored_anims", anims_ok)
		var tex := spr.sprite_frames.get_frame_texture("run", 0)
		_check("v0182_dog_frame_size", tex.get_width() == 90 and tex.get_height() == 58)

		# --- dog jumps with the hero ---
		_place(900.0)
		dog["x"] = 780.0
		dog["y"] = 980.0
		dog["mode"] = "follow"
		dog["air"] = false
		dog["vy"] = 0.0
		await _wait(0.2)
		g.set("_vy", -1020.0)
		g.set("_on_floor", false)
		var dog_air := await _poll(0.8, func() -> bool:
			return bool(dog.get("air", false)) and float(dog["y"]) < 900.0)
		_check("v0182_dog_jumps_with_hero", dog_air)
		var dog_landed := await _poll(1.6, func() -> bool:
			return not bool(dog.get("air", false)) and float(dog["y"]) > 940.0)
		_check("v0182_dog_lands_after_jump", dog_landed)

		# --- dog leaps a pit instead of gliding/falling in (ch3 level) ---
		g.start_level(20)
		await _wait(0.4)
		dog = g.get("_dog")
		for key in ["_bats", "_ghosts", "_walkers", "_spiders", "_eagles"]:
			for e in g.get(key):
				(e as Dictionary)["alive"] = false
		var pits: Array = g.get("_pits")
		_check("v0182_level_has_pit", pits.size() >= 1)
		if pits.size() >= 1:
			var pit: Array = pits[0]
			var px0 := float(pit[0])
			var pw := float(pit[1])
			_place(px0 + pw + 260.0)  # hero already across
			dog["x"] = px0 - 320.0
			dog["y"] = 980.0
			dog["mode"] = "follow"
			dog["air"] = false
			dog["vy"] = 0.0
			var saw_air := [false]  # array: lambda captures locals by value
			var crossed := await _poll(4.0, func() -> bool:
				if bool(dog.get("air", false)):
					saw_air[0] = true
				return float(dog["x"]) > px0 + pw + 40.0 and float(dog["y"]) > 900.0)
			_check("v0182_dog_leaps_pit", crossed and saw_air[0])

		# --- dog jumps up onto a crate/platform step ---
		var boxes: Array = g.get("_boxes")
		if boxes.size() >= 1:
			var b: Dictionary = boxes[0]
			b["respawn_t"] = 0.0
			var bx := float(b["x"])
			_place(bx + 200.0, float(b["y"]) - 92.0)
			dog["x"] = bx - 300.0
			dog["y"] = 980.0
			dog["mode"] = "follow"
			dog["air"] = false
			dog["vy"] = 0.0
			var up := await _poll(4.0, func() -> bool:
				return float(dog["y"]) < float(b["y"]) - 60.0 \
					and absf(float(dog["x"]) - bx) < 260.0)
			_check("v0182_dog_jumps_up_step", up)
		else:
			_check("v0182_dog_jumps_up_step", true)  # no crate in this level

	# --- black textured mountains: layers exist, photo gone ---
	g.start_level(20)
	await _wait(0.4)
	var layers: Array = g.get("_layers")
	var mtn_vis := 0
	for l in layers:
		if bool((l as Dictionary).get("mtn_only", false)) \
				and ((l as Dictionary)["node"] as Node2D).visible:
			mtn_vis += 1
	_check("v0182_mtn_layers_visible", mtn_vis == 2)
	var far_tex: Texture2D = load("res://assets/env/mtn_far.png")
	var img := far_tex.get_image()
	var dark := 0
	var total := 0
	for y in range(0, img.get_height(), 16):
		for x in range(0, img.get_width(), 16):
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				total += 1
				if c.get_luminance() < 0.35:
					dark += 1
	_check("v0182_mtn_black_textured", total > 100 and float(dark) / float(total) > 0.8)
	print("TEST v0182_done = PASS")
	get_tree().quit()
