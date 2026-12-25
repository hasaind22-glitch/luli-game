extends Node
## TEST BUILD verification (0.23.1-test): with a fresh save (unlocked=0)
## every level must be selectable on the map and openable, the dog must
## be effectively present from level 18 on, and test play must never
## advance the persistent save. Run:
##   godot --headless --path . res://test_unlock.tscn
## Screenshot mode (windowed):
##   godot --path . res://test_unlock.tscn -- --luli-shot-map

var m: Node
var got_level := -1
var _pass := 0
var _fail := 0

func _check(name: String, cond: bool) -> void:
	if cond:
		_pass += 1
	else:
		_fail += 1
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

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://unlock-shots"))
	img.save_png(ProjectSettings.globalize_path("res://unlock-shots/" + n + ".png"))
	print("SHOT ", n, " ", img.get_width(), "x", img.get_height())

func _ready() -> void:
	# Fresh-save baseline, captured as the test snapshot, then overlay on.
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.unlocked = 0
	Save.dog_unlocked = false
	Save.dog_pieces = {}
	Save.chapter1_done = false
	Save.chapter2_done = false
	Save.chapter3_done = false
	Save.chapter4_done = false
	Save.ch1_banner_seen = true
	Save.ch2_banner_seen = true
	Save.ch3_banner_seen = true
	Save.ch4_banner_seen = true
	Save.boss_gate_done = false
	Save.ending = ""
	Save.mercy_choice = ""
	Save.diamonds = {}
	Save.fate_answers = {}
	Save.fate_light = 0
	Save.fate_seen = 0
	Save.story_seen = false
	Save.intro_seen = false
	Save.has_weapon = true
	Save.resume_level = -1
	Save.hearts = 3
	Save._capture_test_snapshot()
	Save.test_unlock_all = true
	m = get_parent()
	m.connect("start_level", func(i: int) -> void: got_level = i)
	await _wait(0.6)

	if OS.get_cmdline_user_args().has("--luli-shot-map"):
		# Early map: badge + cyan selectable stones ahead of progress.
		m.set("_px", float(m.call("_node_x", 0)))
		(m.get("_cam") as Camera2D).position = Vector2(960, 540)
		await _wait(0.8)
		await _shot("map_all_unlocked_early")
		# Chapter-4 end: stones 36-40 selectable, hero standing on 38.
		m.set("_px", float(m.call("_node_x", 37)))
		(m.get("_cam") as Camera2D).position = Vector2(
			clampf(float(m.call("_node_x", 37)), 960.0, 17700.0 - 960.0), 540)
		await _wait(0.8)
		await _shot("map_all_unlocked_ch4")
		print("UNLOCK SHOTS DONE")
		get_tree().quit()
		return

	_check("levels_40", Data.LEVELS.size() == 40)
	_check("frontier_last", int(m.get("_frontier")) == 39)
	_check("start_at_real_progress", absf(float(m.get("_px")) - float(m.call("_node_x", 0))) < 1.0)
	_check("real_unlocked_untouched", Save.unlocked == 0)
	var all_sel := true
	for i in 40:
		if not Save.is_level_selectable(i, Data.LEVELS.size()):
			all_sel = false
	_check("all_40_selectable", all_sel)
	_check("dog_absent_level17_cage", not Save.effective_dog_unlocked(16))
	_check("dog_present_level18_plus", Save.effective_dog_unlocked(17) and Save.effective_dog_unlocked(39))
	_check("dog_real_flag_untouched", not Save.dog_unlocked)
	_check("cage_pieces_effective", Save.effective_dog_pieces_count() == 3 and Save.dog_pieces.is_empty())
	_check("weapon_ready", Save.has_weapon)

	# Normal (release) mode must stay locked with the same save.
	Save.test_unlock_all = false
	_check("release_frontier_locked", Save.effective_frontier(40) == 0 and not Save.is_level_selectable(39, 40))
	Save.test_unlock_all = true

	# Map-select + actually open levels 1, 10, 20, 30, 31, 32, 40.
	for idx in [0, 9, 19, 29, 30, 31, 39]:
		var nx := float(m.call("_node_x", idx))
		(m.get("_cam") as Camera2D).position = Vector2(clampf(nx, 960.0, 17700.0 - 960.0), 540)
		await _wait(0.15)
		var cam_x := (m.get("_cam") as Camera2D).position.x
		_press(Vector2(nx - cam_x + 960.0, 972.0))  # tap the stone
		await _wait(0.3)
		_check("map_tap_near_level_%d" % (idx + 1), int(m.get("_near")) == idx)
		got_level = -1
		_press(Vector2(1752, 892))  # enter button
		await _wait(0.15)
		_check("map_enter_level_%d" % (idx + 1), got_level == idx)
		# Open the level itself in game.gd.
		m.call("set_ui_visible", false)
		var g := Node2D.new()
		g.set_script(load("res://game.gd"))
		add_child(g)
		g.call("start_level", idx)
		await _wait(0.7)
		_check("game_opens_level_%d" % (idx + 1), int(g.get("_level_idx")) == idx and bool(g.get("_alive")))
		if idx >= 17:
			_check("dog_in_level_%d" % (idx + 1), not (g.get("_dog") as Dictionary).is_empty())
		g.queue_free()
		await _wait(0.25)
		m.call("set_ui_visible", true)
		(m.get("_cam") as Camera2D).make_current()
		await _wait(0.15)

	# Persistence: simulate finishing everything in the test build, save,
	# and prove the file still holds the fresh-save baseline.
	Save.unlocked = 40
	Save.dog_unlocked = true
	Save.dog_pieces = {"11": true, "13": true, "15": true}
	Save.chapter4_done = true
	Save.ending = "dawn"
	Save.diamonds = {"39": true}
	Save.hearts = 9
	Save.resume_level = 39
	Save.save_game()
	var f := FileAccess.open(Save.PATH, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	_check("save_unlocked_preserved", int(d.get("unlocked", -1)) == 0)
	_check("save_dog_preserved", not bool(d.get("dog_unlocked", true)))
	_check("save_chapter4_preserved", not bool(d.get("chapter4_done", true)))
	_check("save_ending_preserved", String(d.get("ending", "x")) == "")
	_check("save_diamonds_preserved", (d.get("diamonds", {}) as Dictionary).is_empty())
	_check("save_hearts_preserved", int(d.get("hearts", -1)) == 3)
	_check("save_resume_preserved", int(d.get("resume_level", 0)) == -1)

	print("UNLOCK_TESTS pass=", _pass, " fail=", _fail)
	print("TEST_ALL_DONE")
	get_tree().quit(1 if _fail > 0 else 0)
