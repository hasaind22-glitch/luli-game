extends Node
## v0.22.1 regression: (1) butterflies discoverable + freeable from the
## branch/platform above the lever (Muhammad's screenshot position), not
## only from the ground; (2) boat duplicate — death while aboard with a
## heart must respawn ashore as ONE standing hero (row/oar hidden), and
## dismount/jump/drown all restore the same invariant.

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
	g.set("_vx", 0.0)
	g.set("_support", "ground")
	g.set("_alive", true)

func _park_all() -> void:
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats", "_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
			if (e as Dictionary).get("spr") != null:
				((e as Dictionary)["spr"] as Node2D).visible = false

func _invariant_ok() -> bool:
	var aboard := bool(g.get("_aboard"))
	var drowning := bool(g.get("_drowning"))
	var hero_v := (g.get("_hero") as Node2D).visible
	var row_v := g.get("_row_spr") != null and (g.get("_row_spr") as Node2D).visible
	var oar_v := g.get("_oar_spr") != null and (g.get("_oar_spr") as Node2D).visible
	if drowning:
		return not hero_v and not row_v and not oar_v
	if aboard:
		return row_v and oar_v and not hero_v
	return hero_v and not row_v and not oar_v

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_unlocked = true
	Save.hearts = 3
	g = get_parent()
	await _wait(0.4)

	# ---- butterflies: level idx 13 (Still Waters), lever/cage x=1920 ----
	g.start_level(13)
	await _wait(0.4)
	_park_all()
	var bf: Dictionary = g.get("_bfly")
	_check("bfly_exists", not bf.is_empty() and float(bf["lever_x"]) == 1920.0)
	var cage := bf["cage"] as Node2D
	_check("bfly_cage_above_canopy_fog", cage.z_index >= 40)
	var nodes: Array = bf["nodes"]
	var spr_ok := nodes.size() == 5
	for n in nodes:
		var s := n as AnimatedSprite2D
		if not s.visible or s.z_index < 40 or s.scale.x < 0.44:
			spr_ok = false
		# every animation frame must be a real texture (fly0..fly7)
		for fi in s.sprite_frames.get_frame_count("fly"):
			if s.sprite_frames.get_frame_texture("fly", fi) == null:
				spr_ok = false
	_check("bfly_visible_big_all_frames_real", spr_ok)
	_check("bfly_prompt_visible_until_freed",
		bf.get("prompt") != null and (bf["prompt"] as Node2D).visible)
	# Muhammad's position: ON the spitter-tree branch (feet 640) at cage x
	_place(1920.0, 640.0)
	g.set("_support", "platform")
	await _wait(0.25)
	g.call("_strike")
	await _wait(0.25)
	_check("bfly_freed_from_branch_above_lever", bool(bf["freed"])
		and float(g.get("_power_t")) > 19.0
		and not (bf["prompt"] as Node2D).visible)
	_check("bfly_power_hud_timer", float((g.get("_hud") as Node).get("power_frac")) > 0.9)
	# ground path still works on a fresh attempt
	g.start_level(13)
	await _wait(0.4)
	_park_all()
	bf = g.get("_bfly")
	_place(1800.0, 980.0)
	await _wait(0.2)
	g.call("_strike")
	await _wait(0.2)
	_check("bfly_freed_from_ground_near_lever", bool(bf["freed"]))
	# far away attack must NOT free them
	g.start_level(13)
	await _wait(0.4)
	_park_all()
	bf = g.get("_bfly")
	_place(1200.0, 980.0)
	await _wait(0.2)
	g.call("_strike")
	await _wait(0.2)
	_check("bfly_not_freed_from_far", not bool(bf["freed"]))

	# ---- boat duplicate: death while aboard (heart continue) ----
	Save.hearts = 3
	g.start_level(10)  # Swamp Bank, boat_x 1900, water 1800..2900
	await _wait(0.4)
	_park_all()
	# record a safe bank spot, then board
	_place(1740.0, 980.0)
	await _wait(0.3)
	var ev := InputEventScreenTouch.new()
	ev.index = 1
	ev.position = Vector2(1500, 500)
	ev.pressed = true
	g.call("_unhandled_input", ev)
	var boarded := await _poll(3.0, func() -> bool: return bool(g.get("_aboard")))
	_check("boat_boarded_single_seated_hero", boarded and _invariant_ok())
	await _wait(1.0)
	# fatal hit while aboard, hearts available
	g.set("_invuln_t", 0.0)
	g.set("_power_t", 0.0)
	g.call("_die", true)
	var respawned := await _poll(3.0, func() -> bool: return bool(g.get("_alive")))
	await _wait(0.3)
	_check("boat_death_heart_respawn_ashore_single_hero", respawned
		and not bool(g.get("_aboard")) and _invariant_ok()
		and Save.hearts == 2)
	_check("boat_death_respawn_not_teleported_to_boat",
		absf(float(g.get("_px")) - float((g.get("_boat") as Dictionary)["x"])) > 60.0
		or not bool(g.get("_aboard")))
	var ev2 := InputEventScreenTouch.new()
	ev2.index = 1
	ev2.position = Vector2(1500, 500)
	ev2.pressed = false
	g.call("_unhandled_input", ev2)

	# re-board, then jump off: invariant restored (boat drifted right
	# while rowing before the death — dock it again for this leg)
	(g.get("_boat") as Dictionary)["x"] = 1900.0
	g.set("_boat_vx", 0.0)
	_place(1740.0, 980.0)
	await _wait(0.2)
	var ev3 := InputEventScreenTouch.new()
	ev3.index = 2
	ev3.position = Vector2(1500, 500)
	ev3.pressed = true
	g.call("_unhandled_input", ev3)
	var boarded2 := await _poll(3.0, func() -> bool: return bool(g.get("_aboard")))
	var ev4 := InputEventScreenTouch.new()
	ev4.index = 2
	ev4.position = Vector2(1500, 500)
	ev4.pressed = false
	g.call("_unhandled_input", ev4)
	_check("boat_reboarded_single_seated_hero", boarded2 and _invariant_ok())
	(g.get("_jump_btn") as Button).button_down.emit()
	var jumped := await _poll(1.5, func() -> bool: return not bool(g.get("_aboard")))
	await _wait(0.2)
	_check("boat_jump_off_restores_standing_hero", jumped and _invariant_ok())

	# drowning path: hero+row hidden while drowning, single hero after
	g.start_level(10)
	await _wait(0.4)
	_park_all()
	Save.hearts = 3
	_place(2400.0, 995.0)
	g.set("_on_floor", false)
	g.set("_support", "")
	var drowning := await _poll(2.0, func() -> bool: return bool(g.get("_drowning")))
	_check("drown_invariant_no_duplicate", drowning and _invariant_ok()
		and (g.get("_drown_spr") as Node2D).visible)
	var back := await _poll(4.0, func() -> bool: return bool(g.get("_alive")) and not bool(g.get("_drowning")))
	await _wait(0.3)
	_check("drown_respawn_single_hero", back and not bool(g.get("_aboard")) and _invariant_ok())

	print("TEST v0221_suite_done = PASS")
	get_tree().quit()
