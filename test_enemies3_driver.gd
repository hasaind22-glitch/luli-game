extends Node
## v0.14.0 phase 3 tests: real bark wiring + charger/dropper/spitter behaviour.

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

func _park_others() -> void:
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats"]:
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
	g.set("_support", "ground")
	g.set("_alive", true)

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_unlocked = true
	g = get_parent()
	await _wait(0.4)

	# --- real bark + new sounds wired, files exist ---
	g.start_level(0)
	await _wait(0.4)
	var sfx: Dictionary = g.get("_sfx")
	var wired := true
	for n in ["bark", "charger_alert", "charger_attack", "charger_hit", "charger_die",
			"dropper_alert", "dropper_attack", "dropper_die",
			"spitter_spit", "spitter_splat", "spitter_die"]:
		if not sfx.has(n) or sfx[n] == null or (sfx[n] as AudioStreamPlayer).stream == null:
			wired = false
	_check("phase3_sounds_wired", wired)
	var files_ok := true
	for f in ["pro_bark", "pro_charger_alert", "pro_charger_attack", "pro_charger_hit",
			"pro_charger_die", "pro_dropper_alert", "pro_dropper_attack", "pro_dropper_die",
			"pro_spitter_spit", "pro_spitter_splat", "pro_spitter_die"]:
		if not FileAccess.file_exists("res://audio/" + f + ".ogg"):
			files_ok = false
	_check("phase3_sound_files_exist", files_ok)
	var bark_stream: AudioStream = (sfx["bark"] as AudioStreamPlayer).stream
	_check("bark_is_real_recording_file", bark_stream.resource_path.ends_with("pro_bark.ogg"))

	# --- dropper in level 0: hangs, shakes when hero under, drops, crawls ---
	_park_others()
	var drops: Array = g.get("_droppers")
	_check("dropper_spawned_l0", drops.size() == 1)
	var dr: Dictionary = drops[0]
	_place(900.0)
	await _wait(0.3)
	_check("dropper_hangs", String(dr["state"]) == "hang" and float(dr["y"]) < 500.0)
	_place(float(dr["x"]))
	var shook := await _poll(1.0, func() -> bool: return String(dr["state"]) == "shake" or String(dr["state"]) == "fall")
	_check("dropper_telegraphs", shook)
	_place(float(dr["x"]) - 420.0)  # step away so the slam misses
	var landed := await _poll(2.0, func() -> bool: return String(dr["state"]) == "crawl")
	_check("dropper_drops_and_crawls", landed and float(dr["y"]) > 850.0)
	# shoot it while crawling
	_place(float(dr["x"]) - 220.0)
	g.set("_face", 1.0)
	g._strike()
	await _wait(0.1)
	_check("dropper_shot_dead", not bool(dr["alive"]))

	# --- charger in level 9 (idx 8): patrol -> paw telegraph -> charge ---
	g.start_level(8)
	await _wait(0.4)
	_park_others()
	var chs: Array = g.get("_chargers")
	_check("charger_spawned_l9", chs.size() == 1)
	var c: Dictionary = chs[0]
	_place(2900.0)
	await _wait(0.3)
	_check("charger_patrols", String(c["state"]) == "patrol")
	_place(float(c["x"]) - 380.0)
	var pawed := await _poll(1.2, func() -> bool: return String(c["state"]) == "paw")
	_check("charger_paw_telegraph", pawed)
	var x_before := float(c["x"])
	_place(float(c["x"]) - 700.0)  # hero retreats; charge still fires toward him
	var charged := await _poll(2.2, func() -> bool:
		return String(c["state"]) == "charge" or String(c["state"]) == "tired")
	_check("charger_charges", charged)
	await _poll(2.5, func() -> bool: return String(c["state"]) == "tired" or String(c["state"]) == "return" or String(c["state"]) == "patrol")
	_check("charger_moved_during_charge", absf(float(c["x"]) - x_before) > 120.0)
	# two hits to kill
	c["state"] = "tired"
	c["t"] = 5.0
	_place(float(c["x"]) - 220.0)
	g.set("_face", 1.0)
	g._strike()
	await _wait(0.1)
	_check("charger_survives_first_hit", bool(c["alive"]) and int(c["hp"]) == 1)
	g._strike()
	await _wait(0.1)
	_check("charger_dies_second_hit", not bool(c["alive"]))

	# --- spitter in level 13: inflate telegraph -> acid glob arcs out ---
	g.start_level(13)
	await _wait(0.4)
	_park_others()
	var sps: Array = g.get("_spitters")
	_check("spitter_spawned_l13", sps.size() == 1)
	var sp: Dictionary = sps[0]
	_place(float(sp["x"]) - 480.0)
	var inflated := await _poll(1.6, func() -> bool: return String(sp["state"]) == "inflate")
	_check("spitter_inflate_telegraph", inflated)
	_place(float(sp["x"]) - 900.0)  # dodge the glob's landing spot
	var globbed := await _poll(1.6, func() -> bool: return (g.get("_globs") as Array).size() > 0)
	_check("spitter_lobs_glob", globbed)
	var splatted := await _poll(3.0, func() -> bool: return (g.get("_globs") as Array).is_empty())
	_check("glob_splats_and_clears", splatted)
	# v0.14.1: armoured from the front — frontal shots spark off, no damage
	sp["cd"] = 5.0
	sp["dir"] = -1.0
	_place(float(sp["x"]) - 220.0)
	g.set("_face", 1.0)
	g._strike()
	await _wait(0.1)
	sp = (g.get("_spitters") as Array)[0]
	_check("spitter_frontal_shot_deflects", bool(sp["alive"]) and int(sp["hp"]) == 2)
	# climbable tree beside it with a branch over/behind it
	var tree_ok := false
	for col in g.get("_columns"):
		if String((col as Dictionary).get("kind", "")) == "tree" and absf(float(col["x"]) - (float(sp["x"]) - 300.0)) < 2.0:
			tree_ok = true
	_check("spitter_tree_climbable", tree_ok)
	# two hits from BEHIND to kill
	sp["cd"] = 5.0
	_place(float(sp["x"]) + 220.0)
	g.set("_face", -1.0)
	g._strike()
	await _wait(0.1)
	sp = (g.get("_spitters") as Array)[0]
	_check("spitter_survives_first_hit", bool(sp["alive"]) and int(sp["hp"]) == 1)
	g._strike()
	await _wait(0.1)
	sp = (g.get("_spitters") as Array)[0]
	_check("spitter_dies_second_hit", not bool(sp["alive"]))

	# --- placements: every new enemy type present across chapters ---
	var counts := { "chargers": 0, "droppers": 0, "spitters": 0 }
	for lv in Data.LEVELS:
		for k in counts:
			counts[k] = int(counts[k]) + (lv.get(k, []) as Array).size()
	_check("placements_chargers_10", int(counts["chargers"]) == 10)
	_check("placements_droppers_13", int(counts["droppers"]) == 13)
	_check("placements_spitters_8", int(counts["spitters"]) == 8)

	# --- v0.14.1: Muhammad played chapter 2 without meeting any new
	# enemy — every chapter-2 level (10-18) must now have at least one
	# on the player's route, and chargers must exist in chapter 2 ---
	var ch2_ok := true
	var ch2_chargers := 0
	for i in range(10, 19):
		var lv: Dictionary = Data.LEVELS[i]
		var n := (lv.get("chargers", []) as Array).size() \
			+ (lv.get("droppers", []) as Array).size() \
			+ (lv.get("spitters", []) as Array).size()
		if n < 1:
			ch2_ok = false
		ch2_chargers += (lv.get("chargers", []) as Array).size()
	_check("chapter2_every_level_has_new_enemy", ch2_ok)
	_check("chapter2_chargers_present", ch2_chargers >= 5)

	# --- v0.14.1: real recorded rowing strokes (3 variants) wired ---
	var oar_ok := true
	for n in ["oar", "oar2", "oar3"]:
		if not sfx.has(n) or sfx[n] == null or (sfx[n] as AudioStreamPlayer).stream == null:
			oar_ok = false
	for f in ["pro_oar_splash", "pro_oar2", "pro_oar3"]:
		if not FileAccess.file_exists("res://audio/" + f + ".ogg"):
			oar_ok = false
	_check("real_rowing_strokes_wired", oar_ok)

	# --- v0.14.1: no bark without the dog (level 1 flicker/bark bug) ---
	g.start_level(0)
	await _wait(0.4)
	_check("no_dog_level1", (g.get("_dog") as Dictionary).is_empty())
	_check("bark_gated_without_dog", not bool(g._play_bark()))

	# --- v0.14.5: left half = left, right half = right, jump button bottom-left ---
	_check("zone_left_half", int(g._zone(300.0)) == 1)
	_check("zone_right_half", int(g._zone(1620.0)) == 2)
	_check("zone_boundary_centre", int(g._zone(959.0)) == 1 and int(g._zone(961.0)) == 2)
	_check("attack_rect_excluded", bool(g._touch_excluded(Vector2(1800, 950))) and not bool(g._touch_excluded(Vector2(1400, 700))))
	# jump rect is bottom-left now; its old spot above attack is plain movement area
	_check("jump_rect_excluded", bool(g._touch_excluded(Vector2(124, 956))) and not bool(g._touch_excluded(Vector2(500, 956))) and not bool(g._touch_excluded(Vector2(1800, 760))))


	# --- v0.14.2: ghost faces the player (native sprite faces LEFT) ---
	g.start_level(0)
	await _wait(0.4)
	var ghosts: Array = g.get("_ghosts")
	_check("ghost_spawned_l0", ghosts.size() >= 1)
	var gh: Dictionary = ghosts[0]
	gh["alive"] = true
	_place(float(gh["x"]) - 320.0)
	await _wait(0.35)
	_check("ghost_faces_player_left", not (gh["spr"] as AnimatedSprite2D).flip_h)
	_place(float(gh["x"]) + 320.0)
	await _wait(0.35)
	_check("ghost_faces_player_right", (gh["spr"] as AnimatedSprite2D).flip_h)

	# --- v0.14.2: spitter cannot hit the hero on the tree crossing ---
	g.start_level(13)
	await _wait(0.4)
	_park_others()
	sp = (g.get("_spitters") as Array)[0]
	var spx := float(sp["x"])
	sp["state"] = "idle"
	sp["cd"] = 0.0
	sp["dir"] = -1.0
	# standing on the branch over the spitter: no inflate, no glob
	_place(spx, 640.0)
	await _wait(1.4)
	_check("spitter_no_fire_on_branch", String(sp["state"]) == "idle" \
		and (g.get("_globs") as Array).is_empty() and bool(g.get("_alive")))
	# climbing the trunk: no fire either
	_place(spx - 300.0, 800.0)
	g.set("_climb", { "x": spx - 300.0, "top": 640.0, "bottom": 980.0, "kind": "tree" })
	await _wait(1.2)
	_check("spitter_no_fire_while_climbing", String(sp["state"]) == "idle" \
		and (g.get("_globs") as Array).is_empty() and bool(g.get("_alive")))
	g.set("_climb", {})
	# inflate started on the ground is swallowed once he reaches the branch
	# (isolate from dog distraction bark, which legitimately retargets it)
	sp["distract_t"] = 0.0
	g.set("_dog_distract_cd", 99.0)
	_place(spx - 480.0)
	sp["cd"] = 0.0
	var inflated2 := await _poll(1.2, func() -> bool: return String(sp["state"]) == "inflate")
	_place(spx, 640.0)
	await _wait(1.2)
	_check("spitter_inflate_cancelled_on_branch", inflated2 \
		and (g.get("_globs") as Array).is_empty() and bool(g.get("_alive")))

	# --- v0.14.2: sad music files exist ---
	_check("sad_music_files_exist",
		FileAccess.file_exists("res://audio/music_theme.ogg") \
		and FileAccess.file_exists("res://audio/music_night.ogg"))


	# --- v0.14.6: every charger has a bypass tree/branch over its patrol
	# zone, trunk on solid ground, branch-end drop clear of hazards ---
	var audit_ok := true
	for i in range(Data.LEVELS.size()):
		var lv: Dictionary = Data.LEVELS[i]
		var ch_list: Array = lv.get("chargers", [])
		if ch_list.is_empty():
			continue
		g.start_level(i)
		await _wait(0.25)
		var home := float(ch_list[0][0])
		var rng := float(ch_list[0][1])
		var trunk_ok := false
		for col in g.get("_columns"):
			if String((col as Dictionary).get("kind", "")) == "tree" and absf(float(col["x"]) - (home - 300.0)) < 2.0:
				trunk_ok = true
		var branch_ok := false
		for p in g.get("_platforms_rt"):
			var pd := p as Dictionary
			if absf(float(pd["top"]) - 640.0) < 2.0 and float(pd["x"]) <= home - rng and float(pd["x"]) + float(pd["w"]) >= home + rng + 200.0:
				branch_ok = true
		var drop_x := home + rng + 260.0
		var drop_ok := not bool(g._in_pit(drop_x)) and not bool(g._in_span(drop_x, g.get("_water")))
		for spk in lv.get("spikes", []):
			if drop_x > float(spk[0]) - 40.0 and drop_x < float(spk[0]) + float(spk[1]) + 40.0:
				drop_ok = false
		var trunk_ground := not bool(g._in_pit(home - 300.0)) and not bool(g._in_span(home - 300.0, g.get("_water")))
		if not (trunk_ok and branch_ok and drop_ok and trunk_ground):
			audit_ok = false
			print("CHARGER AUDIT FAIL level ", i, " trunk=", trunk_ok, " branch=", branch_ok, " drop=", drop_ok, " ground=", trunk_ground)
	_check("charger_bypass_all_placements", audit_ok)

	# --- v0.14.6: level 18 (idx 17) bypass is safe — branch + climbing
	# never trigger the boar, hero stays alive over its patrol zone ---
	g.start_level(17)
	await _wait(0.4)
	_park_others()
	var c17: Dictionary = (g.get("_chargers") as Array)[0]
	c17["state"] = "patrol"
	c17["x"] = 5150.0
	_place(5150.0, 640.0)  # standing on the branch over the boar
	await _wait(1.2)
	_check("charger_no_trigger_on_branch", String(c17["state"]) == "patrol" and bool(g.get("_alive")))
	_place(4850.0, 820.0)  # climbing the trunk
	g.set("_climb", { "x": 4850.0, "top": 640.0, "bottom": 980.0, "kind": "tree" })
	await _wait(1.0)
	_check("charger_no_trigger_while_climbing", String(c17["state"]) == "patrol" and bool(g.get("_alive")))
	g.set("_climb", {})

	# --- v0.14.6: jumping over the charge while running forward clears it
	# (charge 500*em vs jump apex 226px, kill band top 112px) ---
	c17["state"] = "charge"
	c17["dir"] = -1.0
	c17["t"] = 1.15
	c17["x"] = 5150.0
	c17["vx"] = -510.0
	_place(4850.0)
	g.set("_touches", { 7: { "x": 1500.0, "pos": Vector2(1500, 700) } })
	g.set("_vy", -1020.0)
	g.set("_on_floor", false)
	g.set("_support", "")
	var cleared := await _poll(1.6, func() -> bool: return float(c17["x"]) < float(g.get("_px")) - 160.0)
	g.set("_touches", {})
	_check("jump_over_charge_clears", cleared and bool(g.get("_alive")))


	# --- v0.14.7: charger only in last two chapter-1 levels + chapter 2 ---
	var rule_ok := true
	for i in range(0, 8):
		if not (Data.LEVELS[i].get("chargers", []) as Array).is_empty():
			rule_ok = false
	if (Data.LEVELS[8].get("chargers", []) as Array).is_empty() \
			or (Data.LEVELS[9].get("chargers", []) as Array).is_empty():
		rule_ok = false
	_check("charger_placement_rule", rule_ok)

	# --- v0.14.7: every pit/trench drawn with visibility treatment ---
	var pit_ok := true
	for i in range(Data.LEVELS.size()):
		var lv2: Dictionary = Data.LEVELS[i]
		var want := (lv2.get("pits", []) as Array).size() + (lv2.get("fpits", []) as Array).size()
		if lv2.has("log_pit"):
			want += 1
		if want == 0:
			continue
		g.start_level(i)
		await _wait(0.2)
		if int(g.get("_pit_markers")) != want:
			pit_ok = false
			print("PIT MARKER FAIL level ", i, " got ", g.get("_pit_markers"), " want ", want)
	_check("pit_visibility_markers_all", pit_ok)

	# --- v0.14.7: climb-in-time — from telegraph start at the tree base,
	# hero reaches the branch before the charge arrives, alive ---
	g.start_level(17)
	await _wait(0.4)
	_park_others()
	var c18: Dictionary = (g.get("_chargers") as Array)[0]
	c18["state"] = "paw"
	c18["t"] = 0.9
	c18["dir"] = -1.0
	c18["x"] = 5150.0
	c18["vx"] = 0.0
	_place(4850.0)
	g.set("_climb", { "x": 4850.0, "top": 640.0, "bottom": 980.0, "kind": "tree" })
	g.set("_touches", { 7: { "x": 1500.0, "pos": Vector2(1500, 700) } })
	var topped := await _poll(1.5, func() -> bool: return float(g.get("_feet")) <= 645.0)
	g.set("_touches", {})
	_check("climb_in_time_before_charge", topped and bool(g.get("_alive")))

	print("ALL ENEMIES3 TESTS DONE")
	get_tree().quit()
