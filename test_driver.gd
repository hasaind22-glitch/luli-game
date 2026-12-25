extends Node
## Throwaway functional test driver for Luli v0.6 (deleted after the run).

var g: Node

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")

func _press(idx: int, x: float, y := 500.0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, y)
	ev.pressed = true
	g._unhandled_input(ev)

func _drag(idx: int, x: float, y := 500.0) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = Vector2(x, y)
	g._unhandled_input(ev)

func _release(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 500)
	ev.pressed = false
	g._unhandled_input(ev)

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _push(x: float, y: float, pressed: bool, idx := 9) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	# headless window is tiny: push in screen coords (final_transform maps them back to design space)
	ev.position = get_viewport().get_final_transform() * Vector2(x, y)
	ev.pressed = pressed
	get_viewport().push_input(ev)

func _push_mouse(x: float, y: float, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.device = -1  # emulated from touch, exactly as Android delivers it
	ev.position = get_viewport().get_final_transform() * Vector2(x, y)
	ev.pressed = pressed
	get_viewport().push_input(ev)

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	g = get_parent()
	await _wait(0.4)
	g.start_level(0)
	await _wait(0.4)
	# --- v0.14.5: left half = left, right half = right, immediate move;
	# jump is a dedicated button bottom-LEFT mirroring attack ---
	_press(1, 1512.0, 700.0)
	_check("immediate_move_no_delay", g._touch_dir() == 1)
	await _wait(0.25)
	_check("dir_right", g._touch_dir() == 1)
	_release(1, 1512.0)
	_press(1, 700.0, 700.0)
	await _wait(0.25)
	_check("dir_left", g._touch_dir() == -1)
	_release(1, 700.0)
	# --- direction zones through the REAL input pipeline ---
	_push(1512.0, 700.0, true)
	await _wait(0.25)
	_check("zone_right", g._touch_dir() == 1)
	_push(1512.0, 700.0, false)
	_push(700.0, 700.0, true)
	await _wait(0.25)
	_check("zone_left", g._touch_dir() == -1)
	_push(700.0, 700.0, false)
	_check("puzzle_dim_ignores", (g.get("_puzzle_dim") as ColorRect).mouse_filter == Control.MOUSE_FILTER_IGNORE)
	# --- drag activates movement immediately and crossing centre flips it ---
	_press(9, 700.0, 700.0)
	_drag(9, 1200.0, 700.0)
	_check("drag_activates_and_crosses", g._touch_dir() == 1)
	_release(9, 1200.0)
	# --- jump/attack/pause button areas never move the hero ---
	_press(10, 124.0, 956.0)
	await _wait(0.25)
	_check("jump_zone_excluded", g._touch_dir() == 0 and float(g.get("_jump_buf")) == 0.0)
	_release(10, 124.0)
	var jbtn := g.get("_jump_btn") as Button
	var abtn := g.get("_atk_btn") as Button
	# bottom-left, physically left (LTR-pinned), mirroring attack's size/margins
	_check("jump_btn_bottom_left_mirrors_attack", jbtn != null and abtn != null \
		and jbtn.anchor_left == 0.0 and jbtn.anchor_right == 0.0 \
		and jbtn.anchor_top == 1.0 and jbtn.anchor_bottom == 1.0 \
		and jbtn.offset_left == 40.0 and jbtn.offset_right == 208.0 \
		and jbtn.offset_top == -208.0 and jbtn.offset_bottom == -40.0 \
		and (jbtn.offset_right - jbtn.offset_left) == (abtn.offset_right - abtn.offset_left) \
		and (jbtn.offset_bottom - jbtn.offset_top) == (abtn.offset_bottom - abtn.offset_top) \
		and jbtn.offset_left == -abtn.offset_right \
		and jbtn.offset_top == abtn.offset_top and jbtn.offset_bottom == abtn.offset_bottom \
		and jbtn.text == Data.s("jump", "ar") \
		and jbtn.layout_direction == Control.LAYOUT_DIRECTION_LTR)
	# --- dragging a movement finger onto the jump button cancels it ---
	_press(11, 700.0, 700.0)
	_check("drag_onto_jump_pre_move", g._touch_dir() == -1)
	_drag(11, 124.0, 956.0)
	_check("drag_onto_jump_cancels_move", g._touch_dir() == 0)
	_release(11, 124.0)
	# --- attack/pause button areas never move or jump ---
	_press(10, 1800.0, 950.0)
	await _wait(0.25)
	_check("attack_zone_excluded", g._touch_dir() == 0 and float(g.get("_jump_buf")) == 0.0)
	_release(10, 1800.0)
	_press(10, 90.0, 50.0)
	_release(10, 90.0)
	_check("pause_zone_excluded", g._touch_dir() == 0 and float(g.get("_jump_buf")) == 0.0)
	# --- v0.14.4: taps on movement sides no longer jump ---
	_press(2, 300.0)
	_release(2, 300.0)
	_press(2, 1400.0)
	_release(2, 1400.0)
	await _wait(0.25)
	_check("tap_no_jump", float(g.get("_jump_buf")) == 0.0 and bool(g.get("_on_floor")))
	# --- jump button jumps ---
	(g.get("_jump_btn") as Button).button_down.emit()
	await _wait(0.25)
	_check("jump_btn_jumps", float(g.get("_vy")) < 0.0 or not bool(g.get("_on_floor")))
	await _wait(1.0)
	# --- holding a direction never jumps (the v0.5 bug) ---
	_press(3, 1512.0, 950.0)
	await _wait(0.5)
	var mid_feet := float(g.get("_feet"))
	await _wait(0.5)
	_check("hold_no_jump", mid_feet == 980.0 and float(g.get("_feet")) == 980.0)
	# --- running jump: jump button while holding right (multi-touch) ---
	(g.get("_jump_btn") as Button).button_down.emit()
	await _wait(0.15)
	_check("running_jump_multitouch", (float(g.get("_vy")) < 0.0 or not bool(g.get("_on_floor"))) and g._touch_dir() == 1)
	_release(3, 1512.0)
	await _wait(1.0)
	# --- running jump the other way: hold left + jump button (multi-touch) ---
	_press(3, 700.0, 700.0)
	await _wait(0.3)
	(g.get("_jump_btn") as Button).button_down.emit()
	await _wait(0.15)
	_check("running_jump_left_multitouch", (float(g.get("_vy")) < 0.0 or not bool(g.get("_on_floor"))) and g._touch_dir() == -1)
	_release(3, 700.0)
	await _wait(1.0)
	# --- camera dead zone: hero moves, camera stays ---
	g.set("_px", 2000.0)
	(g.get("_cam") as Camera2D).position.x = 2000.0
	_press(4, 1512.0, 700.0)
	await _wait(0.65)
	var cam1 := (g.get("_cam") as Camera2D).position.x
	_check("cam_deadzone", absf(cam1 - 2000.0) < 2.0 and float(g.get("_px")) > 2080.0)
	await _wait(1.2)
	var cam2 := (g.get("_cam") as Camera2D).position.x
	_check("cam_follows_lagging", cam2 > 2005.0 and cam2 < float(g.get("_px")) - 90.0)
	_release(4, 1512.0)
	# --- ladder climb (L1 shrine platform) ---
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats", "_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
	g.set("_px", 4935.0)
	g.set("_feet", 980.0)
	g.set("_on_floor", true)
	g.set("_alive", true)
	g.set("_frozen", false)
	g.set("_vy", 0.0)
	g.set("_vx", 0.0)
	g.set("_grab_cd", 0.0)
	g.set("_support", "ground")
	(g.get("_jump_btn") as Button).button_down.emit()
	await _wait(0.25)
	_check("ladder_grab", not (g.get("_climb") as Dictionary).is_empty())
	_press(6, 1512.0, 700.0)
	await _wait(0.85)
	_check("climb_up", float(g.get("_feet")) < 880.0)
	# v0.14.7: climb is faster now — release as soon as he tops out, or the
	# held right touch runs him into the end gate before the puzzle segment
	var _ct := 0.0
	while not (g.get("_climb") as Dictionary).is_empty() and _ct < 0.55:
		await _wait(0.05)
		_ct += 0.05
	_release(6, 1512.0)
	_check("climb_top_exit", (g.get("_climb") as Dictionary).is_empty() and absf(float(g.get("_feet")) - 800.0) < 3.0)
	# --- shrine puzzle (sequence) + diamond ---
	g.set("_px", 5050.0)
	g.set("_feet", 800.0)
	g._strike()
	await _wait(0.2)
	_check("puzzle_opens", bool(g.get("_puzzle_open")))
	var pz: Node = g.get("_puzzle")
	var t := 0.0
	while String(pz.get("_state")) != "input" and t < 7.0:
		await _wait(0.3)
		t += 0.3
	_check("puzzle_shows_seq", String(pz.get("_state")) == "input")
	var seq: Array = pz.get("_seq")
	var xs := [660.0, 860.0, 1060.0, 1260.0]
	var first := true
	for s in seq:
		_push(xs[int(s)], 560.0, true, 11)
		if first:
			# v0.7: Android delivers the same tap again as an emulated mouse
			# event (device -1) — it must NOT count as a second stone
			_push_mouse(xs[int(s)], 560.0, true)
			_push_mouse(xs[int(s)], 560.0, false)
		await _wait(0.1)
		_push(xs[int(s)], 560.0, false, 11)
		await _wait(0.1)
		if first:
			first = false
			_check("puzzle_no_double_fire", int(pz.get("_prog")) == 1 and String(pz.get("_state")) == "input")
	await _wait(1.4)
	_check("diamond_earned", Save.diamonds.has("0") and not bool(g.get("_puzzle_open")))
	# --- walker FSM ---
	g.start_level(0)
	await _wait(0.3)
	g.set("_px", 4990.0)
	g.set("_feet", 980.0)
	await _wait(0.9)
	var wk: Array = g.get("_walkers")
	_check("walker_alerts", wk.size() == 1 and String((wk[0] as Dictionary)["state"]) in ["alert", "chase"])
	g.set("_px", 600.0)
	await _wait(2.2)
	_check("walker_gives_up", String((wk[0] as Dictionary)["state"]) in ["return", "patrol"])
	# --- hanging spider ambush conversion ---
	g.set("_px", 2600.0)
	g.set("_feet", 980.0)
	await _wait(1.9)
	g.set("_px", 600.0)
	await _wait(0.7)
	_check("spider_converts", (g.get("_walkers") as Array).size() >= 2)
	# --- lives: with ZERO hearts, 3 deaths restart the level (v0.21.0:
	# hearts are spent first; this checks the exhausted-inventory rule) ---
	g.start_level(0)
	await _wait(0.3)
	Save.hearts = 0
	Save.save_game()
	for k in 2:
		g._die()
		await _wait(1.2)
	_check("deaths_counted", int(g.get("_deaths")) == 2)
	g._die()
	await _wait(1.2)
	_check("third_death_restarts", int(g.get("_deaths")) == 0 and absf(float(g.get("_px")) - 260.0) < 1.0)
	# --- gate flow still works at the new end ---
	Save.fate_answers = {}
	g.set("_fate_done", {})
	g.set("_px", 5190.0)
	await _wait(0.3)
	_check("gate_opens", bool(g.get("_in_gate")))
	g._on_gate_choice(0)
	g._on_gate_choice(0)
	await _wait(2.0)
	_check("gate_to_level2", int(g.get("_level_idx")) == 1)
	# --- rope over the pit (L3) ---
	g.start_level(2)
	await _wait(0.3)
	g.set("_px", 5555.0)
	g.set("_feet", 720.0)
	g.set("_vy", 0.0)
	g.set("_on_floor", false)
	await _wait(0.3)
	_check("rope_autograb", not (g.get("_climb") as Dictionary).is_empty())
	_press(7, 700.0, 700.0)
	await _wait(0.6)
	_check("rope_climb_down", float(g.get("_feet")) > 780.0)
	_release(7, 1332.0)
	(g.get("_jump_btn") as Button).button_down.emit()
	await _wait(0.2)
	_check("rope_jump_off", (g.get("_climb") as Dictionary).is_empty() and float(g.get("_vy")) < 0.0)
	# --- v0.7: new enemy spawns ---
	g.start_level(1)
	await _wait(0.3)
	_check("bat_spawned", (g.get("_bats") as Array).size() == 1)
	g.start_level(2)
	await _wait(0.3)
	_check("lurker_spawned", (g.get("_lurkers") as Array).size() == 1)
	# --- v0.7.2: weapon from the start — the button shoots from level 1 ---
	_check("atk_btn_shoot_label_start", (g.get("_atk_btn") as Button).text == Data.s("attack", "ar"))
	g.start_level(0)
	await _wait(0.3)
	g.set("_px", 600.0)
	g.set("_feet", 980.0)
	g.set("_attack_q", true)
	await _wait(0.12)
	_check("shoot_works_level1", bool(g.get("_attacking")))
	await _wait(0.4)
	# --- the level-4 shrine puzzle still opens and grants its diamond ---
	g.start_level(3)
	await _wait(0.3)
	g.set("_px", 5600.0)
	g.set("_feet", 520.0)
	g.set("_on_floor", true)
	g._strike()
	await _wait(0.2)
	_check("l4_puzzle_opens", bool(g.get("_puzzle_open")))
	var pz4: Node = g.get("_puzzle")
	var t4 := 0.0
	while String(pz4.get("_state")) != "input" and t4 < 7.0:
		await _wait(0.3)
		t4 += 0.3
	var seq4: Array = pz4.get("_seq")
	for s in seq4:
		_push(xs[int(s)], 560.0, true, 12)
		await _wait(0.1)
		_push(xs[int(s)], 560.0, false, 12)
		await _wait(0.1)
	await _wait(1.4)
	_check("l4_diamond_earned", Save.diamonds.has("3"))
	# --- v0.7.2: even a save file storing has_weapon=false loads as armed ---
	Save.has_weapon = false
	Save.save_game()
	Save.load_game()
	_check("weapon_always_armed", Save.has_weapon)
	# --- save persistence of diamonds ---
	Save.save_game()
	Save.diamonds = {}
	Save.load_game()
	_check("diamond_persists", Save.diamonds.has("0"))
	# --- v0.7.8: fog is a light mist, never black ---
	g.start_level(7)
	await _wait(0.3)
	var froot: Node2D = g.get("_fog_root")
	var fbanks: Array = g.get("_fog_banks")
	_check("fog_visible_l8", froot.visible and fbanks.size() > 20 and froot.get_parent() == g)
	var fimg := (g.get("_fog_night_tex") as ImageTexture).get_image()
	var fedge_a := maxf(maxf(fimg.get_pixel(0, 128).a, fimg.get_pixel(511, 128).a),
		maxf(fimg.get_pixel(256, 0).a, fimg.get_pixel(256, 255).a))
	var fcentre := fimg.get_pixel(256, 128)
	_check("fog_is_mist", fedge_a < 0.01 and fcentre.r > 0.4 and fcentre.g > 0.4 and fcentre.a < 0.65)
	# --- v0.7.7: wrong riddle answer reveals the answer, never restarts ---
	g.start_level(0)
	await _wait(0.3)
	g.set("_fate_done", {0: true})
	g.call("_open_gate")
	await _wait(0.2)
	_check("gate_riddle_shows", String(g.get("_gate_mode")) == "riddle")
	var r0: Dictionary = Data.RIDDLES[0]
	var wrong := (int(r0["correct"]) + 1) % 3
	g._on_gate_choice(wrong)
	await _wait(0.2)
	_check("wrong_reveals", String(g.get("_gate_mode")) == "reveal" and int(g.get("_level_idx")) == 0 and bool(g.get("_in_gate")))
	g._on_gate_choice(0)
	await _wait(2.0)
	_check("reveal_continues_next", int(g.get("_level_idx")) == 1)
	# --- v0.7.6: floating indicator at the finger, hidden otherwise ---
	g.start_level(0)
	await _wait(0.3)
	g.set("_px", 2000.0)
	g.set("_feet", 980.0)
	var hud: Node = g.get("_hud")
	_check("ind_hidden_start", hud.get("ind_r") == null and float(hud.get("_a_r")) < 0.05)
	_press(7, 1600.0, 800.0)
	await _wait(0.4)
	var ip: Variant = hud.get("ind_r")
	_check("ind_right_at_finger", ip is Vector2 and (ip as Vector2).distance_to(Vector2(1600, 800)) < 2.0 and float(hud.get("_a_r")) > 0.5)
	_release(7, 1600.0)
	await _wait(0.4)
	_check("ind_fades_out", hud.get("ind_r") == null and float(hud.get("_a_r")) < 0.05)
	_press(8, 700.0, 700.0)
	await _wait(0.4)
	var il: Variant = hud.get("ind_l")
	_check("ind_left_at_finger", il is Vector2 and (il as Vector2).distance_to(Vector2(700, 700)) < 2.0 and float(hud.get("_a_l")) > 0.5)
	_release(8, 1000.0)
	# --- v0.13.0: professional CC0 sounds wired (phase 2) ---
	var sfx: Dictionary = g.get("_sfx")
	var pro_ok := true
	for key in ["shot", "hit", "spider_alert", "spider_die", "ghost_wail", "ghost_lunge",
			"ghost_die", "walker_alert", "walker_hit", "walker_die", "brute_die",
			"walker_step", "lurker_alert", "lurker_lunge", "lurker_die",
			"bat_swoop", "bat_die", "oar"]:
		var pl := sfx.get(key) as AudioStreamPlayer
		if pl == null or pl.stream == null:
			pro_ok = false
	_check("pro_sounds_wired", pro_ok)
	var pro_files_ok := true
	for f in ["pro_shot", "pro_oar_splash", "pro_boat_creak", "pro_thread_creak"]:
		if not ResourceLoader.exists("res://audio/" + f + ".ogg"):
			pro_files_ok = false
	_check("pro_sound_files_exist", pro_files_ok)
	# --- v0.13.0: parallax covers the screen at the level end (the old
	# offset sign scrolled the background faster than the world and the
	# tiles ran out mid-level, leaving bare sky patches) ---
	g.start_level(18)
	await _wait(0.3)
	g.set("_px", 5200.0)
	g.set("_feet", 980.0)
	await _wait(1.2)
	var camx := (g.get("_cam") as Camera2D).position.x
	var cover_ok := true
	for l in g.get("_layers"):
		if bool((l as Dictionary).get("mtn_only", false)):
			continue  # v0.18.1: photo layers hidden outside chapter 3
		var node := (l as Dictionary)["node"] as Node2D
		var left := 1e9
		var right := -1e9
		for c in node.get_children():
			if c is Sprite2D and (c as Sprite2D).texture != null and (c as Sprite2D).texture.get_width() < 250:
				var sp := c as Sprite2D
				var half := float(sp.texture.get_width()) * sp.scale.x / 2.0
				left = minf(left, sp.position.x - half)
				right = maxf(right, sp.position.x + half)
		if node.position.x + left - (camx - 960.0) > 0.0 or node.position.x + right - (camx - 960.0) < 1920.0:
			cover_ok = false
	_check("parallax_covers_screen_end", cover_ok)
	# --- v0.13.0: fog bank texture alpha is 0 at EVERY border pixel ---
	var fog_edge_ok := true
	for tex_key in ["_fog_night_tex", "_fog_day_tex"]:
		var img := (g.get(tex_key) as ImageTexture).get_image()
		for y in range(0, 256, 8):
			if img.get_pixel(0, y).a > 0.01 or img.get_pixel(511, y).a > 0.01:
				fog_edge_ok = false
		for x in range(0, 512, 8):
			if img.get_pixel(x, 0).a > 0.01 or img.get_pixel(x, 255).a > 0.01:
				fog_edge_ok = false
	_check("fog_edges_zero_alpha", fog_edge_ok)
	print("ALL TESTS DONE")
	get_tree().quit()
