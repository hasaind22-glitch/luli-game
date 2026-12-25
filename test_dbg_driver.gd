extends Node
## Temporary debug driver (deleted after diagnosis).

var g: Node

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _press(idx: int, x: float, y := 500.0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, y)
	ev.pressed = true
	g._unhandled_input(ev)

func _release(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 500)
	ev.pressed = false
	g._unhandled_input(ev)

func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x)
	g.set("_feet", feet)
	g.set("_on_floor", true)
	g.set("_vy", 0.0)

func _park_ghosts() -> void:
	for gg in g.get("_ghosts"):
		var gd := gg as Dictionary
		gd["alive"] = false
		(gd["spr"] as Node2D).visible = false

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_pieces = {}
	Save.dog_unlocked = true
	g = get_parent()
	await _wait(0.4)
	# ---- water ch1 sampling ----
	g.start_level(1)
	await _wait(0.3)
	print("DBG water_fx size = ", (g.get("_water_fx") as Array).size())
	for i in 6:
		var y := -999.0
		for wf in g.get("_water_fx"):
			var wd := wf as Dictionary
			if String(wd["kind"]) == "surf":
				y = ((wd["poly"] as Polygon2D).polygon)[2].y
		print("DBG surf_y[", i, "] = ", y, " time=", g.get("_time"))
		await _wait(0.3)
	# ---- fpit trace ----
	g.start_level(11)
	await _wait(0.3)
	_park_ghosts()
	_place(4218.0)
	g.set("_attack_hold", true)
	await _wait(0.4)
	print("DBG fpit grab = ", g.get("_grab"))
	_press(1, 1512.0, 950.0)
	for i in 24:
		await _wait(0.25)
		var bb: Dictionary = (g.get("_boxes") as Array)[1]
		print("DBG fpit t=", i * 0.25, " px=", g.get("_px"), " feet=", g.get("_feet"), " sup=", g.get("_support"), " grab=", g.get("_grab"), " box=", bb["x"], ",", bb["y"], " alive=", g.get("_alive"))
	_release(1, 1512.0)
	g.set("_attack_hold", false)
	# ---- float trace ----
	g.start_level(13)
	await _wait(0.3)
	_park_ghosts()
	_place(818.0)
	g.set("_attack_hold", true)
	await _wait(0.4)
	_press(1, 1512.0, 950.0)
	var pt := 0.0
	while pt < 3.0 and float(g.get("_px")) < 1370.0:
		await _wait(0.05)
		pt += 0.05
	_release(1, 1512.0)
	g.set("_attack_hold", false)
	await _wait(0.4)
	var fb: Dictionary = (g.get("_boxes") as Array)[0]
	print("DBG float box at ", fb["x"], ",", fb["y"], " px=", g.get("_px"))
	_place(1150.0)
	_press(1, 1512.0, 950.0)
	pt = 0.0
	while pt < 1.2 and float(g.get("_px")) < 1225.0:
		await _wait(0.05)
		pt += 0.05
	_press(2, 300.0)
	_release(2, 300.0)
	for i in 15:
		await _wait(0.2)
		var bb2: Dictionary = (g.get("_boxes") as Array)[0]
		print("DBG float t=", i * 0.2, " px=", g.get("_px"), " feet=", g.get("_feet"), " sup=", g.get("_support"), " box=", bb2["x"], ",", bb2["y"], " alive=", g.get("_alive"))
	_release(1, 1512.0)
	# ---- stalk trace ----
	Save.dog_unlocked = true
	g.start_level(18)
	await _wait(0.3)
	_park_ghosts()
	_place(3400.0)
	await _wait(0.25)
	_place(4150.0)
	for i in 30:
		await _wait(0.2)
		var ll: Dictionary = (g.get("_lurkers") as Array)[0]
		print("DBG stalk t=", i * 0.2, " state=", ll["state"], " lx=", ll["x"], " px=", g.get("_px"), " alive=", g.get("_alive"), " deaths=", g.get("_deaths"))
	# ---- fetch trace ----
	Save.diamonds.erase("18")
	g.start_level(18)
	await _wait(0.3)
	_park_ghosts()
	_place(4280.0)
	for i in 18:
		await _wait(0.5)
		var dd: Dictionary = g.get("_dog")
		var ff: Dictionary = g.get("_fetch")
		print("DBG fetch t=", i * 0.5, " dog=", dd.get("state", "NONE"), " dx=", dd.get("x", -1), " fetch=", ff.get("state", "NONE"), " dia18=", Save.diamonds.has("18"), " px=", g.get("_px"), " alive=", g.get("_alive"))
	print("DBG DONE")
	get_tree().quit()
