extends Node
## v0.21.0 tests: hearts-as-lives inventory (collect/cap/consume/zero/
## persistence/boss) + sourced giant spider (clips per state, sounds).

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

func _ready() -> void:
	Engine.time_scale = 2.0
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.dog_unlocked = true
	g = get_parent()
	await _wait(0.2)

	# strings
	var strings_ok := true
	for k in ["heart_get", "heart_full", "heart_lost", "hint_hearts"]:
		if Data.s(k, "ar") == k or Data.s(k, "en") == k:
			strings_ok = false
	_check("hearts_strings_ar_en", strings_ok)

	# inventory: start/cap/consume/persistence
	Save.hearts = Save.HEARTS_START
	_check("hearts_start_3", Save.hearts == 3 and Save.HEARTS_MAX == 9)
	_check("hearts_add", Save.add_heart() and Save.hearts == 4)
	Save.hearts = 9
	_check("hearts_cap_9", not Save.add_heart() and Save.hearts == 9)
	Save.hearts = 7
	Save.save_game()
	Save.hearts = 0
	Save.load_game()
	_check("hearts_persist_save_load", Save.hearts == 7)
	_check("hearts_consume", Save.consume_heart() and Save.hearts == 6)
	Save.hearts = 0
	_check("hearts_consume_empty_false", not Save.consume_heart() and Save.hearts == 0)

	# dig collect: heart mound adds to inventory (level 11 = idx 10)
	Save.hearts = 4
	g.call("_load_level", 10)
	await _wait(0.2)
	_check("hud_hearts_sync", int((g.get("_hud") as Node2D).get("hearts")) == 4)
	var spot: Dictionary = {}
	for d in g.get("_digs"):
		if String((d as Dictionary)["kind"]) == "heart":
			spot = d
	_check("heart_mound_exists", not spot.is_empty())
	var dog: Dictionary = g.get("_dog")
	_check("dog_present_for_dig", not dog.is_empty())
	if not spot.is_empty() and not dog.is_empty():
		dog["x"] = float(spot["x"])
		dog["mode"] = "dig_work"
		dog["t"] = 0.01
		dog["dig_spot"] = spot
		_place(float(spot["x"]) + 120.0)
		var got := await _poll(3.0, func() -> bool: return Save.hearts == 5)
		_check("dig_heart_collects_to_inventory", got)
		_check("hud_hearts_after_collect", int((g.get("_hud") as Node2D).get("hearts")) == 5)

	# v0.22.0: fatal hit spends a heart, CONTINUES in place, deaths untouched
	Save.hearts = 5
	g.call("_load_level", 0)
	await _wait(0.2)
	g.set("_ckpt_on", true)
	_place(float(g.get("_ckpt_x")) + 500.0)
	await _wait(0.35)
	g.call("_die")
	_check("die_spends_heart_not_death", Save.hearts == 4 and int(g.get("_deaths")) == 0)
	var death_x := float(g.get("_ckpt_x")) + 500.0
	var back := await _poll(3.0, func() -> bool:
		return bool(g.get("_alive")) and absf(float(g.get("_px")) - death_x) < 80.0)
	_check("heart_continues_in_place", back)

	# hearts persist across levels
	g.call("_load_level", 1)
	await _wait(0.2)
	_check("hearts_persist_across_levels", Save.hearts == 4)

	# zero hearts: old rule — deaths count, 3rd restarts + refills to 3
	Save.hearts = 0
	g.call("_load_level", 0)  # fresh attempt refills dry inventory
	await _wait(0.2)
	_check("dry_inventory_refills_fresh_attempt", Save.hearts == 3)
	Save.hearts = 0
	Save.save_game()
	for i in 3:
		g.set("_alive", true)
		g.call("_die")
		await _poll(3.0, func() -> bool: return bool(g.get("_alive")))
	_check("zero_hearts_three_deaths_restart_refill",
		int(g.get("_deaths")) == 0 and Save.hearts == 3)

	# boss fight uses same system + sourced spider clips/sounds
	Save.hearts = 6
	Save.boss_gate_done = true
	Save.chapter3_done = false
	Save.unlocked = 29
	g.call("_load_level", 29)
	await _wait(0.2)
	var b: Dictionary = g.get("_boss")
	var spr := b["spr"] as AnimatedSprite2D
	var anims := spr.sprite_frames.get_animation_names()
	_check("boss_sourced_clips", "walk" in anims and "idle" in anims
		and "attack" in anims and "jump" in anims and "death" in anims)
	_check("boss_clip_frame_counts",
		spr.sprite_frames.get_frame_count("walk") == 12
		and spr.sprite_frames.get_frame_count("attack") == 10
		and spr.sprite_frames.get_frame_count("death") == 12)
	b["state"] = "lunge"
	b["vx"] = 790.0
	g.call("_boss_visual", 0.016)
	_check("boss_lunge_uses_jump_clip", String(b["anim"]) == "jump")
	b["state"] = "stuck"
	b["vx"] = 0.0
	g.call("_boss_visual", 0.016)
	_check("boss_stuck_uses_idle_clip", String(b["anim"]) == "idle")
	b["state"] = "enrage_roar"
	g.call("_boss_visual", 0.016)
	_check("boss_enrage_uses_attack_clip", String(b["anim"]) == "attack")
	b["state"] = "stalk"
	b["vx"] = 110.0
	g.call("_boss_visual", 0.016)
	_check("boss_stalk_uses_walk_clip", String(b["anim"]) == "walk")
	var sfx: Dictionary = g.get("_sfx")
	_check("boss_sourced_sounds_loaded",
		sfx.has("boss_scuttle") and sfx.has("boss_hiss")
		and sfx.has("boss_screech") and sfx.has("boss_creep")
		and (sfx["boss_scuttle"] as AudioStreamPlayer).stream != null)
	# v0.22.0: dying to the boss spends a heart and continues in the arena
	g.set("_ckpt_on", true)
	_place(4200.0)
	await _wait(0.35)
	g.call("_die")
	_check("boss_death_spends_heart", Save.hearts == 5 and int(g.get("_deaths")) == 0)
	var boss_back := await _poll(3.0, func() -> bool:
		return bool(g.get("_alive")) and absf(float(g.get("_px")) - 4200.0) < 80.0)
	_check("boss_heart_continues_in_arena", boss_back)

	# restore shared save state
	Save.hearts = 3
	Save.difficulty = "easy"
	Save.unlocked = 1
	Save.chapter3_done = false
	Save.boss_gate_done = false
	Save.save_game()
	print("TEST v0210_done = ", "PASS" if _fails == 0 else "FAIL")
	get_tree().quit()
