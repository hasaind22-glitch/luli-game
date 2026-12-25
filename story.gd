extends Node2D
## v0.16.0 (Muhammad): opening story cinematic — brother Anas and sister
## Luli lost in the forest, living there, creatures kidnap Luli, and the
## rescue journey begins. In-engine silhouette scenes (reuses hero/Luli/
## ghost art) instead of the old intro video, so narration follows the
## game language: Arabic text in Arabic mode, English in English mode.
## Tap advances, auto-advances, skip always visible. All touches are
## consumed in _input so nothing leaks into the map/game underneath.

signal finished

const W := 1920.0
const H := 1080.0
const GROUND := 884.0
const DUR := [7.0, 7.0, 6.5, 7.5, 7.0]
const SKIP_RECT := Rect2(1690, 948, 196, 84)

const TEXTS := {
	"ar": [
		"في غابةٍ لا تنتهي أشجارها، ضاع أخٌ وأخته:\nأنس ولولي.",
		"لم يجدا طريق العودة، فصارت الغابة بيتهما…\nعاشا فيها على ضوء القمر وصوت الريح.",
		"وفي ليلةٍ ساكنة، ظهرت عيونٌ في الظلام…\nمخلوقات الغابة جاءت.",
		"خطفت المخلوقات لولي من بين يدي أخيها،\nواختفت بها في العتمة.",
		"وهنا تبدأ رحلة أنس\nلإنقاذ لولي.",
	],
	"en": [
		"In a forest with no end to its trees,\na brother and sister were lost: Anas and Luli.",
		"They never found the way home, so the forest\nbecame their home… they lived by moonlight and wind.",
		"Then one silent night, eyes appeared in the dark…\nthe creatures of the forest had come.",
		"The creatures snatched Luli from her brother's arms\nand vanished with her into the darkness.",
		"And here begins Anas's journey\nto rescue Luli.",
	],
}

var lang := "ar"
var scene_idx := 0
var _t := 0.0            # time inside current scene
var _total := 0.0
var _done := false
var _font: Font
var _hero: AnimatedSprite2D
var _luli: AnimatedSprite2D
var _ghosts: Array[AnimatedSprite2D] = []
var _amb: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _stars: Array[Vector2] = []
var _eyes: Array[Vector2] = []
var _flies: Array[Vector2] = []
var _glow_tex: GradientTexture2D

func setup(p_lang: String) -> void:
	lang = p_lang if TEXTS.has(p_lang) else "ar"

func _ready() -> void:
	_font = Data.font()  # v0.18.1: Latin fallback installed centrally
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in 130:
		_stars.append(Vector2(rng.randf() * W, rng.randf() * 560.0))
	for i in 9:
		_eyes.append(Vector2(140.0 + rng.randf() * 1640.0, 300.0 + rng.randf() * 380.0))
	for i in 26:
		_flies.append(Vector2(500.0 + rng.randf() * 920.0, 560.0 + rng.randf() * 300.0))
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	_glow_tex = GradientTexture2D.new()
	_glow_tex.gradient = grad
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(1.0, 0.5)
	_glow_tex.width = 256
	_glow_tex.height = 256
	_hero = _mk_sprite([["idle", "res://assets/hero/idle", "idle%d", 6, 6.0],
		["run", "res://assets/hero/run", "run%d", 14, 12.0],
		["crouch", "res://assets/hero/crouch", "crouch%d", 3, 5.0]])
	_hero.offset = Vector2(0, -27)
	# v0.17.0 (Muhammad): Luli is a real character like Anas, not a shadow
	_luli = _mk_sprite([["idle", "res://assets/luli/idle", "idle%d", 4, 5.0],
		["walk", "res://assets/luli/walk", "walk%d", 8, 9.0],
		["reach", "res://assets/luli/reach", "reach%d", 6, 8.0],
		["carried", "res://assets/luli/carried", "carried%d", 4, 9.0],
		["happy", "res://assets/luli/happy", "happy%d", 4, 7.0]])
	_luli.offset = Vector2(0, -24)
	_luli.z_index = 5  # in front of the ghosts carrying her
	for i in 3:
		var g := _mk_sprite([["float", "res://assets/ghost", "Ghost%d", 4, 6.0]])
		g.modulate = Color(0.75, 0.85, 1.0, 0.0)
		_ghosts.append(g)
	_amb = AudioStreamPlayer.new()
	var s: AudioStream = load("res://audio/amb_crickets_loop.ogg")
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).set("loop_mode", 1)
	_amb.stream = s
	_amb.volume_db = -26.0
	add_child(_amb)
	_amb.play()
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	_enter_scene(0)

func _mk_sprite(anims: Array) -> AnimatedSprite2D:
	var sp := AnimatedSprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for a in anims:
		var aname: String = a[0]
		sf.add_animation(aname)
		sf.set_animation_speed(aname, float(a[4]))
		sf.set_animation_loop(aname, true)
		for i in range(1, int(a[3]) + 1):
			sf.add_frame(aname, load("%s/%s.png" % [a[1], String(a[2]) % i]))
	sp.sprite_frames = sf
	add_child(sp)
	return sp

func _play_sfx(path: String, db: float) -> void:
	_sfx.stream = load(path)
	_sfx.volume_db = db
	_sfx.play()

func _enter_scene(i: int) -> void:
	scene_idx = i
	_t = 0.0
	if i == 2:
		_play_sfx("res://audio/pro_ghost_wail.ogg", -14.0)
	elif i == 3:
		_play_sfx("res://audio/sfx_sting.wav", -10.0)

func advance() -> void:
	if _done:
		return
	if scene_idx >= DUR.size() - 1:
		finish()
	else:
		_enter_scene(scene_idx + 1)

func finish() -> void:
	if _done:
		return
	_done = true
	emit_signal("finished")

func _input(event: InputEvent) -> void:
	# Consume every touch/click while the story is up (v0.8.0 lesson:
	# nothing may leak to the map or into gameplay when it starts).
	var pos := Vector2(-1, -1)
	var pressed := false
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.device == -1:
			return
		pos = t.position
		pressed = t.pressed
	elif event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.device == -1 or m.button_index != MOUSE_BUTTON_LEFT:
			return
		pos = m.position
		pressed = m.pressed
	else:
		return
	get_viewport().set_input_as_handled()
	if not pressed or _done:
		return
	# ignore the very first moments so the tap that opened the story
	# (map enter button) cannot skip scene 1
	if _total < 0.45:
		return
	if SKIP_RECT.has_point(pos):
		finish()
	else:
		advance()

func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_total += delta
	if _t >= DUR[scene_idx]:
		advance()
	_pose()
	queue_redraw()

# ------------------------------------------------------------- posing

func _pose() -> void:
	var p := clampf(_t / DUR[scene_idx], 0.0, 1.0)
	_hero.modulate.a = 1.0
	_luli.modulate.a = 1.0
	for g in _ghosts:
		g.modulate.a = 0.0
	match scene_idx:
		0:  # lost: small figures walk slowly among huge trees
			var x := lerpf(760.0, 980.0, p)
			_hero.position = Vector2(x, GROUND)
			_hero.scale = Vector2(2.0, 2.0)
			_hero.flip_h = false
			_set_anim(_hero, "run")
			_luli.position = Vector2(x - 120.0, GROUND)
			_luli.scale = Vector2(1.85, 1.85)
			_luli.flip_h = false
			_set_anim(_luli, "walk")
		1:  # living in the forest: campfire, shelter, fireflies
			_hero.position = Vector2(860, GROUND)
			_hero.scale = Vector2(2.4, 2.4)
			_hero.flip_h = false
			_set_anim(_hero, "idle")
			_luli.position = Vector2(1060, GROUND)
			_luli.scale = Vector2(2.2, 2.2)
			_luli.flip_h = true
			_set_anim(_luli, "idle")
		2:  # creatures come: eyes + ghosts closing in, fire dies
			_hero.position = Vector2(900, GROUND)
			_hero.scale = Vector2(2.4, 2.4)
			_hero.flip_h = true
			_set_anim(_hero, "idle")
			_luli.position = Vector2(1010, GROUND)
			_luli.scale = Vector2(2.2, 2.2)
			_luli.flip_h = true
			_set_anim(_luli, "reach")
			for i in _ghosts.size():
				var g := _ghosts[i]
				var from_x: float = [180.0, 1740.0, 1500.0][i]
				var to_x: float = [640.0, 1300.0, 1180.0][i]
				g.position = Vector2(lerpf(from_x, to_x, p),
					620.0 + i * 60.0 + sin(_total * 2.2 + i * 2.0) * 16.0)
				g.scale = Vector2(3.4, 3.4)
				g.flip_h = from_x > 960.0
				g.modulate.a = clampf(p * 1.6, 0.0, 0.92)
				_set_anim(g, "float")
		3:  # kidnapped: Luli lifted away, Anas runs, too late, kneels
			var lift := clampf((p - 0.10) / 0.72, 0.0, 1.0)
			lift = lift * lift * (3.0 - 2.0 * lift)
			_luli.position = Vector2(lerpf(1010.0, 1480.0, lift),
				lerpf(GROUND, 380.0, lift) + sin(_total * 6.0) * 6.0)
			var ls := lerpf(2.2, 1.15, lift)
			_luli.scale = Vector2(ls, ls)
			_luli.flip_h = true
			_luli.modulate.a = 1.0 - clampf((lift - 0.88) / 0.12, 0.0, 1.0)
			_set_anim(_luli, "carried")
			for i in _ghosts.size():
				var g := _ghosts[i]
				g.position = _luli.position + Vector2(-170.0 + i * 170.0,
					-40.0 + sin(_total * 3.0 + i * 2.1) * 14.0)
				g.scale = Vector2(3.4, 3.4)
				g.flip_h = false
				g.modulate.a = 0.92 * (1.0 - clampf((lift - 0.9) / 0.1, 0.0, 1.0))
				_set_anim(g, "float")
			if p < 0.55:
				_hero.position = Vector2(lerpf(900.0, 1180.0, p / 0.55), GROUND)
				_set_anim(_hero, "run")
			else:
				_hero.position = Vector2(1180, GROUND)
				_set_anim(_hero, "crouch")
			_hero.scale = Vector2(2.4, 2.4)
			_hero.flip_h = false
		4:  # alone, sets out with lantern light toward the right
			_luli.modulate.a = 0.0
			var x := lerpf(700.0, 1180.0, clampf(p * 1.15, 0.0, 1.0))
			_hero.position = Vector2(x, GROUND)
			_hero.scale = Vector2(2.8, 2.8)
			_hero.flip_h = false
			_set_anim(_hero, "run" if p < 0.85 else "idle")

func _set_anim(sp: AnimatedSprite2D, aname: String) -> void:
	if sp.animation != aname or not sp.is_playing():
		sp.play(aname)

# ------------------------------------------------------------- drawing

func _glow(center: Vector2, radius: float, col: Color) -> void:
	# soft radial falloff — plain draw_circle glows showed hard disc edges
	draw_texture_rect(_glow_tex,
		Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0),
		false, col)

func _fade() -> float:
	var d: float = DUR[scene_idx]
	return clampf(minf(_t / 0.9, (d - _t) / 0.9), 0.0, 1.0)

func _draw() -> void:
	var f := _fade()
	# sky
	var top := Color(0.012, 0.02, 0.05)
	var bot := Color(0.05, 0.08, 0.16)
	if scene_idx == 4:
		bot = Color(0.16, 0.11, 0.14)  # faint dawn
	for i in 24:
		var c := top.lerp(bot, float(i) / 23.0)
		draw_rect(Rect2(0, H * i / 24.0, W, H / 24.0 + 1.0), c)
	# stars + moon
	for s in _stars:
		var tw := 0.35 + 0.3 * sin(_total * 1.7 + s.x * 0.05)
		draw_circle(s, 1.8, Color(1, 1, 1, tw * f))
	var moon := Vector2(1560, 190)
	_glow(moon, 150.0, Color(0.85, 0.9, 1.0, 0.20 * f))
	draw_circle(moon, 62.0, Color(0.93, 0.96, 1.0, f))
	draw_circle(moon + Vector2(-26, -12), 54.0, Color(0.03, 0.05, 0.11, f))
	# far tree line
	_tree_line(700.0, Color(0.03, 0.06, 0.09, f), 46.0, 0)
	_tree_line(790.0, Color(0.02, 0.04, 0.06, f), 70.0, 7)
	# ground
	draw_rect(Rect2(0, GROUND, W, H - GROUND), Color(0.008, 0.014, 0.02, f))
	draw_rect(Rect2(0, GROUND, W, 4), Color(0.10, 0.16, 0.14, 0.8 * f))
	# huge foreground trunks (scene 1 especially)
	var trunk_a := f * (1.0 if scene_idx == 0 else 0.55)
	for tx in [90.0, 330.0, 1620.0, 1830.0]:
		var wdt := 120.0 if tx < 960.0 else 150.0
		draw_rect(Rect2(tx - wdt / 2.0, -40, wdt, GROUND + 40),
			Color(0.004, 0.008, 0.012, trunk_a))
		draw_circle(Vector2(tx, 60), wdt * 1.5, Color(0.004, 0.01, 0.014, trunk_a))
	if scene_idx == 1 or scene_idx == 2 or scene_idx == 3:
		_draw_camp(f)
	if scene_idx == 2:
		_draw_eyes(f)
	if scene_idx == 4:
		_draw_lantern(f)
	# fog bands
	for i in 3:
		var fy := 700.0 + i * 80.0
		var fx := fmod(_total * (14.0 + i * 7.0) + i * 640.0, W + 900.0) - 450.0
		_glow(Vector2(fx, fy), 420.0, Color(0.75, 0.82, 0.95, 0.10 * f))
		_glow(Vector2(fx + 460.0, fy + 18.0), 340.0, Color(0.75, 0.82, 0.95, 0.09 * f))
	# narration
	_draw_text(f)
	# skip button (always visible, pinned bottom-right)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.38)
	sb.border_color = Color(1, 1, 1, 0.4)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	draw_style_box(sb, SKIP_RECT)
	_center_text(Data.s("skip", lang), SKIP_RECT.get_center(), 34,
		Color(1, 1, 1, 0.85))
	# scene dots
	for i in DUR.size():
		var c := Color(0.95, 0.8, 0.4, 0.95) if i == scene_idx else Color(1, 1, 1, 0.3)
		draw_circle(Vector2(960.0 + (i - 2) * 34.0, 1018), 6.0, c)

func _tree_line(base_y: float, col: Color, hgt: float, seed_off: int) -> void:
	var x := -60.0
	var i := seed_off
	while x < W + 60.0:
		var h := hgt * (0.45 + 0.95 * absf(sin(float(i) * 2.39) * cos(float(i) * 0.83)))
		var wdt := 90.0 + 40.0 * absf(cos(float(i) * 1.71))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - wdt / 2.0, base_y + 190.0),
			Vector2(x, base_y + 190.0 - h - 190.0),
			Vector2(x + wdt / 2.0, base_y + 190.0)]), col)
		x += wdt * (0.5 + 0.3 * absf(sin(float(i) * 1.37)))
		i += 1

func _draw_camp(f: float) -> void:
	# shelter: leaning branches + tarp silhouette left of the fire
	var dark := Color(0.01, 0.02, 0.03, f)
	draw_colored_polygon(PackedVector2Array([
		Vector2(500, GROUND), Vector2(655, GROUND - 185), Vector2(790, GROUND)]), dark)
	draw_line(Vector2(655, GROUND - 185), Vector2(500, GROUND), Color(0.06, 0.09, 0.08, f), 8.0)
	draw_line(Vector2(655, GROUND - 185), Vector2(790, GROUND), Color(0.06, 0.09, 0.08, f), 8.0)
	draw_line(Vector2(655, GROUND - 185), Vector2(655, GROUND), Color(0.05, 0.07, 0.06, f), 6.0)
	# campfire between them; dies down when creatures come
	var fire := 1.0
	if scene_idx == 2:
		fire = clampf(1.0 - _t / DUR[2], 0.12, 1.0)
	elif scene_idx == 3:
		fire = 0.12
	var fp := Vector2(960, GROUND - 6)
	_glow(fp + Vector2(0, -30), 230.0 * fire, Color(1.0, 0.55, 0.2, 0.22 * f * fire))
	for i in 5:
		var fh := (52.0 + 26.0 * sin(_total * 9.0 + i * 1.9)) * fire
		var fx := fp.x - 26.0 + i * 13.0
		var fc := Color(1.0, 0.45 + i * 0.09, 0.12, 0.9 * f)
		draw_colored_polygon(PackedVector2Array([
			Vector2(fx - 11, fp.y), Vector2(fx + 3.0 * sin(_total * 7.0 + i), fp.y - fh),
			Vector2(fx + 11, fp.y)]), fc)
	draw_line(fp + Vector2(-42, 2), fp + Vector2(42, -6), Color(0.09, 0.05, 0.03, f), 9.0)
	draw_line(fp + Vector2(-38, -6), fp + Vector2(40, 3), Color(0.07, 0.04, 0.02, f), 9.0)
	if scene_idx == 1:
		# moon phases: time passing over their forest home
		for i in 5:
			var mp := Vector2(760.0 + i * 100.0, 345.0)
			var lit := clampf(_t / DUR[1] * 5.0 - i, 0.0, 1.0)
			draw_circle(mp, 30.0, Color(0.9, 0.94, 1.0, (0.18 + 0.75 * lit) * f))
			draw_circle(mp + Vector2(lerpf(0.0, -34.0, float(i) / 4.0), 0), 27.0,
				Color(0.02, 0.035, 0.08, f))
		# fireflies
		for i in _flies.size():
			var fl := _flies[i] + Vector2(sin(_total * 0.9 + i * 2.4) * 34.0,
				cos(_total * 1.3 + i * 1.7) * 22.0)
			var a := 0.25 + 0.55 * absf(sin(_total * 1.8 + i * 2.9))
			draw_circle(fl, 4.0, Color(0.85, 1.0, 0.45, a * f))

func _draw_eyes(f: float) -> void:
	var p := clampf(_t / DUR[2], 0.0, 1.0)
	for i in _eyes.size():
		var on := clampf(p * 1.5 - float(i) / _eyes.size(), 0.0, 1.0)
		if on <= 0.0:
			continue
		var e := _eyes[i]
		var blink := 1.0 if fmod(_total * 0.7 + i * 1.31, 3.7) > 0.18 else 0.15
		var col := Color(1.0, 0.25, 0.15, 0.95 * on * f)
		draw_circle(e + Vector2(-13, 0), 5.5 * blink, col)
		draw_circle(e + Vector2(13, 0), 5.5 * blink, col)
		_glow(e, 42.0, Color(1.0, 0.2, 0.1, 0.16 * on * f))

func _draw_lantern(f: float) -> void:
	var hp := _hero.position + Vector2(58, -86)
	var flick := 0.92 + 0.08 * sin(_total * 11.0)
	_glow(hp, 280.0 * flick, Color(1.0, 0.72, 0.35, 0.24 * f))
	draw_circle(hp, 13.0, Color(1.0, 0.82, 0.45, 0.95 * f))
	draw_arc(hp, 17.0, 0, TAU, 24, Color(0.2, 0.14, 0.08, f), 4.0, true)
	# title above the final line
	_center_text(Data.s("title", lang), Vector2(960, 300), 120,
		Color(0.95, 0.8, 0.4, f))

func _draw_text(f: float) -> void:
	# narration fades/rises in; whole-line fade keeps Arabic shaping intact
	var a := clampf(_t / 1.1, 0.0, 1.0) * f
	if a <= 0.01:
		return
	var lines: PackedStringArray = String(TEXTS[lang][scene_idx]).split("\n")
	var y := 150.0 if scene_idx < 4 else 470.0
	y += (1.0 - clampf(_t / 1.1, 0.0, 1.0)) * 26.0
	# soft dark band behind text for readability
	draw_rect(Rect2(260, y - 58, 1400, lines.size() * 64.0 + 36.0),
		Color(0, 0, 0, 0.34 * a))
	for i in lines.size():
		_center_text(lines[i], Vector2(960, y + i * 64.0), 44,
			Color(1, 1, 1, 0.97 * a))

func _center_text(text: String, center: Vector2, size: int, col: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(_font, center + Vector2(-w / 2.0, size * 0.36), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
