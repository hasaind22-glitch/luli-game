extends Node
## Throwaway functional test driver for Luli v0.9.0 chapter 2 (deleted after the run):
## levels 11-20, dog companion + fetch, grab-and-drag, floored pits, float-box
## crossing, box-as-step, day palette + decor, animated water, enemy upgrades.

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

func _jump_btn_press() -> void:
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

func _park_ghosts() -> void:
	for gg in g.get("_ghosts"):
		var gd := gg as Dictionary
		gd["alive"] = false
		(gd["spr"] as Node2D).visible = false

func _park_walkers() -> void:
	for ww in g.get("_walkers"):
		var wd := ww as Dictionary
		wd["alive"] = false
		(wd["spr"] as Node2D).visible = false

func _park_spiders() -> void:
	for ss in g.get("_spiders"):
		var sd := ss as Dictionary
		sd["alive"] = false
		(sd["spr"] as Node2D).visible = false

func _park_new_enemies() -> void:
	for key in ["_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			var ed := e as Dictionary
			ed["alive"] = false
			if ed.get("spr") != null:
				(ed["spr"] as Node2D).visible = false

func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x)
	g.set("_feet", feet)
	g.set("_on_floor", true)
	g.set("_vy", 0.0)

func _surf_y() -> float:
	for wf in g.get("_water_fx"):
		var wd := wf as Dictionary
		if String(wd["kind"]) == "surf":
			return ((wd["poly"] as Polygon2D).polygon)[2].y
	return -1.0

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_pieces = {}
	Save.dog_unlocked = false
	Save.chapter2_done = false
	Save.box_hint_seen = false
	g = get_parent()
	await _wait(0.4)
	# ---------------- A: content data ----------------
	_check("data_sizes", Data.LEVELS.size() == 31 and Data.RIDDLES.size() == 31 and Data.FATE.size() == 31)
	var day_ok := true
	for i in 20:
		var d := bool(Data.LEVELS[i].get("day", false))
		if (i < 10 and d) or (i >= 10 and not d):
			day_ok = false
	_check("day_flags", day_ok)
	# ---------------- B: measure the real jump distance ----------------
	g.start_level(0)
	await _wait(0.3)
	_place(500.0)
	_press(1, 1512.0, 950.0)
	await _poll(1.5, func() -> bool: return float(g.get("_px")) > 620.0)
	_jump_btn_press()
	var jx := 0.0
	var airborne := false
	var landed := false
	var jt := 0.0
	while jt < 2.5:
		await _wait(0.05)
		jt += 0.05
		if not airborne and not bool(g.get("_on_floor")):
			airborne = true
			jx = float(g.get("_px"))
		if airborne and bool(g.get("_on_floor")):
			landed = true
			break
	_release(1, 1512.0)
	var jdist := float(g.get("_px")) - jx
	print("MEASURED_JUMP_DIST = ", jdist)
	_check("jump_dist_sane", landed and jdist > 200.0 and jdist < 400.0)
	_check("fpit_wider_than_jump", 700.0 > jdist + 200.0 and 560.0 > jdist + 150.0)
	# ---------------- C: night/day, decor, animated water ----------------
	_check("ch1_night_no_decor", not bool(g.get("_day")) and int(g.get("_decor_count")) == 0 and absf(float(g.get("_cf")) - 1.0) < 0.01)
	g.start_level(1)
	await _wait(0.3)
	var wy1 := _surf_y()
	var wanim1 := await _poll(2.0, func() -> bool: return absf(_surf_y() - wy1) > 0.8)
	_check("water_anim_ch1", wy1 > 0.0 and wanim1)
	g.start_level(10)
	await _wait(0.3)
	_check("ch2_day_decor_cf", bool(g.get("_day")) and int(g.get("_decor_count")) > 0 and absf(float(g.get("_cf")) - 1.2) < 0.01)
	var wy2 := _surf_y()
	var wanim2 := await _poll(2.0, func() -> bool: return absf(_surf_y() - wy2) > 0.8)
	_check("water_anim_ch2", wy2 > 0.0 and wanim2)
	# ---------------- D: cage stays locked without the pieces ----------------
	Save.dog_pieces = {}
	g.start_level(16)
	await _wait(0.3)
	_check("cage_exists_l17", not (g.get("_dog_cage") as Dictionary).is_empty())
	_place(1500.0)
	await _wait(0.6)
	_check("cage_locked_without_pieces", not Save.dog_unlocked and (g.get("_dog") as Dictionary).is_empty())
	# ---------------- E: traversal of levels 11-19 through their gates ----------------
	for idx in range(10, 19):
		g.start_level(idx)
		await _wait(0.3)
		g.set("_px", float(Data.LEVELS[idx]["end_x"]) + 5.0)
		if idx == 10:
			await _wait(0.4)  # level 11: the natural end trigger
		else:
			g._open_gate()    # same-slice: freezes the world before enemies react
		_check("gate_l" + str(idx + 1), bool(g.get("_in_gate")))
		g._on_gate_choice(0)
		g._on_gate_choice(int(Data.RIDDLES[idx]["correct"]))
		if idx == 11:
			_check("dog_piece_1_gate12", Save.dog_pieces.has("11"))
		if idx == 15:
			_check("dog_piece_3_gate16", Save.dog_pieces.has("15"))
		await _wait(2.0)
		_check("traverse_l" + str(idx + 1), int(g.get("_level_idx")) == idx + 1)
	# ---------------- F: level 14 shrine puzzle = dog piece 2 ----------------
	g.start_level(13)
	await _wait(0.3)
	_park_ghosts()
	_place(5750.0, 790.0)
	g._strike()
	await _wait(0.2)
	_check("l14_puzzle_opens", bool(g.get("_puzzle_open")))
	(g.get("_puzzle") as Node).emit_signal("solved")
	await _wait(0.3)
	_check("dog_piece_2_shrine14", Save.dog_pieces.has("13"))
	# ---------------- G: cage opens in 17, dog follows ----------------
	g.start_level(16)
	await _wait(0.3)
	_place(1500.0)
	await _wait(0.6)
	_check("dog_unlocked_at_cage", Save.dog_unlocked and not (g.get("_dog") as Dictionary).is_empty())
	_park_ghosts()
	_place(4200.0)
	g.set("_face", 1.0)
	var followed := await _poll(2.0, func() -> bool:
		var dd: Dictionary = g.get("_dog")
		return not dd.is_empty() and absf(float(dd["x"]) - 4095.0) < 90.0)
	_check("dog_follows", followed)
	# ---------------- H: dog barks before a lurker ambush ----------------
	g.start_level(18)
	await _wait(0.3)
	_park_ghosts()
	_place(3150.0)
	var barked := await _poll(2.5, func() -> bool:
		var ll: Dictionary = (g.get("_lurkers") as Array)[0]
		return bool(ll.get("dog_barked", false)))
	_check("dog_barks_before_ambush", barked)
	# ---------------- I: the dog fetch (level 19's diamond) ----------------
	Save.dog_unlocked = false
	Save.diamonds.erase("18")
	g.start_level(18)
	await _wait(0.3)
	_park_ghosts()
	_place(4280.0)
	await _wait(1.6)
	_check("fetch_needs_dog", not Save.diamonds.has("18") and (g.get("_dog") as Dictionary).is_empty())
	Save.dog_unlocked = true
	g.start_level(18)
	await _wait(0.3)
	_park_ghosts()
	_place(4280.0)
	var fetched := await _poll(8.0, func() -> bool: return Save.diamonds.has("18"))
	_check("dog_fetches_diamond", fetched)
	# ---------------- J: grab-and-drag ----------------
	Save.box_hint_seen = false
	g.start_level(1)
	await _wait(0.3)
	_check("grab_hint_shown_once", Save.box_hint_seen and String((g.get("_hud") as Node).get("hint_text")) == Data.s("hint_grab", "ar"))
	_place(968.0)
	g.set("_attack_hold", true)
	_check("grab_latches", await _poll(1.0, func() -> bool: return int(g.get("_grab")) == 0))
	_press(1, 1512.0, 950.0)
	await _wait(0.75)
	_release(1, 1512.0)
	var bx1 := float(((g.get("_boxes") as Array)[0] as Dictionary)["x"])
	_check("grab_drags_box", bx1 > 1170.0)
	g.set("_attack_hold", false)
	await _wait(0.25)
	_check("grab_releases_on_input_up", int(g.get("_grab")) == -1)
	_press(1, 700.0, 700.0)
	await _wait(0.6)
	_release(1, 700.0)
	_check("box_stays_after_release", absf(float(((g.get("_boxes") as Array)[0] as Dictionary)["x"]) - bx1) < 3.0)
	# latch + no weapon swing while latched + drag a box into a pit (L3)
	g.start_level(2)
	await _wait(0.3)
	var b0: Dictionary = (g.get("_boxes") as Array)[0]
	b0["x"] = 1250.0
	(b0["node"] as Node2D).position = Vector2(1250, 980)
	_place(1332.0)
	g.set("_attack_hold", true)
	_check("grab_latches_l3", await _poll(1.0, func() -> bool: return int(g.get("_grab")) == 0))
	g.set("_attack_q", true)
	await _wait(0.35)
	_check("no_swing_while_latched", not bool(g.get("_attacking")))
	_press(1, 700.0, 700.0)
	var rel := await _poll(3.0, func() -> bool: return int(g.get("_grab")) == -1)
	_release(1, 700.0)
	g.set("_attack_hold", false)
	_check("grab_releases_at_pit_edge", rel)
	var fell := await _poll(2.5, func() -> bool:
		var bb: Dictionary = (g.get("_boxes") as Array)[0]
		return float(bb["y"]) > 990.0 or float(bb["respawn_t"]) > 0.0 or float(bb["x"]) == 2800.0)
	_check("dragged_box_falls_in_pit", fell)
	# ---------------- K: floored-pit crossing (L12) ----------------
	g.start_level(11)
	await _wait(0.3)
	_park_ghosts()
	_park_spiders()
	_check("l12_two_boxes", (g.get("_boxes") as Array).size() == 2)
	_place(4400.0)   # pull the gate lever (4450) so the way to the pit is open
	g.set("_face", 1.0)
	g._strike()
	await _wait(0.2)
	_check("l12_gate_opened", bool((g.get("_gate_rt") as Dictionary)["open"]))
	_place(4218.0)
	g.set("_attack_hold", true)
	_check("fpit_grab_box2", await _poll(1.0, func() -> bool: return int(g.get("_grab")) == 1))
	_press(1, 1512.0, 950.0)
	var inpit := await _poll(5.0, func() -> bool:
		var bb: Dictionary = (g.get("_boxes") as Array)[1]
		return absf(float(bb["y"]) - 1072.0) < 1.5)
	_release(1, 1512.0)
	g.set("_attack_hold", false)
	_check("fpit_box_rests_flush", inpit and int(g.get("_grab")) == -1)
	_press(1, 1512.0, 950.0)
	var jumped := false
	var crossed := false
	var kt := 0.0
	while kt < 9.0:
		await _wait(0.1)
		kt += 0.1
		if not jumped and String(g.get("_support")) == "fpit":
			_jump_btn_press()
			jumped = true
		if float(g.get("_px")) > 5620.0 and bool(g.get("_alive")):
			crossed = true
			break
	_release(1, 1512.0)
	_check("fpit_crossed_on_box", crossed and absf(float(g.get("_feet")) - 980.0) < 3.0)
	# ---------------- L: float-box water crossing (L14) ----------------
	g.start_level(13)
	await _wait(0.3)
	_park_ghosts()
	_park_spiders()
	_park_new_enemies()
	_place(818.0)
	g.set("_attack_hold", true)
	_check("float_grab", await _poll(1.0, func() -> bool: return int(g.get("_grab")) == 0))
	_press(1, 1512.0, 950.0)
	await _poll(3.0, func() -> bool: return float(g.get("_px")) >= 1370.0)
	_release(1, 1512.0)
	g.set("_attack_hold", false)
	await _wait(0.4)
	var fbox: Dictionary = (g.get("_boxes") as Array)[0]
	_check("box_floats", absf(float(fbox["y"]) - 974.0) < 2.0)
	_place(900.0)
	_press(1, 1512.0, 700.0)
	await _poll(1.2, func() -> bool: return float(g.get("_px")) >= 1150.0)
	_jump_btn_press()
	var onbox := await _poll(2.5, func() -> bool: return String(g.get("_support")) == "box")
	_check("float_land_on_box", onbox)
	if onbox:
		_jump_btn_press()   # hop off the box to the far bank while still running
	var onbank := await _poll(3.0, func() -> bool:
		return float(g.get("_px")) > 1740.0 and String(g.get("_support")) == "ground" and bool(g.get("_alive")))
	_release(1, 1512.0)
	_check("float_crossed", onbank)
	# ---------------- M: box-as-step (L18 high platform) ----------------
	g.start_level(17)
	await _wait(0.3)
	_park_ghosts()
	_park_walkers()
	_place(5950.0)
	_jump_btn_press()
	var reached := false
	var mt := 0.0
	while mt < 1.4:
		await _wait(0.05)
		mt += 0.05
		if String(g.get("_support")) == "platform":
			reached = true
	_check("boxstep_fails_without_box", not reached and absf(float(g.get("_feet")) - 980.0) < 3.0)
	_place(5368.0)
	g.set("_attack_hold", true)
	_check("boxstep_grab", await _poll(1.0, func() -> bool: return int(g.get("_grab")) == 0))
	_press(1, 1512.0, 950.0)
	await _poll(4.0, func() -> bool: return float(((g.get("_boxes") as Array)[0] as Dictionary)["x"]) >= 5880.0)
	_release(1, 1512.0)
	g.set("_attack_hold", false)
	var bb2: Dictionary = (g.get("_boxes") as Array)[0]
	_place(float(bb2["x"]), float(bb2["y"]) - 92.0)
	_jump_btn_press()
	var onplat := await _poll(2.5, func() -> bool:
		return String(g.get("_support")) == "platform" and absf(float(g.get("_feet")) - 690.0) < 2.0)
	_check("boxstep_works_with_box", onplat)
	# ---------------- N: chapter-2 enemy upgrades ----------------
	g.start_level(10)
	await _wait(0.3)
	var wk: Array = g.get("_walkers")
	_check("brute_two_hp", wk.size() == 1 and int((wk[0] as Dictionary).get("hp", 1)) == 2)
	_place(4600.0)
	g.set("_face", 1.0)
	g._strike()
	await _wait(0.2)
	_check("brute_survives_first_hit", bool((wk[0] as Dictionary)["alive"]) and int((wk[0] as Dictionary)["hp"]) == 1)
	_place(float((wk[0] as Dictionary)["x"]) - 200.0)
	g.set("_face", 1.0)
	g._strike()
	await _wait(0.2)
	_check("brute_dies_second_hit", not bool((wk[0] as Dictionary)["alive"]))
	g.start_level(10)
	await _wait(0.3)
	_place(2900.0)
	var lunged := await _poll(2.5, func() -> bool:
		var gg: Dictionary = (g.get("_ghosts") as Array)[0]
		return float(gg.get("lunge_t", 0.0)) > 0.0 or float(gg.get("lunge_cd", 0.0)) > 0.0)
	_check("ghost_lunges_ch2", lunged)
	_place(600.0)
	g.start_level(15)
	await _wait(0.3)
	_place(1050.0)
	var burst := await _poll(4.0, func() -> bool:
		for w in g.get("_walkers"):
			var wd := w as Dictionary
			if absf(float(wd["home"]) - 900.0) < 1.0 and float(wd.get("burst_t", 0.0)) > 0.0:
				return true
		return false)
	_check("spider_landing_burst", burst)
	_place(400.0)
	g.start_level(18)
	await _wait(0.3)
	_park_ghosts()
	_place(3400.0)
	await _wait(0.25)
	_place(4400.0)
	var stalked := await _poll(5.0, func() -> bool:
		return String(((g.get("_lurkers") as Array)[0] as Dictionary)["state"]) == "stalk")
	_check("lurker_stalks_ch2", stalked)
	var rehid := await _poll(6.0, func() -> bool:
		var ll: Dictionary = (g.get("_lurkers") as Array)[0]
		return absf(float(ll["home"]) - 3650.0) > 100.0 and String(ll["state"]) != "stalk")
	_check("lurker_rehides_near_player", rehid)
	g.start_level(12)
	await _wait(0.3)
	var bt: Dictionary = (g.get("_bats") as Array)[0]
	bt["x"] = 2150.0
	bt["dive_t"] = 0.05
	_place(2650.0)
	var dove := await _poll(3.0, func() -> bool:
		return String(((g.get("_bats") as Array)[0] as Dictionary)["mode"]) == "swoop")
	_check("bat_dives_ch2", dove)
	g.start_level(1)
	await _wait(0.3)
	_park_new_enemies()
	_place(4100.0)
	await _wait(2.5)
	_check("bat_no_dive_ch1", String(((g.get("_bats") as Array)[0] as Dictionary)["mode"]) == "patrol")
	# ---------------- O: level 20 rescue finale ----------------
	Save.chapter2_done = false
	g.start_level(19)
	await _wait(0.3)
	_park_walkers()
	_check("rescue3_guards", int(g.get("_threads_left")) == 3)
	for gx in [3500.0, 3800.0, 4100.0]:
		_place(gx - 200.0)
		g.set("_face", 1.0)
		g._strike()
		await _wait(0.15)
	_check("rescue_started", int(g.get("_rescue_stage")) >= 1)
	var done := await _poll(15.0, func() -> bool: return Save.chapter2_done)
	_check("chapter2_done_flag", done and Save.unlocked >= 20)
	print("ALL CH2 TESTS DONE")
	get_tree().quit()
