extends Node
## Throwaway functional test driver for Luli v0.11.0 (deleted after the run):
## dig mounds in every chapter-2 level (diamonds in 13/15/16/18, hearts in
## the rest), the dog killing descended spiders, the distraction bark
## (walker + lurker retarget), and sniff hints at mounds and the burrow.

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
	# ---------------- A: data — one diamond source per level, mound layout ----------------
	var src_ok := true
	for i in 20:
		var lv: Dictionary = Data.LEVELS[i]
		var n := 0
		if lv.has("shrine"):
			n += 1
		if lv.has("dog_dig"):
			n += 1
		if lv.has("dog_fetch"):
			n += 1
		if n != 1:
			src_ok = false
	_check("data_one_diamond_source_per_level", src_ok)
	var buried_ok := true
	for i in [12, 14, 15, 17]:
		if not (Data.LEVELS[i] as Dictionary).has("dog_dig"):
			buried_ok = false
	var hearts_ok := true
	for i in [10, 11, 13, 16, 18, 19]:
		if not (Data.LEVELS[i] as Dictionary).has("dog_dig_heart"):
			hearts_ok = false
	var conv_ok := not (Data.LEVELS[12] as Dictionary).has("shrine") \
		and not (Data.LEVELS[15] as Dictionary).has("shrine") \
		and (Data.LEVELS[13] as Dictionary).has("shrine")
	_check("data_mound_layout", buried_ok and hearts_ok and conv_ok)
	# ---------------- B: every chapter-2 level builds a mound + spawns the dog ----------------
	Save.dog_unlocked = true
	var mounds_ok := true
	var spawns_ok := true
	for idx in range(10, 20):
		g.start_level(idx)
		_park_all()
		await _wait(0.2)
		if (g.get("_digs") as Array).size() < 1:
			mounds_ok = false
		if _dog().is_empty():
			spawns_ok = false
	_check("mound_every_ch2_level", mounds_ok)
	_check("dog_spawns_every_ch2_level", spawns_ok)
	# ---------------- C: heart mound collects into lives inventory (v0.21.0, level 11) ----------------
	Save.diamonds = {}
	g.start_level(10)
	await _wait(0.3)
	_park_all()
	Save.hearts = 4
	Save.save_game()
	_place(3900.0)
	var heart_spot: Dictionary = (g.get("_digs") as Array)[0]
	var heart_dug := await _poll(9.0, func() -> bool: return String(heart_spot.get("state", "")) == "done")
	_check("dig_heart_collects_life", heart_dug and Save.hearts == 5 and not Save.diamonds.has("10"))
	# ---------------- D: buried diamonds in levels 13 and 16 ----------------
	Save.diamonds = {}
	g.start_level(12)
	await _wait(0.3)
	_park_all()
	_check("buried_l13_no_shrine", (g.get("_shrine") as Dictionary).is_empty())
	_place(5500.0)
	var dug13 := await _poll(9.0, func() -> bool: return Save.diamonds.has("12"))
	_check("buried_diamond_l13", dug13)
	Save.diamonds = {}
	g.start_level(15)
	await _wait(0.3)
	_park_all()
	_check("buried_l16_no_shrine", (g.get("_shrine") as Dictionary).is_empty())
	_place(5220.0)
	var dug16 := await _poll(9.0, func() -> bool: return Save.diamonds.has("15"))
	_check("buried_diamond_l16", dug16)
	# ---------------- E: no dog -> buried diamond stays buried (level 13) ----------------
	Save.dog_unlocked = false
	Save.diamonds = {}
	Save.dog_pieces = {}
	g.start_level(12)
	await _wait(0.3)
	_place(5500.0)
	await _wait(1.6)
	var spot13: Dictionary = (g.get("_digs") as Array)[0]
	_check("buried_needs_dog_l13", _dog().is_empty() and not Save.diamonds.has("12")
		and String(spot13.get("state", "")) == "idle")
	# ---------------- F: the dog kills a descended spider (chapter 2) ----------------
	Save.dog_unlocked = true
	g.start_level(17)
	await _wait(0.3)
	_park_non_spiders()
	# the mound at 4900 sits 200px from this spider: without this, the dog's
	# sniff trot (and its scare radius) would keep the spider from descending
	(g.get("_dig") as Dictionary)["sniffed"] = true
	g.set("_face", 1.0)
	var sp := _spider_at(4700.0)
	_place(4450.0)
	var low := await _poll(3.5, func() -> bool: return float(sp["y"]) >= 720.0)
	_check("spider_descended_for_lunge", low)
	_dog()["x"] = 4570.0
	var killed := await _poll(3.0, func() -> bool: return not bool(sp["alive"]))
	_check("dog_kills_spider_ch2", killed and float(_dog().get("atk_cd", 0.0)) > 0.8)
	# ---------------- G: no spider killing in chapter 1 ----------------
	g.start_level(1)
	await _wait(0.3)
	_park_non_spiders()
	g._spawn_dog(680.0)
	var sp1 := _spider_at(800.0)
	_place(1050.0)
	var low1 := await _poll(3.5, func() -> bool: return float(sp1["y"]) > 700.0)
	await _wait(1.6)
	_check("dog_no_kill_ch1", low1 and bool(sp1["alive"]) and float(sp1["y"]) > 620.0)
	# ---------------- H: distraction bark — walker retargets to the dog ----------------
	Save.dog_unlocked = true
	g.start_level(10)
	await _wait(0.3)
	for e in g.get("_ghosts"):
		(e as Dictionary)["alive"] = false
	for e in g.get("_spiders"):
		(e as Dictionary)["alive"] = false
	_place(4600.0)
	var wk: Dictionary = (g.get("_walkers") as Array)[0]
	var fired := await _poll(4.0, func() -> bool: return float(wk.get("distract_t", 0.0)) > 0.0)
	_check("distraction_walker_fires", fired and float(g.get("_dog_distract_cd")) > 0.0)
	_dog()["x"] = 5300.0
	var turned := await _poll(1.2, func() -> bool:
		return float(wk.get("distract_t", 0.0)) > 0.0 and float(wk["dir"]) > 0.0)
	_check("distraction_walker_retargets", turned)
	# ---------------- I: distraction bark — lurker aims at the dog ----------------
	g.start_level(18)
	await _wait(0.3)
	for e in g.get("_ghosts"):
		(e as Dictionary)["alive"] = false
	for e in g.get("_walkers"):
		(e as Dictionary)["alive"] = false
	for e in g.get("_spiders"):
		(e as Dictionary)["alive"] = false
	_place(3450.0)
	_dog()["x"] = 3980.0
	var lk: Dictionary = (g.get("_lurkers") as Array)[0]
	var aimed := await _poll(3.5, func() -> bool:
		var st := String(lk["state"])
		return (st == "alert" or st == "lunge") and float(lk["dir"]) > 0.0)
	_check("distraction_lurker_retargets", aimed)
	# ---------------- J: sniff hint at a diamond mound, then the dig (level 18) ----------------
	Save.diamonds = {}
	g.start_level(17)
	await _wait(0.3)
	_park_all()
	_place(4400.0)
	var sniffed := await _poll(5.0, func() -> bool: return bool((g.get("_dig") as Dictionary).get("sniffed", false)))
	_check("sniff_hint_mound", sniffed and not Save.diamonds.has("17"))
	_place(4820.0)
	var dug_after := await _poll(9.0, func() -> bool: return Save.diamonds.has("17"))
	_check("dig_after_sniff", dug_after)
	# ---------------- K: sniff hint at the fetch burrow (level 19) ----------------
	Save.diamonds = {}
	g.start_level(18)
	await _wait(0.3)
	_park_all()
	_place(3900.0)
	var sniffed_b := await _poll(5.0, func() -> bool: return bool((g.get("_fetch") as Dictionary).get("sniffed", false)))
	_check("sniff_hint_burrow", sniffed_b and not Save.diamonds.has("18"))
	print("ALL DOG3 TESTS DONE")
	get_tree().quit()
