extends Node2D
## Draws the map's world-space elements (ground, stones, signs, web, prompt).
## Lives as the LAST child of map.gd so it renders above the parallax layers.
## State is read from the parent (map.gd) every draw.

var m: Node
var _dog_tex: Array = []
var _mtn_tex: Texture2D
var _mtn_tex_r: Texture2D

## v0.10.0: the map dog uses the rotoscoped walk frames when available.
func _dog_frames() -> Array:
	if _dog_tex.is_empty():
		var i := 1
		while ResourceLoader.exists("res://assets/dog/walk/walk" + str(i) + ".png"):
			_dog_tex.append(load("res://assets/dog/walk/walk" + str(i) + ".png"))
			i += 1
	return _dog_tex

func _font() -> Font:
	return m.get("_font")

func _text(txt: String, center: Vector2, size: int, color: Color) -> void:
	var f := _font()
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, center + Vector2(-w / 2.0, size * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw() -> void:
	if m == null or _font() == null:
		return
	var time := float(m.get("_time"))
	var near := int(m.get("_near"))
	var frontier := int(m.get("_frontier"))
	var barrier_x := float(m.get("_barrier_x"))
	var gy := 980.0
	# v0.9.0: a pale daylight wash over the chapter-2 stretch of the path
	draw_rect(Rect2(4250, -300, 4800, 1280), Color(0.55, 0.7, 0.9, 0.15))
	# v0.18.2: chapter-3 stretch backdrop is the black textured range
	# (gen_mountains.py), feathered side edges melting into the map sky.
	draw_rect(Rect2(8750, -300, 4500, 1280), Color(0.85, 0.45, 0.25, 0.13))
	if _mtn_tex == null:
		_mtn_tex = load("res://assets/env/mtn_map.png")
		_mtn_tex_r = load("res://assets/env/mtn_map_r.png")
	draw_texture_rect(_mtn_tex, Rect2(8620, gy - 756, 2380, 760), false, Color(1, 1, 1, 0.96))
	draw_texture_rect(_mtn_tex_r, Rect2(11000, gy - 756, 2380, 760), false, Color(1, 1, 1, 0.96))
	# v0.19.0: chapter-4 stretch (nodes 31-40) — cave darkness wash,
	# stalactite silhouettes and a cave mouth at node 31; 32-40 built in v0.23.0
	var cave_x0 := float(m.call("_node_x", 30)) - 330.0
	draw_rect(Rect2(cave_x0, -300, 4800, 1280), Color(0.01, 0.012, 0.025, 0.55))
	var stx := cave_x0 + 120.0
	while stx < cave_x0 + 4600.0:
		var sl := 130.0 + absf(sin(stx * 0.37)) * 190.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(stx - 30, -40), Vector2(stx + 30, -40), Vector2(stx, sl)]),
			Color(0.03, 0.035, 0.05, 0.95))
		stx += 260.0 + absf(sin(stx * 0.11)) * 220.0
	var mx := float(m.call("_node_x", 30))
	draw_colored_polygon(PackedVector2Array([
		Vector2(mx - 150, gy + 4), Vector2(mx - 132, gy - 210), Vector2(mx - 55, gy - 320),
		Vector2(mx + 65, gy - 335), Vector2(mx + 138, gy - 225), Vector2(mx + 155, gy + 4)]),
		Color(0.36, 0.31, 0.24))
	draw_colored_polygon(PackedVector2Array([
		Vector2(mx - 112, gy + 4), Vector2(mx - 100, gy - 175), Vector2(mx - 40, gy - 262),
		Vector2(mx + 48, gy - 272), Vector2(mx + 104, gy - 188), Vector2(mx + 116, gy + 4)]),
		Color(0.004, 0.004, 0.01))
	# ground + dirt path
	draw_rect(Rect2(-600, gy, 18900.0, 220), Color(0.02, 0.025, 0.045))
	draw_rect(Rect2(-600, gy, 18900.0, 9), Color(0.2, 0.15, 0.07, 0.9))
	var gx := -400.0
	while gx < 18100.0:
		var hv := sin(gx * 12.9898) * 43758.5453
		var h := 8.0 + (hv - floorf(hv)) * 14.0
		draw_line(Vector2(gx, gy + 2), Vector2(gx - 3, gy + 2 - h), Color(0.06, 0.1, 0.06), 2.5)
		gx += 90.0 + absf(sin(gx * 0.37)) * 120.0
	# chapter signs
	for ci in 4:
		var i := ci * 10
		var x := float(m.call("_node_x", i))
		draw_rect(Rect2(x - 276, gy - 196, 12, 196), Color(0.12, 0.08, 0.045))
		draw_rect(Rect2(x - 348, gy - 254, 200, 62), Color(0.19, 0.13, 0.065))
		draw_rect(Rect2(x - 348, gy - 254, 200, 6), Color(0.27, 0.19, 0.1))
		_text(String(m.call("_tr", "chapter")) + " " + str(ci + 1), Vector2(x - 248, gy - 223), 27, Color(0.95, 0.85, 0.6))
	# level stones
	for i in 40:
		var x := float(m.call("_node_x", i))
		var built := i < Data.LEVELS.size()
		var completed := built and i < Save.unlocked
		var current := built and i == Save.unlocked
		# TEST BUILD: selectable-but-not-completed stones glow cyan with a
		# ring — clearly open, but never marked completed (no checkmark).
		var test_available := built and Save.test_unlock_all and i <= frontier \
			and not completed and not current
		if current:
			var pulse := 1.0 + sin(time * 3.0) * 0.05
			draw_circle(Vector2(x, gy - 10), 62.0 * pulse, Color(0.95, 0.8, 0.4, 0.12))
		var stone := Color(0.07, 0.08, 0.13)
		var num := Color(1, 1, 1, 0.35)
		if completed:
			stone = Color(0.08, 0.15, 0.09)
			num = Color(0.65, 0.95, 0.65, 0.95)
		elif current:
			stone = Color(0.17, 0.13, 0.05)
			num = Color(0.98, 0.85, 0.45, 1.0)
		elif test_available:
			stone = Color(0.05, 0.16, 0.18)
			num = Color(0.65, 0.98, 1.0, 0.98)
		elif not built:
			stone = Color(0.04, 0.05, 0.09)
			num = Color(1, 1, 1, 0.18)
		if test_available:
			draw_arc(Vector2(x, gy - 8), 54, 0, TAU, 36, Color(0.45, 0.9, 1.0, 0.8), 3.0, true)
		draw_circle(Vector2(x, gy - 8), 44, stone)
		draw_arc(Vector2(x, gy - 8), 44, PI, TAU, 24, Color(1, 1, 1, 0.16), 2.0, true)
		_text(str(i + 1), Vector2(x, gy - 8), 38, num)
		if completed:
			draw_line(Vector2(x - 15, gy - 12), Vector2(x - 4, gy + 1), Color(0.5, 0.95, 0.5), 5.0, true)
			draw_line(Vector2(x - 4, gy + 1), Vector2(x + 17, gy - 24), Color(0.5, 0.95, 0.5), 5.0, true)
		# v0.6: a small cyan diamond above the stone when the level's diamond was collected
		if built and Save.diamonds.has(str(i)):
			var dc := Vector2(x, gy - 78)
			draw_colored_polygon(PackedVector2Array([
				dc + Vector2(0, -13), dc + Vector2(10, 0), dc + Vector2(0, 13), dc + Vector2(-10, 0)]), Color(0.55, 0.9, 1.0))
			draw_colored_polygon(PackedVector2Array([
				dc + Vector2(0, -13), dc + Vector2(10, 0), dc + Vector2(-10, 0)]), Color(0.9, 0.99, 1.0))
	# v0.9.0: the freed dog trots beside the hero on the map
	# v0.10.0: drawn with the rotoscoped walk frames (drawn dog as fallback)
	if Save.dog_unlocked:
		var hx := float(m.get("_px"))
		var face := float(m.get("_face"))
		var dx := hx - face * 82.0
		var bob := sin(time * 2.2) * 1.2
		var frames := _dog_frames()
		if not frames.is_empty():
			var tex := frames[int(time * 8.0) % frames.size()] as Texture2D
			draw_set_transform(Vector2(dx, gy - 77.0 + bob), 0.0, Vector2(face, 1.0))
			draw_texture_rect(tex, Rect2(-59, 0, 118, 77), false, Color(1, 1, 1))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var dcol := Color(0.06, 0.065, 0.11)
			for lx in [-17.0, -6.0, 12.0, 22.0]:
				draw_rect(Rect2(dx + lx - 2.5, gy - 25 + bob, 5, 25), dcol)
			var body := PackedVector2Array()
			for i in 18:
				var a := TAU * float(i) / 18.0
				body.append(Vector2(dx + cos(a) * 28.0, gy - 43 + bob + sin(a) * 15.0))
			draw_colored_polygon(body, dcol)
			draw_circle(Vector2(dx + face * 31.0, gy - 63 + bob), 12.5, dcol)
			draw_colored_polygon(PackedVector2Array([
				Vector2(dx + face * 25.0, gy - 75 + bob), Vector2(dx + face * 31.0, gy - 59 + bob), Vector2(dx + face * 37.0, gy - 73 + bob)]), dcol)
			draw_line(Vector2(dx - face * 26.0, gy - 53 + bob), Vector2(dx - face * 41.0, gy - 67 + bob + sin(time * 5.0) * 3.0), dcol, 4.0, true)
	# spider-web barrier (hidden in test builds: nothing is locked)
	if Save.test_unlock_all:
		_draw_prompt(near, gy, time)
		return
	var bx := barrier_x
	for k in range(-3, 4):
		draw_line(Vector2(bx + float(k) * 17.0, gy - 330), Vector2(bx - float(k) * 9.0, gy), Color(0.62, 0.68, 0.78, 0.55), 2.0)
	for r in 5:
		var y := gy - 290.0 + float(r) * 62.0
		var sag := 16.0 - float(r) * 2.0
		var pts := PackedVector2Array()
		for s in 9:
			var fx := bx - 55.0 + float(s) * 13.75
			pts.append(Vector2(fx, y + sin(float(s) / 8.0 * PI) * sag))
		draw_polyline(pts, Color(0.62, 0.68, 0.78, 0.5), 2.0, true)
	# v0.23.0: all 40 levels built — no "coming soon" sign for chapter 4.
	_draw_prompt(near, gy, time)

func _draw_prompt(near: int, gy: float, time: float) -> void:
	# prompt above the near stone
	if near >= 0:
		var x := float(m.call("_node_x", near))
		var lname := String(Data.LEVELS[near].get("name_en" if Save.lang == "en" else "name_ar", ""))
		var w := maxf(230.0, _font().get_string_size(lname, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 52.0)
		var bob := sin(time * 2.4) * 5.0
		var cy := gy - 252.0 + bob
		draw_rect(Rect2(x - w / 2.0, cy - 31, w, 62), Color(0.05, 0.07, 0.13, 0.94))
		draw_rect(Rect2(x - w / 2.0, cy - 31, w, 4), Color(0.95, 0.8, 0.4, 0.85))
		_text(lname, Vector2(x, cy), 30, Color(1, 1, 1, 0.97))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 13, cy + 44), Vector2(x + 13, cy + 44), Vector2(x, cy + 62)]), Color(0.95, 0.8, 0.4, 0.9))
