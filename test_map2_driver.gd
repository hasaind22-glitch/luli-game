extends Node
## Throwaway test driver for the chapter-2 map banner (deleted after the run).

var m: Node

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

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.unlocked = 19
	Save.chapter1_done = false
	Save.chapter2_done = true
	Save.ch2_banner_seen = false
	Save.dog_unlocked = true
	m = get_parent()
	await get_tree().create_timer(0.5).timeout
	_check("ch2_banner_shows", bool(m.get("_celebrate2")) and bool(m.get("_ui").get("celebrate2")))
	_check("frontier_is_19", int(m.get("_frontier")) == 19)
	_press(Vector2(960, 465))
	await get_tree().create_timer(0.2).timeout
	_check("ch2_banner_dismissed", not bool(m.get("_celebrate2")) and Save.ch2_banner_seen)
	print("TEST_MAP2_DONE")
	get_tree().quit()
