extends Node
## Luli shell: language select -> walkable forest map -> intro -> game.

var _font: Font
var _lang_layer: CanvasLayer
var _story_layer: CanvasLayer
var _story: Node2D
var _fade: ColorRect
var _game: Node = null
var _map: Node = null
var _pending_level := 0
var _replay_mode := false
var _music: AudioStreamPlayer
var _music2: AudioStreamPlayer
var _music_track := ""
var _music_tween: Tween

func _ready() -> void:
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	_font = Data.font()
	_build_bg()
	_build_fade()
	_start_music()

## v0.14.2 (Muhammad): beautiful sad music — "The longing" (Ruhinre,
## CC0) is the main theme for the map/menus and chapter 2; "Emotional
## piano loop" (extenz, CC0) is the darker chapter-1 night theme. Two
## persistent players crossfade between them; see CREDITS.md.
const MUSIC_VOL := -12.0

func _make_music_player(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).set("loop_mode", 1)
	p.stream = s
	p.volume_db = -60.0
	add_child(p)
	return p

func _start_music() -> void:
	_music = _make_music_player("res://audio/music_theme.ogg")
	_music2 = _make_music_player("res://audio/music_night.ogg")
	_music_track = "theme"
	_music.volume_db = MUSIC_VOL
	_music.play()
	if Save.lang == "":
		_build_lang_screen()
	else:
		_show_map()

func _set_music(track: String) -> void:
	if track == _music_track:
		return
	var cur := _music if _music_track == "theme" else _music2
	var nxt := _music2 if track == "night" else _music
	_music_track = track
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	nxt.volume_db = -60.0
	if not nxt.playing:
		nxt.play()
	nxt.stream_paused = cur.stream_paused
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(nxt, "volume_db", MUSIC_VOL, 2.2)
	_music_tween.tween_property(cur, "volume_db", -60.0, 2.2)
	_music_tween.chain().tween_callback(cur.stop)

func _on_level_changed(idx: int) -> void:
	_set_music("night" if idx < 10 else "theme")

func _tr(key: String) -> String:
	return Data.s(key, Save.lang if Save.lang != "" else "ar")

# ------------------------------------------------------------------ helpers

func _mk_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	# v0.10.1: pin LTR layout (see game.gd) — RTL locale mirroring must not
	# move shell UI controls away from their designed anchors.
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _style(bg: Color, border: Color, radius: int, bw := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb

func _mk_button(text: String, size: int, bg: Color, border: Color, radius := 18) -> Button:
	var b := Button.new()
	b.layout_direction = Control.LAYOUT_DIRECTION_LTR
	b.text = text
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	b.add_theme_stylebox_override("normal", _style(bg, border, radius))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.12), border, radius))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.15), border, radius))
	b.add_theme_stylebox_override("disabled", _style(Color(0.04, 0.05, 0.09, 0.85), Color(1, 1, 1, 0.12), radius))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.28))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _build_bg() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -5
	add_child(layer)
	var g := Gradient.new()
	g.set_color(0, Color(0.015, 0.025, 0.06))
	g.set_color(1, Color(0.07, 0.1, 0.19))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 64
	tex.height = 512
	var tr := TextureRect.new()
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	layer.add_child(tr)

func _build_fade() -> void:
	var top := CanvasLayer.new()
	top.layer = 40
	add_child(top)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_fade)

func _fade_to(callable: Callable) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.4)
	tw.tween_callback(callable)
	tw.tween_property(_fade, "color:a", 0.0, 0.6)

# ------------------------------------------------------------------ language

func _build_lang_screen() -> void:
	_lang_layer = CanvasLayer.new()
	_lang_layer.layer = 10
	add_child(_lang_layer)
	var title := _mk_label("لولي", 110, Color(0.95, 0.8, 0.4))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-300, 180)
	title.size = Vector2(600, 150)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lang_layer.add_child(title)
	var sub := _mk_label("اختر اللغة  •  Choose your language", 34, Color(1, 1, 1, 0.75))
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-400, 350)
	sub.size = Vector2(800, 60)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lang_layer.add_child(sub)
	var b_ar := _mk_button("العربية", 42, Color(0.08, 0.2, 0.12, 0.9), Color(0.85, 0.64, 0.2, 0.8), 22)
	b_ar.set_anchors_preset(Control.PRESET_CENTER)
	b_ar.position = Vector2(-230, -60)
	b_ar.size = Vector2(460, 104)
	b_ar.pressed.connect(func() -> void: _choose_lang("ar"))
	_lang_layer.add_child(b_ar)
	var b_en := _mk_button("English", 42, Color(0.05, 0.08, 0.16, 0.9), Color(0.85, 0.64, 0.2, 0.8), 22)
	b_en.set_anchors_preset(Control.PRESET_CENTER)
	b_en.position = Vector2(-230, 80)
	b_en.size = Vector2(460, 104)
	b_en.pressed.connect(func() -> void: _choose_lang("en"))
	_lang_layer.add_child(b_en)

func _choose_lang(l: String) -> void:
	Save.lang = l
	Save.save_game()
	_lang_layer.queue_free()
	_lang_layer = null
	_show_map()

# ------------------------------------------------------------------ map

func _show_map() -> void:
	Ads.set_context("map")
	# v0.18.1 (Muhammad's screenshot): map and game must NEVER coexist.
	# A double-tap on «ادخل» used to create a second game node and orphan
	# the first — its PAUSE/JUMP/SHOOT HUD then floated over the map in
	# the OLD language while the map showed the new one (mixed screen).
	if _game != null and is_instance_valid(_game):
		_game.queue_free()
	_game = null
	_set_music("theme")
	if _map != null and is_instance_valid(_map):
		_map.queue_free()
	_map = Node2D.new()
	_map.set_script(load("res://map.gd"))
	add_child(_map)
	_map.connect("start_level", _start_level)
	_map.connect("set_lang", _on_map_set_lang)
	_map.connect("replay_intro", func() -> void: _play_intro(-1))
	_map.connect("progress_reset", _show_map)  # v0.18.3: rebuild map at level 1

func _on_map_set_lang(l: String) -> void:
	# v0.18.1: explicit selector — rebuild the whole map in the chosen
	# language so title, difficulty, level names and banners all switch
	# together; tapping the already-active language is a no-op.
	if _story != null or l == Save.lang:
		return
	Save.lang = l
	Save.save_game()
	_show_map()

func _on_map_toggle_lang() -> void:
	_on_map_set_lang("en" if Save.lang == "ar" else "ar")

# ------------------------------------------------------------------ flow

func _start_level(idx: int) -> void:
	# v0.8.0: never start a level while the intro is on screen
	# v0.18.1: and never twice — a queued-free map can still deliver a
	# second enter tap in the same frame (orphaned-game HUD leak).
	if _story != null or _game != null:
		return
	if idx >= Data.LEVELS.size():
		return
	if _map != null:
		_map.queue_free()
		_map = null
	# TEST BUILD: level 1 opens straight into gameplay; the story stays
	# available from the map's intro-replay button.
	if idx == 0 and not Save.story_seen and not Save.test_unlock_all:
		_play_intro(idx)
	else:
		_create_game(idx)

func _play_intro(then_level: int) -> void:
	# v0.16.0 (Muhammad): opening story cinematic (Anas & Luli) in-engine,
	# narration follows the current game language. The sad main theme
	# keeps playing under it — no pause, no abrupt cut into gameplay.
	_replay_mode = then_level < 0
	_pending_level = maxi(then_level, 0)
	if _map != null and is_instance_valid(_map):
		_map.call("set_ui_visible", false)
	_story_layer = CanvasLayer.new()
	_story_layer.layer = 5
	add_child(_story_layer)
	_story = Node2D.new()
	_story.set_script(load("res://story.gd"))
	_story.call("setup", Save.lang if Save.lang != "" else "ar")
	_story_layer.add_child(_story)
	_story.connect("finished", _intro_done)

func _intro_done() -> void:
	if _story == null:
		return
	_story_layer.queue_free()
	_story = null
	Save.story_seen = true
	Save.intro_seen = true
	Save.save_game()
	if _replay_mode:
		if _map != null and is_instance_valid(_map):
			_map.call("set_ui_visible", true)
		elif _game == null:
			# v0.8.0: only rebuild the map if no game is running underneath
			_show_map()
		return
	_create_game(_pending_level)

func _create_game(idx: int) -> void:
	if _game != null and is_instance_valid(_game):
		_game.queue_free()
	_game = Node2D.new()
	_game.set_script(load("res://game.gd"))
	add_child(_game)
	_game.connect("exit_to_menu", _on_exit_to_menu)
	_game.connect("level_changed", _on_level_changed)
	Ads.set_context("gameplay")
	_game.call("start_level", idx, true)

func _on_exit_to_menu() -> void:
	if _game != null:
		_game.queue_free()
		_game = null
	_show_map()
