extends Node2D
## Luli walkable forest map: the hero walks the path between level stones.
## All UI is drawn with primitives (no Controls) — see map_ui.gd.

signal start_level(idx)
signal set_lang(lang)
signal replay_intro
signal progress_reset

const GROUND_Y := 980.0
const ENV_SCALE := 4.6
const WORLD_W := 17700.0
const NODE_X0 := 420.0
const NODE_DX := 430.0
const SPEED := 330.0

var _font: Font
var _layers: Array = []
var _cam: Camera2D
var _hero: AnimatedSprite2D
var _ui: Node2D
var _ui_layer: CanvasLayer
var _world_draw: Node2D
var _px := 0.0
var _face := 1.0
var _touches := {}
var _near := -1
var _time := 0.0
var _step_t := 0.0
var _step_alt := false
var _frontier := 0
var _barrier_x := 0.0
var _celebrate := false   # v0.8.0: chapter-1-complete banner showing
var _celebrate2 := false  # v0.9.0: chapter-2-complete banner showing
var _celebrate3 := false  # v0.18.0: chapter-3-complete banner showing
var _celebrate4 := false  # v0.23.0: chapter-4-complete banner showing
var _sfx := {}

func set_ui_visible(v: bool) -> void:
	visible = v
	if _ui_layer:
		_ui_layer.visible = v
	# v0.8.0: while hidden (intro video playing) the map must not walk or
	# react to touches — invisible Node2D still receives _unhandled_input,
	# which let touches start a level underneath the video (screen mess).
	set_process(v)
	set_process_unhandled_input(v)

func _node_x(i: int) -> float:
	return NODE_X0 + float(i) * NODE_DX

func _tr(key: String) -> String:
	return Data.s(key, Save.lang if Save.lang != "" else "ar")

func _circle(r: float, cx := 0.0, cy := 0.0, squash := 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r * squash))
	return pts

func _radial_tex(inner: Color, outer: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_color(1, outer)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t

func _add_anim(sf: SpriteFrames, anim: String, folder: String, pattern: String, count: int, fps: float, loop: bool) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for i in range(1, count + 1):
		var tex: Texture2D = load(folder + "/" + (pattern % i) + ".png")
		sf.add_frame(anim, tex)

func _make_player(path: String, vol: float, loop := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var stream: AudioStream = load(path)
	if loop and stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).set("loop_mode", 1)
	p.stream = stream
	p.volume_db = vol
	add_child(p)
	return p

func _ready() -> void:
	_font = Data.font()
	# TEST BUILD: frontier = last level (all stones selectable), but the
	# hero still starts at the player's real progress stone.
	_frontier = Save.effective_frontier(Data.LEVELS.size())
	_barrier_x = _node_x(_frontier) + 265.0
	_px = _node_x(mini(Save.unlocked, Data.LEVELS.size() - 1))
	_build_sky()
	_build_parallax()
	_build_hero()
	_build_barrier_spider()
	_world_draw = Node2D.new()
	_world_draw.set_script(load("res://map_world.gd"))
	_world_draw.set("m", self)
	add_child(_world_draw)
	_cam = Camera2D.new()
	_cam.position = Vector2(clampf(_px, 960.0, WORLD_W - 960.0), 540.0)
	add_child(_cam)
	_cam.make_current()
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 20
	add_child(_ui_layer)
	_ui = Node2D.new()
	_ui.set_script(load("res://map_ui.gd"))
	_ui.set("font", _font)
	_ui_layer.add_child(_ui)
	# v0.8.0: celebrate finishing chapter 1 once, instead of a silent map
	_celebrate = not Save.test_unlock_all and Save.chapter1_done and not Save.ch1_banner_seen
	_ui.set("celebrate", _celebrate)
	# v0.9.0: same for chapter 2 (chapter 1's banner takes precedence)
	_celebrate2 = not Save.test_unlock_all and Save.chapter2_done and not Save.ch2_banner_seen and not _celebrate
	_ui.set("celebrate2", _celebrate2)
	# v0.18.0: same for chapter 3
	_celebrate3 = not Save.test_unlock_all and Save.chapter3_done and not Save.ch3_banner_seen and not _celebrate and not _celebrate2
	_ui.set("celebrate3", _celebrate3)
	_celebrate4 = not Save.test_unlock_all and Save.chapter4_done and not Save.ch4_banner_seen and not _celebrate and not _celebrate2 and not _celebrate3
	_ui.set("celebrate4", _celebrate4)
	Ads.set_context("map")
	_make_player("res://audio/amb_wind_loop.ogg", -21.0, true).play()
	_sfx["step1"] = _make_player("res://audio/sfx_step1.wav", -23.0)
	_sfx["step2"] = _make_player("res://audio/sfx_step2.wav", -23.0)
	queue_redraw()

func _build_sky() -> void:
	var sky := Polygon2D.new()
	sky.polygon = PackedVector2Array([
		Vector2(-600, -300), Vector2(WORLD_W + 600, -300),
		Vector2(WORLD_W + 600, GROUND_Y + 40), Vector2(-600, GROUND_Y + 40)])
	sky.color = Color(0.02, 0.035, 0.08)
	sky.z_index = -100
	add_child(sky)

func _layer_tiles(tex: Texture2D, span: float, tint: Color) -> Node2D:
	var node := Node2D.new()
	var tw: float = float(tex.get_width()) * ENV_SCALE
	var th: float = float(tex.get_height()) * ENV_SCALE
	var x := -240.0
	while x < span:
		var s := Sprite2D.new()
		s.texture = tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.modulate = tint
		s.scale = Vector2(ENV_SCALE, ENV_SCALE)
		s.position = Vector2(x + tw / 2.0, GROUND_Y + 100.0 - th / 2.0)
		node.add_child(s)
		x += tw
	return node

func _build_parallax() -> void:
	var specs := [
		{ "f": 0.15, "tex": "res://assets/env/far.png", "tint": Color(0.5, 0.6, 0.88) },
		{ "f": 0.4, "tex": "res://assets/env/mid1.png", "tint": Color(0.42, 0.5, 0.78) },
		{ "f": 0.68, "tex": "res://assets/env/mid2.png", "tint": Color(0.3, 0.36, 0.62) },
	]
	for s in specs:
		var tex: Texture2D = load(s["tex"])
		var span: float = 1920.0 + (WORLD_W - 1920.0) * float(s["f"]) + 600.0
		var node := _layer_tiles(tex, span, s["tint"])
		add_child(node)
		_layers.append({ "node": node, "f": s["f"] })
	var far: Node2D = _layers[0]["node"]
	var halo := Sprite2D.new()
	halo.texture = _radial_tex(Color(0.85, 0.9, 1.0, 0.5), Color(0.85, 0.9, 1.0, 0.0))
	halo.position = Vector2(1150, 300)
	halo.scale = Vector2(4.4, 4.4)
	far.add_child(halo)
	var moon := Polygon2D.new()
	moon.polygon = _circle(95.0)
	moon.color = Color(0.93, 0.96, 1.0)
	moon.position = Vector2(1150, 300)
	far.add_child(moon)

func _build_hero() -> void:
	_hero = AnimatedSprite2D.new()
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "idle", "res://assets/hero/idle", "idle%d", 6, 6.0, true)
	_add_anim(sf, "run", "res://assets/hero/run", "run%d", 14, 12.0, true)
	_hero.sprite_frames = sf
	# v0.18.3 (Muhammad: «انس مخفي هنا»): _world_draw is added AFTER the
	# hero and paints opaque mountains/ground over him; the dog survived
	# only because it is drawn inside _world_draw itself. Lift Anas above.
	_hero.z_index = 20
	_hero.scale = Vector2(3.2, 3.2)
	_hero.offset = Vector2(0, -27.0)
	_hero.position = Vector2(_px, GROUND_Y)
	add_child(_hero)
	_hero.play("idle")

func _build_barrier_spider() -> void:
	if Save.test_unlock_all:
		return  # TEST BUILD: no locked frontier, no barrier spider
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "walk", "res://assets/spider", "spider%d", 4, 9.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(3.4, 3.4)
	spr.flip_v = true
	spr.position = Vector2(_barrier_x, 430)
	add_child(spr)
	spr.play("walk")
	var thread := Line2D.new()
	thread.width = 2.0
	thread.default_color = Color(0.62, 0.68, 0.78, 0.8)
	thread.points = PackedVector2Array([Vector2(_barrier_x, 40), Vector2(_barrier_x, 404)])
	add_child(thread)

# ---------------------------------------------------------------- input + loop

func _unhandled_input(event: InputEvent) -> void:
	# v0.8.0: the celebration banner swallows one tap and dismisses
	if _celebrate or _celebrate2 or _celebrate3 or _celebrate4:
		if (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) \
				or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
			if _celebrate:
				_celebrate = false
				_ui.set("celebrate", false)
				Save.ch1_banner_seen = true
			elif _celebrate2:
				_celebrate2 = false
				_ui.set("celebrate2", false)
				Save.ch2_banner_seen = true
			elif _celebrate3:
				_celebrate3 = false
				_ui.set("celebrate3", false)
				Save.ch3_banner_seen = true
			else:
				_celebrate4 = false
				_ui.set("celebrate4", false)
				Save.ch4_banner_seen = true
			Save.save_game()
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			var action := String(_ui.call("action_at", t.position))
			if action != "":
				_do_action(action)
			elif not _test_tap_teleport(t.position):
				_touches[t.index] = { "x": t.position.x }
		else:
			_touches.erase(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _touches.has(d.index):
			(_touches[d.index] as Dictionary)["x"] = d.position.x
	elif event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed:
				var action := String(_ui.call("action_at", m.position))
				if action != "":
					_do_action(action)
				elif not _test_tap_teleport(m.position):
					_touches[-1] = { "x": m.position.x }
			else:
				_touches.erase(-1)
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and (k.keycode == KEY_ENTER or k.keycode == KEY_F):
			if _near >= 0:
				emit_signal("start_level", _near)

## TEST BUILD ONLY: tapping a level stone walks/teleports the hero onto
## it, so any of the 40 levels can be reached without a 50-second walk
## across the whole map. Normal builds never take this path.
func _test_tap_teleport(screen_pos: Vector2) -> bool:
	if not Save.test_unlock_all or _cam == null:
		return false
	if screen_pos.y < 760.0:
		return false
	var world_x := _cam.position.x - 960.0 + screen_pos.x
	var idx := roundi((world_x - NODE_X0) / NODE_DX)
	if idx < 0 or idx > _frontier:
		return false
	if absf(world_x - _node_x(idx)) > 170.0:
		return false
	_px = _node_x(idx)
	_face = 1.0
	return true

func _do_action(action: String) -> void:
	if action.begins_with("house_dismiss:"):
		Ads.dismiss_house_ad(action.trim_prefix("house_dismiss:"))
		_ui.queue_redraw()
	elif action.begins_with("house_open:"):
		Ads.open_house_ad(action.trim_prefix("house_open:"))
	elif action == "enter":
		if _near >= 0:
			emit_signal("start_level", _near)
	elif action == "lang_ar":
		emit_signal("set_lang", "ar")
	elif action == "lang_en":
		emit_signal("set_lang", "en")
	elif action == "intro":
		emit_signal("replay_intro")
	elif action == "reset":
		_ui.set("confirm_reset", true)
		_ui.queue_redraw()
	elif action == "reset_cancel":
		_ui.set("confirm_reset", false)
		_ui.queue_redraw()
	elif action == "reset_confirm":
		_ui.set("confirm_reset", false)
		Save.reset_progress()
		emit_signal("progress_reset")
	elif action.begins_with("diff_"):
		var i := int(action.trim_prefix("diff_"))
		Save.difficulty = Data.DIFF_ORDER[i]
		Save.save_game()
		_ui.queue_redraw()

func _touch_dir() -> int:
	var d := 0
	for k in _touches.keys():
		var x := float((_touches[k] as Dictionary)["x"])
		d += -1 if x < 960.0 else 1
	return clampi(d, -1, 1)

func _process(delta: float) -> void:
	_time += delta
	_ui.set("t", _time)
	var dir := _touch_dir()
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		dir = 1
	elif Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		dir = -1
	if dir != 0:
		_face = float(dir)
		_px = clampf(_px + float(dir) * SPEED * delta, 120.0, _barrier_x)
		if _hero.animation != "run":
			_hero.play("run")
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.28
			_step_alt = not _step_alt
			var p: AudioStreamPlayer = _sfx["step1" if _step_alt else "step2"]
			if p:
				p.play()
	else:
		if _hero.animation != "idle":
			_hero.play("idle")
	_hero.flip_h = _face < 0.0
	_hero.position = Vector2(_px, GROUND_Y)
	# v0.6: dead-zone camera — the hero walks inside the world, the world does not slide under him
	var want := _cam.position.x
	if _px > _cam.position.x + 250.0:
		want = _px - 250.0
	elif _px < _cam.position.x - 250.0:
		want = _px + 250.0
	var cam_x: float = clampf(want, 960.0, WORLD_W - 960.0)
	_cam.position.x = lerpf(_cam.position.x, cam_x, delta * 2.8)
	for l in _layers:
		(l["node"] as Node2D).position.x = -_cam.position.x * float(l["f"]) + 960.0 * float(l["f"])
	_near = -1
	for i in range(_frontier + 1):
		if absf(_px - _node_x(i)) < 54.0:
			_near = i
			break
	_ui.set("enter_visible", _near >= 0)
	_ui.queue_redraw()
	if _world_draw:
		_world_draw.queue_redraw()
