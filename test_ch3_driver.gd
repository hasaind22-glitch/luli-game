extends Node
## v0.18.0 chapter 3 «الجبال» tests: 10 mountain levels, rising water,
## wind gusts, rockfall, crumbling ledges, eagles, rescue finale,
## reachability audit + traversal bot on representative levels.

var g: Node

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")

func _press(idx: int, x: float, y := 500.0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, y)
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
	for r in g.get("_rocks"):
		(r as Dictionary)["t"] = -9999.0
		(r as Dictionary)["state"] = "wait"

# Reachability audit: BFS over ground segments + platforms + crumbles +
# tree branches; jump edges (gap<=270, rise<=205), drops, ladder/rope links.
func _audit(idx: int) -> bool:
	var cfg: Dictionary = Data.LEVELS[idx]
	var nodes: Array = []  # [x1, x2, top]
	var gaps: Array = []
	for p in cfg.get("pits", []):
		gaps.append([float(p[0]), float(p[0]) + float(p[1])])
	if (cfg.get("water", []) as Array).size() == 2:
		gaps.append([float(cfg["water"][0]), float(cfg["water"][1])])
	gaps.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var cur := 0.0
	for gp in gaps:
		if float(gp[0]) > cur:
			nodes.append([cur, float(gp[0]), 980.0])
		cur = maxf(cur, float(gp[1]))
	nodes.append([cur, float(cfg["world_w"]), 980.0])
	for p in cfg.get("platforms", []):
		nodes.append([float(p[0]), float(p[0]) + float(p[2]), float(p[1])])
	for p in cfg.get("crumbles", []):
		nodes.append([float(p[0]), float(p[0]) + float(p[2]), float(p[1])])
	for c in cfg.get("chargers", []):
		nodes.append([float(c[0]) - 370.0, float(c[0]) - 370.0 + float(c[1]) + 750.0, 640.0])
	for sp in cfg.get("spitters", []):
		nodes.append([float(sp) - 370.0, float(sp) - 370.0 + 720.0, 640.0])
	var cols: Array = []
	for l in cfg.get("ladders", []):
		cols.append([float(l[0]), float(l[1]), 980.0])
	for r in cfg.get("ropes", []):
		cols.append([float(r[0]), float(r[1]), float(r[2])])
	for c in cfg.get("chargers", []):
		cols.append([float(c[0]) - 300.0, 640.0, 980.0])
	for sp in cfg.get("spitters", []):
		cols.append([float(sp) - 300.0, 640.0, 980.0])
	var start_x := float(cfg["start_x"])
	var end_x := float(cfg["end_x"])
	var seen := {}
	var queue: Array = []
	for i in nodes.size():
		if start_x >= float(nodes[i][0]) and start_x <= float(nodes[i][1]) and float(nodes[i][2]) == 980.0:
			seen[i] = true
			queue.append(i)
	while not queue.is_empty():
		var i: int = queue.pop_front()
		var a: Array = nodes[i]
		if float(a[1]) >= end_x - 40.0:
			return true
		for j in nodes.size():
			if seen.has(j):
				continue
			var b: Array = nodes[j]
			var gap := maxf(maxf(float(b[0]) - float(a[1]), float(a[0]) - float(b[1])), 0.0)
			var rise := float(a[2]) - float(b[2])
			var linked := false
			if gap <= 270.0 and rise <= 205.0:
				linked = true
			if gap <= 330.0 and rise < 0.0:
				linked = true
			if not linked:
				for c in cols:
					var cx := float(c[0])
					var in_a := cx >= float(a[0]) - 46.0 and cx <= float(a[1]) + 46.0
					var in_b := cx >= float(b[0]) - 46.0 and cx <= float(b[1]) + 46.0
					if in_a and in_b and absf(float(a[2]) - float(b[2])) <= absf(float(c[1]) - float(c[2])) + 60.0:
						linked = true
						break
			if linked:
				seen[j] = true
				queue.append(j)
	return false

func _wind_danger() -> bool:
	# adverse gust now, or warning phase with a pit just ahead: wait it out
	if float(g.call("_wind_push")) < -60.0:
		return true
	var px := float(g.get("_px"))
	for wz in g.get("_winds"):
		var wd := wz as Dictionary
		if float(wd["dir"]) < 0.0 and px > float(wd["x1"]) - 350.0 and px < float(wd["x2"]):
			var ph := fmod(float(g.get("_time")) + float(wd["phase_off"]), 4.7)
			if ph > 2.2:
				if String(g.get("_support")) == "platform" and float(g.get("_feet")) < 900.0:
					return true
				for p in g.get("_pits"):
					var pa := p as Array
					if float(pa[0]) > px - 60.0 and float(pa[0]) < px + 420.0:
						return true
	return false

func _traverse(idx: int, timeout: float) -> bool:
	g.call("_load_level", idx)
	await _wait(0.15)
	_park_all()
	_press(1, 1500.0)
	var t := 0.0
	var last_px := float(g.get("_px"))
	var stuck := 0.0
	var ok := false
	while t < timeout:
		await _wait(0.08)
		t += 0.08
		# v0.21.0: a heart/death respawn can drop the held touch; a real
		# player re-touches, so the bot does too
		if (g.get("_touches") as Dictionary).is_empty() and bool(g.get("_alive")):
			_press(1, 1500.0)
		if bool(g.get("_in_gate")) or float(g.get("_px")) >= float(g.get("_end_x")) - 30.0:
			ok = true
			break
		if not bool(g.get("_alive")) and not bool(g.get("_drowning")):
			continue
		if bool(g.get("_on_floor")) and _wind_danger():
			# hold right to counter the gust, but not off the ledge edge
			var wt := 0.0
			while _wind_danger() and wt < 3.0:
				var near_edge := false
				if String(g.get("_support")) == "platform":
					var si2 := int(g.get("_support_idx"))
					var plats2: Array = g.get("_platforms_rt")
					if si2 >= 0 and si2 < plats2.size():
						var pd3 := plats2[si2] as Dictionary
						near_edge = float(g.get("_px")) > float(pd3["x"]) + float(pd3["w"]) - 70.0
				if near_edge:
					_release(1, 1500.0)
				else:
					_press(1, 1500.0)
				await _wait(0.08)
				wt += 0.08
			_press(1, 1500.0)
			continue
		var px := float(g.get("_px"))
		var feet := float(g.get("_feet"))
		var on_floor := bool(g.get("_on_floor"))
		var climb: Dictionary = g.get("_climb")
		if not climb.is_empty():
			continue  # holding right climbs up
		if on_floor:
			var jump := false
			for p in g.get("_pits"):
				var pa := p as Array
				if px > float(pa[0]) - 85.0 and px < float(pa[0]) + 10.0 and feet > 900.0:
					jump = true
			for sp in g.get("_spikes"):
				var sa := sp as Array
				if px > float(sa[0]) - 75.0 and px < float(sa[0]) and feet > 900.0:
					jump = true
			# ledge step up ahead
			for p in g.get("_platforms_rt"):
				var pd := p as Dictionary
				var top := float(pd["top"])
				if float(pd["x"]) > px + 30.0 and float(pd["x"]) < px + 190.0 \
						and top < feet - 40.0 and top > feet - 230.0:
					jump = true
			# jump at a platform's right edge (gap/drop ahead)
			if String(g.get("_support")) == "platform":
				var si := int(g.get("_support_idx"))
				var plats: Array = g.get("_platforms_rt")
				if si >= 0 and si < plats.size():
					var pd2 := plats[si] as Dictionary
					if px > float(pd2["x"]) + float(pd2["w"]) - 48.0 and feet < 900.0:
						jump = true
			# climb column ahead
			for c in g.get("_columns"):
				var cd := c as Dictionary
				if absf(px - float(cd["x"])) < 40.0 and feet > float(cd["top"]) + 60.0:
					jump = true
			if absf(px - last_px) < 2.0:
				stuck += 0.08
				if stuck > 0.7:
					jump = true
					stuck = 0.0
			else:
				stuck = 0.0
			last_px = px
			if jump:
				_jump()
	_release(1, 1500.0)
	if not ok:
		print("TRAVERSE_DEBUG level=", idx + 1, " px=", g.get("_px"), " feet=", g.get("_feet"),
			" deaths=", g.get("_deaths"), " alive=", g.get("_alive"), " frozen=", g.get("_frozen"), " touches=", g.get("_touches"), " hearts=", Save.hearts, " gate=", g.get("_in_gate"), " puzzle=", g.get("_puzzle_open"))
	return ok

func _ready() -> void:
	Engine.time_scale = 2.5
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.dog_unlocked = true
	Save.unlocked = 29
	Save.diamonds = {}
	Save.chapter3_done = false
	g = get_parent()
	await _wait(0.2)

	_check("levels_31", Data.LEVELS.size() == 31)
	_check("riddles_30", Data.RIDDLES.size() >= 30)
	_check("fate_30", Data.FATE.size() >= 30)
	var all_mtn := true
	var one_diamond := true
	var names_ok := true
	for idx in range(20, 30):
		var cfg: Dictionary = Data.LEVELS[idx]
		if not bool(cfg.get("mountain", false)):
			all_mtn = false
		var sources := (1 if cfg.has("dog_dig") else 0) + (1 if cfg.has("shrine") else 0)
		if sources != 1:
			one_diamond = false
		if String(cfg.get("name_ar", "")) == "" or String(cfg.get("name_en", "")) == "":
			names_ok = false
	_check("ch3_all_mountain", all_mtn)
	_check("ch3_one_diamond_each", one_diamond)
	_check("ch3_names", names_ok)
	for idx in range(20, 30):
		_check("audit_level_%d" % (idx + 1), _audit(idx))

	# every ch3 level loads with mountain state + decor + dog
	var loads_ok := true
	for idx in range(20, 30):
		g.call("_load_level", idx)
		await _wait(0.12)
		if not bool(g.get("_mtn")) or int(g.get("_decor_count")) <= 0:
			loads_ok = false
		if (g.get("_dog") as Dictionary).is_empty():
			loads_ok = false
	_check("ch3_levels_load_decor_dog", loads_ok)

	# rising water: trigger, rise, pause on high ground, drown on ground
	g.call("_load_level", 22)
	await _wait(0.15)
	_park_all()
	_place(2200.0)
	var rose := await _poll(2.0, func() -> bool:
		var r: Dictionary = g.get("_rise")
		return bool(r.get("active", false)) and float(r.get("y", 9999.0)) < 1130.0)
	_check("rise_triggers_and_rises", rose)
	_place(2780.0, 660.0)  # high ledge
	await _wait(0.3)
	var y_before := float((g.get("_rise") as Dictionary)["y"])
	await _wait(1.2)
	var y_after := float((g.get("_rise") as Dictionary)["y"])
	_check("rise_pauses_on_high_ground", absf(y_after - y_before) < 2.0)
	var r2: Dictionary = g.get("_rise")
	r2["y"] = 900.0
	_place(3300.0, 980.0)
	var drowned := await _poll(1.5, func() -> bool: return bool(g.get("_drowning")))
	_check("rise_drowns_on_ground", drowned)
	await _poll(4.0, func() -> bool: return bool(g.get("_alive")))
	await _wait(0.6)  # let the respawn reload finish before the next load

	# wind: gust pushes the hero against his run direction
	g.call("_load_level", 21)
	await _wait(0.15)
	_park_all()
	var wz: Dictionary = (g.get("_winds") as Array)[0]
	_place(3000.0)
	g.set("_time", 3.6 - float(wz["phase_off"]))
	_check("wind_gust_pushes", float(g.call("_wind_push")) < -100.0)
	g.set("_time", 1.0 - float(wz["phase_off"]))
	_check("wind_calm_no_push", float(g.call("_wind_push")) == 0.0)

	# rockfall: telegraph then lethal drop
	g.call("_load_level", 24)
	await _wait(0.15)
	_park_all()
	var rock: Dictionary = (g.get("_rocks") as Array)[0]
	rock["state"] = "warn"
	rock["t"] = 0.95
	_place(float(rock["x"]))
	var deaths0 := int(g.get("_deaths"))
	var rock_hit := await _poll(2.0, func() -> bool:
		return int(g.get("_deaths")) > deaths0 or not bool(g.get("_alive")))
	_check("rockfall_kills_under_shadow", rock_hit)
	await _poll(4.0, func() -> bool: return bool(g.get("_alive")))
	await _wait(0.6)

	# crumbling ledge: falls underfoot, regrows
	g.call("_load_level", 23)
	await _wait(0.15)
	_park_all()
	var cr: Dictionary = {}
	for p in g.get("_platforms_rt"):
		if String((p as Dictionary).get("kind", "")) == "crumble":
			cr = p
			break
	_place(float(cr["x"]) + float(cr["w"]) / 2.0, float(cr["top"]))
	g.set("_support", "platform")
	var cr_idx := (g.get("_platforms_rt") as Array).find(cr)
	g.set("_support_idx", cr_idx)
	var fell := await _poll(2.0, func() -> bool:
		return String(cr.get("cstate", "")) in ["falling", "gone"])
	_check("crumble_falls_underfoot", fell)
	var regrew := await _poll(5.0, func() -> bool:
		for p in g.get("_platforms_rt"):
			if String((p as Dictionary).get("kind", "")) == "crumble":
				return String((p as Dictionary).get("cstate", "")) == "solid"
		return false)
	_check("crumble_regrows", regrew)

	# eagle: alerts, swoops, and can be shot down
	g.call("_load_level", 20)
	await _wait(0.15)
	var eg: Dictionary = (g.get("_eagles") as Array)[0]
	_place(float(eg["hx"]) - 320.0)
	eg["t"] = 5.0
	var swooped := await _poll(2.5, func() -> bool:
		return String(eg.get("state", "")) in ["alert", "swoop", "return"])
	_check("eagle_alerts_and_swoops", swooped)
	_place(float(eg["x"]) - 200.0, float(eg["y"]) + 90.0)
	g.set("_face", 1.0)
	g.call("_strike")
	_check("eagle_shootable", not bool(eg["alive"]))

	# traversal bot on representative levels (ascent, rise, crumble, wind)
	_check("traverse_21_foothills", await _traverse(20, 70.0))
	_check("traverse_23_rise", await _traverse(22, 80.0))
	_check("traverse_24_crumble", await _traverse(23, 80.0))
	_check("traverse_27_wind", await _traverse(26, 80.0))

	# finale v0.20.0: giant-spider boss arena (deep coverage in
	# test_boss_driver.gd) — boss activates, weak-point kill, victory
	# cutscene completes chapter 3 and unlocks level 31
	Save.boss_gate_done = true
	g.call("_load_level", 29)
	await _wait(0.15)
	_park_all()
	_place(3620.0)
	var boss_on := await _poll(3.0, func() -> bool:
		var bb: Dictionary = g.get("_boss")
		return not bb.is_empty() and bool(bb.get("active", false)))
	_check("finale_boss_activates", boss_on)
	await _poll(4.0, func() -> bool:
		return String((g.get("_boss") as Dictionary)["state"]) == "stalk")
	var bb2: Dictionary = g.get("_boss")
	bb2["hp"] = 1
	bb2["state"] = "stuck"
	bb2["t"] = 3.0
	(bb2["weak"] as Node2D).visible = true
	_place(float(bb2["x"]) - 380.0)
	g.set("_face", 1.0)
	g.call("_strike")
	var cut := await _poll(3.0, func() -> bool: return int(g.get("_boss_cut")) > 0)
	_check("finale_victory_cutscene", cut)
	var done := await _poll(20.0, func() -> bool: return Save.chapter3_done)
	_check("finale_chapter3_done", done)
	_check("finale_unlocks_30", Save.unlocked >= 30)

	# restore shared save state so other suites see their expected frontier
	Save.unlocked = 1
	Save.chapter3_done = false
	Save.ch3_banner_seen = true
	Save.boss_gate_done = false
	Save.save_game()
	print("TEST ch3_done = PASS")
	get_tree().quit()
