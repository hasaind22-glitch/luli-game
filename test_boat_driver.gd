extends Node
## Throwaway functional test driver for Luli v0.12.0 (deleted after the run):
## real boat — walk-aboard at a docked bank, sit + row across, dismount at
## both banks, jump off, drowning animation sequence, dog follows the boat.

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

func _press(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 500)
	ev.pressed = true
	g._unhandled_input(ev)

func _release(idx: int, x := 1500.0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 500)
	ev.pressed = false
	g._unhandled_input(ev)

func _jump_btn_press() -> void:
	(g.get("_jump_btn") as Button).button_down.emit()

func _boat_x() -> float:
	return float((g.get("_boat") as Dictionary)["x"])

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_unlocked = true
	g = get_parent()
	await _wait(0.4)
	# ---------------- A: boats exist in the chapter-2 water levels ----------------
	var boats_ok := true
	for idx in [10, 11, 14, 16, 17, 18]:
		g.start_level(idx)
		_park_all()
		await _wait(0.15)
		if (g.get("_boat") as Dictionary).is_empty() or g.get("_row_spr") == null:
			boats_ok = false
	_check("boat_in_ch2_water_levels", boats_ok)
	# ---------------- B: walk aboard + sit/row visuals (level 11) ----------------
	g.start_level(10)
	await _wait(0.3)
	_park_all()
	_place(1740.0)
	_press(1, 1500.0)
	var boarded := await _poll(3.0, func() -> bool: return bool(g.get("_aboard")))
	_check("walk_aboard_at_bank", boarded)
	_check("sitting_row_visible_hero_hidden",
		(g.get("_row_spr") as Node2D).visible and (g.get("_oar_spr") as Node2D).visible
		and not (g.get("_hero") as Node2D).visible)
	# ---------------- C: rowing moves the boat + hero rides it ----------------
	var bx0 := _boat_x()
	await _wait(2.0)
	_check("rowing_moves_boat", _boat_x() > bx0 + 120.0)
	_check("hero_rides_boat", absf(float(g.get("_px")) - _boat_x()) < 2.0)
	# ---------------- D: row to far bank and step ashore ----------------
	var ashore := await _poll(10.0, func() -> bool: return not bool(g.get("_aboard")) and float(g.get("_px")) > 2900.0)
	_release(1)
	_check("dismount_far_bank", ashore and (g.get("_hero") as Node2D).visible)
	# ---------------- E: board from far bank, row back, dismount near bank ----------------
	_place(2946.0)
	_press(2, 900.0)
	var boarded2 := await _poll(3.0, func() -> bool: return bool(g.get("_aboard")))
	_check("walk_aboard_far_bank", boarded2)
	await _wait(0.3)
	_check("dog_sits_reboard_far_bank", boarded2
		and (g.get("_boat_dog_spr") as Node2D).visible
		and String((g.get("_boat_dog_spr") as AnimatedSprite2D).animation) == "sit")
	var ashore2 := await _poll(12.0, func() -> bool: return not bool(g.get("_aboard")) and float(g.get("_px")) < 1800.0)
	_release(2)
	_check("dismount_near_bank", ashore2)
	# ---------------- F: jump off the boat ----------------
	_place(1740.0)
	_press(3, 1500.0)
	await _poll(3.0, func() -> bool: return bool(g.get("_aboard")))
	_release(3)
	_jump_btn_press()
	var jumped := await _poll(1.5, func() -> bool: return not bool(g.get("_aboard")) and not bool(g.get("_on_floor")))
	_check("jump_off_boat", jumped)
	await _wait(1.0)
	# ---------------- G: drowning sequence (no instant death) ----------------
	g.start_level(10)
	await _wait(0.3)
	_park_all()
	g.set("_deaths", 0)
	Save.hearts = 3
	Save.save_game()
	_place(2400.0, 995.0)
	g.set("_on_floor", false)
	g.set("_support", "")
	var drowning := await _poll(2.0, func() -> bool: return bool(g.get("_drowning")))
	_check("drowning_starts", drowning and int(g.get("_deaths")) == 0
		and (g.get("_drown_spr") as Node2D).visible)
	# v0.21.0: drowning spends a spare heart instead of counting a death
	var died := await _poll(4.0, func() -> bool: return Save.hearts == 2)
	_check("drowning_then_heart_spent", died and int(g.get("_deaths")) == 0)
	# ---------------- H: dog sits in the boat beside the hero (v0.12.1) ----------------
	g.start_level(10)
	await _wait(0.3)
	_park_all()
	_place(1740.0)
	_press(5, 1500.0)
	await _poll(3.0, func() -> bool: return bool(g.get("_aboard")))
	await _wait(3.0)
	_release(5)
	var dog: Dictionary = g.get("_dog")
	_check("dog_sits_in_boat", not dog.is_empty()
		and (g.get("_boat_dog_spr") as Node2D).visible
		and not (dog["node"] as Node2D).visible
		and absf(float(dog["x"]) - _boat_x()) < 120.0)
	# v0.18.2: sourced 90px-wide frames at 1.65 = same on-screen size as
	# the old 208px silhouette at 0.75 (Muhammad's smaller-dog size)
	_check("dog_smaller_again", not dog.is_empty()
		and absf((dog["spr"] as Node2D).scale.x * 90.0 - 208.0 * 0.75) < 8.0)
	# ---------------- I: shooting while aboard (v0.12.1) ----------------
	g.set("_attack_cd", 0.0)
	g.set("_attack_q", true)
	var shot := await _poll(1.5, func() -> bool: return float(g.get("_attack_cd")) > 0.2)
	_check("shoot_while_aboard", shot and bool(g.get("_aboard")))
	# ---------------- J: dog gets out on dismount (v0.12.1) ----------------
	_press(6, 1500.0)
	var ashore3 := await _poll(12.0, func() -> bool: return not bool(g.get("_aboard")) and float(g.get("_px")) > 2900.0)
	_release(6)
	await _wait(0.6)
	dog = g.get("_dog")
	_check("dog_exits_on_dismount", ashore3 and not dog.is_empty()
		and (dog["node"] as Node2D).visible
		and not (g.get("_boat_dog_spr") as Node2D).visible)
	# ---------------- K: jump-landing aboard also seats the dog (v0.12.2) ----------------
	g.start_level(10)
	await _wait(0.3)
	_park_all()
	_place(_boat_x(), 820.0)
	g.set("_on_floor", false)
	g.set("_support", "")
	g.set("_vy", 0.0)
	var landed := await _poll(3.0, func() -> bool: return bool(g.get("_aboard")))
	await _wait(0.3)
	dog = g.get("_dog")
	_check("dog_sits_jump_landing_aboard", landed and not dog.is_empty()
		and (g.get("_boat_dog_spr") as Node2D).visible
		and not (dog["node"] as Node2D).visible
		and String((g.get("_boat_dog_spr") as AnimatedSprite2D).animation) == "sit")
	_check("boat_hull_bigger", absf(float((g.get("_boat") as Dictionary)["hull_scale"]) - 0.6325) < 0.001)
	print("ALL TESTS DONE")
	get_tree().quit()
