extends Node
## v0.19.0 chapter 4 cave prototype (level 31) tests: descent, lantern
## darkness, bark-echo platforms + required crossing, stalactites,
## diamond shrine, fate+riddle gate, no-dog fallback, reachability.

var g: Node

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")

func _press(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 500)
	ev.pressed = true
	g._unhandled_input(ev)

func _release(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 500)
	ev.pressed = false
	g._unhandled_input(ev)

func _jump() -> void:
	(g.get("_jump_btn") as Button).button_down.emit()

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
	g.set("_vx", 0.0)

func _park_all() -> void:
	for key in ["_spiders", "_ghosts", "_walkers", "_bats", "_lurkers", "_chargers", "_droppers", "_spitters", "_eagles"]:
		for e in g.get(key):
			var ed := e as Dictionary
			ed["alive"] = false
			if ed.get("spr") != null:
				(ed["spr"] as Node2D).visible = false
			if ed.get("mark") != null:
				(ed["mark"] as Node2D).visible = false

func _audit() -> bool:
	var cfg: Dictionary = Data.LEVELS[30]
	var nodes: Array = []
	var gaps: Array = []
	for p in cfg.get("pits", []):
		gaps.append([float(p[0]), float(p[0]) + float(p[1])])
	gaps.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var cur := 0.0
	for gp in gaps:
		if float(gp[0]) > cur:
			nodes.append([cur, float(gp[0]), 980.0])
		cur = maxf(cur, float(gp[1]))
	nodes.append([cur, float(cfg["world_w"]), 980.0])
	for p in cfg.get("platforms", []):
		nodes.append([float(p[0]), float(p[0]) + float(p[2]), float(p[1])])
	for p in cfg.get("echo_plats", []):
		nodes.append([float(p[0]), float(p[0]) + float(p[2]), float(p[1])])
	var seen := {}
	var queue: Array = []
	for i in nodes.size():
		if 260.0 >= float(nodes[i][0]) and 260.0 <= float(nodes[i][1]):
			seen[i] = true
			queue.append(i)
	while not queue.is_empty():
		var i: int = queue.pop_front()
		var a: Array = nodes[i]
		if float(a[1]) >= float(cfg["end_x"]) - 40.0:
			return true
		for j in nodes.size():
			if seen.has(j):
				continue
			var b: Array = nodes[j]
			var gap := maxf(maxf(float(b[0]) - float(a[1]), float(a[0]) - float(b[1])), 0.0)
			var rise := float(a[2]) - float(b[2])
			if (gap <= 270.0 and rise <= 205.0) or (gap <= 330.0 and rise < 0.0):
				seen[j] = true
				queue.append(j)
	return false

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.unlocked = 30
	Save.dog_unlocked = true
	Save.story_seen = true
	Save.intro_seen = true
	Save.has_weapon = true
	Save.fate_answers = {}
	Save.clear_resume()
	g = get_parent()
	await _wait(0.4)

	_check("ch4_levels_40", Data.LEVELS.size() == 40)
	_check("ch4_riddles_40", Data.RIDDLES.size() == 40)
	_check("ch4_fate_40", Data.FATE.size() == 40)
	_check("ch4_node32_built", 31 < Data.LEVELS.size())
	for key in ["hint_descent", "hint_lantern", "hint_echo", "hint_stalactite"]:
		_check("ch4_str_ar_" + key, Data.s(key, "ar") != key)
		_check("ch4_str_en_" + key, Data.s(key, "en") != key)
	_check("ch4_reachability_audit", _audit())

	g.call("start_level", 30)
	await _wait(0.6)
	_check("ch4_flag", bool(g.get("_ch4")))
	_check("ch4_dog_present", not (g.get("_dog") as Dictionary).is_empty())
	_check("ch4_echo_plats_2", (g.get("_echo_plats") as Array).size() == 2)
	_check("ch4_stalactites_3", (g.get("_stalactites") as Array).size() == 3)
	_check("ch4_shrine_diamond", not (g.get("_shrine") as Dictionary).is_empty())
	_check("ch4_not_dark_on_summit", not bool(g.get("_ch4_dark")))

	# --- descent: hold right, walk to the shaft, slide down the rope ---
	_park_all()
	_press(1, 1500.0)
	var descended := false
	var last_deaths := 0
	for i in 400:
		await _wait(0.1)
		if int(g.get("_deaths")) != last_deaths:
			last_deaths = int(g.get("_deaths"))
			print("DBG death px=", g.get("_px"), " feet=", g.get("_feet"))
		if i % 20 == 0:
			print("DBG t=", i / 10.0, " px=", g.get("_px"), " feet=", g.get("_feet"), " dark=", g.get("_ch4_dark"), " desc=", not (g.get("_descent") as Dictionary).is_empty(), " floor=", g.get("_on_floor"))
		if bool(g.get("_ch4_dark")) and float(g.get("_px")) > 1800.0 and absf(float(g.get("_feet")) - 980.0) < 2.0:
			descended = true
			break
	_release(1, 1500.0)
	_check("ch4_descent_completes", descended)
	_check("ch4_lantern_dark_visible", (g.get("_cave_dark") as ColorRect).visible)
	_check("ch4_lantern_glow_visible", (g.get("_cave_glow") as Sprite2D).visible)
	_check("ch4_dog_followed_down", absf(float((g.get("_dog") as Dictionary)["x"]) - float(g.get("_px"))) < 400.0)
	_park_all()

	# --- stalactite telegraph + fall ---
	_place(2250.0)
	var shook := await _poll(2.0, func() -> bool:
		return String(((g.get("_stalactites") as Array)[0] as Dictionary)["state"]) in ["shake", "fall", "gone"])
	_check("ch4_stalactite_telegraph", shook)
	_place(2050.0)
	var fell := await _poll(3.0, func() -> bool:
		return String(((g.get("_stalactites") as Array)[0] as Dictionary)["state"]) == "gone")
	_check("ch4_stalactite_falls", fell)

	# --- echo pulse reveals platforms ---
	_place(3950.0)
	await _wait(0.3)
	var barked: bool = g.call("_play_bark")
	_check("ch4_bark_fires", barked)
	await _wait(0.15)
	_check("ch4_echo_active", float(g.get("_echo_t")) > 2.0)
	var plat0: Dictionary = (g.get("_echo_plats") as Array)[0]
	_check("ch4_echo_plat_lit", (plat0["node"] as Node2D).modulate.a > 0.8)
	_check("ch4_echo_rings", (g.get("_echo_rings") as Array).size() >= 1)

	# --- required echo crossing simulation: ground -> plat -> plat -> ground ---
	_press(2, 1500.0)
	var crossed := false
	var t := 0.0
	var jumped_at := {}
	while t < 16.0:
		var px := float(g.get("_px"))
		var feet := float(g.get("_feet"))
		if px > 4880.0 and absf(feet - 980.0) < 2.0:
			crossed = true
			break
		if bool(g.get("_on_floor")):
			for edge in [4030.0, 4320.0, 4630.0]:
				if px > edge and px < edge + 90.0 and not jumped_at.has(edge):
					jumped_at[edge] = true
					_jump()
		await _wait(0.05)
		t += 0.05
	_release(2, 1500.0)
	_check("ch4_echo_crossing", crossed)
	_check("ch4_crossing_alive", bool(g.get("_alive")))

	# --- checkpoint respawn spawn is underground/dark ---
	g.call("_load_level", 30, 3400.0, true)
	await _wait(0.5)
	_check("ch4_ckpt_spawn_dark", bool(g.get("_ch4_dark")) and (g.get("_cave_dark") as ColorRect).visible)
	_park_all()

	# --- gate: fate then riddle at the end ---
	_place(6590.0)
	var gate_open := await _poll(2.0, func() -> bool: return bool(g.get("_in_gate")))
	_check("ch4_gate_opens", gate_open)
	_check("ch4_gate_fate_first", String(g.get("_gate_mode")) == "fate")
	g.call("_on_gate_choice", 0)
	await _wait(0.2)
	_check("ch4_gate_riddle_next", String(g.get("_gate_mode")) == "riddle")
	g.call("_on_gate_choice", int(Data.RIDDLES[30]["correct"]))
	await _wait(0.4)
	_check("ch4_gate_pass_unlocks_31", Save.unlocked >= 31)

	# --- v0.23.0: dog always joins chapter 4 (echo/burrow anti-soft-lock),
	# even if the save never unlocked him ---
	Save.dog_unlocked = false
	g.call("_load_level", 30, 3950.0, true)
	await _wait(0.6)
	_check("ch4_dog_always_present", not (g.get("_dog") as Dictionary).is_empty())
	_check("ch4_dog_bark_works", bool(g.call("_play_bark")))
	Save.dog_unlocked = true

	print("TEST ch4_done = PASS")
	get_tree().quit()
