extends Node
## v0.22.0: level-11 hidden cave under the spider/ghost/charger cluster,
## with enemies INSIDE (lurker + ghost + bat), completable without dog.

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

func _press(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 540)
	ev.pressed = true
	g.call("_unhandled_input", ev)

func _release(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 540)
	ev.pressed = false
	g.call("_unhandled_input", ev)

func _cave_enemies() -> Array:
	var out: Array = []
	for key in ["_lurkers", "_ghosts", "_bats"]:
		for e in g.get(key):
			if bool((e as Dictionary).get("cave", false)):
				out.append(e)
	return out

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_unlocked = false
	g = get_parent()
	await _wait(0.4)

	g.start_level(10)
	await _wait(0.4)
	var cave: Dictionary = g.get("_cave")
	_check("cave11_exists", not cave.is_empty()
		and float(cave["entrance"]) == 1280.0 and float(cave["exit"]) == 3420.0)
	_check("cave11_concealed", not bool(cave["discovered"])
		and not (cave["mouth_in"] as Node2D).visible)
	_check("cave11_no_dog", (g.get("_dog") as Dictionary).is_empty())
	var ce := _cave_enemies()
	_check("cave11_three_enemies_inside", ce.size() == 3)
	var ys_ok := true
	for e in ce:
		var d := e as Dictionary
		var ey := float(d.get("ground_y", d.get("y", 0.0)))
		if ey < 1200.0:
			ys_ok = false
	_check("cave11_enemies_underground", ys_ok)
	# cave enemies cannot hit on the surface; surface enemies cannot hit in cave
	_place(2050.0)
	_check("cave_enemy_cannot_reach_surface",
		not bool(g.call("_overlap", 2050.0, 1434.0, 46.0, 30.0, true)))

	# discovery without dog by approaching the entrance
	_place(900.0)
	var found := await _poll(3.0, func() -> bool:
		return bool((g.get("_cave") as Dictionary)["discovered"]))
	_check("cave11_discovered_without_dog", found
		and (cave["mouth_in"] as Node2D).visible
		and (cave["marker"] as Node2D).visible
		and (cave["marker"] as Node2D).z_index >= 40)

	# walk in
	_place(1120.0)
	_press(0, 1500.0)
	var entered := await _poll(2.5, func() -> bool: return bool(g.get("_in_cave")))
	_release(0, 1500.0)
	_check("cave11_enter", entered and absf(float(g.get("_feet")) - 1460.0) < 2.0)
	_check("cave11_lantern", (g.get("_cave_dark") as CanvasItem).visible
		and (g.get("_cave_glow") as Sprite2D).visible)
	_check("surface_enemy_cannot_reach_cave",
		not bool(g.call("_overlap", float(g.get("_px")), 900.0, 60.0, 80.0)))
	_check("cave_enemy_can_hit_inside",
		bool(g.call("_overlap", float(g.get("_px")), 1434.0, 46.0, 30.0, true)))

	# shoot the cave lurker from inside
	_place(1830.0, 1460.0)
	g.set("_face", 1)
	Save.has_weapon = true
	g.call("_strike")
	await _wait(0.2)
	var lurker_dead := false
	for e in _cave_enemies():
		var d := e as Dictionary
		if d.has("ground_y") and not bool(d["alive"]):
			lurker_dead = true
	_check("cave11_lurker_shootable", lurker_dead)

	# traverse under water/cluster and exit behind charger, before the pit
	for e in _cave_enemies():
		(e as Dictionary)["alive"] = false
	_place(1500.0, 1460.0)
	g.set("_support", "cave")
	await _wait(1.1)
	_press(0, 1500.0)
	var exited := await _poll(9.0, func() -> bool:
		return not bool(g.get("_in_cave")) and float(g.get("_px")) > 3420.0)
	_release(0, 1500.0)
	_check("cave11_exit_behind_cluster", exited and bool(g.get("_alive"))
		and absf(float(g.get("_feet")) - 980.0) < 2.0)

	# diamond source still exactly one (shrine) — no cave diamond added
	var cfg: Dictionary = Data.LEVELS[10]
	_check("cave11_one_diamond_source", cfg.has("shrine")
		and not cfg.has("dog_dig") and not cfg.has("dog_fetch"))

	# v0.22.0 hearts: death with hearts continues at death spot, no restart
	Save.hearts = 3
	g.start_level(10)
	await _wait(0.4)
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats", "_chargers"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
	_place(4300.0)
	await _wait(0.3)
	g.call("_die")
	var cont := await _poll(2.0, func() -> bool: return bool(g.get("_alive")))
	_check("heart_death_continues_in_place", cont
		and absf(float(g.get("_px")) - 4300.0) < 80.0
		and Save.hearts == 2 and int(g.get("_deaths")) == 0)
	_check("heart_continue_invuln", float(g.get("_invuln_t")) > 0.0)
	# pit death: respawn at last safe edge, not level start
	g.set("_invuln_t", 0.0)
	_place(3550.0)
	await _wait(0.3)
	_place(3650.0, 1150.0)
	g.set("_on_floor", false)
	g.call("_die", true)
	var pit_cont := await _poll(2.0, func() -> bool: return bool(g.get("_alive")))
	_check("heart_pit_respawn_at_edge", pit_cont
		and float(g.get("_px")) > 3400.0 and float(g.get("_px")) < 3620.0
		and Save.hearts == 1)
	# hearts exhausted: old rule (death counts, checkpoint/start respawn)
	Save.hearts = 0
	g.set("_deaths", 0)
	g.set("_invuln_t", 0.0)
	_place(4300.0)
	await _wait(0.2)
	g.call("_die")
	var old_rule := await _poll(2.5, func() -> bool: return bool(g.get("_alive")))
	_check("no_hearts_old_rule", old_rule and int(g.get("_deaths")) == 1
		and float(g.get("_px")) < 3000.0)

	# v0.22.0 butterflies level 15: lever frees, power invincible vs spitter
	Save.hearts = 3
	g.start_level(13)
	await _wait(0.4)
	var bf: Dictionary = g.get("_bfly")
	_check("bfly_cage_lever_exist", not bf.is_empty()
		and float(bf["lever_x"]) == 1920.0 and not bool(bf["freed"])
		and (bf["nodes"] as Array).size() == 5)
	_place(1920.0)
	await _wait(0.2)
	g.call("_strike")
	await _wait(0.2)
	_check("bfly_freed_power_on", bool(bf["freed"])
		and float(g.get("_power_t")) > 19.0)
	# walk through spitter zone invincible: direct die call blocked, hearts intact
	_place(2250.0)
	g.call("_die")
	await _wait(0.3)
	_check("bfly_invincible_vs_spitter", bool(g.get("_alive")) and Save.hearts == 3)
	_check("bfly_hud_timer", float((g.get("_hud") as Node).get("power_frac")) > 0.9)
	# power expiry restores vulnerability
	g.set("_power_t", 0.05)
	await _wait(0.3)
	_check("bfly_power_expires", float(g.get("_power_t")) <= 0.0
		and float((g.get("_hud") as Node).get("power_frac")) < 0.0)

	# v0.22.0 dog guidance: hints, cage sign, HUD progress
	Save.dog_unlocked = false
	Save.dog_pieces = {"11": true}
	g.start_level(12)
	await _wait(0.4)
	_check("dog_guide_hint_level13", String((g.get("_hud") as Node).get("hint_text")).contains("12"))
	var cage: Dictionary = g.get("_dog_cage")
	_check("dog_cage_sign_exists", not cage.is_empty() and cage.has("sign"))
	_check("dog_hud_progress", int((g.get("_hud") as Node).get("dog_pieces")) == 1)
	_check("dog_guide_text_count", String(g.call("_dog_guide_text")).contains("1/3"))
	Save.dog_pieces = {}
	Save.dog_unlocked = false

	print("TEST v0220_suite_done = PASS")
	get_tree().quit()
