extends Node2D
## Luli v0.6 — the diamond shrine puzzles: three drawn mini-games (no Controls).
## Mode 0: light-sequence memory. Mode 1: symbol order. Mode 2: sliding tiles.

signal solved
signal closed

var font: Font
var active := false
var mode := 0
var _t := 0.0
var _state := ""
var _sfx := {}

# sequence mode
var _seq: Array = []
var _show_i := 0
var _show_t := 0.0
var _lit := -1
var _prog := 0
# symbol mode
var _clue: Array = []
var _shake := 0.0
# tiles mode
var _tiles: Array = []
var _moves := 0

const STONE_X := [660.0, 860.0, 1060.0, 1260.0]
const STONE_Y := 560.0
const STONE_R := 78.0
const STONE_COLS := [Color(0.85, 0.6, 0.2), Color(0.2, 0.65, 0.6), Color(0.5, 0.4, 0.85), Color(0.85, 0.35, 0.45)]
const GLYPH_COLS := [Color(0.95, 0.8, 0.4), Color(0.85, 0.9, 1.0), Color(0.45, 0.7, 1.0), Color(1.0, 0.55, 0.25)]

func _tr(key: String) -> String:
	return Data.s(key, Save.lang if Save.lang != "" else "ar")

func _mk(path: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	add_child(p)
	return p

func _ready() -> void:
	_sfx["blip"] = _mk("res://audio/sfx_blip.wav", -10.0)
	_sfx["win"] = _mk("res://audio/sfx_win.wav", -8.0)
	_sfx["fail"] = _mk("res://audio/sfx_fail.wav", -10.0)
	visible = false

func _blip(pitch: float) -> void:
	var p: AudioStreamPlayer = _sfx["blip"]
	p.pitch_scale = pitch
	p.play()

func open_puzzle(m: int, level_idx: int) -> void:
	mode = m
	active = true
	visible = true
	_t = 0.0
	if mode == 0:
		var len_ := 4 if level_idx < 6 else 5
		_seq.clear()
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in len_:
			_seq.append(rng.randi_range(0, 3))
		_state = "show"
		_show_i = 0
		_show_t = 0.6
		_lit = -1
		_prog = 0
	elif mode == 1:
		_clue = [0, 1, 2, 3]
		_clue.shuffle()
		_prog = 0
		_state = "input"
	else:
		_tiles = [1, 2, 3, 4, 5, 6, 7, 8, 0]
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var last := -1
		for i in 10:
			var e := _tiles.find(0)
			var opts: Array = []
			for j in 9:
				if j != e and j != last and _adjacent(e, j):
					opts.append(j)
			var pick: int = opts[rng.randi_range(0, opts.size() - 1)]
			_tiles[e] = _tiles[pick]
			_tiles[pick] = 0
			last = e
		_moves = 0
		_state = "input"
	queue_redraw()

func _adjacent(a: int, b: int) -> bool:
	var ax := a % 3
	var ay := a / 3
	var bx := b % 3
	var by := b / 3
	return absi(ax - bx) + absi(ay - by) == 1

func _close() -> void:
	active = false
	visible = false
	emit_signal("closed")

func _finish() -> void:
	_state = "done"
	_show_t = 1.0
	(_sfx["win"] as AudioStreamPlayer).play()

# ------------------------------------------------------------------ drawing

func _text(txt: String, center: Vector2, size: int, color: Color) -> void:
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, center + Vector2(-w / 2.0, size * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _glyph(kind: int, c: Vector2, r: float, col: Color) -> void:
	if kind == 0:  # moon
		draw_circle(c, r, col)
		draw_circle(c + Vector2(r * 0.45, -r * 0.25), r * 0.82, Color(0.03, 0.045, 0.09))
	elif kind == 1:  # star
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2.0 + float(i) * PI / 5.0
			var rad := r if i % 2 == 0 else r * 0.45
			pts.append(c + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, col)
	elif kind == 2:  # drop
		draw_circle(c + Vector2(0, r * 0.25), r * 0.72, col)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-r * 0.62, r * 0.35), c + Vector2(r * 0.62, r * 0.35), c + Vector2(0, -r)]), col)
	else:  # flame
		draw_circle(c + Vector2(0, r * 0.2), r * 0.75, col)
		draw_circle(c + Vector2(0, -r * 0.45), r * 0.42, col)
		draw_circle(c + Vector2(0, r * 0.3), r * 0.38, Color(0.98, 0.85, 0.45))

func _draw() -> void:
	if not active or font == null:
		return
	_text(_tr("puzzle_title"), Vector2(960, 92), 46, Color(0.95, 0.8, 0.4))
	var hint := "puzzle_seq" if mode == 0 else ("puzzle_sym" if mode == 1 else "puzzle_tiles")
	_text(_tr(hint), Vector2(960, 152), 28, Color(1, 1, 1, 0.8))
	# exit button
	draw_circle(Vector2(1820, 92), 46, Color(0.05, 0.07, 0.13, 0.9))
	draw_arc(Vector2(1820, 92), 46, 0, TAU, 40, Color(0.95, 0.8, 0.4, 0.8), 3.0, true)
	draw_line(Vector2(1802, 74), Vector2(1838, 110), Color(1, 1, 1, 0.9), 5.0, true)
	draw_line(Vector2(1838, 74), Vector2(1802, 110), Color(1, 1, 1, 0.9), 5.0, true)
	var shake_x := sin(_t * 60.0) * 7.0 if _shake > 0.0 else 0.0
	if mode == 0 or mode == 1:
		for i in 4:
			var c := Vector2(STONE_X[i] + shake_x, STONE_Y)
			var base: Color = STONE_COLS[i] if mode == 0 else Color(0.1, 0.12, 0.2)
			var col := base.darkened(0.45)
			if mode == 0 and _lit == i:
				col = base
				draw_circle(c, STONE_R + 16, Color(base, 0.25))
			if mode == 0 and _state == "wrong":
				col = Color(0.5, 0.12, 0.12)
			draw_circle(c, STONE_R, col)
			draw_arc(c, STONE_R, 0, TAU, 40, Color(1, 1, 1, 0.25), 2.5, true)
			if mode == 1:
				_glyph(i, c, 44, GLYPH_COLS[i])
		if mode == 0:
			# progress dots
			for i in _seq.size():
				var col := Color(0.95, 0.8, 0.4) if i < _prog else Color(1, 1, 1, 0.25)
				draw_circle(Vector2(960 + (float(i) - float(_seq.size() - 1) / 2.0) * 44.0, 760), 11, col)
		else:
			# clue strip
			for i in 4:
				var c := Vector2(810 + i * 100, 300)
				var done := i < _prog
				draw_circle(c, 40, Color(0.08, 0.1, 0.18, 0.9))
				_glyph(int(_clue[i]), c, 26, GLYPH_COLS[int(_clue[i])] if not done else Color(0.95, 0.8, 0.4, 0.35))
	else:
		var cell := 168.0
		var gap := 10.0
		var ox := 960.0 - (cell * 3 + gap * 2) / 2.0
		var oy := 580.0 - (cell * 3 + gap * 2) / 2.0
		for j in 9:
			var v := int(_tiles[j])
			var cx := ox + (j % 3) * (cell + gap)
			var cy := oy + (j / 3) * (cell + gap)
			var r := Rect2(cx, cy, cell, cell)
			if v == 0:
				draw_rect(r, Color(0.02, 0.03, 0.06, 0.9))
			else:
				draw_rect(r, Color(0.09, 0.12, 0.22, 0.97))
				draw_rect(r, Color(0.95, 0.8, 0.4, 0.5), false, 2.5)
				_text(str(v), r.get_center(), 64, Color(0.95, 0.88, 0.7))
	if _state == "done":
		_text(_tr("diamond_get"), Vector2(960, 900), 40, Color(0.6, 0.95, 1.0))

# ------------------------------------------------------------------ input + flow

func _tap(pos: Vector2) -> void:
	if pos.distance_to(Vector2(1820, 92)) <= 58.0:
		_close()
		return
	if _state == "done":
		return
	if mode == 0:
		if _state != "input":
			return
		for i in 4:
			if pos.distance_to(Vector2(STONE_X[i], STONE_Y)) <= STONE_R + 12.0:
				if i == int(_seq[_prog]):
					_prog += 1
					_lit = i
					_show_t = 0.3
					_blip(0.9 + float(i) * 0.13)
					if _prog >= _seq.size():
						_finish()
				else:
					_state = "wrong"
					_show_t = 0.8
					(_sfx["fail"] as AudioStreamPlayer).play()
				queue_redraw()
				return
	elif mode == 1:
		if _state != "input":
			return
		for i in 4:
			if pos.distance_to(Vector2(STONE_X[i], STONE_Y)) <= STONE_R + 12.0:
				if i == int(_clue[_prog]):
					_prog += 1
					_blip(0.9 + float(i) * 0.13)
					if _prog >= 4:
						_finish()
				else:
					_prog = 0
					_shake = 0.45
					(_sfx["fail"] as AudioStreamPlayer).play()
				queue_redraw()
				return
	else:
		if _state != "input":
			return
		var cell := 168.0
		var gap := 10.0
		var ox := 960.0 - (cell * 3 + gap * 2) / 2.0
		var oy := 580.0 - (cell * 3 + gap * 2) / 2.0
		var e := _tiles.find(0)
		for j in 9:
			var r := Rect2(ox + (j % 3) * (cell + gap), oy + (j / 3) * (cell + gap), cell, cell)
			if r.has_point(pos) and _adjacent(e, j):
				_tiles[e] = _tiles[j]
				_tiles[j] = 0
				_moves += 1
				_blip(0.7)
				var ok := true
				for k in 8:
					if int(_tiles[k]) != k + 1:
						ok = false
				if ok:
					_finish()
				queue_redraw()
				return

func _input(event: InputEvent) -> void:
	if not active:
		return
	# v0.7: one physical tap arrives twice on Android (real touch + emulated mouse,
	# device == -1). Counting both made every second stone read as "wrong" and the
	# sequence restarted forever — ignore emulated events entirely.
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.device == -1:
			return
		if t.pressed:
			_tap(t.position)
	elif event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.device == -1:
			return
		if m.button_index == MOUSE_BUTTON_LEFT and m.pressed:
			_tap(m.position)

func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	if _shake > 0.0:
		_shake -= delta
	if mode == 0:
		if _state == "show":
			_show_t -= delta
			if _show_t <= 0.0:
				if _lit >= 0:
					_lit = -1
					_show_t = 0.25
				elif _show_i < _seq.size():
					_lit = int(_seq[_show_i])
					_blip(0.9 + float(_lit) * 0.13)
					_show_i += 1
					_show_t = 0.7
				else:
					_state = "input"
					_prog = 0
					_show_i = 0
		elif _state == "wrong":
			_show_t -= delta
			if _show_t <= 0.0:
				_state = "show"
				_show_i = 0
				_show_t = 0.5
				_lit = -1
				_prog = 0
		elif _state == "input" and _lit >= 0:
			_show_t -= delta
			if _show_t <= 0.0:
				_lit = -1
	if _state == "done":
		_show_t -= delta
		if _show_t <= 0.0:
			active = false
			visible = false
			emit_signal("solved")
	queue_redraw()
