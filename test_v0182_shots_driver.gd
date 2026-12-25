extends Node
var mn: Node
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/luli-shots/" + n + ".png")
	print("SHOT ", n)
func _ready() -> void:
	Save.lang = "ar"; Save.difficulty = "easy"; Save.story_seen = true
	Save.intro_seen = true; Save.unlocked = 29; Save.has_weapon = true; Save.dog_unlocked = true
	mn = get_parent()
	await _wait(0.7)
	await _shot("v0182_map_mtn")
	# mountain level with pit + colored dog beside hero
	mn._start_level(23)
	await _wait(0.8)
	var g: Node = mn.get("_game")
	g.set("_px", 1080.0)
	var dog: Dictionary = g.get("_dog")
	if not dog.is_empty():
		dog["x"] = 920.0
		dog["y"] = 980.0
	(g.get("_cam") as Camera2D).position.x = 1500.0
	await _wait(0.5)
	await _shot("v0182_mtn_pit_dog")
	# dog mid-jump over the pit (level 20 pit at 2100)
	g.start_level(20)
	await _wait(0.8)
	for key in ["_bats", "_ghosts", "_walkers", "_spiders", "_eagles"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
	g.set("_px", 2550.0)
	g.set("_feet", 980.0)
	dog = g.get("_dog")
	dog["x"] = 1850.0
	dog["y"] = 980.0
	dog["mode"] = "follow"
	dog["air"] = false
	dog["vy"] = 0.0
	(g.get("_cam") as Camera2D).position.x = 2200.0
	var t := 0.0
	while t < 3.0:
		await _wait(0.05)
		t += 0.05
		if bool(dog.get("air", false)) and float(dog["y"]) < 860.0:
			break
	await _shot("v0182_dog_midjump")
	# boat: dog sitting beside hero (level 17 water/boat)
	g.start_level(17)
	await _wait(0.8)
	var boat: Dictionary = g.get("_boat")
	if not boat.is_empty():
		g.set("_px", float(boat["x"]))
		g.set("_feet", 980.0)
		await _wait(1.2)
		(g.get("_cam") as Camera2D).position.x = float(boat["x"]) + 200.0
		await _wait(0.4)
		await _shot("v0182_boat_dog")
	print("V0182 SHOTS DONE")
	get_tree().quit()
