extends Node
## v0.18.1 screenshot driver (run under xvfb): map AR/EN, level HUD
## AR/EN, intro scene AR/EN — check no mixed language / overlaps.

var mn: Node

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/luli-shots/" + name + ".png")
	print("SHOT ", name, " ", img.get_size())

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/luli-shots")
	Save.lang = "ar"
	Save.difficulty = "hard"
	Save.story_seen = true
	Save.intro_seen = true
	Save.unlocked = 29
	Save.has_weapon = true
	Save.dog_unlocked = true
	mn = get_parent()
	await _wait(0.6)
	await _shot("v0181_map_ar")
	mn._on_map_set_lang("en")
	await _wait(0.6)
	await _shot("v0181_map_en")
	mn._start_level(23)
	await _wait(0.8)
	await _shot("v0181_level_en")
	mn._on_exit_to_menu()
	await _wait(0.5)
	mn._on_map_set_lang("ar")
	await _wait(0.6)
	mn._start_level(23)
	await _wait(0.8)
	await _shot("v0181_level_ar")
	mn._on_exit_to_menu()
	await _wait(0.5)
	mn._play_intro(-1)
	await _wait(1.2)
	await _shot("v0181_intro_ar")
	var st: Node = mn.get("_story")
	if st != null:
		st.call("finish")
	await _wait(0.5)
	mn._on_map_set_lang("en")
	await _wait(0.6)
	mn._play_intro(-1)
	await _wait(1.2)
	await _shot("v0181_intro_en")
	print("ALL LANG SHOTS DONE")
	get_tree().quit()
