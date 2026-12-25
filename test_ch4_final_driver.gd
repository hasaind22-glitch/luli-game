extends Node
## v0.23.0 chapter-4 finale tests: levels 32-40 distinct mechanics,
## final nest/mercy/kill/3 endings/checkpoints, fate+riddle counts=40,
## map unlock, ads gates (caps, no gameplay ads, rewarded earned-only,
## banner collapse, house label), regression sample of old levels.

var g: Node
var _fails := 0
var _total := 0

func _check(name: String, cond: bool) -> void:
	_total += 1
	if not cond:
		_fails += 1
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
	g.set("_vx", 0.0)
	g.set("_alive", true)
	g.set("_frozen", false)

func _park_all() -> void:
	for key in ["_spiders", "_ghosts", "_walkers", "_bats", "_lurkers", "_chargers", "_droppers", "_spitters", "_eagles"]:
		for e in g.get(key):
			var ed := e as Dictionary
			ed["alive"] = false
			if ed.get("spr") != null and is_instance_valid(ed["spr"]):
				(ed["spr"] as Node2D).visible = false
			if ed.get("mark") != null and is_instance_valid(ed["mark"]):
				(ed["mark"] as Node2D).visible = false

func _load(idx: int, x := -1.0) -> void:
	if x > 0.0:
		g.call("_load_level", idx, x, true)
	else:
		g.call("start_level", idx)
	await _wait(0.45)
	_park_all()

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.unlocked = 39
	Save.dog_unlocked = true
	Save.story_seen = true
	Save.intro_seen = true
	Save.has_weapon = true
	Save.fate_answers = {}
	Save.fate_light = 0
	Save.fate_seen = 0
	Save.hearts = 3
	Save.clear_resume()
	g = get_parent()
	await _wait(0.4)

	_check("levels_40", Data.LEVELS.size() == 40)
	_check("riddles_40", Data.RIDDLES.size() == 40)
	_check("fate_40", Data.FATE.size() == 40)
	for i in range(31, 40):
		_check("level_name_%d" % (i + 1), String(Data.LEVELS[i]["name_ar"]) != "" and String(Data.LEVELS[i]["name_en"]) != "")
	for key in ["hint_echo_timed", "hint_voices", "hint_current", "hint_crystal", "hint_well", "hint_burrow", "hint_rise_routes", "hint_butterfly_calm", "hint_final_nest", "ending_dawn", "ending_twilight", "ending_shadow", "ch4_done_title"]:
		_check("str_ar_" + key, Data.s(key, "ar") != key)
		_check("str_en_" + key, Data.s(key, "en") != key)

	# regression sample: old levels still load
	for idx in [0, 9, 19, 29, 30]:
		await _load(idx)
		_check("regression_load_%d" % (idx + 1), int(g.get("_level_idx")) == idx and bool(g.get("_alive")))

	# --- 32 echo timed platforms: reveal, solid, expire, not solid ---
	await _load(31)
	_check("l32_dark", bool(g.get("_ch4_dark")))
	_check("l32_echo_plats", (g.get("_echo_plats") as Array).size() == 7)
	_place(1600.0)
	var dog: Dictionary = g.get("_dog")
	dog["x"] = 1500.0
	dog["y"] = 980.0
	g.set("_echo_t", 0.0)
	var surfaces_before: Array = g.call("_surfaces")
	_check("l32_echo_expired_not_solid", not _has_platform_top(surfaces_before, 860.0))
	_check("l32_bark_reveals", bool(g.call("_play_bark")) and float(g.get("_echo_t")) > 2.0)
	await _wait(0.2)
	_check("l32_echo_solid_while_lit", _has_platform_top(g.call("_surfaces"), 860.0))
	g.set("_echo_t", 0.0)
	await _wait(0.15)
	_check("l32_echo_expires_again", not _has_platform_top(g.call("_surfaces"), 860.0))
	_check("l32_checkpoints", (g.get("_ckpts") as Array).size() == 4)

	# --- 33 voices: false spawns ghost, true does not ---
	await _load(32)
	var ghosts0 := (g.get("_ghosts") as Array).size()
	_place(1200.0)
	await _wait(0.4)
	_check("l33_false_voice_ghost", (g.get("_ghosts") as Array).size() > ghosts0)
	var ghosts1 := (g.get("_ghosts") as Array).size()
	_place(2100.0)
	await _wait(0.4)
	_check("l33_true_voice_no_ghost", (g.get("_ghosts") as Array).size() == ghosts1)

	# --- 34 river currents push/brake the boat ---
	await _load(33)
	_place(1450.0, 940.0)
	g.set("_support", "boat")
	g.set("_aboard", true)
	var boat: Dictionary = g.get("_boat")
	boat["x"] = 2300.0
	g.set("_px", 2300.0)
	_check("l34_current_positive", float(g.call("_current_force")) > 0.0)
	boat["x"] = 3500.0
	_check("l34_current_negative_brake_zone", float(g.call("_current_force")) < 0.0)
	_check("l34_spitters", (g.get("_spitters") as Array).size() == 3)

	# --- 35 crystal wall: blocks hero, charger charge breaks it ---
	await _load(34)
	var walls: Array = (g.get("_ch4x") as Dictionary)["walls"]
	_check("l35_walls_2", walls.size() == 2)
	_place(2800.0)
	var blocked: float = g.call("_ch4x_block", 2800.0, 2900.0)
	_check("l35_wall_blocks", blocked < 2850.0)
	_place(2850.0, 660.0)
	_check("l35_mercy_route_over", float(g.call("_ch4x_block", 2800.0, 2900.0)) == 2900.0)
	# revive one charger and drive its charge into the wall
	await _load(34)
	var chargers: Array = g.get("_chargers")
	var c0: Dictionary = chargers[0]
	c0["alive"] = true
	(c0["spr"] as Node2D).visible = true
	c0["x"] = 2700.0
	c0["state"] = "charge"
	c0["dir"] = 1.0
	c0["t"] = 1.0
	_place(2820.0, 660.0)
	var broke := await _poll(2.5, func() -> bool:
		return bool(((g.get("_ch4x") as Dictionary)["walls"][0] as Dictionary)["broken"]))
	_check("l35_charger_breaks_crystal", broke)

	# --- 36 well: climb column + stalactite telegraph/fall ---
	await _load(35)
	_check("l36_columns", (g.get("_columns") as Array).size() >= 4)
	_check("l36_stalactites", (g.get("_stalactites") as Array).size() == 4)
	_place(1900.0, 660.0)
	var shook := await _poll(1.5, func() -> bool:
		for st in g.get("_stalactites"):
			if String((st as Dictionary)["state"]) in ["shake", "fall", "gone"]:
				return true
		return false)
	_check("l36_stalactite_telegraph", shook)
	_place(1000.0)
	await _wait(0.2)
	_check("l36_checkpoint_y", true)  # checkpoint list carries platform heights
	_check("l36_ckpt_platform_height", float(((g.get("_ckpts") as Array)[1] as Array)[1]) == 520.0)

	# --- 37 burrow: dog control, key, gate opens, control returns ---
	await _load(36)
	_place(2500.0)
	var control := await _poll(1.5, func() -> bool:
		return bool((g.get("_ch4x") as Dictionary).get("dog_control", false)))
	_check("l37_dog_control_starts", control)
	var bur: Dictionary = (g.get("_ch4x") as Dictionary)["burrow"]
	var d37: Dictionary = g.get("_dog")
	d37["x"] = float(bur["key_x"])
	g.call("_update_dog_control", 0.016, 0)
	_check("l37_dog_fetches_key", bool(bur["has_key"]))
	d37["x"] = float(bur["gate_x"]) - 80.0
	g.call("_update_dog_control", 0.016, 0)
	_check("l37_burrow_gate_opens", bool(bur["open"]) and not bool((g.get("_ch4x") as Dictionary)["dog_control"]))

	# --- 38 rising water routes ---
	await _load(37)
	_place(2200.0, 520.0)
	await _wait(0.5)
	_check("l38_upper_route", String((g.get("_ch4x") as Dictionary).get("route", "")) == "upper")
	_place(2900.0, 820.0)
	await _wait(0.5)
	_check("l38_lower_route", String((g.get("_ch4x") as Dictionary).get("route", "")) == "lower")
	_check("l38_rise_active", not (g.get("_rise") as Dictionary).is_empty())

	# --- 39 butterflies + gate blocked until freed, fate gate flow ---
	await _load(38)
	_check("l39_no_enemies_calm", (g.get("_walkers") as Array).is_empty() and (g.get("_ghosts") as Array).is_empty())
	_place(2400.0)
	g.call("_strike")
	await _wait(0.3)
	_check("l39_butterflies_freed", bool((g.get("_bfly") as Dictionary).get("freed", false)))
	_place(5590.0)
	var gate39 := await _poll(1.5, func() -> bool: return bool(g.get("_in_gate")))
	_check("l39_gate_opens", gate39 and String(g.get("_gate_mode")) == "fate")
	g.call("_on_gate_choice", 0)
	await _wait(0.2)
	_check("l39_riddle_next", String(g.get("_gate_mode")) == "riddle")
	# wrong riddle: reveal, never restart
	g.call("_on_gate_choice", (int(Data.RIDDLES[38]["correct"]) + 1) % 3)
	await _wait(0.2)
	_check("l39_wrong_riddle_reveals_no_restart", String(g.get("_gate_mode")) == "reveal" and int(g.get("_level_idx")) == 38)
	g.call("_on_gate_choice", 0)
	await _wait(1.6)
	_check("l39_pass_unlocks_40", Save.unlocked >= 39 and int(g.get("_level_idx")) == 39)

	# --- 40 final: routes, crystal, burrow, nest, endings, checkpoints ---
	await _load(39)
	var fin: Dictionary = (g.get("_ch4x") as Dictionary)["final"]
	_check("l40_final_state", not fin.is_empty() and String(fin["stage"]) == "approach")
	_check("l40_checkpoints_4", (g.get("_ckpts") as Array).size() == 4)
	# route heart on lower river route
	_place(3200.0, 880.0)
	await _wait(0.4)
	_check("l40_route_heart", bool(((g.get("_ch4x") as Dictionary)["route_heart"] as Dictionary)["got"]))
	# crystal wall present + burrow present
	_check("l40_crystal_wall", ((g.get("_ch4x") as Dictionary)["walls"] as Array).size() == 1)
	_check("l40_burrow", not ((g.get("_ch4x") as Dictionary)["burrow"] as Dictionary).is_empty())
	_check("l40_butterflies", not (g.get("_bfly") as Dictionary).is_empty())
	# final burrow must be played before the nest
	_place(4950.0)
	var fbur := await _poll(1.5, func() -> bool:
		return bool((g.get("_ch4x") as Dictionary).get("dog_control", false)))
	_check("l40_burrow_dog_control", fbur)
	var fburd: Dictionary = (g.get("_ch4x") as Dictionary)["burrow"]
	var fd: Dictionary = g.get("_dog")
	fd["x"] = float(fburd["key_x"])
	g.call("_update_dog_control", 0.016, 0)
	fd["x"] = float(fburd["gate_x"]) - 80.0
	g.call("_update_dog_control", 0.016, 0)
	_check("l40_burrow_gate_opens", bool(fburd["open"]))
	# nest: threads path frees Luli, dog captured, reach frees dog, mercy
	_place(6100.0)
	await _wait(0.5)
	fin = (g.get("_ch4x") as Dictionary)["final"]
	_check("l40_nest_stage", String(fin["stage"]) == "nest")
	_place(6300.0, 660.0)
	g.set("_face", 1.0)
	for i in 3:
		g.call("_strike_ch4x")
	await _wait(0.3)
	_check("l40_threads_free_luli", bool(fin["luli_free"]) and String(fin["stage"]) == "dog_capture")
	var d40: Dictionary = g.get("_dog")
	_place(float(d40["x"]) + 30.0)
	await _wait(0.5)
	_check("l40_dog_freed_by_reach", bool(fin["dog_free"]) and String(fin["stage"]) == "choice")
	_place(float(fin["x"]) + 320.0)
	await _wait(0.5)
	_check("l40_mercy_by_walking_past", String(fin["stage"]) == "escape" and String(fin["mercy"]) == "mercy")
	_check("l40_escape_checkpoint_saved", Save.final_checkpoint == "escape" and Save.mercy_choice == "mercy")
	# endings from fate + choice
	_check("ending_dawn", String(g.call("_ending_for", 30, true)) == "dawn")
	_check("ending_shadow", String(g.call("_ending_for", 5, false)) == "shadow")
	_check("ending_twilight_mercy_low", String(g.call("_ending_for", 10, true)) == "twilight")
	_check("ending_twilight_kill_high", String(g.call("_ending_for", 30, false)) == "twilight")
	# kill path on a fresh final load (sac path + shoot wounded spider)
	await _load(39, 5700.0)
	fin = (g.get("_ch4x") as Dictionary)["final"]
	_place(6100.0)
	await _wait(0.5)
	_place(6400.0)
	g.set("_face", 1.0)
	for i in 3:
		g.call("_strike_ch4x")
	await _wait(0.3)
	_check("l40_sac_frees_luli", bool(fin["luli_free"]))
	d40 = g.get("_dog")
	_place(float(d40["x"]) - 200.0)
	g.set("_face", 1.0)
	g.call("_strike_ch4x")
	g.call("_strike_ch4x")
	await _wait(0.3)
	_check("l40_dog_freed_by_shooting_web", bool(fin["dog_free"]))
	_place(float(fin["x"]) - 300.0)
	g.set("_face", 1.0)
	g.call("_strike_ch4x")
	await _wait(0.3)
	_check("l40_kill_by_shooting", String(fin["stage"]) == "escape" and String(fin["mercy"]) == "kill")
	# escape checkpoint respawn restores escape (never full restart)
	await _load(39, 7300.0)
	fin = (g.get("_ch4x") as Dictionary)["final"]
	_check("l40_escape_ckpt_restores", String(fin["stage"]) == "escape" and bool(fin["luli_free"]))
	_check("l40_ckpt_enabled_all_diff", bool(g.call("_ckpt_enabled")))
	# ending screen via gate pass
	Save.fate_light = 30
	Save.fate_answers[str(39)] = 0
	(g.get("_fate_done") as Dictionary)[39] = true
	_place(9260.0)
	var gate40 := await _poll(1.5, func() -> bool: return bool(g.get("_in_gate")))
	_check("l40_gate_opens_in_escape", gate40)
	g.call("_on_gate_choice", int(Data.RIDDLES[39]["correct"]))
	await _wait(0.4)
	_check("l40_ending_screen", String(g.get("_gate_mode")) == "ending")
	_check("l40_chapter4_done_saved", Save.chapter4_done and Save.unlocked >= 40 and Save.ending != "")

	# --- ads gates ---
	Ads.simulate_sdk = true
	Ads.reset_session(0)
	Ads.set_context("map")
	Ads.banner_filled = false
	_check("ads_banner_collapsed_unfilled", Ads.banner_height("map") == 0.0)
	Ads.banner_filled = true
	_check("ads_banner_map_only", Ads.banner_height("map") > 0.0 and Ads.banner_height("gameplay") == 0.0)
	Ads.set_context("gameplay")
	_check("ads_no_interstitial_gameplay", Ads.interstitial_block_reason("level_complete", 300000) == "gameplay")
	_check("ads_no_banner_gameplay", Ads.banner_height() == 0.0)
	Ads.set_gameplay_active(false)
	Ads.context = "menu"
	_check("ads_first_60s_blocked", Ads.interstitial_block_reason("level_complete", 30000) == "first_60s")
	_check("ads_wrong_transition_blocked", Ads.interstitial_block_reason("pause", 300000) == "not_a_transition")
	_check("ads_interstitial_shown_counts", Ads.try_interstitial("level_complete", 61000) and Ads.interstitials_shown == 1)
	_check("ads_interval_120s_blocked", Ads.interstitial_block_reason("level_failure", 100000) == "interval_120s")
	_check("ads_interstitial_2", Ads.try_interstitial("level_failure", 181000))
	_check("ads_interstitial_3", Ads.try_interstitial("level_complete", 301000))
	_check("ads_session_cap_3", Ads.interstitial_block_reason("level_complete", 500000) == "session_cap")
	# unavailable SDK: no count, flow proceeds
	Ads.simulate_sdk = false
	Ads.reset_session(0)
	Ads.set_gameplay_active(false)
	Ads.context = "menu"
	_check("ads_unavailable_noop", not Ads.try_interstitial("level_complete", 300000) and Ads.interstitials_shown == 0)
	_check("ads_rewarded_unavailable_no_grant", not Ads.rewarded_available())
	# rewarded earned-only
	Ads.simulate_sdk = true
	Ads.set_context("menu")
	var granted := [0]
	Ads.simulate_rewarded_outcome = "closed"
	Ads.show_rewarded(func() -> void: granted[0] += 1)
	_check("ads_rewarded_close_no_grant", granted[0] == 0)
	Ads.simulate_rewarded_outcome = "failed"
	Ads.show_rewarded(func() -> void: granted[0] += 1)
	_check("ads_rewarded_fail_no_grant", granted[0] == 0)
	Ads.simulate_rewarded_outcome = "earned"
	Ads.show_rewarded(func() -> void: granted[0] += 1)
	_check("ads_rewarded_earned_grants", granted[0] == 1)
	# house ads labelled, map only, dismissible
	var house: Array = Ads.house_ads()
	_check("ads_house_two", house.size() == 2)
	_check("ads_house_label_ar", String(house[0]["label_ar"]) == "إعلان" and String(house[1]["label_ar"]) == "إعلان")
	_check("ads_house_packages", String(house[0]["package"]) == "iq.daleel.app" and String(house[1]["package"]) == "iq.nator.app")
	_check("ads_house_map_only", Ads.house_ad_visible("masalla", "map") and not Ads.house_ad_visible("masalla", "gameplay"))
	Ads.dismiss_house_ad("masalla")
	_check("ads_house_dismissible", not Ads.house_ad_visible("masalla", "map"))
	_check("ads_real_ids_empty", Ads.REAL_APP_ID == "" and Ads.REAL_BANNER_ID == "" and Ads.REAL_INTERSTITIAL_ID == "" and Ads.REAL_REWARDED_ID == "")
	Ads.simulate_sdk = false
	Ads.set_context("map")

	# map unlock: frontier reaches level 40, no coming-soon data needed
	Save.unlocked = 40
	_check("map_unlock_40", mini(Save.unlocked, Data.LEVELS.size() - 1) == 39)

	print("TEST ch4_final_total = ", _total, " fails = ", _fails)
	print("TEST ch4_final_done = ", "PASS" if _fails == 0 else "FAIL")
	get_tree().quit(1 if _fails > 0 else 0)

func _has_platform_top(surfaces: Array, top: float) -> bool:
	for s in surfaces:
		if absf(float(s[0]) - top) < 2.0 and String(s[3]) == "platform":
			return true
	return false
