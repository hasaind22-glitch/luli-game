extends Node
## Throwaway functional test driver for Luli v0.10.0 (deleted after the run):
## rotoscoped dog sprites + state driving, dig spots in levels 15/18,
## chapter-2 spider chase-away, and Luli's sprite rescue scene.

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

func _park_all() -> void:
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats", "_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			var ed := e as Dictionary
			ed["alive"] = false
			if ed.get("spr") != null:
				(ed["spr"] as Node2D).visible = false

func _park_non_spiders() -> void:
	for key in ["_ghosts", "_walkers", "_lurkers", "_bats", "_chargers", "_droppers", "_spitters"]:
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

func _dog() -> Dictionary:
	return g.get("_dog") as Dictionary

func _spider_at(x: float) -> Dictionary:
	for s in g.get("_spiders"):
		var sd := s as Dictionary
		if absf(float(sd["x"]) - x) < 2.0:
			return sd
	return {}

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_pieces = {}
	Save.dog_unlocked = false
	Save.chapter2_done = false
	g = get_parent()
	await _wait(0.4)
	# ---------------- A: dig-spot data ----------------
	var l15: Dictionary = Data.LEVELS[14]
	var l18: Dictionary = Data.LEVELS[17]
	_check("data_dig_spots", l15.has("dog_dig") and not l15.has("shrine")
		and l18.has("dog_dig") and not l18.has("shrine")
		and (Data.LEVELS[13] as Dictionary).has("shrine"))
	# ---------------- B: sprite build + state driving (level 18) ----------------
	Save.dog_unlocked = true
	Save.diamonds = {}
	g.start_level(17)
	await _wait(0.3)
	_park_all()
	var d := _dog()
	_check("dog_spawned_l18", not d.is_empty())
	var spr := d.get("spr") as AnimatedSprite2D
	var anims_ok := spr != null
	if spr != null:
		for a in ["idle", "walk", "run", "swim", "bark", "dig"]:
			anims_ok = anims_ok and spr.sprite_frames.has_animation(a)
	_check("dog_sprite_anims", anims_ok)
	_place(260.0)
	var idle1 := await _poll(2.5, func() -> bool: return String(_dog().get("anim", "")) == "idle")
	_check("dog_anim_idle", idle1)
	# (hops stay under the dog's 980px teleport-snap distance)
	_place(900.0)
	var ran := await _poll(1.5, func() -> bool: return String(_dog().get("anim", "")) == "run")
	_check("dog_anim_run", ran)
	var idle2 := await _poll(5.0, func() -> bool: return String(_dog().get("anim", "")) == "idle")
	_check("dog_anim_settle", idle2)
	# hero waits on the platform above the river; the dog swims out to him
	_place(3600.0, 780.0)
	var swam := await _poll(6.0, func() -> bool: return String(_dog().get("anim", "")) == "swim")
	_check("dog_anim_swim", swam)
	_place(4600.0)
	await _poll(4.0, func() -> bool: return String(_dog().get("anim", "")) == "idle")
	# ---------------- C: dig in level 18 ----------------
	_place(4800.0)
	var dug18 := await _poll(9.0, func() -> bool: return Save.diamonds.has("17"))
	_check("dig_full_l18", dug18 and String((g.get("_dig") as Dictionary).get("state", "")) == "done")
	# ---------------- D: dig in level 15 (dog joins via the dig exception) ----------------
	Save.diamonds = {}
	g.start_level(14)
	await _wait(0.3)
	_park_all()
	_check("dig_l15_setup", not _dog().is_empty() and not (g.get("_dig") as Dictionary).is_empty()
		and (g.get("_shrine") as Dictionary).is_empty())
	_dog()["x"] = 4400.0
	_place(4700.0)
	var dug15 := await _poll(9.0, func() -> bool: return Save.diamonds.has("14"))
	_check("dig_full_l15", dug15)
	# ---------------- E: no dog -> no dig ----------------
	Save.dog_unlocked = false
	Save.diamonds = {}
	g.start_level(14)
	await _wait(0.3)
	_place(4800.0)
	await _wait(1.6)
	_check("dig_needs_dog", _dog().is_empty() and not Save.diamonds.has("14")
		and String((g.get("_dig") as Dictionary).get("state", "")) == "idle")
	# ---------------- F: spider chase-away (chapter 2 only) ----------------
	Save.dog_unlocked = true
	g.start_level(17)
	await _wait(0.3)
	_park_non_spiders()
	var sp := _spider_at(4700.0)
	_dog()["x"] = 4695.0
	_place(4800.0)
	await _wait(1.6)
	_check("spider_scare_ch2", not sp.is_empty() and float(sp["y"]) < 560.0)
	Save.dog_unlocked = false
	g.start_level(17)
	await _wait(0.3)
	_park_non_spiders()
	var sp2 := _spider_at(4700.0)
	_place(4800.0)
	var descended := await _poll(2.5, func() -> bool: return float(sp2["y"]) > 620.0)
	_check("spider_no_scare_control", descended)
	_place(300.0)
	# chapter 1: even with a dog beside it, the spider still descends
	g.start_level(1)
	await _wait(0.3)
	_park_non_spiders()
	g._spawn_dog(700.0)
	var sp3 := _spider_at(800.0)
	_place(1000.0)
	var descended1 := await _poll(2.5, func() -> bool: return float(sp3["y"]) > 620.0)
	_check("spider_no_scare_ch1", descended1)
	# ---------------- G: Luli sprite rescue (level 20) ----------------
	Save.chapter2_done = false
	Save.dog_unlocked = true
	g.start_level(19)
	await _wait(0.3)
	for ww in g.get("_walkers"):
		(ww as Dictionary)["alive"] = false
	for gx in [3500.0, 3800.0, 4100.0]:
		_place(gx - 200.0)
		g.set("_face", 1.0)
		g._strike()
		await _wait(0.15)
	_check("rescue_started", int(g.get("_rescue_stage")) >= 1)
	var stage2 := await _poll(6.0, func() -> bool: return int(g.get("_rescue_stage")) >= 2)
	var luli := g.get("_luli_fig") as Node2D
	var lspr := luli.get_node("spr") as AnimatedSprite2D if luli != null else null
	_check("luli_sprite_scene", stage2 and luli != null and luli.visible and lspr != null
		and lspr.sprite_frames.has_animation("reach"))
	var approached := await _poll(3.0, func() -> bool: return absf((g.get("_luli_fig") as Node2D).position.x - 3650.0) > 30.0)
	# v0.17.0: Luli faces +x natively (like Anas) — flip only if hero is left
	_check("luli_walks_to_hero", approached and lspr != null
		and lspr.flip_h == (float(g.get("_px")) < luli.position.x)
		and lspr.animation == "walk")
	var done := await _poll(15.0, func() -> bool: return Save.chapter2_done)
	_check("chapter2_done_flag", done and Save.unlocked >= 20)
	print("ALL DOG2 TESTS DONE")
	get_tree().quit()
