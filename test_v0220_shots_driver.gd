extends Node
var g: Node
const OUT := "/tmp/luli-v0220-shots/"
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
	(g.get("_hero") as Node2D).position = Vector2(x, feet)
	var cam := g.get("_cam") as Camera2D
	cam.position.x = clampf(x + 260.0, 960.0, float(g.get("_world_w")) - 960.0)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.dog_unlocked = false
	Save.dog_pieces = {"11": true}
	Save.hearts = 3
	Save.has_weapon = true
	g = get_parent()
	await _wait(0.3)
	g.start_level(10)
	await _wait(0.5)
	_place(1050.0)
	await _wait(0.8)
	await _shot("01_cave11_entrance")
	g.call("_cave_enter", false)
	await _wait(0.6)
	_place(2300.0, 1460.0)
	await _wait(0.8)
	await _shot("02_cave11_inside")
	g.start_level(13)
	await _wait(0.5)
	_place(1780.0)
	await _wait(0.6)
	await _shot("03_butterfly_cage")
	_place(1920.0)
	await _wait(0.3)
	g.call("_strike")
	await _wait(0.7)
	_place(2150.0)
	await _wait(0.5)
	await _shot("04_butterfly_power")
	g.start_level(12)
	await _wait(0.5)
	_place(1350.0)
	await _wait(0.6)
	await _shot("05_dog_cage_sign")
	print("SHOTS DONE")
	get_tree().quit()
