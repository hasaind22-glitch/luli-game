extends Node
## v0.20.0 giant-spider boss tests: arena/gate/checkpoint, armor vs weak
## point, dog bait-lure-crash cooperation, dog capture + strand freeing,
## enrage, slam/web telegraphs, victory cutscene + skip, and a playing
## bot that completes the fight on every difficulty.

var g: Node
var _fails := 0

func _check(name: String, cond: bool) -> void:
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

func _park_approach() -> void:
	for key in ["_spiders", "_ghosts", "_walkers", "_bats", "_lurkers", "_chargers", "_spitters", "_eagles"]:
		for e in g.get(key):
			var ed := e as Dictionary
			ed["alive"] = false
			if ed.get("spr") != null:
				(ed["spr"] as Node2D).visible = false
			if ed.get("mark") != null:
				(ed["mark"] as Node2D).visible = false

func _boss() -> Dictionary:
	return g.get("_boss")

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

func _move_dir(dir: int) -> void:
	_release(1, 300.0)
	_release(2, 1600.0)
	if dir < 0:
		_press(1, 300.0)
	elif dir > 0:
		_press(2, 1600.0)

func _load_boss(diff: String) -> void:
	Save.difficulty = diff
	Save.boss_gate_done = true
	Save.chapter3_done = false
	Save.unlocked = 29
	g.call("_load_level", 29)
	await _wait(0.15)
	_park_approach()
	_place(3620.0)
	var started := await _poll(3.0, func() -> bool:
		return bool(_boss().get("active", false)))
	_check("boss_starts_" + diff, started)

## Playing bot: keeps distance, dodges telegraphs, shoots the weak sac
## while stuck, shoots web strands to free the dog. Real movement input.
func _bot_fight(diff: String, timeout: float, watch_cutscene: bool) -> bool:
	await _load_boss(diff)
	var t := 0.0
	var shot_cd := 0.0
	var saw_capture := false
	var saw_enrage := false
	var dbg_t := 0.0
	while t < timeout:
		await _wait(0.08)
		t += 0.08
		shot_cd = maxf(shot_cd - 0.08 * Engine.time_scale, 0.0)
		dbg_t += 0.08
		if dbg_t > 25.0:
			dbg_t = 0.0
			print("BOT_TICK diff=", diff, " t=", int(t), " state=", String(_boss().get("state", "?")),
				" hp=", _boss().get("hp"), " phase=", _boss().get("phase"),
				" deaths=", g.get("_deaths"), " px=", int(float(g.get("_px"))),
				" dog=", String((g.get("_dog") as Dictionary).get("mode", "?")))
		if Save.chapter3_done:
			_move_dir(0)
			return true
		if int(g.get("_boss_cut")) > 0:
			_move_dir(0)
			if not watch_cutscene and float(g.get("_boss_cut_t")) > 1.0:
				g.call("_boss_skip_cutscene")
			continue
		if not bool(g.get("_alive")):
			_move_dir(0)
			continue
		var px := float(g.get("_px"))
		if px < 3520.0:
			# respawned at checkpoint / level start: walk back in
			_park_approach()
			_move_dir(1)
			continue
		var b := _boss()
		if b.is_empty() or not bool(b.get("active", false)):
			_move_dir(1)
			continue
		var state := String(b["state"])
		var bx := float(b["x"])
		if int(b["phase"]) == 2:
			saw_capture = true
		if int(b["phase"]) >= 3:
			saw_enrage = true
		var want_x := px
		var shoot_at := 0.0
		var do_shoot := false
		if state == "slam_telegraph":
			var sx := float(b["slam_x"])
			want_x = sx + (340.0 if px >= sx else -340.0)
			if float(b["t"]) < 0.3 and absf(px - sx) < 200.0:
				(g.get("_jump_btn") as Button).button_down.emit()
		elif state == "stuck":
			var weak_x := bx - float(b["face"]) * 28.0
			want_x = weak_x + signf(px - bx) * 360.0
			shoot_at = weak_x
			do_shoot = absf(px - weak_x) < 560.0
		elif int(b["phase"]) == 2 and not (g.get("_dog") as Dictionary).is_empty() \
				and String((g.get("_dog") as Dictionary).get("mode", "")) == "boss_captured":
			var dog_x := float((g.get("_dog") as Dictionary)["x"])
			want_x = dog_x - signf(dog_x - px) * 320.0
			shoot_at = dog_x
			do_shoot = absf(px - dog_x) < 460.0
		elif state == "lunge":
			# if caught ahead of the lunge, sprint past the pillar it
			# will crash into; otherwise back away. Jump if it closes in.
			var lvx := float(b["vx"])
			if (px - bx) * signf(lvx) > 0.0:
				want_x = float(b["bait_pillar"]) + signf(lvx) * 340.0
			else:
				want_x = px + (420.0 if px > bx else -420.0)
			if absf(px - bx) < 460.0 and bool(g.get("_on_floor")):
				(g.get("_jump_btn") as Button).button_down.emit()
		else:
			want_x = bx + (560.0 if px > bx else -560.0)
			# phase-3 droppers: shoot them down like a player would
			for dr in g.get("_droppers"):
				var dd := dr as Dictionary
				if bool(dd["alive"]) and absf(float(dd["x"]) - px) < 330.0:
					shoot_at = float(dd["x"])
					do_shoot = true
					if String(dd["state"]) in ["fall", "crawl"] and absf(float(dd["x"]) - px) < 150.0:
						want_x = px + (360.0 if px > float(dd["x"]) else -360.0)
					break
		want_x = clampf(want_x, 3560.0, 5300.0)
		if absf(want_x - px) > 46.0:
			_move_dir(1 if want_x > px else -1)
		else:
			_move_dir(0)
		if do_shoot and shot_cd <= 0.0 and float(g.get("_root_t")) <= 0.0:
			g.set("_face", 1.0 if shoot_at > px else -1.0)
			g.call("_strike")
			shot_cd = 0.5
	_move_dir(0)
	print("BOT_DEBUG diff=", diff, " state=", String(_boss().get("state", "?")),
		" hp=", _boss().get("hp"), " phase=", _boss().get("phase"),
		" deaths=", g.get("_deaths"), " px=", g.get("_px"))
	return Save.chapter3_done

func _ready() -> void:
	Engine.time_scale = 2.5
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.dog_unlocked = true
	Save.unlocked = 29
	Save.diamonds = {}
	Save.fate_answers = {}
	g = get_parent()
	await _wait(0.2)
	if "--ve-only" in OS.get_cmdline_user_args():
		_check("bot_very_easy_completes", await _bot_fight("very_easy", 170.0, false))
		print("TEST boss_done = ", "PASS" if _fails == 0 else "FAIL")
		get_tree().quit()
		return

	# strings both languages
	var keys := ["boss_name", "boss_intro", "hint_boss_armor", "hint_boss_bark",
		"hint_boss_weak", "hint_boss_capture", "hint_boss_enrage", "hint_boss_slam",
		"boss_down", "boss_reunion", "boss_snatch", "boss_setoff"]
	var strings_ok := true
	for k in keys:
		if Data.s(k, "ar") == k or Data.s(k, "en") == k:
			strings_ok = false
	_check("boss_strings_ar_en", strings_ok)

	# level config: boss arena, one diamond source, checkpoint before gate
	var cfg: Dictionary = Data.LEVELS[29]
	_check("boss_cfg", bool(cfg.get("boss", false)) and not cfg.has("guards"))
	_check("boss_one_diamond", cfg.has("shrine") and not cfg.has("dog_dig"))
	Save.boss_gate_done = false
	Save.chapter3_done = false
	g.call("_load_level", 29)
	await _wait(0.15)
	_park_approach()
	_check("boss_checkpoint_before_arena", float(g.get("_ckpt_x")) == 3180.0)
	_check("boss_dormant_with_cocoon", not _boss().is_empty()
		and String(_boss()["state"]) == "dormant"
		and (g.get("_cocoon") as Node2D).visible)
	_check("boss_dog_present", not (g.get("_dog") as Dictionary).is_empty())

	# fate + riddle gate at the arena mouth, once, does not end the level
	_place(3300.0)
	var gate_open := await _poll(2.0, func() -> bool: return bool(g.get("_in_gate")))
	_check("boss_gate_opens", gate_open)
	g.call("_on_gate_choice", 0)  # fate answer -> riddle
	await _wait(0.1)
	var riddle: Dictionary = Data.RIDDLES[29]
	g.call("_on_gate_choice", int(riddle["correct"]))
	await _wait(0.15)
	_check("boss_gate_pass_stays_in_level", Save.boss_gate_done
		and int(g.get("_level_idx")) == 29 and not bool(g.get("_in_gate"))
		and not bool(g.get("_frozen")))

	# enter arena: boss starts, health bar shows, arena seals
	_place(3620.0)
	var active := await _poll(3.0, func() -> bool: return bool(_boss().get("active", false)))
	_check("boss_activates", active)
	_check("boss_health_bar", float((g.get("_hud") as Node2D).get("boss_frac")) > 0.99)
	var walls_sealed := true
	for w in _boss()["walls"]:
		if not (w as Node2D).visible:
			walls_sealed = false
	_check("boss_arena_sealed", walls_sealed)

	# armor: bullets alone cannot hurt it; weak sac hidden while not stuck
	await _poll(4.0, func() -> bool: return String(_boss()["state"]) == "stalk")
	var hp0 := int(_boss()["hp"])
	_place(float(_boss()["x"]) - 420.0)
	g.set("_face", 1.0)
	g.call("_strike")
	await _wait(0.1)
	_check("boss_armor_blocks_bullets", int(_boss()["hp"]) == hp0)
	_check("boss_weak_hidden_until_stuck", not (_boss()["weak"] as Node2D).visible)

	# slam telegraph is fair: shadow shows, stepping out survives
	var b := _boss()
	b["state"] = "slam_telegraph"
	b["t"] = 0.95
	b["slam_x"] = float(g.get("_px"))
	await _wait(0.25)
	_check("boss_slam_shadow_telegraph", (b["shadow"] as Polygon2D).color.a > 0.05)
	_place(float(b["slam_x"]) - 420.0)
	var slam_done := await _poll(3.0, func() -> bool:
		return String(_boss()["state"]) in ["stalk", "bait_wait"])
	_check("boss_slam_dodged_alive", slam_done and bool(g.get("_alive")))

	# web spit roots but never kills
	b = _boss()
	b["state"] = "stalk"
	b["atk_cd"] = 99.0
	b["bait_cd"] = 99.0
	_place(float(b["x"]) - 520.0)
	g.call("_boss_spit")
	var rooted := await _poll(3.0, func() -> bool: return float(g.get("_root_t")) > 0.0)
	_check("boss_web_spit_roots", rooted and bool(g.get("_alive")))
	var unrooted := await _poll(3.0, func() -> bool: return float(g.get("_root_t")) <= 0.0)
	_check("boss_root_expires", unrooted)

	# full fight on easy with the bot, watching the whole cutscene:
	# covers bait-lure-crash, weak hits, dog capture/free, enrage, victory
	_check("bot_easy_completes", await _bot_fight("easy", 150.0, true))
	_check("victory_unlocks_level31", Save.unlocked >= 30 and Save.chapter3_done)
	_check("dog_survives_finale", not (g.get("_dog") as Dictionary).is_empty())

	# skip path: force a near-death boss, kill it, skip the cutscene
	await _load_boss("easy")
	await _poll(4.0, func() -> bool: return String(_boss()["state"]) == "stalk")
	b = _boss()
	b["hp"] = 1
	b["state"] = "stuck"
	b["t"] = 3.0
	(b["weak"] as Node2D).visible = true
	_place(float(b["x"]) - 380.0)
	g.set("_face", 1.0)
	g.call("_strike")
	var cut := await _poll(2.0, func() -> bool: return int(g.get("_boss_cut")) > 0)
	_check("victory_cutscene_starts", cut)
	_check("skip_button_shown", (g.get("_boss_skip_btn") as Button).visible)
	await _wait(0.6)
	g.call("_boss_skip_cutscene")
	await _wait(0.3)
	_check("cutscene_skip_completes", Save.chapter3_done and Save.unlocked >= 30)

	# completability on the other difficulties (bot, cutscene skipped)
	_check("bot_very_easy_completes", await _bot_fight("very_easy", 150.0, false))
	_check("bot_hard_completes", await _bot_fight("hard", 170.0, false))
	_check("bot_very_hard_completes", await _bot_fight("very_hard", 190.0, false))

	# restore shared save state for other suites
	Save.difficulty = "easy"
	Save.unlocked = 1
	Save.chapter3_done = false
	Save.ch3_banner_seen = true
	Save.boss_gate_done = false
	Save.save_game()
	print("TEST boss_done = ", "PASS" if _fails == 0 else "FAIL")
	get_tree().quit()
