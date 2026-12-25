extends Node
## Save — persistent state for Luli (autoload): language, difficulty, progress.

const PATH := "user://luli_save.json"
## TEST BUILD (0.23.1-test): the "Android Test Unlock" export preset sets
## this custom feature tag. It is a runtime-only overlay: every level is
## selectable on the map and late-game companions behave as unlocked, but
## the persistent save is never advanced by test play (see save_game()).
## The normal "Android" preset does not carry the tag, so release
## progression is unchanged. The CLI arg exists for automated tests.
const TEST_UNLOCK_FEATURE := "luli_test_unlock_all"
const TEST_UNLOCK_ARG := "--luli-test-unlock-all"
var test_unlock_all := false   # runtime only, never persisted
var _test_save_snapshot := {}  # save as loaded at startup (test builds)

var lang := ""
var difficulty := "easy"
var unlocked := 0            # highest level index available on the map
var chapter1_done := false
var ch1_banner_seen := false   # v0.8.0: chapter-1 celebration banner on the map
var dog_unlocked := false      # v0.9.0: the freed dog follows the hero (chapter 2)
var dog_pieces := {}           # v0.9.0: cage puzzle pieces ("11", "13", "15")
var chapter2_done := false     # v0.9.0
var ch2_banner_seen := false   # v0.9.0: chapter-2 celebration banner on the map
var chapter3_done := false     # v0.18.0
var ch3_banner_seen := false   # v0.18.0: chapter-3 celebration banner on the map
var boss_gate_done := false    # v0.20.0: fate+riddle gate before the giant-spider arena (once)
var chapter4_done := false     # v0.23.0
var ch4_banner_seen := false   # v0.23.0: chapter-4 celebration banner on the map
var ending := ""               # v0.23.0: "dawn" | "twilight" | "shadow"
var mercy_choice := ""         # v0.23.0: "mercy" | "kill" (final spider)
var final_checkpoint := ""     # v0.23.0: last final-level checkpoint stage reached
var box_hint_seen := false     # v0.9.0: one-time grab-a-box hint
var fate_light := 0
var fate_seen := 0
var intro_seen := false
var story_seen := false     # v0.16.0: opening story cinematic (Anas & Luli)
var diamonds := {}           # "level_idx" -> true, the optional shrine diamond
var has_weapon := true       # v0.7.2: weapon from the start (v0.7's earn-at-L4 made levels impassable)
var fate_answers := {}        # v0.18.3: "level_idx" -> 0/1, persisted fate choices
var resume_level := -1        # v0.18.3: mid-level resume (checkpoint or start)
var resume_x := 0.0
var resume_deaths := 0
var hearts := 3               # v0.21.0 (Muhammad): collected hearts = spare lives, persist across levels
const HEARTS_START := 3
const HEARTS_MAX := 9

func _ready() -> void:
	test_unlock_all = OS.has_feature(TEST_UNLOCK_FEATURE) \
		or OS.get_cmdline_user_args().has(TEST_UNLOCK_ARG) \
		or OS.get_cmdline_args().has(TEST_UNLOCK_ARG)
	load_game()
	_capture_test_snapshot()

func _capture_test_snapshot() -> void:
	_test_save_snapshot = _save_dict().duplicate(true)

## Highest level index selectable on the map. In a test build that is the
## last level; `unlocked` itself (real progress) is left untouched.
func effective_frontier(level_count: int) -> int:
	if level_count <= 0:
		return 0
	return (level_count - 1) if test_unlock_all else mini(unlocked, level_count - 1)

func is_level_selectable(idx: int, level_count: int) -> bool:
	return idx >= 0 and idx <= effective_frontier(level_count)

## The dog is freed in level 17 (idx 16). Test builds jumping straight to
## level 18+ (idx 17+) get the companion those levels assume, without
## persisting dog_unlocked; levels 1-17 keep their designed dog state so
## the cage puzzle itself stays testable.
func effective_dog_unlocked(level_idx: int) -> bool:
	return dog_unlocked or (test_unlock_all and level_idx >= 17)

## Cage pieces count as owned in test builds so the level-17 cage can be
## opened when jumping straight to it; the real pieces are not written.
func effective_dog_piece(key: String) -> bool:
	return dog_pieces.has(key) or test_unlock_all

func effective_dog_pieces_count() -> int:
	var n := 0
	for k in ["11", "13", "15"]:
		if effective_dog_piece(k):
			n += 1
	return n

func load_game() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	# v0.18.3: corrupted/truncated save falls back to defaults, never crashes.
	if parsed is Dictionary:
		var d: Dictionary = parsed
		lang = String(d.get("lang", ""))
		difficulty = String(d.get("difficulty", "easy"))
		unlocked = int(d.get("unlocked", 0))
		chapter1_done = bool(d.get("chapter1_done", false))
		ch1_banner_seen = bool(d.get("ch1_banner_seen", false))
		dog_unlocked = bool(d.get("dog_unlocked", false))
		dog_pieces = d.get("dog_pieces", {}) if d.get("dog_pieces", {}) is Dictionary else {}
		chapter2_done = bool(d.get("chapter2_done", false))
		ch2_banner_seen = bool(d.get("ch2_banner_seen", false))
		chapter3_done = bool(d.get("chapter3_done", false))
		ch3_banner_seen = bool(d.get("ch3_banner_seen", false))
		boss_gate_done = bool(d.get("boss_gate_done", false))
		chapter4_done = bool(d.get("chapter4_done", false))
		ch4_banner_seen = bool(d.get("ch4_banner_seen", false))
		ending = String(d.get("ending", ""))
		mercy_choice = String(d.get("mercy_choice", ""))
		final_checkpoint = String(d.get("final_checkpoint", ""))
		box_hint_seen = bool(d.get("box_hint_seen", false))
		fate_light = int(d.get("fate_light", 0))
		fate_seen = int(d.get("fate_seen", 0))
		intro_seen = bool(d.get("intro_seen", false))
		story_seen = bool(d.get("story_seen", false))
		diamonds = d.get("diamonds", {}) if d.get("diamonds", {}) is Dictionary else {}
		fate_answers = d.get("fate_answers", {}) if d.get("fate_answers", {}) is Dictionary else {}
		resume_level = int(d.get("resume_level", -1))
		resume_x = float(d.get("resume_x", 0.0))
		resume_deaths = clampi(int(d.get("resume_deaths", 0)), 0, 2)
		hearts = clampi(int(d.get("hearts", HEARTS_START)), 0, HEARTS_MAX)
		has_weapon = true  # v0.7.2: always armed; overrides any v0.7 save that stored false

func _save_dict() -> Dictionary:
	return {
		"lang": lang,
		"difficulty": difficulty,
		"unlocked": unlocked,
		"chapter1_done": chapter1_done,
		"ch1_banner_seen": ch1_banner_seen,
		"dog_unlocked": dog_unlocked,
		"dog_pieces": dog_pieces,
		"chapter2_done": chapter2_done,
		"ch2_banner_seen": ch2_banner_seen,
		"chapter3_done": chapter3_done,
		"ch3_banner_seen": ch3_banner_seen,
		"boss_gate_done": boss_gate_done,
		"chapter4_done": chapter4_done,
		"ch4_banner_seen": ch4_banner_seen,
		"ending": ending,
		"mercy_choice": mercy_choice,
		"final_checkpoint": final_checkpoint,
		"box_hint_seen": box_hint_seen,
		"fate_light": fate_light,
		"fate_seen": fate_seen,
		"intro_seen": intro_seen,
		"story_seen": story_seen,
		"diamonds": diamonds,
		"has_weapon": has_weapon,
		"fate_answers": fate_answers,
		"resume_level": resume_level,
		"resume_x": resume_x,
		"resume_deaths": resume_deaths,
		"hearts": hearts,
	}

func save_game() -> void:
	var d := _save_dict()
	# TEST BUILD: test play must never advance the real save. Completing a
	# late level, freeing the dog, fate answers, diamonds, hearts, resume
	# and endings all stay in memory for the session; the file keeps the
	# progress exactly as it was when the test build was first launched.
	# Only language/difficulty preferences may persist.
	if test_unlock_all and not _test_save_snapshot.is_empty():
		d = _test_save_snapshot.duplicate(true)
		d["lang"] = lang
		d["difficulty"] = difficulty
	# v0.18.3: write-then-rename so a kill mid-write cannot corrupt the save.
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()
		DirAccess.rename_absolute(tmp, PATH)

func set_resume(level: int, x: float, deaths: int) -> void:
	resume_level = level
	resume_x = x
	resume_deaths = clampi(deaths, 0, 2)
	save_game()

func clear_resume() -> void:
	resume_level = -1
	resume_x = 0.0
	resume_deaths = 0
	hearts = HEARTS_START
	save_game()

## v0.21.0: hearts are a lives inventory. Collecting adds one (cap 9);
## a fatal hit spends one instead of counting toward the 3-death restart.
func add_heart() -> bool:
	if hearts >= HEARTS_MAX:
		return false
	hearts += 1
	save_game()
	return true

func consume_heart() -> bool:
	if hearts <= 0:
		return false
	hearts -= 1
	save_game()
	return true

## v0.18.3 (Muhammad): replay from the beginning. Language and difficulty
## are preferences, not progress, so they survive the reset.
func reset_progress() -> void:
	unlocked = 0
	chapter1_done = false
	ch1_banner_seen = false
	dog_unlocked = false
	dog_pieces = {}
	chapter2_done = false
	ch2_banner_seen = false
	chapter3_done = false
	ch3_banner_seen = false
	boss_gate_done = false
	chapter4_done = false
	ch4_banner_seen = false
	ending = ""
	mercy_choice = ""
	final_checkpoint = ""
	box_hint_seen = false
	fate_light = 0
	fate_seen = 0
	fate_answers = {}
	intro_seen = false
	story_seen = false
	diamonds = {}
	has_weapon = true
	resume_level = -1
	resume_x = 0.0
	resume_deaths = 0
	save_game()
