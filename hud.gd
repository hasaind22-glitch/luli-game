extends Node2D
## Luli v0.6 HUD (drawn, no Controls): lives hearts, diamond counter, control hint.

var font: Font
var deaths := 0
var hearts := 3   # v0.21.0: spare-life inventory count (heart icon xN)
var heart_pulse := 0.0
var diamonds := 0
var hint_t := 0.0
var hint_text := ""
# v0.10.1: the level title is DRAWN here (single render path), not a Label —
# on Muhammad's RTL-locale phone the old centered Label rendered garbled/
# doubled, while every drawn HUD text (hearts, counter, hint) renders clean.
var title_text := ""
var title_t := 0.0
const TITLE_DUR := 3.0
# v0.10.1: diamond counter moved DOWN from y=52: if a device ever mirrors
# the pause Control to the top-right (RTL layout), it occupies y 20..84 —
# the counter band (y 104..154) can no longer collide with it in any layout.
const COUNTER_RECT := Rect2(1740, 104, 160, 50)
# v0.7.6: floating direction indicators — appear at the finger's touch point
# (semi-transparent) only while that direction is held; hidden otherwise.
# v0.20.0: giant-spider boss health bar (top-centre, minimal)
var boss_frac := -1.0   # <0 hides the bar
var power_frac := -1.0  # v0.22.0 butterfly power timer, <0 hides
var dog_pieces := -1    # v0.22.0 dog freedom pieces 0..3, <0 hides
var boss_name := ""
var ind_l: Variant = null
var ind_r: Variant = null
var _pos_l := Vector2.ZERO
var _pos_r := Vector2.ZERO
var _a_l := 0.0
var _a_r := 0.0

func _heart(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c + Vector2(-s * 0.32, -s * 0.18), s * 0.42, col)
	draw_circle(c + Vector2(s * 0.32, -s * 0.18), s * 0.42, col)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-s * 0.68, -s * 0.02), c + Vector2(s * 0.68, -s * 0.02), c + Vector2(0, s * 0.85)]), col)

func _diamond(c: Vector2, s: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -s), c + Vector2(s * 0.7, 0), c + Vector2(0, s), c + Vector2(-s * 0.7, 0)]), col)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -s), c + Vector2(s * 0.7, 0), c + Vector2(-s * 0.7, 0)]), Color(1, 1, 1, 0.35))

func _arrow_btn(c: Vector2, left: bool, a: float) -> void:
	draw_circle(c, 74.0, Color(0.05, 0.07, 0.13, 0.5 * a))
	draw_arc(c, 74.0, 0, TAU, 44, Color(1, 1, 1, 0.7 * a), 3.0, true)
	var d := 1.0 if left else -1.0
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(d * 26, -30), c + Vector2(d * 26, 30), c + Vector2(-d * 22, 0)]),
		Color(1, 1, 1, 0.95 * a))

func _draw() -> void:
	if _a_l > 0.02:
		_arrow_btn(_pos_l, true, _a_l)
	if _a_r > 0.02:
		_arrow_btn(_pos_r, false, _a_r)
	# v0.21.0: hearts inventory (top-left, under the pause button) — one
	# big heart + xN count; small pips under it show the 3-death rule
	# that only applies once hearts run out.
	var pulse := 1.0 + heart_pulse * 0.35
	_heart(Vector2(72, 132), 30.0 * pulse, Color(0.92, 0.3, 0.38) if hearts > 0 else Color(1, 1, 1, 0.22))
	if font != null:
		draw_string(font, Vector2(112, 148), "×" + str(hearts), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1.0, 0.82, 0.85) if hearts > 0 else Color(1, 1, 1, 0.45))
	for i in 3:
		var col := Color(1, 1, 1, 0.55) if i >= deaths else Color(0.9, 0.25, 0.3, 0.9)
		draw_circle(Vector2(56 + i * 34, 184), 7.0, col)
	# diamond counter (top-right, lowered in v0.10.1 — see COUNTER_RECT)
	_diamond(Vector2(1852, 128), 17.0, Color(0.55, 0.9, 1.0))
	if font != null:
		var txt := str(diamonds)
		draw_string(font, Vector2(1796 - font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x, 140), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(0.85, 0.95, 1.0))
	# v0.22.0: butterfly power timer — golden bar under the hearts
	if power_frac >= 0.0:
		draw_rect(Rect2(44, 206, 264, 20), Color(0.02, 0.02, 0.05, 0.72))
		draw_rect(Rect2(48, 210, 256, 12), Color(0.3, 0.24, 0.08, 0.9))
		draw_rect(Rect2(48, 210, 256 * clampf(power_frac, 0.0, 1.0), 12), Color(0.98, 0.8, 0.3))
		# v0.22.1: drawn butterfly + seconds left (the emoji glyph is not
		# in the Arabic font and rendered as nothing on Muhammad's phone)
		draw_circle(Vector2(58, 240), 11.0, Color(0.35, 0.85, 1.0, 0.95))
		draw_circle(Vector2(80, 240), 11.0, Color(0.35, 0.85, 1.0, 0.95))
		draw_circle(Vector2(61, 254), 8.0, Color(0.2, 0.65, 0.95, 0.95))
		draw_circle(Vector2(77, 254), 8.0, Color(0.2, 0.65, 0.95, 0.95))
		draw_rect(Rect2(67, 230, 4, 30), Color(0.05, 0.05, 0.08, 0.95))
		if font != null:
			draw_string(font, Vector2(100, 254), str(int(ceil(power_frac * 20.0))) + "s", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.9, 0.55, 0.98))
	# v0.22.0: dog freedom progress — 3 golden key slots under the hearts
	if dog_pieces >= 0:
		var dy := 296.0 if power_frac >= 0.0 else 216.0
		draw_rect(Rect2(44, dy - 24, 220, 44), Color(0.02, 0.02, 0.05, 0.66))
		for i in 3:
			var kc := Color(1.0, 0.82, 0.3) if i < dog_pieces else Color(1, 1, 1, 0.22)
			draw_circle(Vector2(78 + i * 52, dy - 8), 13.0, kc)
			draw_rect(Rect2(75 + i * 52, dy + 2, 6, 14), kc)
			draw_rect(Rect2(81 + i * 52, dy + 10, 10, 5), kc)
		if font != null:
			draw_string(font, Vector2(196, dy + 4), str(dog_pieces) + "/3", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.88, 0.55))
	# v0.20.0: boss health bar — name + thin crimson bar, top-centre
	if boss_frac >= 0.0 and font != null:
		var bw := 760.0
		var bx := 960.0 - bw / 2.0
		draw_rect(Rect2(bx - 4, 174, bw + 8, 22), Color(0.02, 0.02, 0.05, 0.78))
		draw_rect(Rect2(bx, 178, bw, 14), Color(0.25, 0.08, 0.1, 0.9))
		draw_rect(Rect2(bx, 178, bw * clampf(boss_frac, 0.0, 1.0), 14), Color(0.85, 0.16, 0.2))
		draw_rect(Rect2(bx, 178, bw * clampf(boss_frac, 0.0, 1.0), 5), Color(1.0, 0.45, 0.4))
		if boss_name != "":
			var nw := font.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
			draw_string(font, Vector2(960 - nw / 2, 168), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.85, 0.8, 0.95))
	# level title card (v0.10.1: drawn, single path — replaces the old Label)
	if title_t > 0.0 and font != null and title_text != "":
		var elapsed := TITLE_DUR - title_t
		var a := 0.9 * minf(minf(clampf(elapsed / 0.6, 0.0, 1.0), clampf(title_t / 0.8, 0.0, 1.0)), 1.0)
		var tw := font.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		draw_string(font, Vector2(960 - tw / 2, 112), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1, 1, 1, a))
	# control hint at level start
	if hint_t > 0.0 and font != null:
		var a := clampf(hint_t, 0.0, 1.0)
		var w := font.get_string_size(hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		draw_rect(Rect2(960 - w / 2 - 30, 918, w + 60, 64), Color(0.03, 0.05, 0.1, 0.75 * a))
		draw_string(font, Vector2(960 - w / 2, 962), hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1, 1, 1, 0.92 * a))

func _process(delta: float) -> void:
	if heart_pulse > 0.0:
		heart_pulse = maxf(heart_pulse - delta * 2.2, 0.0)
	if hint_t > 0.0:
		hint_t -= delta
	if title_t > 0.0:
		title_t -= delta
	if ind_l is Vector2:
		_pos_l = ind_l
	if ind_r is Vector2:
		_pos_r = ind_r
	var step := 6.0 * delta
	_a_l = move_toward(_a_l, 1.0 if ind_l != null else 0.0, step)
	_a_r = move_toward(_a_r, 1.0 if ind_r != null else 0.0, step)
	queue_redraw()
