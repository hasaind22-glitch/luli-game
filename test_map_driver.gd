extends Node
## Throwaway test driver for the walkable map (deleted after the run).

var m: Node
var got_level := -1

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")

func _press(pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	ev.pressed = true
	m._unhandled_input(ev)
	var ev2 := InputEventMouseButton.new()
	ev2.button_index = MOUSE_BUTTON_LEFT
	ev2.position = pos
	ev2.pressed = false
	m._unhandled_input(ev2)

func _touch(idx: int, x: float, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 500)
	ev.pressed = pressed
	m._unhandled_input(ev)

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.unlocked = 1
	Save.chapter1_done = false
	Save.ch1_banner_seen = false
	Save.chapter2_done = false
	Save.ch2_banner_seen = true
	Save.chapter3_done = false
	Save.ch3_banner_seen = true
	Save.chapter4_done = false
	Save.ch4_banner_seen = true
	m = get_parent()
	m.connect("start_level", func(i: int) -> void: got_level = i)
	await get_tree().create_timer(0.5).timeout
	_check("start_at_current_node", absf(float(m.get("_px")) - 850.0) < 1.0)
	# walk right into the barrier
	_touch(1, 1500.0, true)
	await get_tree().create_timer(1.4).timeout
	_touch(1, 1500.0, false)
	_check("barrier_blocks", float(m.get("_px")) > 1000.0 and float(m.get("_px")) <= 1115.5)
	# stand on node 1 -> prompt + enter
	m.set("_px", 850.0)
	await get_tree().create_timer(0.4).timeout
	_check("near_node", int(m.get("_near")) == 1)
	_check("enter_visible", bool(m.get("_ui").get("enter_visible")))
	_press(Vector2(1752, 892))
	await get_tree().create_timer(0.2).timeout
	_check("enter_emits_level", got_level == 1)
	# difficulty tablet 3
	_press(Vector2(1278, 178))
	await get_tree().create_timer(0.2).timeout
	_check("difficulty_set", Save.difficulty == String(Data.DIFF_ORDER[3]))
	# walk left
	_touch(2, 300.0, true)
	await get_tree().create_timer(0.8).timeout
	_touch(2, 300.0, false)
	_check("walk_left", float(m.get("_px")) < 800.0)
	# v0.8.0: celebration banner shows and one tap dismisses + persists
	Save.ch1_banner_seen = false
	m.set("_celebrate", true)
	m.get("_ui").set("celebrate", true)
	_press(Vector2(960, 465))
	await get_tree().create_timer(0.2).timeout
	_check("banner_dismissed", not bool(m.get("_celebrate")) and Save.ch1_banner_seen)
	# v0.8.0: while hidden for the intro video, map process+input freeze
	m.call("set_ui_visible", false)
	_check("map_input_frozen", not m.is_processing_unhandled_input() and not m.is_processing())
	m.call("set_ui_visible", true)
	_check("map_input_restored", m.is_processing_unhandled_input() and m.is_processing())
	print("TEST_ALL_DONE")
	get_tree().quit()
