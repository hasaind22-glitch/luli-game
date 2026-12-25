extends Node
## v0.18.1 regression driver (Muhammad's screenshot): language selector
## at the TOP of the map («العربية | English»), complete AR<->EN
## localization both ways, and no gameplay HUD leaking over the map
## (double-enter used to orphan a game node whose PAUSE/JUMP/SHOOT
## floated over the map in the old language — the mixed screen).

var mn: Node
var _fails := 0

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")
	if not cond:
		_fails += 1

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _buttons_with(txt: String) -> Array:
	var out: Array = []
	var stack: Array = [mn]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and (n as Button).text == txt:
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out

func _game_nodes() -> int:
	var n := 0
	for c in mn.get_children():
		if c.get_script() != null and String(c.get_script().resource_path).ends_with("game.gd"):
			n += 1
	return n

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.story_seen = true
	Save.intro_seen = true
	Save.unlocked = 29
	mn = get_parent()
	await _wait(0.4)

	# ---- data audit: every string/level/riddle/fate has AR + EN ----
	var ar: Dictionary = Data.STRINGS["ar"]
	var en: Dictionary = Data.STRINGS["en"]
	var parity := ar.keys().size() == en.keys().size()
	for k in ar.keys():
		if not en.has(k) or String(ar[k]) == "" or String(en[k]) == "":
			parity = false
	_check("strings_key_parity_nonempty", parity)
	var lv := Data.LEVELS.size() == 31
	for l in Data.LEVELS:
		if String(l.get("name_ar", "")) == "" or String(l.get("name_en", "")) == "":
			lv = false
	_check("levels_30_bilingual", lv)
	var rd := Data.RIDDLES.size() == 31
	for r in Data.RIDDLES:
		if String(r.get("q_ar", "")) == "" or String(r.get("q_en", "")) == "":
			rd = false
		if (r.get("opts_ar", []) as Array).size() != 3 or (r.get("opts_en", []) as Array).size() != 3:
			rd = false
	_check("riddles_30_bilingual", rd)
	var ft := Data.FATE.size() == 31
	for r in Data.FATE:
		for key in ["q_ar", "q_en", "a_ar", "a_en", "b_ar", "b_en"]:
			if String(r.get(key, "")) == "":
				ft = false
	_check("fate_30_bilingual", ft)
	_check("font_has_latin_fallback", Data.font() is FontFile
		and not (Data.font() as FontFile).fallbacks.is_empty())

	# ---- selector placement: top of map, nothing bottom-corner ----
	var mp: Node = mn.get("_map")
	_check("map_created", mp != null)
	var ui: Node = mp.get("_ui")
	_check("selector_ar_top", String(ui.call("action_at", Vector2(1525, 59))) == "lang_ar")
	_check("selector_en_top", String(ui.call("action_at", Vector2(1761, 59))) == "lang_en")
	_check("intro_top_left", String(ui.call("action_at", Vector2(145, 59))) == "intro")
	_check("no_bottom_lang_button", String(ui.call("action_at", Vector2(145, 1015))) == "")
	_check("no_bottom_intro_button", String(ui.call("action_at", Vector2(1775, 1015))) != "intro")
	_check("no_game_hud_on_map", mn.get("_game") == null and _game_nodes() == 0
		and _buttons_with("PAUSE").is_empty() and _buttons_with("إيقاف").is_empty())

	# ---- switch to English: everything follows, persists ----
	mn._on_map_set_lang("en")
	await _wait(0.3)
	_check("lang_en_saved", Save.lang == "en")
	Save.lang = "ar"
	Save.load_game()
	_check("lang_persists", Save.lang == "en")
	var mp_en: Node = mn.get("_map")
	_check("map_rebuilt_en", mp_en != null and mp_en != mp)
	_check("title_en", Data.s("title", Save.lang) == "LULI")
	_check("difficulty_en", Data.s("diff_hard", Save.lang) == "Hard")
	_check("level24_name_en", String(Data.LEVELS[23]["name_en"]) == "Crumbling Ledges")
	# tapping the active language is a no-op (no rebuild)
	mn._on_map_set_lang("en")
	await _wait(0.2)
	_check("same_lang_noop", mn.get("_map") == mp_en)

	# ---- level HUD in English, double-enter cannot orphan a game ----
	mn._start_level(23)
	mn._start_level(23)  # same-frame double tap
	await _wait(0.4)
	_check("one_game_only", _game_nodes() == 1 and mn.get("_map") == null)
	_check("hud_pause_en", _buttons_with("PAUSE").size() == 1)
	_check("hud_jump_en", _buttons_with("JUMP").size() == 1)
	_check("hud_no_arabic_remnant", _buttons_with("إيقاف").is_empty() and _buttons_with("اقفز").is_empty())
	mn._on_exit_to_menu()
	await _wait(0.3)
	_check("exit_clears_game", mn.get("_game") == null and _game_nodes() == 0 and mn.get("_map") != null)
	_check("no_hud_over_map_after_exit", _buttons_with("PAUSE").is_empty() and _buttons_with("JUMP").is_empty())

	# ---- switch back to Arabic: everything restores ----
	mn._on_map_set_lang("ar")
	await _wait(0.3)
	_check("lang_ar_saved", Save.lang == "ar")
	_check("title_ar", Data.s("title", Save.lang) == "لولي")
	_check("difficulty_ar", Data.s("diff_hard", Save.lang) == "صعبة")
	mn._start_level(23)
	await _wait(0.4)
	_check("hud_pause_ar", _buttons_with("إيقاف").size() == 1)
	_check("hud_jump_ar", _buttons_with("اقفز").size() == 1)
	_check("hud_no_english_remnant", _buttons_with("PAUSE").is_empty() and _buttons_with("JUMP").is_empty())
	# v0.18.1: chapter-3 photo mountain layers visible, forest hidden
	var g2: Node = mn.get("_game")
	var mtn_vis := 0
	var forest_vis := 0
	for l in g2.get("_layers"):
		if bool((l as Dictionary).get("mtn_only", false)):
			if ((l as Dictionary)["node"] as Node2D).visible:
				mtn_vis += 1
		elif ((l as Dictionary)["node"] as Node2D).visible:
			forest_vis += 1
	_check("mtn_photo_layers_visible", mtn_vis == 2 and forest_vis == 0)
	mn._on_exit_to_menu()
	await _wait(0.3)
	_check("final_map_clean", mn.get("_game") == null and _game_nodes() == 0 and mn.get("_map") != null)

	print("ALL LANG TESTS DONE fails=", _fails)
	get_tree().quit()
