extends Node
## v0.22.1 visual verification on the player path: butterfly cage from
## the ground approach, from the branch at cage height (Muhammad's
## screenshot position), after release from the branch, and the boat
## with a single seated hero + after heart-death respawn ashore.
var g: Node
const OUT := "/tmp/luli-v0221-shots/"
func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout
func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + name + ".png")
	print("SHOT ", name)
func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x)
	g.set("_feet", feet)
	g.set("_on_floor", true)
	g.set("_vy", 0.0)
	g.set("_vx", 0.0)
	g.set("_support", "ground")
	g.set("_alive", true)
	(g.get("_hero") as Node2D).position = Vector2(x, feet)
	var cam := g.get("_cam") as Camera2D
	cam.position.x = clampf(x + 260.0, 960.0, float(g.get("_world_w")) - 960.0)
func _park_all() -> void:
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats", "_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
			if (e as Dictionary).get("spr") != null:
				((e as Dictionary)["spr"] as Node2D).visible = false
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.dog_unlocked = false
	Save.dog_pieces = {"11": true, "13": true}
	Save.hearts = 3
	Save.has_weapon = true
	g = get_parent()
	await _wait(0.3)
	# 1: ground approach to the cage/lever (player path)
	g.start_level(13)
	await _wait(0.5)
	_park_all()
	_place(1750.0)
	await _wait(0.9)
	await _shot("01_butterfly_cage_ground_approach")
	# 2: on the branch at cage height — Muhammad's screenshot position
	_place(2060.0, 640.0)
	g.set("_support", "platform")
	await _wait(0.9)
	await _shot("02_butterfly_cage_from_branch")
	# 3: attack from the branch frees them; power HUD + flutter
	g.call("_strike")
	await _wait(0.8)
	_place(2050.0, 640.0)
	g.set("_support", "platform")
	await _wait(0.7)
	await _shot("03_butterfly_released_power_hud")
	# 4: boat — single seated hero
	Save.dog_unlocked = true
	Save.hearts = 3
	g.start_level(14)  # Sunken Logs boat, no cave backdrop
	await _wait(0.5)
	_park_all()
	_place(2540.0)
	await _wait(0.3)
	var ev := InputEventScreenTouch.new()
	ev.index = 1
	ev.position = Vector2(1500, 500)
	ev.pressed = true
	g.call("_unhandled_input", ev)
	await _wait(1.6)
	var evr := InputEventScreenTouch.new()
	evr.index = 1
	evr.position = Vector2(1500, 500)
	evr.pressed = false
	g.call("_unhandled_input", evr)
	(g.get("_hud") as Node).set("hint_t", 0.0)
	(g.get("_end_label") as Label).modulate.a = 0.0
	(g.get("_cam") as Camera2D).position = Vector2(clampf(float(g.get("_px")) + 200.0, 960.0, float(g.get("_world_w")) - 960.0), 540.0)
	await _wait(0.25)
	await _shot("04_boat_single_seated_hero")
	# 5: die aboard with a heart -> respawn ashore, single standing hero
	g.set("_invuln_t", 0.0)
	g.call("_die", true)
	await _wait(1.6)
	var ev2 := InputEventScreenTouch.new()
	ev2.index = 1
	ev2.position = Vector2(1500, 500)
	ev2.pressed = false
	g.call("_unhandled_input", ev2)
	(g.get("_hud") as Node).set("hint_t", 0.0)
	(g.get("_end_label") as Label).modulate.a = 0.0
	(g.get("_cam") as Camera2D).position = Vector2(clampf(float(g.get("_px")) + 260.0, 960.0, float(g.get("_world_w")) - 960.0), 540.0)
	await _wait(0.6)
	await _shot("05_boat_death_respawn_ashore")
	print("SHOTS DONE")
	get_tree().quit()
