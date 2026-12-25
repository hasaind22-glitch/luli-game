extends Node
## v0.18.3 tests: Anas visible on map, restart level, reset progress,
## checkpoint resume after simulated quit, corrupted-save fallback.

var g: Node
var reset_emitted := false

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.unlocked = 26
	Save.dog_unlocked = true
	Save.diamonds = {"5": true}
	Save.fate_answers = {"2": 1}
	Save.fate_seen = 1
	Save.story_seen = true
	Save.intro_seen = true
	Save.has_weapon = true
	Save.clear_resume()
	g = get_parent()
	await _wait(0.4)

	# --- Anas visible on the map beside the dog ---
	var m := Node2D.new()
	m.set_script(load("res://map.gd"))
	add_child(m)
	await _wait(0.5)
	var hero := m.get("_hero") as AnimatedSprite2D
	var world := m.get("_world_draw") as Node2D
	_check("v0183_map_hero_visible", hero != null and hero.visible and hero.z_index > world.z_index)
	_check("v0183_map_hero_at_node", absf(hero.position.x - float(m.call("_node_x", 26))) < 2.0)
	_check("v0183_map_hero_texture", hero.sprite_frames.get_frame_texture("idle", 0) != null)

	# --- reset progress: dialog, cancel keeps, confirm clears ---
	m.connect("progress_reset", func() -> void: reset_emitted = true)
	var ui: Node = m.get("_ui")
	_check("v0183_reset_action", String(ui.call("action_at", Vector2(160, 135))) == "reset")
	m.call("_do_action", "reset")
	_check("v0183_reset_dialog_opens", bool(ui.get("confirm_reset")))
	_check("v0183_reset_confirm_action", String(ui.call("action_at", Vector2(750, 616))) == "reset_confirm")
	m.call("_do_action", "reset_cancel")
	_check("v0183_reset_cancel_keeps", not bool(ui.get("confirm_reset")) and Save.unlocked == 26)
	m.call("_do_action", "reset")
	m.call("_do_action", "reset_confirm")
	_check("v0183_reset_clears_progress", Save.unlocked == 0 and Save.diamonds.is_empty() \
		and Save.fate_answers.is_empty() and not Save.story_seen and not Save.dog_unlocked)
	_check("v0183_reset_keeps_lang_diff", Save.lang == "ar" and Save.difficulty == "easy")
	_check("v0183_reset_emits", reset_emitted)
	m.queue_free()
	await _wait(0.2)

	# --- fresh level saves resume at start; checkpoint updates it ---
	Save.unlocked = 26
	Save.dog_unlocked = true
	Save.diamonds = {"0": true}
	Save.story_seen = true
	Save.clear_resume()
	g.start_level(0)
	await _wait(0.4)
	var start_x := float(Data.LEVELS[0]["start_x"])
	_check("v0183_resume_at_start_saved", Save.resume_level == 0 and absf(Save.resume_x - start_x) < 1.0)
	var ckpt := float(g.get("_ckpt_x"))
	g.set("_px", ckpt + 60.0)
	g.set("_feet", 980.0)
	await _wait(0.4)
	_check("v0183_checkpoint_reached", bool(g.get("_ckpt_on")))
	_check("v0183_checkpoint_saved", Save.resume_level == 0 and absf(Save.resume_x - ckpt) < 1.0)

	# --- simulated quit: reload save from disk, re-enter level ---
	Save.resume_deaths = 1
	Save.save_game()
	Save.resume_level = -1
	Save.resume_x = 0.0
	Save.load_game()
	_check("v0183_save_roundtrip", Save.resume_level == 0 and absf(Save.resume_x - ckpt) < 1.0 and Save.resume_deaths == 1)
	g.start_level(0, true)
	await _wait(0.4)
	_check("v0183_resume_at_checkpoint", absf(float(g.get("_px")) - ckpt) < 2.0)
	_check("v0183_resume_deaths_kept", int(g.get("_deaths")) == 1)

	# --- pause-menu restart: attempt resets, diamond stays ---
	g.set("_deaths", 2)
	g.call("_toggle_pause")
	await _wait(0.2)
	var restart_btn: Button = null
	var stack: Array = [g.get("_pause_layer")]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and (n as Button).text == "إعادة المرحلة":
			restart_btn = n
		for c in n.get_children():
			stack.append(c)
	_check("v0183_pause_restart_button", restart_btn != null)
	if restart_btn != null:
		restart_btn.pressed.emit()
	await _wait(0.4)
	_check("v0183_restart_back_to_start", absf(float(g.get("_px")) - start_x) < 2.0 and int(g.get("_deaths")) == 0)
	_check("v0183_restart_keeps_diamond", Save.diamonds.has("0"))
	_check("v0183_restart_resume_reset", absf(Save.resume_x - start_x) < 1.0 and Save.resume_deaths == 0)

	# --- fate answers persist into a fresh game node state ---
	Save.fate_answers = {"0": 0}
	Save.clear_resume()
	g.start_level(0)
	await _wait(0.3)
	_check("v0183_fate_answer_loaded", (g.get("_fate_done") as Dictionary).has(0))

	# --- corrupted save falls back without crashing ---
	var f := FileAccess.open("user://luli_save.json", FileAccess.WRITE)
	f.store_string("{not json!!")
	f.close()
	Save.load_game()
	_check("v0183_corrupt_save_fallback", Save.lang == "ar")
	Save.save_game()
	Save.load_game()
	_check("v0183_save_rewritten_ok", Save.lang == "ar" and Save.unlocked == 26)
	print("TEST v0183_done = PASS")
	get_tree().quit()
