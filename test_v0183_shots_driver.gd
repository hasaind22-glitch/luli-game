extends Node
var mn: Node
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/luli-shots/" + n + ".png")
	print("SHOT ", n)
func _ready() -> void:
	Save.lang = "ar"; Save.difficulty = "hard"; Save.story_seen = true
	Save.intro_seen = true; Save.unlocked = 26; Save.has_weapon = true; Save.dog_unlocked = true
	Save.clear_resume()
	mn = get_parent()
	await _wait(0.8)
	await _shot("v0183_map_anas_dog")
	var m: Node = mn.get("_map")
	m.call("_do_action", "reset")
	await _wait(0.4)
	await _shot("v0183_reset_confirm")
	m.call("_do_action", "reset_cancel")
	mn._start_level(26)
	await _wait(0.8)
	var g: Node = mn.get("_game")
	g.call("_toggle_pause")
	await _wait(0.4)
	await _shot("v0183_pause_restart")
	print("V0183 SHOTS DONE")
	get_tree().quit()
