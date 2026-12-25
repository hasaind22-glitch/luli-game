extends Node
## Regression driver: opening story cinematic (v0.16.0, Anas & Luli) +
## the v0.8.0 touch-leak rules. While the story is on screen no touch,
## level start, or language toggle may act underneath it; narration
## follows the game language (Arabic in ar mode, English in en mode);
## tap advances, skip finishes, seen-flag persists, replay works.

var mn: Node

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _push(x: float, y: float, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 3
	ev.position = get_viewport().get_final_transform() * Vector2(x, y)
	ev.pressed = pressed
	get_viewport().push_input(ev)

func _tap(x: float, y: float) -> void:
	_push(x, y, true)
	await _wait(0.08)
	_push(x, y, false)
	await _wait(0.08)

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.intro_seen = true    # old video seen — story must still show once
	Save.story_seen = false
	Save.unlocked = 0
	mn = get_parent()
	await _wait(0.4)
	_check("map_created", mn.get("_map") != null)
	mn._start_level(0)   # first level -> story cinematic plays
	await _wait(0.2)
	var st: Node = mn.get("_story")
	_check("story_playing", st != null)
	_check("story_lang_ar", st != null and String(st.get("lang")) == "ar")
	_check("story_scene0", st != null and int(st.get("scene_idx")) == 0)
	var mp: Node = mn.get("_map")
	_check("map_frozen_under_story", mp == null or (not mp.is_processing_unhandled_input() and not mp.is_processing()))
	# attacks during the story: another level start, a language toggle
	mn._start_level(5)
	mn._on_map_toggle_lang()
	_check("no_game_under_story", mn.get("_game") == null)
	_check("pending_level_intact", int(mn.get("_pending_level")) == 0)
	_check("lang_unchanged_under_story", Save.lang == "ar")
	# tap advances scenes (after the 0.45s opening guard)
	await _wait(0.5)
	await _tap(960, 500)
	_check("tap_advances_scene", st != null and is_instance_valid(st) and int(st.get("scene_idx")) == 1)
	_check("tap_no_game_leak", mn.get("_game") == null)
	await _tap(960, 500)
	await _tap(960, 500)
	await _tap(960, 500)
	_check("reaches_final_scene", is_instance_valid(st) and int(st.get("scene_idx")) == 4)
	# final tap finishes -> pending level starts, seen-flag set
	await _tap(960, 500)
	await _wait(0.4)
	_check("game_starts_after_story", mn.get("_game") != null)
	_check("story_seen_set", Save.story_seen)
	# seen story does not replay on level 1 start
	mn._on_exit_to_menu()
	await _wait(0.3)
	mn._start_level(0)
	await _wait(0.3)
	_check("story_not_replayed_when_seen", mn.get("_story") == null and mn.get("_game") != null)
	mn._on_exit_to_menu()
	await _wait(0.3)
	# replay path in English: narration language follows the setting
	Save.lang = "en"
	var mp2: Node = mn.get("_map")
	mn._play_intro(-1)
	await _wait(0.2)
	var st2: Node = mn.get("_story")
	_check("replay_story_up", st2 != null)
	_check("story_lang_en", st2 != null and String(st2.get("lang")) == "en")
	_check("replay_map_frozen", mp2 != null and is_instance_valid(mp2) and not mp2.is_processing_unhandled_input() and not mp2.is_processing())
	mn._start_level(3)
	_check("replay_no_game_under_story", mn.get("_game") == null and mn.get("_story") != null)
	# skip button finishes replay and restores the map
	await _wait(0.5)
	await _tap(1788, 990)
	await _wait(0.3)
	_check("skip_finishes_story", mn.get("_story") == null)
	_check("replay_map_restored", mp2 != null and is_instance_valid(mp2) and mp2.is_processing_unhandled_input())
	_check("skip_no_game_started", mn.get("_game") == null)
	print("ALL INTRO TESTS DONE")
	get_tree().quit()
