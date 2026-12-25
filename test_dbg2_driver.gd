extends Node
## Temporary debug driver #2 (deleted after diagnosis).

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
	# ---- dog snap probe ----
	g.start_level(18)
	await _wait(0.3)
	_park_ghosts()
	_place(4280.0)
	for i in 10:
		await _wait(0.1)
		var dd: Dictionary = g.get("_dog")
		print("DBG2 snap t=", i * 0.1, " dogx=", dd.get("x", -1), " mode=", dd.get("mode", "?"), " face=", g.get("_face"), " px=", g.get("_px"))
	# ---- L12 lever + fpit probe ----
	g.start_level(11)
	await _wait(0.3)
	_park_ghosts()
	_place(4300.0)
	g.set("_face", 1.0)
	g._strike()
	await _wait(0.3)
	print("DBG2 lever struck, gate_open=", g.get("_gate_open"), " lever=", g.get("_lever_on"))
	_place(4218.0)
	g.set("_attack_hold", true)
	await _wait(0.4)
	print("DBG2 grab = ", g.get("_grab"))
	_press(1, 1512.0, 950.0)
	for i in 20:
		await _wait(0.25)
		var bb: Dictionary = (g.get("_boxes") as Array)[1]
		print("DBG2 fpit t=", i * 0.25, " px=", g.get("_px"), " sup=", g.get("_support"), " grab=", g.get("_grab"), " box=", bb["x"], ",", bb["y"], " alive=", g.get("_alive"))
	_release(1, 1512.0)
	g.set("_attack_hold", false)
	print("DBG2 DONE")
	get_tree().quit()
