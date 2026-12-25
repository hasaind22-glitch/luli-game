extends Node2D
## Luli v0.4 — chapter 1 (10 levels) + systems: touch controls, difficulties,
## checkpoints, riddle gates + fate questions, moving platforms, spikes,
## lever gates, fog, tilt boat, balance log, cocoon rescue finale.

signal exit_to_menu
signal level_changed(idx)

const GROUND_Y := 980.0
const WATER_Y := 948.0
const SPEED := 320.0
const GRAVITY := 2300.0
const JUMP_VEL := -1020.0
const HERO_SCALE := 3.2
const ENV_SCALE := 4.6
const BOX := 92.0
const SPIDER_REST_Y := 430.0
const SPIDER_LOW_Y := 800.0
const MAX_WORLD := 7200.0

var _level_idx := 0
var _cfg: Dictionary = {}
var _world_w := 4200.0
var _end_x := 3980.0
var _diff: Dictionary = {}
var _platforms_rt: Array = []
var _pits: Array = []
var _pit_markers := 0  # v0.14.7: count of pit-visibility edge treatments drawn
var _spikes: Array = []
var _water: Array = []
var _gate_rt := {}
var _log_span: Array = []
var _ckpt_x := 0.0
var _ckpt_on := false

var _world: Node2D
var _dyn: Node2D
var _hero: AnimatedSprite2D
var _flash: Polygon2D
var _cam: Camera2D
var _layers: Array = []
var _fade: ColorRect
var _end_label: Label
var _pause_btn: Button = null
var _fog_root: Node2D = null
var _fog_banks: Array = []
var _cocoon: Node2D = null
var _luli_fig: Node2D = null
var _giant: AnimatedSprite2D = null

var _px := 260.0
var _feet := GROUND_Y
var _vy := 0.0
var _vx := 0.0
var _on_floor := true
var _support := "ground"
var _support_idx := -1
var _face := 1.0
var _alive := true
var _won := false
var _time := 0.0
var _frozen := false

var _attacking := false
var _attack_t := 0.0
var _struck := false
var _attack_cd := 0.0
var _attack_q := false
var _flash_t := 0.0
var _step_t := 0.0
var _step_alt := false
var _pushing := false
var _touches := {}
# v0.14.5 (Muhammad): left half = move left, right half = move right,
# movement responds immediately on touch; jumping is a dedicated button
# on the LEFT side, bottom-left mirroring the attack button (tap-to-jump
# removed, so a movement touch can never trigger an accidental jump).
var _balance := 0.0
var _slip_t := 0.0
var _tilt_test := 0.0
var _tilt_test_on := false

var _spiders: Array = []
var _ghosts: Array = []
var _boxes: Array = []
var _boat := {}
var _boat_deck := 940.0
var _boat_vx := 0.0
var _boat_creak_t := 0.0
# v0.12.0: real boat — the hero boards, sits and rows; drowning animation
var _aboard := false
var _boat_face := 1.0
var _row_spr: AnimatedSprite2D = null
var _oar_spr: AnimatedSprite2D = null
# v0.14.1: real recorded paddle strokes, one per rowing cycle, synced to
# the animation frame where the blade enters the water (Muhammad: the old
# fixed-timer splash + creak sounded like drums)
var _oar_frame_prev := -1
var _oar_variant := 0
# v0.12.1: the dog sits in the boat beside the hero (layered inside the hull)
var _boat_dog_spr: AnimatedSprite2D = null
const DOG_SCALE := 1.65  # v0.18.2: sourced colored husky frames are 90x58 (was 208x136 silhouette at 0.75) — same on-screen size
const BOAT_HULL_SCALE := 0.6325  # v0.12.2: hull 15% bigger than v0.12.1 (0.55)
var _drowning := false
var _drown_y := WATER_Y
var _drown_t := 0.0
var _drown_spr: AnimatedSprite2D = null
var _ripples: Array = []
var _wake_t := 0.0
var _fx: AnimatedSprite2D

var _in_gate := false
var _gate_mode := ""
var _gate_layer: CanvasLayer
var _gate_panel: PanelContainer
var _gate_title: Label
var _gate_question: Label
var _gate_btns: Array = []
var _fate_done := {}
var _pause_layer: CanvasLayer

var _rescue := false
var _threads_left := 0
var _rescue_stage := 0
var _rescue_t := 0.0
var _chapter_done := false

var _sfx := {}
var _sfx_creak: AudioStreamPlayer
var _sfx_boat_creak: AudioStreamPlayer

# v0.6 additions
var _deaths := 0
var _last_death_used_heart := false   # v0.21.0: fatal hit spent a spare heart
var _hearts_hint_shown := false
var _safe_x := 260.0        # v0.22.0: last safe ground (heart respawn)
var _safe_feet := 980.0
var _safe_cave := false
var _invuln_t := 0.0        # brief grace after a heart continue
var _bfly: Dictionary = {}  # v0.22.0: imprisoned butterflies + lever (level 15)
var _power_t := 0.0         # butterfly power: invincible while > 0
const POWER_DUR := 20.0
var _columns: Array = []
var _climb: Dictionary = {}
var _grab_cd := 0.0
var _coyote := 0.0
var _jump_buf := 0.0
var _climb_step_t := 0.0
var _walkers: Array = []
var _bats: Array = []
var _lurkers: Array = []
var _chargers: Array = []   # v0.14.0 phase 3: new enemies
var _droppers: Array = []
var _spitters: Array = []
var _globs: Array = []      # spitter acid projectiles
var _atk_btn: Button = null
var _jump_btn: Button = null
var _shrine: Dictionary = {}
var _puzzle: Node2D = null
var _puzzle_dim: ColorRect = null
var _puzzle_open := false
var _hud: Node2D = null
var _hint_shown := false

# v0.9.0: chapter 2 — day palette, swamp decor, animated water, floored pits,
# grab-and-drag boxes, the dog companion, and chapter-2 enemy upgrades.
const PAL_NIGHT := {
	"ground": Color(0.008, 0.01, 0.02), "pit": Color(0.002, 0.003, 0.006),
	"water_body": Color(0.01, 0.03, 0.06), "water_s": Color(0.05, 0.13, 0.24, 0.85),
	"water_l": Color(0.45, 0.65, 0.9, 0.55), "thread": Color(0.62, 0.68, 0.78, 0.8),
}
const PAL_DAY := {
	"ground": Color(0.1, 0.085, 0.06), "pit": Color(0.05, 0.04, 0.03),
	"water_body": Color(0.04, 0.22, 0.45), "water_s": Color(0.15, 0.45, 0.75, 0.9),
	"water_l": Color(0.8, 0.93, 1.0, 0.85), "thread": Color(0.22, 0.25, 0.34, 0.9),
}
var _day := false
var _cf := 1.0                  # chapter factor for enemy speeds (1.2 in chapter 2)
var _pal: Dictionary = PAL_NIGHT
var _fpits: Array = []          # floored pits: [x, w] — floor one box deep
var _sky_rect: TextureRect = null
var _sky_night_tex: Texture2D = null
var _sky_day_tex: Texture2D = null
var _fog_night_tex: Texture2D = null
var _fog_day_tex: Texture2D = null
var _moon: Polygon2D = null
var _halo: Sprite2D = null
var _water_fx: Array = []       # animated water: surfaces, streaks, lily pads
var _decor_count := 0
var _dog: Dictionary = {}
var _dog_cage: Dictionary = {}
var _dog_bark_cd := 0.0
var _dog_hint_shown := false
var _fetch: Dictionary = {}    # dog-fetch prop (level 19's burrow diamond)
# v0.15.0 (Muhammad): dog-discovered cave bypass under the level-18 enemy
# cluster — hidden entrance, underground passage, lantern lighting, real
# insect/drip ambience
const CAVE_Y := 1460.0
var _cave: Dictionary = {}
var _in_cave := false
var _cave_cd := 0.0
var _cave_dark: ColorRect = null
var _cave_glow: Sprite2D = null
var _cave_amb: AudioStreamPlayer = null
var _amb_wind: AudioStreamPlayer = null
var _amb_crickets: AudioStreamPlayer = null
var _dig: Dictionary = {}      # v0.10.0: primary dig spot (alias into _digs)
var _digs: Array = []          # v0.11.0: every dig spot in the level (diamond/heart)
var _dog_distract_cd := 0.0    # v0.11.0: distraction-bark cooldown
var _grab := -1                 # index into _boxes while grab-latched
# v0.18.0: chapter 3 «الجبال» — dusk mountains, rising water, wind gusts,
# rockfall, crumbling ledges, swooping eagles
const PAL_MTN := {
	"ground": Color(0.09, 0.1, 0.14), "pit": Color(0.03, 0.035, 0.06),
	"water_body": Color(0.03, 0.16, 0.26), "water_s": Color(0.1, 0.38, 0.58, 0.9),
	"water_l": Color(0.75, 0.9, 1.0, 0.9), "thread": Color(0.55, 0.6, 0.72, 0.85),
}
var _mtn := false
var _sky_mtn_tex: Texture2D = null
var _fog_mtn_tex: Texture2D = null
var _rise: Dictionary = {}      # rising-water zone state
var _winds: Array = []          # wind gust zones
var _rocks: Array = []          # rockfall hazards
var _eagles: Array = []
var _mtn_hints := {}            # one-time mechanic hints shown this level
var _attack_hold := false       # attack input currently held (button/keys/tests)
# v0.19.0: chapter 4 «الكهوف» prototype (level 31) — rope descent from the
# summit, lantern darkness as the core, bark-echo hidden platforms,
# falling stalactites. Reuses the level-19 cave lantern/ambience.
var _ch4 := false
var _ch4_dark := false
var _descent: Dictionary = {}
var _echo_t := 0.0
var _echo_cd := 0.0
var _echo_plats: Array = []
var _echo_rings: Array = []
var _echo_layer: Node2D = null
var _stalactites: Array = []
var _ch4_hints := {}
var _ch4x: Dictionary = {}   # v0.23.0: levels 32-40 mechanic state
var _ckpts: Array = []       # v0.23.0: [[x, y], ...] multiple checkpoints
var _ckpt_y := 980.0
var _rewarded_btn: Button = null
# v0.20.0 (Muhammad): chapter-3 finale — GIANT SPIDER BOSS fought in
# cooperation with the dog. Armored front (bullets spark off); the dog
# barks to lure its lunge into a rock pillar, it crashes and sticks,
# exposing a glowing weak sac to shoot. Phase 2 it webs the dog —
# free him by shooting the strands. Phase 3 enraged: faster, leg
# slams, web spit (roots, never kills), droppers. Victory: collapse,
# reunion, then the wounded spider snatches Luli and flies to the caves.
const BOSS_ARENA_L := 3520.0
const BOSS_ARENA_R := 5340.0
const BOSS_PILLARS := [3920.0, 4920.0]
const BOSS_GATE_X := 3320.0
const BOSS_CKPT_X := 3180.0
var _boss: Dictionary = {}
var _boss_globs: Array = []
var _boss_cut := 0
var _boss_cut_t := 0.0
var _boss_gate := false
var _boss_skip_btn: Button = null
var _root_t := 0.0
var _root_node: Node2D = null

# ---------------------------------------------------------------- helpers

func _tr(key: String) -> String:
	return Data.s(key, Save.lang if Save.lang != "" else "ar")

## v0.21.0: HUD hearts inventory + death pips stay in sync with Save.
func _sync_hearts(pulse := false) -> void:
	if _hud != null:
		_hud.set("hearts", Save.hearts)
		_hud.set("deaths", _deaths)
		if pulse:
			_hud.set("heart_pulse", 1.0)

func _lname() -> String:
	return String(_cfg.get("name_en" if Save.lang == "en" else "name_ar", ""))

func _circle(r: float, cx := 0.0, cy := 0.0, squash := 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 26
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r * squash))
	return pts

func _poly(parent: Node, pts: PackedVector2Array, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = color
	parent.add_child(p)
	return p

func _rect(parent: Node, x: float, y: float, w: float, h: float, color: Color) -> Polygon2D:
	return _poly(parent, PackedVector2Array([
		Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), color)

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

# v0.14.1 (Muhammad): bark ONLY when the dog actually exists in the level.
# Level 1 has no dog, yet a bark + warning-mark flicker fired there.
func _play_bark() -> bool:
	if _dog.is_empty() or (not Save.effective_dog_unlocked(_level_idx) and _level_idx < 30):
		return false
	var node := _dog.get("node") as Node2D
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return false
	_play("bark")
	_dog["bark_t"] = 0.8
	if _ch4 and _ch4_dark:
		_echo_pulse()
	return true

func _play(name: String, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _sfx.get(name)
	if p:
		# v0.13.0: slight random pitch so repeated shots/cries never sound
		# like the same sample looped
		p.pitch_scale = pitch * randf_range(0.96, 1.04)
		p.play()

func _tilt() -> float:
	if _tilt_test_on:
		return _tilt_test
	var a := Input.get_accelerometer()
	return clampf(a.y / 5.0, -1.0, 1.0)

func _in_span(x: float, span: Array) -> bool:
	return span.size() == 2 and x > float(span[0]) and x < float(span[1])

func _in_pit(x: float) -> bool:
	for p in _pits:
		if x > float(p[0]) and x < float(p[0]) + float(p[1]):
			return true
	return false

# v0.9.0: floored pits (floor one box below ground — crossable, never a death trap)
func _in_fpit(x: float) -> bool:
	for p in _fpits:
		if x > float(p[0]) and x < float(p[0]) + float(p[1]):
			return true
	return false

# v0.9.0: deterministic 0..1 hash for decor placement (stable across runs)
func _hash01(n: int) -> float:
	var v := sin(float(n) * 12.9898) * 43758.5453
	return v - floorf(v)

# v0.9.0: swap sky / fog / parallax tints between the night (chapter 1) and
# day (chapter 2) looks. Night values are the exact v0.8.0 ones.
func _apply_sky() -> void:
	_pal = PAL_MTN if _mtn else (PAL_DAY if _day else PAL_NIGHT)
	if _sky_rect != null:
		_sky_rect.texture = _sky_mtn_tex if _mtn else (_sky_day_tex if _day else _sky_night_tex)
	if _moon != null:
		_moon.color = Color(1.0, 0.72, 0.42) if _mtn else (Color(1.0, 0.87, 0.5) if _day else Color(0.93, 0.96, 1.0))
		_moon.scale = Vector2(1.15, 1.15) if _mtn else (Vector2(1.3, 1.3) if _day else Vector2(1.0, 1.0))
	if _halo != null:
		_halo.modulate = Color(1.3, 0.8, 0.45) if _mtn else (Color(1.25, 1.05, 0.6) if _day else Color(1, 1, 1))
	for l in _layers:
		# v0.18.1: real-photo mountain layers replace the forest parallax
		# in chapter 3 (and vice versa) — never both at once.
		(l["node"] as Node2D).visible = _mtn if bool(l.get("mtn_only", false)) else not _mtn
		var tint: Color = l["mtn_tint"] if _mtn else (l["day_tint"] if _day else l["tint"])
		for c in (l["node"] as Node2D).get_children():
			if c is Sprite2D and c != _halo:
				(c as Sprite2D).modulate = tint
	if _moon != null:
		_moon.visible = not _mtn
	if _halo != null:
		_halo.visible = not _mtn

func _overlap(ex: float, ey: float, hw: float, hh: float, cave_enemy: bool = false) -> bool:
	if _in_cave != cave_enemy:
		return false  # surface enemies cannot reach in; cave enemies cannot reach out
	return absf(_px - ex) < 36.0 + hw and _feet > ey - hh and _feet - 168.0 < ey + hh

# ---------------------------------------------------------------- build

func _ready() -> void:
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	_diff = Data.DIFFS.get(Save.difficulty, Data.DIFFS["easy"])
	_build_sky()
	_build_parallax()
	_world = Node2D.new()
	add_child(_world)
	_dyn = Node2D.new()
	add_child(_dyn)
	_build_hero()
	_build_fx()
	_build_audio()
	_build_ui()
	_build_gate_ui()
	_build_pause_ui()
	_build_hud_puzzle()
	_cam = Camera2D.new()
	_cam.position = Vector2(960, 540)
	add_child(_cam)
	_cam.make_current()
	# v0.10.1: pin EVERY Control in the game UI to LTR layout direction.
	# Muhammad's phone runs an Arabic (RTL) locale, so Controls inherit RTL
	# and Godot mirrors their anchor resolution horizontally — the attack
	# button landed bottom-left and the pause button top-right (on top of
	# the drawn diamond counter). Drawn HUD elements were never affected.
	_force_ltr_recursive(self)

## v0.10.1: see _ready — forces LTR layout direction on a Control subtree.
func _force_ltr_recursive(root: Node) -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control:
			(n as Control).layout_direction = Control.LAYOUT_DIRECTION_LTR
		for c in n.get_children():
			stack.append(c)

func start_level(idx: int, use_resume := false) -> void:
	# v0.18.3: entering from the map (use_resume) resumes mid-level at the
	# saved checkpoint (or level start) after leaving/closing the game;
	# deaths carry over. Internal restarts stay fresh.
	_fate_done = {}
	for k in Save.fate_answers.keys():
		_fate_done[int(k)] = true
	if use_resume and Save.resume_level == idx and Save.resume_x > 0.0:
		_deaths = Save.resume_deaths
		_load_level(idx, Save.resume_x, true)
	else:
		_load_level(idx)

func _persist_resume() -> void:
	var x := _ckpt_x if (_ckpt_on and _ckpt_enabled()) else float(_cfg.get("start_x", _px))
	Save.set_resume(_level_idx, x, _deaths)

func _notification(what: int) -> void:
	# v0.18.3: closing/backgrounding mid-level keeps the checkpoint resume.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not _cfg.is_empty() and not _won and not _chapter_done:
			_persist_resume()

func _build_sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -2
	add_child(layer)
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.03, 0.07))
	g.set_color(1, Color(0.1, 0.14, 0.24))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 64
	tex.height = 512
	_sky_night_tex = tex
	# v0.9.0: pale day sky for chapter 2 (swapped per level in _apply_sky)
	var gd := Gradient.new()
	gd.set_color(0, Color(0.42, 0.64, 0.89))
	gd.set_color(1, Color(0.84, 0.91, 0.96))
	var texd := GradientTexture2D.new()
	texd.gradient = gd
	texd.fill = GradientTexture2D.FILL_LINEAR
	texd.fill_from = Vector2(0, 0)
	texd.fill_to = Vector2(0, 1)
	texd.width = 64
	texd.height = 512
	_sky_day_tex = texd
	# v0.18.0: chapter-3 dusk sky — deep indigo over an amber horizon
	var gm := Gradient.new()
	gm.set_color(0, Color(0.13, 0.12, 0.3))
	gm.set_color(1, Color(0.85, 0.5, 0.3))
	var texm := GradientTexture2D.new()
	texm.gradient = gm
	texm.fill = GradientTexture2D.FILL_LINEAR
	texm.fill_from = Vector2(0, 0)
	texm.fill_to = Vector2(0, 1)
	texm.width = 64
	texm.height = 512
	_sky_mtn_tex = texm
	var tr := TextureRect.new()
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	layer.add_child(tr)
	_sky_rect = tr
	# v0.12.2 (Muhammad): fog is no longer a player-centred rectangle. It is
	# world-anchored atmosphere: layered, noise-feathered mist banks spread
	# across the whole level (see _rebuild_fog), denser near ground/water.
	_fog_night_tex = _make_mist_tex(Color(0.62, 0.68, 0.76), 7101)
	_fog_day_tex = _make_mist_tex(Color(0.84, 0.90, 0.95), 7202)
	_fog_mtn_tex = _make_mist_tex(Color(0.72, 0.76, 0.88), 7303)
	_fog_root = Node2D.new()
	_fog_root.z_index = 30
	_fog_root.z_as_relative = false
	_fog_root.visible = false
	add_child(_fog_root)

## v0.12.2: a soft mist-bank texture — elliptical falloff broken up by
## noise, alpha exactly 0 at every border so no bank can ever show an edge.
func _make_mist_tex(tint: Color, seed_value: int) -> Texture2D:
	var w := 512
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	for y in h:
		for x in w:
			var nx := float(x) / float(w - 1) * 2.0 - 1.0
			var ny := float(y) / float(h - 1) * 2.0 - 1.0
			var d := sqrt(nx * nx * 1.15 + ny * ny * 2.6)
			var n := noise.get_noise_2d(float(x), float(y))
			var a := clampf(1.08 - d + n * 0.34, 0.0, 1.0)
			# v0.13.0 fix: the ellipse alone left alpha > 0 at the left/
			# right borders (d is only ~1.07 there, noise pushed it up),
			# so banks showed a hard vertical edge. Multiply by a window
			# that reaches exactly 0 at every border.
			var ex := clampf((1.0 - absf(nx)) / 0.38, 0.0, 1.0)
			var ey := clampf((1.0 - absf(ny)) / 0.38, 0.0, 1.0)
			a *= ex * ex * (3.0 - 2.0 * ex) * ey * ey * (3.0 - 2.0 * ey)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(tint.r, tint.g, tint.b, a * 0.62))
	return ImageTexture.create_from_image(img)

## v0.12.2: (re)build the level's mist banks across the full world width.
## Three depth bands drift at different speeds; the lowest band hugs the
## ground/water and is the densest, the highest is a thin haze. Placement
## is hash-deterministic per level, so banks sit in the world like scenery
## and look right at the level start, end, and everywhere between.
func _rebuild_fog() -> void:
	for c in _fog_root.get_children():
		c.queue_free()
	_fog_banks.clear()
	var on := bool(_cfg.get("fog", false))
	_fog_root.visible = on
	if not on:
		return
	var tex: Texture2D = _fog_mtn_tex if _mtn else (_fog_day_tex if _day else _fog_night_tex)
	var bands := [
		{ "y": 470.0, "yj": 170.0, "step": 980.0, "sx": [3.4, 5.2], "sy": [1.8, 2.6], "a": [0.14, 0.22], "drift": 26.0, "spd": 0.045 },
		{ "y": 725.0, "yj": 110.0, "step": 760.0, "sx": [2.5, 3.9], "sy": [1.2, 1.8], "a": [0.23, 0.33], "drift": 48.0, "spd": 0.07 },
		{ "y": 945.0, "yj": 42.0, "step": 560.0, "sx": [1.9, 3.1], "sy": [0.75, 1.15], "a": [0.30, 0.42], "drift": 74.0, "spd": 0.105 },
	]
	var seed0 := _level_idx * 131
	for bi in bands.size():
		var b: Dictionary = bands[bi]
		var i := 0
		var x := -650.0
		while x < _world_w + 650.0:
			var h1 := _hash01(seed0 + bi * 977 + i * 37)
			var h2 := _hash01(seed0 + bi * 613 + i * 53 + 7)
			var h3 := _hash01(seed0 + bi * 389 + i * 71 + 13)
			var h4 := _hash01(seed0 + bi * 251 + i * 97 + 29)
			var spr := Sprite2D.new()
			spr.texture = tex
			spr.flip_h = h4 > 0.5
			var sxr: Array = b["sx"]
			var syr: Array = b["sy"]
			var ar: Array = b["a"]
			spr.scale = Vector2(lerpf(float(sxr[0]), float(sxr[1]), h1), lerpf(float(syr[0]), float(syr[1]), h2))
			var base_x := x + (h3 - 0.5) * float(b["step"]) * 0.55
			var base_y := float(b["y"]) + (h4 - 0.5) * float(b["yj"])
			spr.position = Vector2(base_x, base_y)
			var alpha := lerpf(float(ar[0]), float(ar[1]), h2)
			spr.modulate = Color(1, 1, 1, alpha)
			_fog_root.add_child(spr)
			_fog_banks.append({ "spr": spr, "x": base_x, "y": base_y, "a": alpha,
				"drift": float(b["drift"]), "spd": float(b["spd"]) * (0.75 + h1 * 0.6),
				"phase": h3 * TAU })
			x += float(b["step"])
			i += 1

func _layer_tiles(tex: Texture2D, span: float, tint: Color) -> Node2D:
	var node := Node2D.new()
	var tw: float = float(tex.get_width()) * ENV_SCALE
	var th: float = float(tex.get_height()) * ENV_SCALE
	var x := -240.0
	var ti := 0
	while x < span:
		var s := Sprite2D.new()
		s.texture = tex
		# v0.13.0: LINEAR (not NEAREST) for the background layers — at the
		# fractional ENV_SCALE, nearest sampling shimmered/flickered as the
		# camera moved sub-pixel; linear keeps the canopy smooth.
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.modulate = tint
		s.scale = Vector2(ENV_SCALE, ENV_SCALE)
		# v0.13.0: mirror alternate tiles so tile edges always meet their
		# own mirror image (the env textures are not horizontally
		# tileable — plain repeats showed a hard vertical seam), and
		# overlap by 2px so no 1px sky gap can open between tiles.
		s.flip_h = ti % 2 == 1
		s.position = Vector2(x + tw / 2.0, GROUND_Y + 100.0 - th / 2.0)
		node.add_child(s)
		x += tw - 2.0
		ti += 1
	return node

## v0.18.2: mirrored tiles for the black textured mountain backdrop.
func _mtn_tiles(tex: Texture2D, span: float, scale_f: float) -> Node2D:
	var node := Node2D.new()
	var tw := float(tex.get_width()) * scale_f
	var th := float(tex.get_height()) * scale_f
	var x := -300.0
	var ti := 0
	while x < span:
		var s := Sprite2D.new()
		s.texture = tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.scale = Vector2(scale_f, scale_f)
		s.flip_h = ti % 2 == 1
		s.position = Vector2(x + tw / 2.0, GROUND_Y + 110.0 - th / 2.0)
		node.add_child(s)
		x += tw - 2.0
		ti += 1
	return node

func _build_parallax() -> void:
	var specs := [
		{ "f": 0.15, "tex": "res://assets/env/far.png", "tint": Color(0.5, 0.6, 0.88), "day_tint": Color(0.95, 1.0, 1.1), "mtn_tint": Color(0.62, 0.55, 0.85) },
		{ "f": 0.4, "tex": "res://assets/env/mid1.png", "tint": Color(0.42, 0.5, 0.78), "day_tint": Color(0.72, 0.84, 1.0), "mtn_tint": Color(0.45, 0.42, 0.68) },
		{ "f": 0.68, "tex": "res://assets/env/mid2.png", "tint": Color(0.3, 0.36, 0.62), "day_tint": Color(0.5, 0.63, 0.9), "mtn_tint": Color(0.3, 0.3, 0.5) },
	]
	for s in specs:
		var tex: Texture2D = load(s["tex"])
		var span: float = 1920.0 + (MAX_WORLD - 1920.0) * float(s["f"]) + 600.0
		var node := _layer_tiles(tex, span, s["tint"])
		add_child(node)
		_layers.append({ "node": node, "f": s["f"], "tint": s["tint"], "day_tint": s["day_tint"], "mtn_tint": s["mtn_tint"] })
	# v0.18.2 (Muhammad: «اريد الجبال بالطابع الاسود وليس صور حقيقه ..
	# يعني خليها مطعمه»): black silhouette ranges, textured — strata,
	# irregular snow, scree, pine slopes (gen_mountains.py), far range
	# dark blue-grey, near ridge near-black. Mirrored tiles keep the
	# layers seamless at any world width. The v0.18.1 photo is gone.
	var mtn_specs := [
		{ "f": 0.12, "tex": "res://assets/env/mtn_far.png", "scale": 1.45 },
		{ "f": 0.45, "tex": "res://assets/env/mtn_near.png", "scale": 1.6 },
	]
	for s in mtn_specs:
		var tex: Texture2D = load(s["tex"])
		var span: float = 1920.0 + (MAX_WORLD - 1920.0) * float(s["f"]) + 900.0
		var node := _mtn_tiles(tex, span, float(s["scale"]))
		node.visible = false
		add_child(node)
		_layers.append({ "node": node, "f": s["f"], "mtn_only": true,
			"tint": Color(1, 1, 1), "day_tint": Color(1, 1, 1), "mtn_tint": Color(1, 1, 1) })
	var far: Node2D = _layers[0]["node"]
	var halo := Sprite2D.new()
	halo.texture = _radial_tex(Color(0.85, 0.9, 1.0, 0.5), Color(0.85, 0.9, 1.0, 0.0))
	halo.position = Vector2(1150, 300)
	halo.scale = Vector2(4.4, 4.4)
	far.add_child(halo)
	_halo = halo
	var moon := Polygon2D.new()
	moon.polygon = _circle(95.0)
	moon.color = Color(0.93, 0.96, 1.0)
	moon.position = Vector2(1150, 300)
	far.add_child(moon)
	_moon = moon
func _build_hero() -> void:
	_hero = AnimatedSprite2D.new()
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "idle", "res://assets/hero/idle", "idle%d", 6, 6.0, true)
	_add_anim(sf, "run", "res://assets/hero/run", "run%d", 14, 12.0, true)
	_add_anim(sf, "jump", "res://assets/hero/jump", "jump%d", 2, 8.0, false)
	_add_anim(sf, "fall", "res://assets/hero/fall", "fall%d", 2, 8.0, true)
	_add_anim(sf, "attack", "res://assets/hero/shoot", "shoot%d", 3, 13.0, false)
	_add_anim(sf, "hurt", "res://assets/hero/hurt", "Hurt%d", 2, 8.0, false)
	_hero.sprite_frames = sf
	_hero.scale = Vector2(HERO_SCALE, HERO_SCALE)
	_hero.offset = Vector2(0, -27.0)
	add_child(_hero)
	_hero.play("idle")
	# v0.12.0: drowning figure (arms flailing, sinking) shown instead of the
	# hero while he drowns; drawn in the hero palette, smooth-shaded
	_drown_spr = AnimatedSprite2D.new()
	var dsf := SpriteFrames.new()
	dsf.remove_animation("default")
	_add_anim(dsf, "drown", "res://assets/hero/drown", "drown%d", 6, 7.0, true)
	_drown_spr.sprite_frames = dsf
	_drown_spr.scale = Vector2(0.85, 0.85)
	_drown_spr.visible = false
	add_child(_drown_spr)
	_flash = Polygon2D.new()
	_flash.polygon = _circle(17.0, 0, 0, 0.45)
	_flash.color = Color(1.0, 0.85, 0.4, 0.95)
	_flash.visible = false
	add_child(_flash)

func _build_fx() -> void:
	_fx = AnimatedSprite2D.new()
	_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "boom", "res://assets/fx", "Enemy-Death%d", 6, 13.0, false)
	_fx.sprite_frames = sf
	_fx.scale = Vector2(3.4, 3.4)
	_fx.visible = false
	add_child(_fx)
	_fx.animation_finished.connect(func() -> void: _fx.visible = false)

func _make_player(path: String, db: float, loop := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStream = load(path)
	if loop and s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).set("loop_mode", 1)
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p

func _build_audio() -> void:
	_amb_wind = _make_player("res://audio/amb_wind_loop.ogg", -17.0, true)
	_amb_wind.play()
	_amb_crickets = _make_player("res://audio/amb_crickets_loop.ogg", -23.0, true)
	_amb_crickets.play()
	# v0.15.0: REAL recorded cave ambience — crickets/insects + water drips
	# (CC0 field recordings, see CREDITS.md); silent until inside the cave
	_cave_amb = _make_player("res://audio/pro_cave_amb.ogg", -60.0, true)
	_cave_amb.play()
	# v0.7.7: music moved to main.gd (one persistent looping player across
	# the map and all levels — Muhammad asked for continuous music).
	# v0.13.0 phase 2 (Muhammad): professional enemy/shot/boat sounds from
	# CC0 packs on OpenGameArt (rubberduck creature/RPG packs, n4 splash,
	# Tabasco/Vincent Sevedge gunshot) — full provenance in CREDITS.md.
	# All trimmed + loudness-normalised to sit under the piano loop.
	_sfx_creak = _make_player("res://audio/pro_thread_creak.ogg", -13.0)
	_sfx_boat_creak = _make_player("res://audio/pro_boat_creak.ogg", -16.0)
	_sfx["shot"] = _make_player("res://audio/pro_shot.ogg", -8.0)
	_sfx["hit"] = _make_player("res://audio/pro_hit.ogg", -11.0)
	_sfx["spider_alert"] = _make_player("res://audio/pro_spider_alert.ogg", -13.0)
	_sfx["spider_die"] = _make_player("res://audio/pro_spider_die.ogg", -11.0)
	_sfx["ghost_wail"] = _make_player("res://audio/pro_ghost_wail.ogg", -12.0)
	_sfx["ghost_lunge"] = _make_player("res://audio/pro_ghost_lunge.ogg", -13.0)
	_sfx["ghost_die"] = _make_player("res://audio/pro_ghost_die.ogg", -11.0)
	_sfx["walker_alert"] = _make_player("res://audio/pro_walker_alert.ogg", -12.0)
	_sfx["walker_hit"] = _make_player("res://audio/pro_walker_hit.ogg", -11.0)
	_sfx["walker_die"] = _make_player("res://audio/pro_walker_die.ogg", -10.0)
	_sfx["brute_die"] = _make_player("res://audio/pro_brute_die.ogg", -9.0)
	_sfx["walker_step"] = _make_player("res://audio/pro_walker_step.ogg", -21.0)
	_sfx["lurker_alert"] = _make_player("res://audio/pro_lurker_alert.ogg", -12.0)
	_sfx["lurker_lunge"] = _make_player("res://audio/pro_lurker_lunge.ogg", -11.0)
	_sfx["lurker_die"] = _make_player("res://audio/pro_lurker_die.ogg", -11.0)
	_sfx["bat_swoop"] = _make_player("res://audio/pro_bat_swoop.ogg", -14.0)
	_sfx["bat_die"] = _make_player("res://audio/pro_bat_die.ogg", -12.0)
	_sfx["oar"] = _make_player("res://audio/pro_oar_splash.ogg", -15.0)
	_sfx["oar2"] = _make_player("res://audio/pro_oar2.ogg", -15.0)
	_sfx["oar3"] = _make_player("res://audio/pro_oar3.ogg", -15.0)
	_sfx["step1"] = _make_player("res://audio/sfx_step1.wav", -19.0)
	_sfx["step2"] = _make_player("res://audio/sfx_step2.wav", -19.0)
	_sfx["jump"] = _make_player("res://audio/sfx_jump.wav", -12.0)
	_sfx["land"] = _make_player("res://audio/sfx_land.wav", -13.0)
	_sfx["pop"] = _make_player("res://audio/sfx_pop.wav", -8.0)
	_sfx["hiss"] = _make_player("res://audio/sfx_hiss.wav", -13.0)
	_sfx["wail"] = _make_player("res://audio/sfx_wail.wav", -11.0)
	_sfx["splash"] = _make_player("res://audio/sfx_splash.wav", -9.0)
	_sfx["scrape"] = _make_player("res://audio/sfx_scrape.wav", -16.0)
	_sfx["sting"] = _make_player("res://audio/sfx_sting.wav", -9.0)
	_sfx["clank"] = _make_player("res://audio/sfx_clank.wav", -8.0)
	_sfx["alert"] = _make_player("res://audio/sfx_alert.wav", -11.0)
	_sfx["diamond"] = _make_player("res://audio/sfx_diamond.wav", -9.0)
	_sfx["climb"] = _make_player("res://audio/sfx_climb.wav", -17.0)
	_sfx["rumble"] = _make_player("res://audio/sfx_rumble.wav", -10.0)
	# v0.14.0 phase 3: REAL recorded dog bark (Muhammad asked) + new-enemy
	# sounds, license-verified sources documented in CREDITS.md
	_sfx["bark"] = _make_player("res://audio/pro_bark.ogg", -9.0)
	_sfx["charger_alert"] = _make_player("res://audio/pro_charger_alert.ogg", -11.0)
	_sfx["charger_attack"] = _make_player("res://audio/pro_charger_attack.ogg", -11.0)
	_sfx["charger_hit"] = _make_player("res://audio/pro_charger_hit.ogg", -11.0)
	_sfx["charger_die"] = _make_player("res://audio/pro_charger_die.ogg", -10.0)
	_sfx["dropper_alert"] = _make_player("res://audio/pro_dropper_alert.ogg", -12.0)
	_sfx["dropper_attack"] = _make_player("res://audio/pro_dropper_attack.ogg", -11.0)
	_sfx["dropper_die"] = _make_player("res://audio/pro_dropper_die.ogg", -11.0)
	_sfx["spitter_spit"] = _make_player("res://audio/pro_spitter_spit.ogg", -12.0)
	_sfx["spitter_splat"] = _make_player("res://audio/pro_spitter_splat.ogg", -13.0)
	_sfx["spitter_die"] = _make_player("res://audio/pro_spitter_die.ogg", -11.0)
	# v0.21.0: REAL sourced giant-spider sounds (Freesound CC0, see
	# CREDITS.md) — scuttling legs, chitter-hiss, creature screech, creep
	_sfx["boss_scuttle"] = _make_player("res://audio/pro_boss_scuttle.ogg", -13.0)
	_sfx["boss_hiss"] = _make_player("res://audio/pro_boss_hiss.ogg", -11.0)
	_sfx["boss_screech"] = _make_player("res://audio/pro_boss_screech.ogg", -10.0)
	_sfx["boss_creep"] = _make_player("res://audio/pro_boss_creep.ogg", -14.0)

func _btn_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	return sb

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_end_label = Label.new()
	_end_label.text = _tr("to_be_continued")
	_end_label.add_theme_font_override("font", Data.font())
	_end_label.add_theme_font_size_override("font_size", 72)
	_end_label.set_anchors_preset(Control.PRESET_CENTER)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_label.modulate = Color(1, 1, 1, 0)
	layer.add_child(_end_label)
	# v0.10.1: no level-title Label anymore — hud.gd draws the title (single
	# render path). The old centered Label garbled/doubled on RTL devices.
	_fade.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_end_label.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var bl := CanvasLayer.new()
	bl.layer = 16
	add_child(bl)
	var font: Font = Data.font()
	var atk := Button.new()
	_atk_btn = atk
	# v0.10.1: pin LTR — on RTL-locale phones the inherited layout direction
	# mirrors anchor resolution and threw this button to the bottom-LEFT.
	atk.layout_direction = Control.LAYOUT_DIRECTION_LTR
	atk.text = _tr("attack") if Save.has_weapon else _tr("interact")
	atk.add_theme_font_override("font", font)
	atk.add_theme_font_size_override("font_size", 36)
	atk.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	atk.add_theme_stylebox_override("normal", _btn_style(Color(0.03, 0.05, 0.1, 0.5), Color(0.95, 0.75, 0.3, 0.75), 84))
	atk.add_theme_stylebox_override("pressed", _btn_style(Color(0.5, 0.6, 0.9, 0.45), Color(0.95, 0.75, 0.3, 0.9), 84))
	atk.add_theme_stylebox_override("hover", _btn_style(Color(0.03, 0.05, 0.1, 0.5), Color(0.95, 0.75, 0.3, 0.75), 84))
	atk.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	atk.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	atk.offset_left = -208
	atk.offset_top = -208
	atk.offset_right = -40
	atk.offset_bottom = -40
	atk.button_down.connect(func() -> void: _attack_q = true)
	# v0.9.0: holding attack near a box grabs it (grab-and-drag)
	atk.button_down.connect(func() -> void: _attack_hold = true)
	atk.button_up.connect(func() -> void: _attack_hold = false)
	bl.add_child(atk)
	# v0.14.5 (Muhammad): dedicated jump button on the LEFT side (not above
	# the attack button), bottom-left mirroring the attack button's
	# position/size/style. Design rect: x 40..208, y 872..1040 (attack is
	# x 1712..1880, same y). LTR-pinned below, so it stays physically left
	# on Arabic-RTL phones.
	var jmp := Button.new()
	_jump_btn = jmp
	jmp.layout_direction = Control.LAYOUT_DIRECTION_LTR
	jmp.text = _tr("jump")
	jmp.add_theme_font_override("font", font)
	jmp.add_theme_font_size_override("font_size", 36)
	jmp.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	jmp.add_theme_stylebox_override("normal", _btn_style(Color(0.03, 0.05, 0.1, 0.5), Color(0.55, 0.85, 0.95, 0.75), 84))
	jmp.add_theme_stylebox_override("pressed", _btn_style(Color(0.5, 0.6, 0.9, 0.45), Color(0.55, 0.85, 0.95, 0.9), 84))
	jmp.add_theme_stylebox_override("hover", _btn_style(Color(0.03, 0.05, 0.1, 0.5), Color(0.55, 0.85, 0.95, 0.75), 84))
	jmp.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	jmp.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	jmp.offset_left = 40
	jmp.offset_top = -208
	jmp.offset_right = 208
	jmp.offset_bottom = -40
	jmp.button_down.connect(func() -> void: _jump_buf = 0.16)
	bl.add_child(jmp)
	var pb := Button.new()
	_pause_btn = pb
	# v0.10.1: pin LTR — mirrored to the top-right on RTL phones, where it
	# landed on top of the drawn diamond counter.
	pb.layout_direction = Control.LAYOUT_DIRECTION_LTR
	pb.text = _tr("pause")
	pb.add_theme_font_override("font", font)
	pb.add_theme_font_size_override("font_size", 24)
	pb.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	pb.add_theme_stylebox_override("normal", _btn_style(Color(0.03, 0.05, 0.1, 0.45), Color(1, 1, 1, 0.35), 14))
	pb.add_theme_stylebox_override("pressed", _btn_style(Color(0.5, 0.6, 0.9, 0.4), Color(1, 1, 1, 0.5), 14))
	pb.add_theme_stylebox_override("hover", _btn_style(Color(0.03, 0.05, 0.1, 0.45), Color(1, 1, 1, 0.35), 14))
	pb.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	pb.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pb.offset_left = 24
	pb.offset_top = 20
	pb.offset_right = 164
	pb.offset_bottom = 84
	pb.pressed.connect(_toggle_pause)
	bl.add_child(pb)
	# v0.20.0: skip button for the boss victory cutscene
	var skb := Button.new()
	_boss_skip_btn = skb
	skb.layout_direction = Control.LAYOUT_DIRECTION_LTR
	skb.text = _tr("skip")
	skb.add_theme_font_override("font", font)
	skb.add_theme_font_size_override("font_size", 30)
	skb.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	skb.add_theme_stylebox_override("normal", _btn_style(Color(0.03, 0.05, 0.1, 0.55), Color(0.95, 0.75, 0.3, 0.8), 18))
	skb.add_theme_stylebox_override("pressed", _btn_style(Color(0.5, 0.6, 0.9, 0.5), Color(0.95, 0.75, 0.3, 0.95), 18))
	skb.add_theme_stylebox_override("hover", _btn_style(Color(0.03, 0.05, 0.1, 0.55), Color(0.95, 0.75, 0.3, 0.8), 18))
	skb.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	skb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skb.offset_left = -300
	skb.offset_top = -330
	skb.offset_right = -56
	skb.offset_bottom = -252
	skb.visible = false
	skb.pressed.connect(_boss_skip_cutscene)
	bl.add_child(skb)

func _big_choice_btn() -> Button:
	var b := Button.new()
	b.add_theme_font_override("font", Data.font())
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	b.add_theme_stylebox_override("normal", _btn_style(Color(0.07, 0.1, 0.2, 0.95), Color(0.85, 0.64, 0.2, 0.6), 16))
	b.add_theme_stylebox_override("hover", _btn_style(Color(0.12, 0.17, 0.3, 0.95), Color(0.85, 0.64, 0.2, 0.9), 16))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(0.2, 0.26, 0.4, 0.95), Color(0.95, 0.8, 0.4), 16))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(1060, 88)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b

func _build_gate_ui() -> void:
	_gate_layer = CanvasLayer.new()
	_gate_layer.layer = 25
	_gate_layer.visible = false
	add_child(_gate_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gate_layer.add_child(dim)
	_gate_panel = PanelContainer.new()
	_gate_panel.add_theme_stylebox_override("panel", _btn_style(Color(0.03, 0.045, 0.09, 0.97), Color(0.85, 0.64, 0.2, 0.7), 22))
	_gate_panel.set_anchors_preset(Control.PRESET_CENTER)
	_gate_panel.position = Vector2(-590, -330)
	_gate_panel.size = Vector2(1180, 660)
	_gate_layer.add_child(_gate_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	_gate_panel.add_child(vb)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	vb.add_child(margin)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 18)
	margin.add_child(inner)
	_gate_title = Label.new()
	_gate_title.add_theme_font_override("font", Data.font())
	_gate_title.add_theme_font_size_override("font_size", 40)
	_gate_title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.4))
	_gate_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(_gate_title)
	_gate_question = Label.new()
	_gate_question.add_theme_font_override("font", Data.font())
	_gate_question.add_theme_font_size_override("font_size", 32)
	_gate_question.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	_gate_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gate_question.custom_minimum_size = Vector2(1060, 130)
	inner.add_child(_gate_question)
	for i in 3:
		var b := _big_choice_btn()
		b.pressed.connect(func() -> void: _on_gate_choice(i))
		inner.add_child(b)
		_gate_btns.append(b)

func _build_pause_ui() -> void:
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 30
	_pause_layer.visible = false
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_layer.add_child(dim)
	var font: Font = Data.font()
	var labels := [_tr("resume"), _tr("restart_level"), _tr("main_menu"), _tr("rewarded_heart")]
	for i in 4:
		var b := Button.new()
		b.text = labels[i]
		b.add_theme_font_override("font", font)
		b.add_theme_font_size_override("font_size", 34)
		b.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
		b.add_theme_stylebox_override("normal", _btn_style(Color(0.07, 0.1, 0.2, 0.95), Color(0.85, 0.64, 0.2, 0.6), 16))
		b.add_theme_stylebox_override("pressed", _btn_style(Color(0.2, 0.26, 0.4, 0.95), Color(0.95, 0.8, 0.4), 16))
		b.add_theme_stylebox_override("hover", _btn_style(Color(0.07, 0.1, 0.2, 0.95), Color(0.85, 0.64, 0.2, 0.6), 16))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.process_mode = Node.PROCESS_MODE_ALWAYS
		b.set_anchors_preset(Control.PRESET_CENTER)
		b.position = Vector2(-330, -235 + i * 130)
		b.size = Vector2(660, 104)
		_pause_layer.add_child(b)
		if i == 0:
			b.pressed.connect(_toggle_pause)
		elif i == 1:
			b.pressed.connect(func() -> void:
				# v0.18.3: restart resets this attempt (deaths/checkpoint);
				# a diamond already collected stays collected.
				_toggle_pause()
				_ckpt_on = false
				_load_level(_level_idx))
		elif i == 2:
			b.pressed.connect(func() -> void:
				_persist_resume()
				get_tree().paused = false
				_pause_layer.visible = false
				Ads.set_context("map")
				emit_signal("exit_to_menu"))
		else:
			_rewarded_btn = b
			b.pressed.connect(func() -> void:
				# Optional rewarded offer: heart granted ONLY on earned callback.
				Ads.show_rewarded(func() -> void:
					Save.add_heart()
					_sync_hearts(true)
					_show_float_text(_tr("rewarded_heart_got"))))

func _toggle_pause() -> void:
	if _in_gate or _rescue_stage > 0 or _puzzle_open or _boss_cut > 0:
		return
	var now := not get_tree().paused
	get_tree().paused = now
	_pause_layer.visible = now
	# Pause is a menu: rewarded offer may show; gameplay ads stay banned.
	Ads.set_gameplay_active(not now)
	if now:
		Ads.context = "menu"
	if _rewarded_btn != null:
		_rewarded_btn.visible = now and Ads.rewarded_available()

func _build_hud_puzzle() -> void:
	var font: Font = Data.font()
	var hl := CanvasLayer.new()
	hl.layer = 17
	add_child(hl)
	_hud = Node2D.new()
	_hud.set_script(load("res://hud.gd"))
	_hud.set("font", font)
	_hud.set("hint_text", _tr("hint_controls"))
	hl.add_child(_hud)
	var pl := CanvasLayer.new()
	pl.layer = 26
	add_child(pl)
	_puzzle_dim = ColorRect.new()
	_puzzle_dim.color = Color(0, 0, 0, 0.78)
	_puzzle_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_puzzle_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_puzzle_dim.visible = false
	pl.add_child(_puzzle_dim)
	_puzzle = Node2D.new()
	_puzzle.set_script(load("res://puzzle.gd"))
	_puzzle.set("font", font)
	pl.add_child(_puzzle)
	_puzzle.connect("solved", _on_puzzle_solved)
	_puzzle.connect("closed", _on_puzzle_closed)

func _refresh_atk_btn() -> void:
	if _atk_btn != null:
		_atk_btn.text = _tr("attack") if Save.has_weapon else _tr("interact")
	if _jump_btn != null:
		_jump_btn.text = _tr("jump")

func _on_puzzle_solved() -> void:
	_puzzle_open = false
	_puzzle_dim.visible = false
	_frozen = false
	Save.diamonds[str(_level_idx)] = true
	# v0.9.0: level 14's diamond puzzle is dog-cage piece 2
	if _level_idx == 13 and not Save.dog_pieces.has("13"):
		Save.dog_pieces["13"] = true
	Save.save_game()
	# v0.7: the level-4 shrine puzzle is the weapon trial — solving it earns the rifle
	if _level_idx == 3 and not Save.has_weapon:
		Save.has_weapon = true
		Save.save_game()
		_refresh_atk_btn()
		_end_label.text = _tr("weapon_get")
		var tw := create_tween()
		_end_label.modulate.a = 0.0
		tw.tween_property(_end_label, "modulate:a", 1.0, 0.4)
		tw.tween_interval(2.4)
		tw.tween_property(_end_label, "modulate:a", 0.0, 0.6)
	_play("diamond")
	if not _shrine.is_empty() and _shrine.get("gem") != null:
		(_shrine["gem"] as Node2D).visible = false
		_boom(Vector2(float(_shrine["x"]), float(_shrine["top"]) - 215.0))
	_hud.set("diamonds", Save.diamonds.size())

func _on_puzzle_closed() -> void:
	_puzzle_open = false
	_puzzle_dim.visible = false
	_frozen = false

# ---------------------------------------------------------------- levels

func _load_level(idx: int, start_override := -1.0, keep_deaths := false) -> void:
	_level_idx = idx
	level_changed.emit(idx)
	if not keep_deaths:
		_deaths = 0
		# v0.21.0: a fresh attempt never starts heartless — if the
		# inventory ran dry, it refills to the starting 3. Collected
		# hearts above that persist across levels untouched.
		if Save.hearts <= 0:
			Save.hearts = Save.HEARTS_START
			Save.save_game()
	_climb = {}
	_puzzle_open = false
	if _puzzle != null:
		_puzzle.set("active", false)
		_puzzle.visible = false
		_puzzle_dim.visible = false
	_cfg = Data.LEVELS[idx]
	_world_w = float(_cfg["world_w"])
	_end_x = float(_cfg["end_x"])
	_day = bool(_cfg.get("day", false))
	_mtn = bool(_cfg.get("mountain", false)) or bool(_cfg.get("cave_level", false))
	_cf = 1.45 if idx >= 30 else (1.35 if idx >= 20 else (1.2 if idx >= 10 else 1.0))
	_ch4 = bool(_cfg.get("cave_level", false))
	_ch4_dark = bool(_cfg.get("dark_start", false))
	_ch4x = {}
	_ckpts = []
	_descent = {}
	_echo_t = 0.0
	_echo_cd = 0.0
	_echo_plats = []
	_echo_rings = []
	_stalactites = []
	_ch4_hints = {}
	_rise = {}
	_winds = []
	_rocks = []
	_eagles = []
	_mtn_hints = {}
	_fpits = []
	for p in _cfg.get("fpits", []):
		_fpits.append([float(p[0]), float(p[1])])
	_water_fx = []
	_dog = {}
	_dog_cage = {}
	_bfly = {}
	_power_t = 0.0
	_fetch = {}
	_cave = {}
	_in_cave = false
	_cave_cd = 0.0
	if _cave_dark != null and is_instance_valid(_cave_dark):
		_cave_dark.visible = false
	if _cave_glow != null and is_instance_valid(_cave_glow):
		_cave_glow.visible = false
	_dig = {}
	_digs = []
	_dog_distract_cd = 0.0
	_grab = -1
	_decor_count = 0
	_apply_sky()
	_pits = []
	for p in _cfg.get("pits", []):
		_pits.append([float(p[0]), float(p[1])])
	_log_span = _cfg.get("log_pit", [])
	if _log_span.size() == 2:
		_pits.append([float(_log_span[0]), float(_log_span[1]) - float(_log_span[0])])
	_spikes = _cfg.get("spikes", [])
	_water = _cfg.get("water", [])
	_gate_rt = {}
	_rescue = bool(_cfg.get("rescue", false))
	_boss = {}
	_boss_globs = []
	_boss_cut = 0
	_boss_gate = false
	_root_t = 0.0
	if _boss_skip_btn != null:
		_boss_skip_btn.visible = false
	if _hud != null:
		_hud.set("boss_frac", -1.0)
	_rescue_stage = 0
	_chapter_done = false
	_threads_left = (_cfg.get("guards", []) as Array).size()
	for c in _world.get_children():
		c.queue_free()
	for c in _dyn.get_children():
		c.queue_free()
	_spiders.clear()
	_ghosts.clear()
	_walkers.clear()
	_bats.clear()
	_lurkers.clear()
	_chargers.clear()
	_eagles.clear()
	_droppers.clear()
	_spitters.clear()
	_globs.clear()
	_vx = 0.0
	_aboard = false
	_drowning = false
	_drown_t = 0.0
	_boat_vx = 0.0
	_boat_face = 1.0
	_ripples.clear()
	if _hero != null:
		_hero.visible = true
		_hero.modulate.a = 1.0
	if _drown_spr != null:
		_drown_spr.visible = false
		_drown_spr.modulate.a = 1.0
	_boxes.clear()
	_columns.clear()
	_shrine = {}
	_boat = {}
	_row_spr = null
	_oar_spr = null
	_boat_dog_spr = null
	_platforms_rt.clear()
	_build_level_world()
	_build_level_dyn()
	_px = start_override if start_override > 0.0 else float(_cfg["start_x"])
	_safe_x = _px
	_safe_feet = GROUND_Y
	_safe_cave = false
	_invuln_t = 0.0
	if _ch4 and _px > float(_cfg.get("shaft_x", 1450.0)) + 300.0:
		_ch4_dark = true  # checkpoint/resume spawn is already underground
	_setup_checkpoints(start_override)
	_feet = _ckpt_y if (start_override > 0.0 and _ckpt_on and not _ckpts.is_empty()) else GROUND_Y
	_vy = 0.0
	_on_floor = true
	_support = "ground"
	_support_idx = -1
	_alive = true
	_won = false
	_frozen = false
	_in_gate = false
	_gate_layer.visible = false
	_balance = 0.0
	_hero.rotation = 0.0
	# v0.18.3: a fresh attempt (new level / pause restart / 3rd death)
	# saves its start as the resume point; checkpoint respawns update it
	# to the checkpoint. Diamonds already collected stay collected.
	if not keep_deaths:
		Save.set_resume(idx, float(_cfg["start_x"]), 0)
	elif start_override > 0.0:
		Save.set_resume(idx, start_override, _deaths)
	_rebuild_fog()
	_sync_hearts()
	_hud.set("diamonds", Save.diamonds.size())
	_hud.set("hint_text", _tr("hint_controls") if Save.has_weapon else _tr("hint_noweapon"))
	_refresh_atk_btn()
	if not _hint_shown:
		_hint_shown = true
		_hud.set("hint_t", 4.5)
	elif not _hearts_hint_shown and start_override <= 0.0:
		# v0.21.0: explain the hearts-as-lives rule once per session
		_hearts_hint_shown = true
		_hud.set("hint_text", _tr("hint_hearts"))
		_hud.set("hint_t", 6.0)
	# v0.9.0: one-time grab hint in the first level that contains a box
	if not Save.effective_dog_unlocked(_level_idx) and _level_idx in [11, 12, 13, 15, 16] and start_override <= 0.0:
		_hud.set("hint_text", _dog_guide_text())
		_hud.set("hint_t", 7.0)
		_hint_shown = true
	if not (_cfg.get("boxes", []) as Array).is_empty() and not Save.box_hint_seen:
		Save.box_hint_seen = true
		Save.save_game()
		_hud.set("hint_text", _tr("hint_grab"))
		_hud.set("hint_t", 5.5)
		_hint_shown = true
	_hero.position = Vector2(_px, _feet)
	_cam.position.x = clampf(_px, 960.0, _world_w - 960.0)
	_cam.position.y = 540.0
	if _amb_wind != null:
		_amb_wind.volume_db = -12.0 if _mtn else -17.0
	if _amb_crickets != null:
		_amb_crickets.volume_db = -32.0 if _mtn else -23.0
	_setup_dog()
	if _ch4:
		_ensure_lantern()
		_set_lantern(_ch4_dark, true)
		_final_restore(start_override)
	Ads.set_context("gameplay")
	# v0.10.1: the title card is drawn by hud.gd (single render path) and is
	# shown ONLY on a fresh level entry. Checkpoint respawns pass
	# start_override > 0 — re-showing the title (plus the death fade + pop)
	# on every death is what Muhammad saw as "writing appears and the screen
	# flashes while I advance".
	if start_override <= 0.0:
		_hud.set("title_text", _lname())
		_hud.set("title_t", 3.0)

## v0.14.7 (Muhammad: «الحفر خليهن واضحات»): every pit/trench gets a
## high-contrast broken-earth treatment readable at approach distance in
## both palettes and through fog — pale tapered lips running 120px along
## the ground on both sides, bright strata inner walls, stones and roots
## at the lip, a light gradient into the depth, and a warning sign
## before every pit (not just the first).
func _pit_edges(px0: float, pw: float, depth: float, sign: bool) -> void:
	_pit_markers += 1
	var lip := Color(0.92, 0.95, 1.0) if _mtn else (Color(0.92, 0.82, 0.58) if _day else Color(0.78, 0.8, 0.72))
	var lip2 := Color(0.62, 0.68, 0.82) if _mtn else (Color(0.72, 0.6, 0.4) if _day else Color(0.55, 0.58, 0.55))
	var wall := Color(0.42, 0.46, 0.58) if _mtn else (Color(0.66, 0.54, 0.36) if _day else Color(0.5, 0.52, 0.5))
	_rect(_world, px0, GROUND_Y, pw, depth, _pal["pit"])
	# light gradient into the depth (brightest at the mouth)
	for i in 4:
		var a := 0.34 - float(i) * 0.08
		_rect(_world, px0, GROUND_Y + float(i) * 26.0, pw, 26.0,
			Color(lip.r, lip.g, lip.b, a))
	# strata inner walls
	for i in 5:
		var wy := GROUND_Y + float(i) * 24.0
		var wc := wall.darkened(float(i) * 0.13)
		_rect(_world, px0, wy, 30.0, 24.0, wc)
		_rect(_world, px0 + pw - 30.0, wy, 30.0, 24.0, wc)
	# pale tapered lips along the ground, both sides, brightest at the edge
	for side in 2:
		var ex := px0 if side == 0 else px0 + pw
		var sgn := -1.0 if side == 0 else 1.0
		for i in 4:
			var seg_x := ex + sgn * float(i) * 30.0
			var x0 := minf(seg_x, seg_x + sgn * 30.0)
			var c := lip.lerp(lip2, float(i) / 3.0)
			c.a = 1.0 - float(i) * 0.16
			_rect(_world, x0, GROUND_Y - 3.0, 30.0, 15.0 - float(i) * 2.5, c)
		# stones + broken chunks at the lip
		for i in 3:
			var stx := ex + sgn * (14.0 + float(i) * 34.0)
			_poly(_world, _circle(11.0 - float(i) * 2.0, stx, GROUND_Y - 4.0, 0.62), lip2)
		# roots dangling over the edge
		for i in 3:
			var rx := ex - sgn * (8.0 + float(i) * 12.0)
			_poly(_world, PackedVector2Array([
				Vector2(rx - 3.0, GROUND_Y), Vector2(rx + 3.0, GROUND_Y),
				Vector2(rx + sgn * 7.0, GROUND_Y + 44.0 + float(i) * 16.0)]),
				Color(0.3, 0.2, 0.1))
	# v0.18.1 (Muhammad: «الحفر واضحه»): red/white striped marker posts
	# planted at BOTH lips — readable at approach distance against any
	# backdrop, including the new photo mountains and fog.
	for side in 2:
		var ex2 := px0 - 26.0 if side == 0 else px0 + pw + 14.0
		_rect(_world, ex2, GROUND_Y - 132.0, 13.0, 132.0, Color(0.92, 0.93, 0.95))
		for k in 3:
			_poly(_world, PackedVector2Array([
				Vector2(ex2, GROUND_Y - 132.0 + float(k) * 44.0),
				Vector2(ex2 + 13.0, GROUND_Y - 116.0 + float(k) * 44.0),
				Vector2(ex2 + 13.0, GROUND_Y - 94.0 + float(k) * 44.0),
				Vector2(ex2, GROUND_Y - 110.0 + float(k) * 44.0)]),
				Color(0.85, 0.16, 0.14))
	# cracks in the approach earth
	for c in 3:
		var cx0 := px0 - 46.0 - float(c) * 30.0
		_poly(_world, PackedVector2Array([
			Vector2(cx0, GROUND_Y + 2), Vector2(cx0 + 18, GROUND_Y + 2),
			Vector2(cx0 + 8, GROUND_Y + 18), Vector2(cx0 + 3, GROUND_Y + 18)]), Color(0.05, 0.04, 0.03))
	if sign:
		var sgn2 := Node2D.new()
		sgn2.position = Vector2(px0 - 195, GROUND_Y)
		_world.add_child(sgn2)
		_rect(sgn2, -5, -120, 10, 120, Color(0.16, 0.11, 0.06))
		_rect(sgn2, -42, -172, 84, 56, Color(0.85, 0.62, 0.18))
		_rect(sgn2, -42, -172, 84, 6, Color(0.98, 0.82, 0.35))
		_rect(sgn2, -4, -160, 8, 30, Color(0.1, 0.05, 0.02))
		_rect(sgn2, -4, -124, 8, 8, Color(0.1, 0.05, 0.02))

func _build_level_world() -> void:
	if _ch4:
		_build_ch4_cave()
	var gaps: Array = []
	for p in _pits:
		gaps.append([float(p[0]), float(p[0]) + float(p[1])])
	for p in _fpits:
		gaps.append([float(p[0]), float(p[0]) + float(p[1])])
	if _water.size() == 2:
		gaps.append([float(_water[0]), float(_water[1])])
	gaps.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var cur := -300.0
	for g in gaps:
		if float(g[0]) > cur:
			_rect(_world, cur, GROUND_Y, float(g[0]) - cur, 500, _pal["ground"])
			if _mtn:
				_rect(_world, cur, GROUND_Y, float(g[0]) - cur, 7, Color(0.82, 0.87, 0.97, 0.9))
		cur = maxf(cur, float(g[1]))
	if cur < _world_w + 600.0:
		_rect(_world, cur, GROUND_Y, _world_w + 600.0 - cur, 500, _pal["ground"])
		if _mtn:
			_rect(_world, cur, GROUND_Y, _world_w + 600.0 - cur, 7, Color(0.82, 0.87, 0.97, 0.9))
	_pit_markers = 0
	for pi in _pits.size():
		var p: Array = _pits[pi]
		_pit_edges(float(p[0]), float(p[1]), 300.0, true)
	# v0.9.0: floored pits — a trench exactly one box deep with a visible floor
	for f in _fpits:
		var fx := float(f[0])
		var fw := float(f[1])
		_pit_edges(fx, fw, BOX + 30.0, true)
		_rect(_world, fx, GROUND_Y + BOX, fw, 12.0, Color(0.62, 0.55, 0.4))
	# spikes
	for sp in _spikes:
		var sx := float(sp[0])
		var sw := float(sp[1])
		var n := int(sw / 26.0)
		for i in n:
			var bx := sx + float(i) * 26.0
			_poly(_world, PackedVector2Array([
				Vector2(bx, GROUND_Y), Vector2(bx + 13.0, GROUND_Y - 44.0), Vector2(bx + 26.0, GROUND_Y)]),
				Color(0.55, 0.6, 0.7, 0.85))
	if _water.size() == 2:
		var w1 := float(_water[0])
		var w2 := float(_water[1])
		_rect(_world, w1, WATER_Y + 60, w2 - w1, 300, _pal["water_body"])
		# v0.9.0: the water surface is ALIVE — a waving strip + drifting light
		# streaks, animated in _process (both chapters; palette sets the colours)
		_build_water_fx(w1, w2)
	if _day:
		_build_swamp_decor()
	if _mtn and not _ch4:
		_build_mountain_decor()
	if _mtn:
		_build_mountain_hazards()
	# balance log over its pit
	if _log_span.size() == 2:
		var l1 := float(_log_span[0])
		var l2 := float(_log_span[1])
		_rect(_world, l1 - 20.0, GROUND_Y - 8.0, l2 - l1 + 40.0, 26.0, Color(0.1, 0.07, 0.04))
		_rect(_world, l1 - 20.0, GROUND_Y - 8.0, l2 - l1 + 40.0, 6.0, Color(0.18, 0.13, 0.08))
	# platforms (runtime nodes so moving ones can travel)
	for p in _cfg.get("platforms", []):
		var node := Node2D.new()
		var w := float(p[2])
		if _mtn and not _ch4:
			# v0.18.0: rock ledge with a snow cap and a tapered underside
			_poly(node, PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - 26, 52), Vector2(w * 0.55, 74), Vector2(24, 50)]), Color(0.13, 0.15, 0.21))
			_rect(node, 0, 0, w, 8, Color(0.85, 0.9, 0.98))
			_rect(node, 10, 14, w - 20, 5, Color(0.2, 0.23, 0.31))
		else:
			_rect(node, 0, 0, w, 36, Color(0.07, 0.05, 0.03))
			_rect(node, 0, 0, w, 7, Color(0.16, 0.12, 0.07))
			_rect(node, 14, 36, 10, 60, Color(0.05, 0.04, 0.025))
			_rect(node, w - 24, 36, 10, 60, Color(0.05, 0.04, 0.025))
		node.position = Vector2(float(p[0]), float(p[1]))
		_dyn.add_child(node)
		var rt := { "x": float(p[0]), "top": float(p[1]), "w": w, "base_x": float(p[0]), "base_top": float(p[1]),
			"axis": "", "range": 0.0, "speed": 0.0, "dx": 0.0, "dtop": 0.0, "node": node }
		if (p as Array).size() >= 6:
			rt["axis"] = String(p[3])
			rt["range"] = float(p[4])
			rt["speed"] = float(p[5])
		_platforms_rt.append(rt)
	# v0.18.0: crumbling ledges — shake underfoot, fall, then regrow
	for p in _cfg.get("crumbles", []):
		var cnode := Node2D.new()
		var cw := float(p[2])
		_poly(cnode, PackedVector2Array([Vector2(0, 0), Vector2(cw, 0), Vector2(cw - 30, 46), Vector2(cw * 0.5, 64), Vector2(28, 44)]), Color(0.16, 0.15, 0.17))
		_rect(cnode, 0, 0, cw, 7, Color(0.78, 0.8, 0.88))
		for ci in 4:
			var crack_x := cw * (0.18 + 0.2 * float(ci))
			_poly(cnode, PackedVector2Array([Vector2(crack_x, 6), Vector2(crack_x + 5, 6), Vector2(crack_x - 4, 34)]), Color(0.05, 0.05, 0.07))
		cnode.position = Vector2(float(p[0]), float(p[1]))
		_dyn.add_child(cnode)
		_platforms_rt.append({ "x": float(p[0]), "top": float(p[1]), "w": cw, "base_x": float(p[0]), "base_top": float(p[1]),
			"axis": "", "range": 0.0, "speed": 0.0, "dx": 0.0, "dtop": 0.0, "node": cnode,
			"kind": "crumble", "cstate": "solid", "ct": 0.0 })
	# v0.19.0: echo platforms — solid always (never a soft-lock), but in
	# the cave darkness they are only faint outlines until the dog's bark
	# echo lights them; without the dog they stay faintly visible.
	for p in _cfg.get("echo_plats", []):
		var enode := Node2D.new()
		var ew := float(p[2])
		_poly(enode, PackedVector2Array([Vector2(0, 0), Vector2(ew, 0), Vector2(ew - 30, 46), Vector2(ew * 0.5, 66), Vector2(28, 44)]), Color(0.16, 0.22, 0.28))
		_rect(enode, 0, 0, ew, 8, Color(0.62, 0.92, 1.0))
		_rect(enode, 12, 16, ew - 24, 5, Color(0.3, 0.5, 0.62))
		enode.position = Vector2(float(p[0]), float(p[1]))
		enode.modulate.a = 0.12
		_dyn.add_child(enode)
		var ert := { "x": float(p[0]), "top": float(p[1]), "w": ew, "base_x": float(p[0]), "base_top": float(p[1]),
			"axis": "", "range": 0.0, "speed": 0.0, "dx": 0.0, "dtop": 0.0, "node": enode,
			"kind": "echo_timed" if bool(_cfg.get("echo_timed", false)) else "echo" }
		_platforms_rt.append(ert)
		_echo_plats.append(ert)
	# lever gate
	var gate_cfg: Array = _cfg.get("gate", [])
	if gate_cfg.size() == 2:
		var gx := float(gate_cfg[0])
		var lx := float(gate_cfg[1])
		var gnode := Node2D.new()
		gnode.position = Vector2(gx, GROUND_Y)
		for i in 5:
			_rect(gnode, -26.0 + float(i) * 13.0, -236.0, 6.0, 236.0, Color(0.35, 0.38, 0.45))
		_rect(gnode, -30.0, -240.0, 60.0, 10.0, Color(0.3, 0.33, 0.4))
		_rect(gnode, -30.0, -126.0, 60.0, 8.0, Color(0.3, 0.33, 0.4))
		_dyn.add_child(gnode)
		var lnode := Node2D.new()
		lnode.position = Vector2(lx, GROUND_Y)
		_rect(lnode, -8.0, -26.0, 16.0, 26.0, Color(0.2, 0.16, 0.1))
		var handle := Line2D.new()
		handle.width = 7.0
		handle.default_color = Color(0.7, 0.55, 0.25)
		handle.points = PackedVector2Array([Vector2(0, -24), Vector2(26, -58)])
		lnode.add_child(handle)
		_dyn.add_child(lnode)
		_gate_rt = { "x": gx, "lever_x": lx, "open": false, "node": gnode, "handle": handle, "anim": 0.0 }
	if bool(_cfg.get("house", false)):
		var house := Node2D.new()
		house.position = Vector2(30, GROUND_Y)
		_world.add_child(house)
		_rect(house, -260, -330, 400, 330, Color(0.02, 0.027, 0.05))
		_poly(house, PackedVector2Array([
			Vector2(-300, -330), Vector2(180, -330), Vector2(90, -430), Vector2(-210, -430)]), Color(0.02, 0.027, 0.05))
		var win_glow := Sprite2D.new()
		win_glow.texture = _radial_tex(Color(1.0, 0.72, 0.3, 0.5), Color(1.0, 0.72, 0.3, 0.0))
		win_glow.position = Vector2(-60, -215)
		win_glow.scale = Vector2(1.6, 1.2)
		house.add_child(win_glow)
		_rect(house, -125, -280, 130, 130, Color(1.0, 0.74, 0.32))
		_rect(house, -66, -280, 8, 130, Color(0.02, 0.027, 0.05))
		_rect(house, -125, -221, 130, 8, Color(0.02, 0.027, 0.05))
		for i in range(6):
			_rect(_world, 560 + i * 135, GROUND_Y - 92, 15, 96, Color(0.012, 0.016, 0.03))
		_rect(_world, 545, GROUND_Y - 82, 830, 10, Color(0.012, 0.016, 0.03))
		_rect(_world, 545, GROUND_Y - 40, 830, 10, Color(0.012, 0.016, 0.03))
	# v0.6: climbable ropes and ladders
	for r in _cfg.get("ropes", []):
		var rx := float(r[0])
		var rt := float(r[1])
		var rb := float(r[2])
		_columns.append({ "x": rx, "top": rt, "bottom": rb, "kind": "rope" })
		_rect(_world, rx - 55, rt - 14, 110, 12, Color(0.12, 0.08, 0.045))
		var y := rt
		while y < rb:
			_rect(_world, rx - 3, y, 6, 26, Color(0.45, 0.36, 0.22))
			y += 44.0
		var ky := rt + 40.0
		while ky < rb - 20.0:
			_rect(_world, rx - 6, ky, 12, 7, Color(0.36, 0.28, 0.17))
			ky += 120.0
	for l in _cfg.get("ladders", []):
		var lx := float(l[0])
		var lt := float(l[1])
		_columns.append({ "x": lx, "top": lt, "bottom": GROUND_Y, "kind": "ladder" })
		_rect(_world, lx - 30, lt - 6, 9, GROUND_Y - lt + 6, Color(0.2, 0.14, 0.07))
		_rect(_world, lx + 21, lt - 6, 9, GROUND_Y - lt + 6, Color(0.2, 0.14, 0.07))
		var ry := lt + 34.0
		while ry < GROUND_Y - 8.0:
			_rect(_world, lx - 30, ry, 60, 8, Color(0.26, 0.18, 0.09))
			ry += 62.0
	# v0.6: the diamond shrine (optional puzzle)
	var sh: Array = _cfg.get("shrine", [])
	if sh.size() == 2:
		var sx := float(sh[0])
		var sy := float(sh[1])
		var node := Node2D.new()
		node.position = Vector2(sx, sy)
		_world.add_child(node)
		var got := Save.diamonds.has(str(_level_idx))
		var stone := Color(0.16, 0.18, 0.26) if not got else Color(0.1, 0.11, 0.16)
		_rect(node, -64, -176, 20, 176, stone)
		_rect(node, 44, -176, 20, 176, stone)
		_rect(node, -76, -204, 152, 30, stone)
		_rect(node, -76, -204, 152, 6, Color(0.4, 0.36, 0.22))
		var halo2 := Sprite2D.new()
		halo2.texture = _radial_tex(Color(0.55, 0.9, 1.0, 0.5), Color(0.55, 0.9, 1.0, 0.0))
		halo2.position = Vector2(0, -120)
		halo2.scale = Vector2(1.5, 1.5)
		node.add_child(halo2)
		var gem := Node2D.new()
		gem.position = Vector2(0, -120)
		_poly(gem, PackedVector2Array([Vector2(0, -26), Vector2(19, 0), Vector2(0, 26), Vector2(-19, 0)]), Color(0.55, 0.9, 1.0))
		_poly(gem, PackedVector2Array([Vector2(0, -26), Vector2(19, 0), Vector2(-19, 0)]), Color(0.85, 0.98, 1.0))
		gem.visible = not got
		node.add_child(gem)
		_shrine = { "x": sx, "top": sy, "gem": gem, "node": node }
	var glow := Sprite2D.new()
	glow.texture = _radial_tex(Color(1.0, 0.85, 0.45, 0.55), Color(1.0, 0.85, 0.45, 0.0))
	glow.position = Vector2(_end_x, GROUND_Y - 150)
	glow.scale = Vector2(2.4, 3.4)
	_world.add_child(glow)

# ---------------------------------------------------------------- water fx

## v0.9.0: build the animated water surface for one span: a waving strip, a
## bright wavy waterline, and slow drifting light streaks.
func _build_water_fx(w1: float, w2: float) -> void:
	var tops := PackedVector2Array()
	var bots := PackedVector2Array()
	var x := w1
	while x < w2:
		tops.append(Vector2(x, WATER_Y))
		bots.append(Vector2(x, WATER_Y + 130.0))
		x += 55.0
	tops.append(Vector2(w2, WATER_Y))
	bots.append(Vector2(w2, WATER_Y + 130.0))
	var pts := PackedVector2Array()
	pts.append_array(tops)
	for i in range(bots.size() - 1, -1, -1):
		pts.append(bots[i])
	var surf := Polygon2D.new()
	surf.color = _pal["water_s"]
	surf.polygon = pts
	_world.add_child(surf)
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = _pal["water_l"]
	line.points = tops
	_world.add_child(line)
	_water_fx.append({ "kind": "surf", "poly": surf, "line": line, "tops": tops,
		"pts": pts, "lpts": tops, "n": tops.size() })
	for i in 3:
		var st := Line2D.new()
		st.width = 3.0
		var c: Color = _pal["water_l"]
		c.a = 0.4
		st.default_color = c
		st.points = PackedVector2Array([Vector2(0, 0), Vector2(52, 0)])
		var sx := w1 + 60.0 + _hash01(_level_idx * 31 + i * 7) * maxf(w2 - w1 - 160.0, 40.0)
		st.position = Vector2(sx, WATER_Y + 16.0 + float(i) * 13.0)
		_world.add_child(st)
		_water_fx.append({ "kind": "streak", "node": st, "x0": w1 + 30.0, "x1": w2 - 90.0,
			"spd": 13.0 + float(i) * 6.0 })

func _update_water_fx(delta: float) -> void:
	for wf in _water_fx:
		var kind := String(wf["kind"])
		if kind == "surf":
			var tops: PackedVector2Array = wf["tops"]
			var pts: PackedVector2Array = wf["pts"]
			var lpts: PackedVector2Array = wf["lpts"]
			var n := int(wf["n"])
			for i in n:
				var wy := WATER_Y + sin(_time * 2.1 + tops[i].x * 0.021) * 3.2
				pts[i] = Vector2(tops[i].x, wy)
				lpts[i] = Vector2(tops[i].x, wy)
			(wf["poly"] as Polygon2D).polygon = pts
			(wf["line"] as Line2D).points = lpts
			wf["pts"] = pts
			wf["lpts"] = lpts
		elif kind == "streak":
			var st := wf["node"] as Line2D
			var nx := st.position.x + float(wf["spd"]) * delta
			if nx > float(wf["x1"]):
				nx = float(wf["x0"])
			st.position.x = nx
		elif kind == "pad":
			var pad := wf["node"] as Node2D
			var ph := float(wf["ph"])
			pad.position = Vector2(float(wf["bx"]) + sin(_time * 0.45 + ph) * 7.0,
				WATER_Y + 7.0 + sin(_time * 1.25 + ph) * 1.6)

# ---------------------------------------------------------------- swamp decor (chapter 2 only)

## v0.9.0: chapter 2's own scenery vocabulary — pale treeline, swamp trees
## with hanging vines, reeds and mud at the banks, a mooring dock, lily pads,
## grass tufts. All deterministic; chapter 1 never calls this.
func _build_swamp_decor() -> void:
	var hills := PackedVector2Array()
	var hx := -300.0
	while hx < _world_w + 300.0:
		hills.append(Vector2(hx, GROUND_Y - 120.0 - 55.0 * sin(hx * 0.0016 + float(_level_idx)) - 35.0 * sin(hx * 0.0043 + float(_level_idx) * 2.0)))
		hx += 260.0
	hills.append(Vector2(_world_w + 300.0, GROUND_Y + 4.0))
	hills.append(Vector2(-300.0, GROUND_Y + 4.0))
	# v0.13.0 fix: the flat alpha-0.35 hills polygon showed a hard top
	# edge (the pale "mound" in Muhammad's screenshot) overlapping the
	# terrain. Vertex-alpha gradient: invisible at the crest, denser at
	# the base, so it reads as distant misty treeline, not a solid slab.
	var hill_poly := Polygon2D.new()
	hill_poly.polygon = hills
	var hill_cols := PackedColorArray()
	for i in hills.size():
		var base_a := 0.30 if i >= hills.size() - 2 else 0.0
		hill_cols.append(Color(0.52, 0.63, 0.56, base_a))
	hill_poly.vertex_colors = hill_cols
	hill_poly.color = Color(1, 1, 1, 1)
	_world.add_child(hill_poly)
	_decor_count += 1
	var busy: Array = []
	for sx in _cfg.get("spiders", []):
		busy.append(float(sx))
	for w in _cfg.get("walkers", []):
		busy.append(float(w[0]))
	if _cfg.has("butterflies"):
		busy.append(float(_cfg["butterflies"]))
	for bx in _cfg.get("boxes", []):
		busy.append(float(bx))
	if _cfg.has("shrine"):
		busy.append(float(_cfg["shrine"][0]))
	if _cfg.has("gate"):
		busy.append(float(_cfg["gate"][0]))
	if _cfg.has("dog_cage"):
		busy.append(float(_cfg["dog_cage"]))
	if _cfg.has("dog_fetch"):
		busy.append(float(_cfg["dog_fetch"]))
	if _cfg.has("dog_dig"):
		busy.append(float(_cfg["dog_dig"]))
	if _cfg.has("dog_dig_heart"):
		busy.append(float(_cfg["dog_dig_heart"]))
	var ti := 0
	var tx := 750.0 + _hash01(_level_idx * 7 + 1) * 500.0
	while tx < _world_w - 400.0:
		var clear := true
		for b in busy:
			if absf(tx - float(b)) < 190.0:
				clear = false
		if _in_pit(tx) or _in_fpit(tx) or _in_span(tx, _water):
			clear = false
		if clear:
			_swamp_tree(tx, ti)
			_decor_count += 1
		ti += 1
		tx += 1250.0 + _hash01(_level_idx * 13 + ti * 29) * 650.0
	if _water.size() == 2:
		var w1 := float(_water[0])
		var w2 := float(_water[1])
		_reeds(w1 - 24.0, GROUND_Y, 3)
		_reeds(w1 + 16.0, WATER_Y + 8.0, 11)
		_reeds(w2 - 16.0, WATER_Y + 8.0, 23)
		_reeds(w2 + 24.0, GROUND_Y, 37)
		_decor_count += 4
		_rect(_world, w1 - 195.0, GROUND_Y, 195.0, 9, Color(0.42, 0.34, 0.22, 0.9))
		_rect(_world, w2, GROUND_Y, 195.0, 9, Color(0.42, 0.34, 0.22, 0.9))
		_decor_count += 2
		if _cfg.has("boat_x"):
			for i in 3:
				_rect(_world, w1 - 150.0 + float(i) * 62.0, WATER_Y - 4.0, 10.0, 64.0, Color(0.09, 0.065, 0.04))
			_rect(_world, w1 - 168.0, WATER_Y - 12.0, 178.0, 9, Color(0.16, 0.12, 0.07))
			_rect(_world, w1 - 168.0, WATER_Y - 12.0, 178.0, 3, Color(0.24, 0.18, 0.1))
			_decor_count += 1
			var pads := int((w2 - w1) / 430.0)
			for i in pads:
				var lx := w1 + 130.0 + float(i) * 400.0 + _hash01(_level_idx * 41 + i * 17) * 130.0
				if lx > w2 - 90.0:
					continue
				var pad := Node2D.new()
				pad.position = Vector2(lx, WATER_Y + 7.0)
				_poly(pad, _circle(30.0 + _hash01(i * 7 + _level_idx) * 12.0, 0, 0, 0.3), Color(0.12, 0.3, 0.14, 0.95))
				if i % 3 == 0:
					_poly(pad, _circle(4.5, 8.0, -2.0), Color(0.92, 0.72, 0.8))
				_world.add_child(pad)
				_water_fx.append({ "kind": "pad", "node": pad, "bx": lx, "ph": _hash01(_level_idx * 3 + i * 11) * TAU })
				_decor_count += 1
	var gi := 0
	var gx := 420.0
	while gx < _world_w - 200.0:
		if not _in_pit(gx) and not _in_fpit(gx) and not _in_span(gx, _water):
			for b in 3:
				var bx2 := gx + float(b - 1) * 9.0
				var bh := 26.0 + _hash01(_level_idx * 53 + gi * 7 + b) * 22.0
				_poly(_world, PackedVector2Array([
					Vector2(bx2 - 2.5, GROUND_Y + 2), Vector2(bx2 + 2.5, GROUND_Y + 2),
					Vector2(bx2 + float(b - 1) * 5.0, GROUND_Y - bh)]), Color(0.16, 0.27, 0.13, 0.9))
			_decor_count += 1
		gi += 1
		gx += 640.0 + _hash01(_level_idx * 59 + gi * 19) * 380.0

func _swamp_tree(tx: float, ti: int) -> void:
	var t := Node2D.new()
	t.position = Vector2(tx, GROUND_Y)
	_world.add_child(t)
	var h := 300.0 + _hash01(_level_idx * 71 + ti * 13) * 120.0
	var lean := (_hash01(ti * 31 + _level_idx) - 0.5) * 30.0
	_poly(t, PackedVector2Array([
		Vector2(-17, 0), Vector2(17, 0), Vector2(lean + 7, -h), Vector2(lean - 7, -h)]), Color(0.07, 0.06, 0.05))
	for b in 3:
		var by := -h + 26.0 + float(b) * 34.0
		var bdir := 1.0 if b % 2 == 0 else -1.0
		var bl := 95.0 + _hash01(ti * 17 + b * 7) * 60.0
		var br := Line2D.new()
		br.width = 9.0 - float(b) * 2.0
		br.default_color = Color(0.07, 0.06, 0.05)
		br.points = PackedVector2Array([
			Vector2(lean * 0.7, by), Vector2(lean * 0.7 + bdir * bl * 0.6, by - 14.0),
			Vector2(lean * 0.7 + bdir * bl, by + 26.0)])
		t.add_child(br)
	for c in 3:
		_poly(t, _circle(44.0 + _hash01(ti * 3 + c * 19) * 26.0, lean + (float(c) - 1.0) * 62.0,
			-h - 6.0 + _hash01(c * 23 + ti) * 22.0, 0.55), Color(0.15, 0.23, 0.14, 0.92))
	for v in 3:
		var vx := lean + (float(v) - 1.0) * 58.0 + (_hash01(ti * 43 + v * 3) - 0.5) * 20.0
		var vl := 70.0 + _hash01(ti * 37 + v * 9) * 80.0
		var vine := Line2D.new()
		vine.width = 3.5
		vine.default_color = Color(0.24, 0.34, 0.19, 0.85)
		var vpts := PackedVector2Array()
		for s in 5:
			vpts.append(Vector2(vx + sin(float(s) * 1.3 + float(v)) * 3.0, -h + 8.0 + vl * float(s) / 4.0))
		vine.points = vpts
		t.add_child(vine)

func _reeds(rx: float, base_y: float, seed: int) -> void:
	for i in 6:
		var bx := rx + float(i - 3) * 8.0 + (_hash01(seed * 13 + i * 7 + _level_idx) - 0.5) * 7.0
		var bh := 58.0 + _hash01(seed * 29 + i * 3) * 52.0
		var blade := Line2D.new()
		blade.width = 3.0
		blade.default_color = Color(0.15, 0.28, 0.13)
		blade.points = PackedVector2Array([Vector2(bx, base_y + 4), Vector2(bx + (_hash01(i * 41 + seed) - 0.5) * 10.0, base_y - bh)])
		_world.add_child(blade)
		if i % 2 == 0:
			_rect(_world, bx - 3.5, base_y - bh - 15.0, 7.0, 17.0, Color(0.3, 0.2, 0.1))

# ---------------------------------------------------------------- mountains (v0.18.0)

## Chapter 3 scenery vocabulary: snow-capped peak silhouettes, pine/cedar
## trees, rocky outcrops and cairns — deterministic per level, dusk palette.
func _build_mountain_decor() -> void:
	# v0.18.2: distant peaks are the black textured parallax ranges
	# (see _build_parallax) — no photo, no flat triangles.
	# pine / cedar silhouettes along the path
	var tx := 480.0 + _hash01(_level_idx * 11 + 3) * 420.0
	var ti := 0
	while tx < _world_w - 200.0:
		if not _in_pit(tx) and not _in_span(tx, _water):
			_pine_tree(tx, ti)
		tx += 780.0 + _hash01(_level_idx * 13 + ti * 29) * 620.0
		ti += 1
	# rocky outcrops + cairns (stacked stones marking the path)
	var rx := 700.0
	var ri := 0
	while rx < _world_w - 300.0:
		if not _in_pit(rx):
			var rw := 90.0 + _hash01(_level_idx * 31 + ri * 19) * 110.0
			var rh := 46.0 + _hash01(_level_idx * 37 + ri * 23) * 60.0
			_poly(_world, PackedVector2Array([
				Vector2(rx, GROUND_Y + 2), Vector2(rx + rw * 0.3, GROUND_Y - rh),
				Vector2(rx + rw * 0.72, GROUND_Y - rh * 0.72), Vector2(rx + rw, GROUND_Y + 2)]),
				Color(0.11, 0.12, 0.17))
			_poly(_world, PackedVector2Array([
				Vector2(rx + rw * 0.3, GROUND_Y - rh), Vector2(rx + rw * 0.72, GROUND_Y - rh * 0.72),
				Vector2(rx + rw * 0.55, GROUND_Y - rh * 0.8)]), Color(0.8, 0.85, 0.95, 0.85))
		rx += 1150.0 + _hash01(_level_idx * 41 + ri * 17) * 700.0
		ri += 1
	var cx := 1500.0
	while cx < _world_w - 600.0:
		if not _in_pit(cx):
			for k in 4:
				var sw := 52.0 - float(k) * 10.0
				_rect(_world, cx - sw / 2.0, GROUND_Y - 16.0 - float(k) * 15.0, sw, 14.0,
					Color(0.2, 0.21, 0.27).lightened(float(k) * 0.06))
		cx += 2100.0

func _pine_tree(tx: float, ti: int) -> void:
	var h := 300.0 + _hash01(_level_idx * 71 + ti * 13) * 150.0
	var node := Node2D.new()
	node.position = Vector2(tx, GROUND_Y)
	_world.add_child(node)
	_poly(node, PackedVector2Array([
		Vector2(-13, 0), Vector2(-7, -h * 0.55), Vector2(7, -h * 0.55), Vector2(13, 0)]),
		Color(0.05, 0.04, 0.05))
	var tiers := 4
	for k in tiers:
		var f := float(k) / float(tiers)
		var tw := lerpf(150.0, 44.0, f)
		var ty := -h * (0.34 + 0.17 * float(k))
		_poly(node, PackedVector2Array([
			Vector2(-tw, ty), Vector2(0, ty - h * 0.3), Vector2(tw, ty),
			Vector2(tw * 0.55, ty + 14), Vector2(-tw * 0.55, ty + 14)]),
			Color(0.04, 0.09, 0.08).lightened(f * 0.12))
	# snow dusting on the top tier
	_poly(node, PackedVector2Array([
		Vector2(-30, -h * 0.94), Vector2(0, -h * 1.06), Vector2(30, -h * 0.94),
		Vector2(12, -h * 0.9), Vector2(-12, -h * 0.9)]), Color(0.85, 0.89, 0.97, 0.9))
	_decor_count += 1

## Yellow warning sign (same language as the pit signs).
func _warn_sign(sx: float) -> void:
	var sgn := Node2D.new()
	sgn.position = Vector2(sx, GROUND_Y)
	_world.add_child(sgn)
	_rect(sgn, -5, -120, 10, 120, Color(0.16, 0.11, 0.06))
	_rect(sgn, -42, -172, 84, 56, Color(0.85, 0.62, 0.18))
	_rect(sgn, -42, -172, 84, 6, Color(0.98, 0.82, 0.35))
	_rect(sgn, -4, -160, 8, 30, Color(0.1, 0.05, 0.02))
	_rect(sgn, -4, -124, 8, 8, Color(0.1, 0.05, 0.02))

## Build rising-water / wind / rockfall hazard state + visuals from cfg.
func _build_mountain_hazards() -> void:
	var rc: Array = _cfg.get("rise", [])
	if rc.size() == 5:
		var x1 := float(rc[0])
		var x2 := float(rc[1])
		var body := Polygon2D.new()
		body.color = Color(0.05, 0.24, 0.42, 0.88)
		_dyn.add_child(body)
		var line := Line2D.new()
		line.width = 4.0
		line.default_color = Color(0.8, 0.93, 1.0, 0.95)
		_dyn.add_child(line)
		_rise = { "x1": x1, "x2": x2, "start_y": float(rc[2]), "top_y": float(rc[3]),
			"speed": float(rc[4]), "y": float(rc[2]), "active": false,
			"body": body, "line": line }
		_warn_sign(x1 - 220.0)
		_update_rise_visual()
	for wz in _cfg.get("wind", []):
		var streaks: Array = []
		for i in 14:
			var st := Line2D.new()
			st.width = 3.0
			st.default_color = Color(0.9, 0.94, 1.0, 0.0)
			st.points = PackedVector2Array([Vector2(0, 0), Vector2(64, 0)])
			_dyn.add_child(st)
			streaks.append(st)
		_winds.append({ "x1": float(wz[0]), "x2": float(wz[1]), "dir": float(wz[2]),
			"str": float(wz[3]), "streaks": streaks, "phase_off": _hash01(int(wz[0])) * 4.7 })
		_warn_sign(float(wz[0]) - 220.0)
	var rf: Array = _cfg.get("rockfall", [])
	if not rf.is_empty():
		_warn_sign(float(rf[0]) - 260.0)
	for i in rf.size():
		var rx := float(rf[i])
		var shadow := Polygon2D.new()
		shadow.polygon = _circle(46.0, 0, 0, 0.24)
		shadow.color = Color(0, 0, 0, 0.0)
		shadow.position = Vector2(rx, GROUND_Y - 4.0)
		_dyn.add_child(shadow)
		var rock := Node2D.new()
		_poly(rock, PackedVector2Array([
			Vector2(-34, -8), Vector2(-14, -36), Vector2(20, -30), Vector2(36, 2),
			Vector2(16, 30), Vector2(-20, 26)]), Color(0.24, 0.25, 0.31))
		_poly(rock, PackedVector2Array([
			Vector2(-14, -36), Vector2(20, -30), Vector2(6, -12)]), Color(0.82, 0.86, 0.95))
		rock.visible = false
		_dyn.add_child(rock)
		_rocks.append({ "x": rx, "t": _hash01(i * 37 + _level_idx * 7) * 3.4,
			"state": "wait", "y": 150.0, "shadow": shadow, "node": rock, "hit_done": false })

func _update_rise_visual() -> void:
	if _rise.is_empty():
		return
	var x1 := float(_rise["x1"])
	var x2 := float(_rise["x2"])
	var y := float(_rise["y"])
	(_rise["body"] as Polygon2D).polygon = PackedVector2Array([
		Vector2(x1, y), Vector2(x2, y), Vector2(x2, 1420), Vector2(x1, 1420)])
	var pts := PackedVector2Array()
	var x := x1
	while x < x2:
		pts.append(Vector2(x, y + sin(_time * 2.6 + x * 0.03) * 3.0))
		x += 60.0
	pts.append(Vector2(x2, y))
	(_rise["line"] as Line2D).points = pts

func _mtn_hint(key: String, text_key: String) -> void:
	if _mtn_hints.has(key):
		return
	_mtn_hints[key] = true
	_hud.set("hint_text", _tr(text_key))
	_hud.set("hint_t", 4.5)

## Wind gust strength at the hero right now (signed px/s push), 0 if calm.
func _wind_push() -> float:
	for wz in _winds:
		if _px > float(wz["x1"]) and _px < float(wz["x2"]):
			var ph := fmod(_time + float(wz["phase_off"]), 4.7)
			if ph > 3.1:
				var ramp := clampf((ph - 3.1) / 0.35, 0.0, 1.0) * clampf((4.7 - ph) / 0.35, 0.0, 1.0)
				return float(wz["dir"]) * float(wz["str"]) * ramp
	return 0.0

func _update_mountain(delta: float) -> void:
	# --- rising water: starts when the hero enters the valley, pauses
	# while he waits on safe high ground, recedes after he crosses
	if not _rise.is_empty():
		var x1 := float(_rise["x1"])
		var x2 := float(_rise["x2"])
		if not bool(_rise["active"]) and _alive and _px > x1 - 60.0 and _px < x2:
			_rise["active"] = true
			_mtn_hint("rise", "hint_rise")
			_play("rumble", 0.8)
		if bool(_rise["active"]):
			var y := float(_rise["y"])
			if _px >= x2:
				y = move_toward(y, float(_rise["start_y"]), 60.0 * delta)
				if y >= float(_rise["start_y"]) - 1.0:
					_rise["active"] = false
			elif _feet <= y - 240.0:
				pass  # safe high ground: the water waits
			else:
				var mult := float(_diff.get("mult", 1.0))
				y = maxf(y - float(_rise["speed"]) * mult * delta, float(_rise["top_y"]))
			_rise["y"] = y
			_update_rise_visual()
			if _alive and not _frozen and not _drowning and _px > x1 and _px < x2 \
					and _feet > y + 30.0 and not _aboard:
				_start_drown(y)
	# --- wind streaks: faint during the warning, fast during the gust
	for wz in _winds:
		var ph := fmod(_time + float(wz["phase_off"]), 4.7)
		var warn := ph > 2.2 and ph <= 3.1
		var gust := ph > 3.1
		var streaks: Array = wz["streaks"]
		for i in streaks.size():
			var st := streaks[i] as Line2D
			if not warn and not gust:
				st.default_color.a = 0.0
				continue
			var span := float(wz["x2"]) - float(wz["x1"])
			var spd := (260.0 if warn else 720.0) * float(wz["dir"])
			var sx := float(wz["x1"]) + fmod(_hash01(i * 53 + _level_idx) * span + _time * spd, span)
			if sx < float(wz["x1"]):
				sx += span
			st.position = Vector2(sx, 420.0 + _hash01(i * 29 + 7) * 480.0)
			st.scale.x = float(wz["dir"]) * (0.7 if warn else 1.5)
			st.default_color.a = 0.28 if warn else 0.55
		if _alive and _px > float(wz["x1"]) - 60.0 and _px < float(wz["x2"]):
			_mtn_hint("wind", "hint_wind")
	# --- rockfall: shadow telegraph, then the rock drops
	for r in _rocks:
		r["t"] = float(r["t"]) + delta
		var state := String(r["state"])
		var shadow := r["shadow"] as Polygon2D
		var node := r["node"] as Node2D
		if state == "wait":
			shadow.color.a = 0.0
			node.visible = false
			if float(r["t"]) > 3.4 and absf(_px - float(r["x"])) < 1500.0:
				r["state"] = "warn"
				r["t"] = 0.0
				_mtn_hint("rock", "hint_rockfall")
		elif state == "warn":
			var f := clampf(float(r["t"]) / 0.9, 0.0, 1.0)
			shadow.color.a = 0.12 + f * 0.4
			shadow.scale = Vector2(0.5 + f * 0.6, 1.0)
			if float(r["t"]) >= 0.9:
				r["state"] = "fall"
				r["t"] = 0.0
				r["y"] = 150.0
				r["hit_done"] = false
				node.visible = true
		elif state == "fall":
			r["y"] = float(r["y"]) + 1900.0 * delta
			node.position = Vector2(float(r["x"]), float(r["y"]))
			node.rotation += delta * 2.2
			if not bool(r["hit_done"]) and _alive and not _frozen \
					and absf(_px - float(r["x"])) < 48.0 and _feet > GROUND_Y - 70.0 \
					and float(r["y"]) > GROUND_Y - 120.0:
				r["hit_done"] = true
				_die()
			if float(r["y"]) >= GROUND_Y - 16.0:
				r["state"] = "rest"
				r["t"] = 0.0
				node.position.y = GROUND_Y - 16.0
				node.rotation = 0.0
				shadow.color.a = 0.0
				_play("rumble", 1.3)
				_dirt_puff(float(r["x"]))
		elif state == "rest":
			if float(r["t"]) > 1.1:
				r["state"] = "wait"
				r["t"] = 0.0
				node.visible = false
	# --- crumbling ledges
	for i in _platforms_rt.size():
		var p: Dictionary = _platforms_rt[i]
		if String(p.get("kind", "")) != "crumble":
			continue
		var cnode := p["node"] as Node2D
		var cstate := String(p["cstate"])
		if cstate == "solid":
			if _on_floor and _support == "platform" and _support_idx == i:
				p["ct"] = float(p["ct"]) + delta
				_mtn_hint("crumble", "hint_crumble")
				if float(p["ct"]) > 0.35:
					cnode.position.x = float(p["base_x"]) + sin(_time * 55.0) * 2.5
				if float(p["ct"]) >= 0.75:
					p["cstate"] = "falling"
					p["ct"] = 0.0
					_play("rumble", 1.5)
			else:
				p["ct"] = maxf(float(p["ct"]) - delta * 2.0, 0.0)
				cnode.position.x = float(p["base_x"])
		elif cstate == "falling":
			p["ct"] = float(p["ct"]) + delta
			cnode.position.y = float(p["base_top"]) + float(p["ct"]) * float(p["ct"]) * 900.0
			cnode.modulate.a = clampf(1.0 - float(p["ct"]) / 0.8, 0.0, 1.0)
			if float(p["ct"]) > 0.8:
				p["cstate"] = "gone"
				p["ct"] = 0.0
				cnode.visible = false
		elif cstate == "gone":
			p["ct"] = float(p["ct"]) + delta
			if float(p["ct"]) >= 2.6:
				p["cstate"] = "solid"
				p["ct"] = 0.0
				cnode.visible = true
				cnode.modulate.a = 1.0
				cnode.position = Vector2(float(p["base_x"]), float(p["base_top"]))
	# --- eagles: perch, screech, swoop at the hero, climb back
	for e in _eagles:
		if not bool(e["alive"]):
			continue
		var spr := e["spr"] as AnimatedSprite2D
		var estate := String(e["state"])
		e["t"] = float(e["t"]) + delta
		if estate == "perch":
			spr.position = Vector2(float(e["hx"]), float(e["hy"]) + sin(_time * 1.8 + float(e["hx"])) * 6.0)
			spr.flip_h = _px < float(e["hx"])
			if _alive and not _frozen and float(e["t"]) > float(e["cd"]) \
					and absf(_px - float(e["hx"])) < 640.0 and _feet > float(e["hy"]) - 60.0:
				e["state"] = "alert"
				e["t"] = 0.0
				_play("bat_swoop", 0.62)
				_play_bark()
				(e["mark"] as Node2D).visible = true
		elif estate == "alert":
			if float(e["t"]) >= 0.55:
				e["state"] = "swoop"
				e["t"] = 0.0
				e["tx"] = _px
				e["ty"] = _feet - 80.0
				(e["mark"] as Node2D).visible = false
				spr.play("dive")
		elif estate == "swoop":
			var pos := spr.position
			var target := Vector2(float(e["tx"]), float(e["ty"]))
			var to := target - pos
			if to.length() < 46.0 or float(e["t"]) > 1.6:
				e["state"] = "return"
				e["t"] = 0.0
				spr.play("flap")
			else:
				pos += to.normalized() * 640.0 * _cf * delta
				spr.position = pos
				spr.flip_h = to.x < 0.0
				spr.rotation = clampf(to.angle() * 0.35, -0.5, 0.5) * (1.0 if to.x >= 0.0 else -1.0)
			e["x"] = spr.position.x
			e["y"] = spr.position.y
			if _alive and not _frozen and _overlap(spr.position.x, spr.position.y, 42.0, 30.0):
				_die()
		elif estate == "return":
			var home := Vector2(float(e["hx"]), float(e["hy"]))
			spr.position = spr.position.move_toward(home, 430.0 * delta)
			spr.flip_h = home.x < spr.position.x
			spr.rotation = move_toward(spr.rotation, 0.0, delta * 2.0)
			e["x"] = spr.position.x
			e["y"] = spr.position.y
			if spr.position.distance_to(home) < 14.0:
				e["state"] = "perch"
				e["t"] = 0.0
				e["cd"] = 2.4

func _add_eagle(sx: float, sy: float) -> void:
	# perch rock under the eagle
	var perch := Node2D.new()
	perch.position = Vector2(sx, sy + 46.0)
	_poly(perch, PackedVector2Array([
		Vector2(-46, 60), Vector2(-20, 0), Vector2(24, -6), Vector2(48, 60)]),
		Color(0.12, 0.13, 0.18))
	_poly(perch, PackedVector2Array([
		Vector2(-20, 0), Vector2(24, -6), Vector2(10, 8)]), Color(0.82, 0.86, 0.95))
	_dyn.add_child(perch)
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "flap", "res://assets/eagle", "flap%d", 4, 7.0, true)
	_add_anim(sf, "dive", "res://assets/eagle", "dive%d", 1, 7.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(0.78, 0.78)
	spr.position = Vector2(sx, sy)
	_dyn.add_child(spr)
	spr.play("flap")
	var mark := _make_mark(spr)
	mark.position = Vector2(40, -70)
	_eagles.append({ "x": sx, "y": sy, "hx": sx, "hy": sy, "state": "perch",
		"t": 0.0, "cd": 0.6, "tx": sx, "ty": sy, "alive": true, "spr": spr, "mark": mark })

func _build_level_dyn() -> void:
	for sx in _cfg.get("spiders", []):
		_add_spider(float(sx), false)
	for gx in _cfg.get("guards", []):
		_add_spider(float(gx), true)
	for w in _cfg.get("walkers", []):
		_add_walker(float(w[0]), float(w[1]))
	for b in _cfg.get("bats", []):
		_add_bat(float(b[0]), float(b[1]), float(b[2]))
	for l in _cfg.get("lurkers", []):
		_add_lurker(float(l[0]), float(l[1]))
	for c in _cfg.get("chargers", []):
		_add_charger(float(c[0]), float(c[1]), bool(_cfg.get("no_tree", false)))
	for dx in _cfg.get("droppers", []):
		_add_dropper(float(dx))
	for eg in _cfg.get("eagles", []):
		_add_eagle(float(eg[0]), float(eg[1]))
	for sx2 in _cfg.get("spitters", []):
		_add_spitter(float(sx2), bool(_cfg.get("no_tree", false)))
	for gx in _cfg.get("ghosts", []):
		var spr := AnimatedSprite2D.new()
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sf := SpriteFrames.new()
		sf.remove_animation("default")
		_add_anim(sf, "fly", "res://assets/ghost", "Ghost%d", 4, 7.0, true)
		spr.sprite_frames = sf
		spr.scale = Vector2(3.0, 3.0)
		spr.position = Vector2(float(gx), 830.0)
		_dyn.add_child(spr)
		spr.play("fly")
		_ghosts.append({ "x": float(gx), "y": 830.0, "home_y": 830.0, "cave": false, "alive": true, "chasing": false, "spr": spr, "spd": 0.0 })
	# v0.22.0: enemies INSIDE a hidden cave (level 11) — lurker on the cave
	# floor, a ghost and bats in the lantern dark; active only underground
	for l in _cfg.get("cave_lurkers", []):
		_add_lurker(float(l[0]), float(l[1]), true)
	for b in _cfg.get("cave_bats", []):
		_add_bat(float(b[0]), CAVE_Y - 235.0, float(b[1]), true)
	for gx in _cfg.get("cave_ghosts", []):
		var cspr := AnimatedSprite2D.new()
		cspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var csf := SpriteFrames.new()
		csf.remove_animation("default")
		_add_anim(csf, "fly", "res://assets/ghost", "Ghost%d", 4, 7.0, true)
		cspr.sprite_frames = csf
		cspr.scale = Vector2(3.0, 3.0)
		cspr.position = Vector2(float(gx), CAVE_Y - 150.0)
		_dyn.add_child(cspr)
		cspr.play("fly")
		_ghosts.append({ "x": float(gx), "y": CAVE_Y - 150.0, "home_y": CAVE_Y - 150.0, "cave": true, "alive": true, "chasing": false, "spr": cspr, "spd": 0.0 })
	if _cfg.has("butterflies"):
		_build_butterflies(float(_cfg["butterflies"]))
	for bx in _cfg.get("boxes", []):
		var node := Node2D.new()
		_rect(node, -BOX / 2, -BOX, BOX, BOX, Color(0.13, 0.09, 0.05))
		_rect(node, -BOX / 2 + 7, -BOX + 7, BOX - 14, BOX - 14, Color(0.1, 0.07, 0.04))
		var diag := Line2D.new()
		diag.width = 5.0
		diag.default_color = Color(0.05, 0.035, 0.02)
		diag.points = PackedVector2Array([Vector2(-BOX / 2 + 4, -4), Vector2(BOX / 2 - 4, -BOX + 4)])
		node.add_child(diag)
		var diag2 := Line2D.new()
		diag2.width = 5.0
		diag2.default_color = Color(0.05, 0.035, 0.02)
		diag2.points = PackedVector2Array([Vector2(-BOX / 2 + 4, -BOX + 4), Vector2(BOX / 2 - 4, -4)])
		node.add_child(diag2)
		node.position = Vector2(float(bx), GROUND_Y)
		_dyn.add_child(node)
		_boxes.append({ "x": float(bx), "y": GROUND_Y, "vy": 0.0, "home": float(bx), "node": node, "respawn_t": 0.0, "splashed": false })
	if _cfg.has("boat_x") and float(_cfg["boat_x"]) >= 0.0:
		# v0.12.0: a real wooden rowboat in layers — hull back, the seated
		# rowing hero, hull front (hides his legs), then the oar in front so
		# its blade shows in the water. Node origin = gunwale centre.
		var node := Node2D.new()
		var back := Sprite2D.new()
		back.texture = load("res://assets/boat/boat_back.png")
		back.scale = Vector2(BOAT_HULL_SCALE, BOAT_HULL_SCALE)
		back.position = Vector2(0, 22.7)
		node.add_child(back)
		_row_spr = AnimatedSprite2D.new()
		var rsf := SpriteFrames.new()
		rsf.remove_animation("default")
		_add_anim(rsf, "row", "res://assets/hero/row", "row%d", 8, 9.0, true)
		_row_spr.sprite_frames = rsf
		_row_spr.scale = Vector2(0.69, 0.69)
		_row_spr.position = Vector2(2, -5)
		_row_spr.visible = false
		node.add_child(_row_spr)
		_row_spr.play("row")
		# v0.12.1: dog seated at the stern beside the hero, behind the front
		# hull so his legs are hidden inside the boat; flips with the boat
		_boat_dog_spr = AnimatedSprite2D.new()
		var bdsf := SpriteFrames.new()
		bdsf.remove_animation("default")
		_add_anim(bdsf, "sit", "res://assets/dog/sit", "sit%d", 4, 5.0, true)
		_add_anim(bdsf, "bark", "res://assets/dog/bark", "bark%d", 4, 10.0, true)
		_boat_dog_spr.sprite_frames = bdsf
		_boat_dog_spr.scale = Vector2(1.22, 1.22)
		_boat_dog_spr.position = Vector2(-80, -6)
		_boat_dog_spr.visible = false
		node.add_child(_boat_dog_spr)
		_boat_dog_spr.play("sit")
		var front := Sprite2D.new()
		front.texture = load("res://assets/boat/boat_front.png")
		front.scale = Vector2(BOAT_HULL_SCALE, BOAT_HULL_SCALE)
		front.position = Vector2(0, 22.7)
		node.add_child(front)
		_oar_spr = AnimatedSprite2D.new()
		var osf := SpriteFrames.new()
		osf.remove_animation("default")
		_add_anim(osf, "row", "res://assets/hero/row", "oar%d", 8, 9.0, true)
		_oar_spr.sprite_frames = osf
		_oar_spr.scale = Vector2(0.69, 0.69)
		_oar_spr.position = Vector2(2, -5)
		_oar_spr.visible = false
		node.add_child(_oar_spr)
		_oar_spr.play("row")
		var lamp := Sprite2D.new()
		lamp.texture = _radial_tex(Color(1.0, 0.78, 0.35, 0.8), Color(1.0, 0.78, 0.35, 0.0))
		lamp.position = Vector2(118, -42)
		lamp.scale = Vector2(0.55, 0.55)
		node.add_child(lamp)
		node.position = Vector2(float(_cfg["boat_x"]), _boat_deck)
		_dyn.add_child(node)
		_boat = { "x": float(_cfg["boat_x"]), "node": node, "hull_scale": BOAT_HULL_SCALE }
	if bool(_cfg.get("boss", false)):
		_build_boss_arena()
	elif _rescue:
		_build_rescue_props()
	if _cfg.has("dog_cage"):
		_build_dog_cage(float(_cfg["dog_cage"]))
	if _cfg.has("dog_fetch"):
		_build_fetch_burrow(float(_cfg["dog_fetch"]))
	if _cfg.has("dog_dig"):
		_build_dig_spot(float(_cfg["dog_dig"]), "diamond")
	if _cfg.has("dog_dig_heart"):
		_build_dig_spot(float(_cfg["dog_dig_heart"]), "heart")
	if _cfg.has("cave"):
		_build_cave()
	_build_ch4x()


# ------------------------------------------------- butterflies (v0.22.0)
## Muhammad, level 15: the useless bottom lever now frees imprisoned
## butterflies (real sourced sprite, CREDITS.md). They flutter around
## Anas granting temporary invincibility — he can walk past the spitter.
func _build_butterflies(lever_x: float) -> void:
	# v0.22.1 (Muhammad could not find/see them): the cage hangs exactly
	# where the spitter-tree canopy blobs are, so cage/lever/prompt sit
	# ABOVE canopy (z 0) and fog (z 30), bigger and brighter, with a dark
	# backdrop + warm glow so the blue butterflies read against the leaves.
	var cage := Node2D.new()
	cage.position = Vector2(lever_x, GROUND_Y - 300.0)
	cage.z_index = 42
	_dyn.add_child(cage)
	var backdrop := _poly(cage, _circle(112.0, 0.0, 0.0, 1.08), Color(0.015, 0.04, 0.07, 0.62))
	backdrop.z_index = -2
	var cage_glow := Sprite2D.new()
	cage_glow.texture = _radial_tex(Color(1.0, 0.82, 0.4, 0.5), Color(1.0, 0.82, 0.4, 0.0))
	cage_glow.scale = Vector2(1.45, 1.3)
	cage_glow.z_index = -1
	cage.add_child(cage_glow)
	# hanging cage: dome + bars + base (the butterflies are inside)
	var chain := Line2D.new()
	chain.width = 5.0
	chain.default_color = Color(0.85, 0.7, 0.4)
	chain.points = PackedVector2Array([Vector2(0, -330), Vector2(0, -104)])
	cage.add_child(chain)
	for i in 7:
		var bx := -96.0 + float(i) * 32.0
		_rect(cage, bx - 3.5, -102.0, 7.0, 204.0, Color(0.98, 0.8, 0.42))
	_rect(cage, -108.0, -112.0, 216.0, 14.0, Color(1.0, 0.84, 0.45))
	_rect(cage, -108.0, 98.0, 216.0, 14.0, Color(1.0, 0.84, 0.45))
	_poly(cage, PackedVector2Array([Vector2(-108, -112), Vector2(0, -172), Vector2(108, -112)]), Color(0.92, 0.7, 0.34))
	_poly(cage, _circle(14.0, 0.0, -172.0), Color(1.0, 0.86, 0.45))
	# lever on the ground under the cage
	var lever := Node2D.new()
	lever.position = Vector2(lever_x, GROUND_Y)
	lever.z_index = 42
	_dyn.add_child(lever)
	var lever_glow := Sprite2D.new()
	lever_glow.texture = _radial_tex(Color(1.0, 0.82, 0.4, 0.55), Color(1.0, 0.82, 0.4, 0.0))
	lever_glow.position = Vector2(0, -52)
	lever_glow.scale = Vector2(1.1, 0.9)
	lever_glow.z_index = -1
	lever.add_child(lever_glow)
	_rect(lever, -42.0, -18.0, 84.0, 18.0, Color(0.42, 0.32, 0.18))
	var handle := Line2D.new()
	handle.width = 11.0
	handle.default_color = Color(0.98, 0.8, 0.42)
	handle.points = PackedVector2Array([Vector2(0, -12), Vector2(-36, -92)])
	lever.add_child(handle)
	_poly(lever, _circle(19.0, -38.0, -98.0), Color(1.0, 0.78, 0.28))
	_poly(lever, _circle(9.0, -44.0, -104.0), Color(1.0, 0.95, 0.75))
	# persistent prompt between cage and lever until freed (AR/EN) — the
	# old one-shot float text was easy to miss while fighting the spitter
	var prompt := Node2D.new()
	prompt.position = Vector2(lever_x, GROUND_Y - 158.0)
	prompt.z_index = 45
	_dyn.add_child(prompt)
	_rect(prompt, -318.0, -40.0, 636.0, 80.0, Color(0.02, 0.04, 0.08, 0.85))
	_rect(prompt, -318.0, -40.0, 636.0, 6.0, Color(1.0, 0.82, 0.4))
	_rect(prompt, -318.0, 34.0, 636.0, 6.0, Color(1.0, 0.82, 0.4))
	_poly(prompt, PackedVector2Array([Vector2(-22, 46), Vector2(22, 46), Vector2(0, 82)]), Color(1.0, 0.82, 0.4))
	var plabel := Label.new()
	plabel.text = _tr("butterfly_prompt")
	plabel.add_theme_font_override("font", Data.font())
	plabel.add_theme_font_size_override("font_size", 33)
	plabel.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	plabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plabel.position = Vector2(-318, -40)
	plabel.size = Vector2(636, 80)
	plabel.layout_direction = Control.LAYOUT_DIRECTION_LTR
	prompt.add_child(plabel)
	var glow := Sprite2D.new()
	glow.texture = _radial_tex(Color(1.0, 0.85, 0.45, 0.4), Color(1.0, 0.85, 0.45, 0.0))
	glow.scale = Vector2(2.6, 2.2)
	glow.z_index = 41
	glow.visible = false
	_dyn.add_child(glow)
	var nodes: Array = []
	var tints := [Color(1.25, 1.25, 1.25), Color(1.25, 0.85, 1.0), Color(0.85, 1.15, 1.25), Color(1.25, 1.1, 0.7), Color(0.95, 1.25, 0.95)]
	for i in 5:
		var spr := AnimatedSprite2D.new()
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var sf := SpriteFrames.new()
		sf.remove_animation("default")
		# v0.22.1: frames on disk are fly0..fly7 — _add_anim is 1-based and
		# loaded fly1..fly8, so fly0 never showed and every 8th frame was
		# a missing (null) texture. Load the real 0-based set.
		sf.add_animation("fly")
		sf.set_animation_speed("fly", 14.0)
		sf.set_animation_loop("fly", true)
		for fi in 8:
			sf.add_frame("fly", load("res://assets/butterfly/fly%d.png" % fi))
		spr.sprite_frames = sf
		spr.scale = Vector2(0.45, 0.45)
		spr.modulate = tints[i]
		spr.z_index = 44
		spr.position = Vector2(lever_x + cos(float(i) * 1.93) * 40.0,
			GROUND_Y - 300.0 + sin(float(i) * 1.93) * 46.0)
		_dyn.add_child(spr)
		spr.play("fly")
		spr.frame = i % 8
		nodes.append(spr)
	_bfly = { "lever_x": lever_x, "freed": false, "cage": cage, "handle": handle,
		"nodes": nodes, "glow": glow, "hinted": false, "prompt": prompt,
		"lever_glow": lever_glow, "cage_glow": cage_glow }

func _free_butterflies() -> void:
	if _bfly.is_empty() or bool(_bfly["freed"]):
		return
	_bfly["freed"] = true
	_power_t = POWER_DUR
	(_bfly["handle"] as Line2D).points = PackedVector2Array([Vector2(0, -12), Vector2(40, -86)])
	if _bfly.get("prompt") != null:
		(_bfly["prompt"] as Node2D).visible = false
	if _bfly.get("lever_glow") != null:
		(_bfly["lever_glow"] as Sprite2D).visible = false
	for spr in _bfly["nodes"]:
		var btw := (spr as AnimatedSprite2D).create_tween()
		btw.tween_property(spr, "scale", Vector2(0.58, 0.58), 0.35)
		btw.tween_property(spr, "scale", Vector2(0.48, 0.48), 0.5)
	_spark(Vector2(float(_bfly["lever_x"]), GROUND_Y - 300.0))
	_spark(Vector2(float(_bfly["lever_x"]) - 70.0, GROUND_Y - 250.0))
	_spark(Vector2(float(_bfly["lever_x"]) + 70.0, GROUND_Y - 350.0))
	var cage := _bfly["cage"] as Node2D
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(cage, "position:y", GROUND_Y - 640.0, 1.4)
	tw.tween_property(cage, "modulate:a", 0.0, 1.4)
	_play("clank")
	_play("heart_get", 1.2)
	_show_float_text(_tr("butterfly_power"))

func _update_butterflies(delta: float) -> void:
	if _power_t > 0.0:
		_power_t = maxf(_power_t - delta, 0.0)
	if _hud != null:
		_hud.set("power_frac", _power_t / POWER_DUR if _power_t > 0.0 else -1.0)
	if _bfly.is_empty():
		return
	var nodes: Array = _bfly["nodes"]
	var freed := bool(_bfly["freed"])
	if not freed:
		var pulse := 1.0 + sin(_time * 4.2) * 0.035
		if _bfly.get("prompt") != null:
			var pr := _bfly["prompt"] as Node2D
			pr.visible = true
			pr.scale = Vector2(pulse, pulse)
		if _bfly.get("lever_glow") != null:
			(_bfly["lever_glow"] as Sprite2D).scale = Vector2(1.1, 0.9) * (1.0 + sin(_time * 4.2) * 0.16)
		if _bfly.get("cage_glow") != null:
			(_bfly["cage_glow"] as Sprite2D).scale = Vector2(1.45, 1.3) * (1.0 + sin(_time * 3.1) * 0.07)
	if not freed and _alive and not bool(_bfly.get("hinted", false)) \
			and absf(_px - float(_bfly["lever_x"])) < 520.0:
		_bfly["hinted"] = true
		_show_float_text(_tr("butterfly_hint"))
	for i in nodes.size():
		var spr := nodes[i] as AnimatedSprite2D
		var ph := _time * (2.1 + float(i) * 0.37) + float(i) * 1.93
		if freed:
			# flutter in lissajous orbits around Anas
			var rad := 105.0 + float(i % 3) * 42.0
			spr.position = Vector2(_px + cos(ph) * rad,
				_feet - 150.0 + sin(ph * 1.7) * 78.0 - float(i) * 12.0)
			spr.flip_h = sin(ph) < 0.0
			spr.visible = _power_t > 0.0
		else:
			var cx := float(_bfly["lever_x"])
			spr.visible = true
			spr.position = Vector2(cx + cos(ph * 1.6) * 42.0,
				GROUND_Y - 300.0 + sin(ph * 2.3) * 48.0)
			spr.flip_h = sin(ph * 1.6) < 0.0
	var glow := _bfly["glow"] as Sprite2D
	glow.visible = _power_t > 0.0
	if glow.visible:
		glow.position = Vector2(_px, _feet - 105.0)
		var pulse := 1.0 + sin(_time * 6.0) * 0.12
		glow.scale = Vector2(2.0, 1.7) * pulse

# ---------------------------------------------------------------- cave (v0.15.0)

## Muhammad's screenshot: 3 enemies clustered in level 18 he cannot pass.
## The dog searches, finds a concealed cave entrance before the cluster,
## barks, and the hero crosses UNDERNEATH them, exiting behind the cluster.
func _build_cave() -> void:
	var cv: Array = _cfg["cave"]
	var ex := float(cv[0])
	var xx := float(cv[1])
	# underground backdrop: opaque rock so the surface world never shows
	# through; strata bands + jagged ceiling with stalactites + uneven floor
	_rect(_world, ex - 320.0, 880.0, (xx - ex) + 640.0, 760.0, Color(0.028, 0.032, 0.042))
	for i in 7:
		var sy := 1010.0 + float(i) * 78.0
		_rect(_world, ex - 320.0, sy, (xx - ex) + 640.0, 26.0,
			Color(0.045, 0.045, 0.055, 0.55).lightened(0.03 * float(i % 3)))
	var ceil_pts := PackedVector2Array()
	var cx := ex - 320.0
	ceil_pts.append(Vector2(cx, 880.0))
	while cx < xx + 320.0:
		var dip := 1060.0 + _hash01(int(cx) * 3 + 11) * 90.0
		ceil_pts.append(Vector2(cx + 55.0, dip))
		ceil_pts.append(Vector2(cx + 110.0, 1015.0 + _hash01(int(cx) + 5) * 40.0))
		cx += 110.0
	ceil_pts.append(Vector2(xx + 320.0, 880.0))
	_poly(_world, ceil_pts, Color(0.045, 0.045, 0.055))
	# stalactites
	var sx := ex - 180.0
	while sx < xx + 200.0:
		var sl := 90.0 + _hash01(int(sx) * 7 + 2) * 150.0
		var sw := 20.0 + _hash01(int(sx) + 9) * 22.0
		_poly(_world, PackedVector2Array([
			Vector2(sx - sw, 1040.0), Vector2(sx + sw, 1040.0), Vector2(sx, 1040.0 + sl)]),
			Color(0.07, 0.07, 0.085))
		sx += 130.0 + _hash01(int(sx) * 13) * 90.0
	# floor: solid rock below CAVE_Y with a pale worn lip and puddles
	_rect(_world, ex - 320.0, CAVE_Y, (xx - ex) + 640.0, 200.0, Color(0.04, 0.04, 0.05))
	var fx := ex - 300.0
	while fx < xx + 280.0:
		var fh := 8.0 + _hash01(int(fx) * 5 + 3) * 16.0
		_poly(_world, PackedVector2Array([
			Vector2(fx, CAVE_Y + 4.0), Vector2(fx + 60.0, CAVE_Y - fh),
			Vector2(fx + 120.0, CAVE_Y + 4.0)]), Color(0.09, 0.09, 0.1))
		fx += 120.0
	for i in 4:
		var pud_x := ex + 180.0 + float(i) * ((xx - ex - 320.0) / 3.0)
		_poly(_world, _circle(95.0, pud_x, CAVE_Y + 6.0, 0.13), Color(0.16, 0.3, 0.45, 0.75))
		_poly(_world, _circle(52.0, pud_x - 18.0, CAVE_Y + 3.0, 0.1), Color(0.55, 0.72, 0.9, 0.5))
	# stalagmites rising from the floor (visual only, off the walk line edges)
	var gx := ex + 90.0
	while gx < xx - 60.0:
		var gl := 60.0 + _hash01(int(gx) * 11 + 4) * 90.0
		_poly(_world, PackedVector2Array([
			Vector2(gx - 24.0, CAVE_Y + 6.0), Vector2(gx + 24.0, CAVE_Y + 6.0),
			Vector2(gx, CAVE_Y - gl)]), Color(0.06, 0.06, 0.075))
		gx += 240.0 + _hash01(int(gx) * 17) * 160.0
	# surface openings: dark arch mouths in the ground bank; the entrance
	# starts concealed behind roots and rocks until the dog finds it
	var mouths := {}
	for side in 2:
		var mx := ex if side == 0 else xx
		var mouth := Node2D.new()
		mouth.position = Vector2(mx, GROUND_Y)
		_world.add_child(mouth)
		# v0.15.2: LARGE pale rock frame + near-black opening so the mouth
		# reads unmistakably as a cave entrance, never as a dark mound
		_poly(mouth, PackedVector2Array([
			Vector2(-128, 8), Vector2(-116, -168), Vector2(-56, -272), Vector2(44, -292),
			Vector2(112, -196), Vector2(130, 8)]), Color(0.42, 0.36, 0.27))
		_poly(mouth, PackedVector2Array([
			Vector2(-104, 8), Vector2(-94, -146), Vector2(-44, -238), Vector2(36, -254),
			Vector2(92, -170), Vector2(106, 8)]), Color(0.2, 0.16, 0.12))
		_poly(mouth, PackedVector2Array([
			Vector2(-82, 8), Vector2(-74, -126), Vector2(-32, -206), Vector2(28, -220),
			Vector2(72, -148), Vector2(84, 8)]), Color(0.002, 0.002, 0.006))
		var spill := Sprite2D.new()
		spill.texture = _radial_tex(Color(1.0, 0.82, 0.5, 0.16), Color(1.0, 0.82, 0.5, 0.0))
		spill.position = Vector2(0, -80)
		spill.scale = Vector2(1.35, 1.75)
		mouth.add_child(spill)
		mouths[side] = mouth
	var cover := Node2D.new()
	cover.position = Vector2(ex, GROUND_Y)
	_world.add_child(cover)
	for i in 8:
		var rx := -126.0 + float(i) * 36.0
		_poly(cover, _circle(44.0 - float(i % 3) * 7.0, rx, -34.0 - float(i % 2) * 44.0, 0.85),
			Color(0.15, 0.125, 0.095))
	for i in 6:
		var rx2 := -105.0 + float(i) * 42.0
		_poly(cover, PackedVector2Array([
			Vector2(rx2 - 6, -262), Vector2(rx2 + 6, -262),
			Vector2(rx2 + 20, -6), Vector2(rx2 + 5, -6)]), Color(0.18, 0.12, 0.065))
	# v0.15.1: the concealed entrance is subtly readable before discovery —
	# pale cracks in the rocks and a faint draft slit of cave darkness, so
	# a player who looks closely suspects something is behind the roots
	for i in 4:
		var kx := -58.0 + float(i) * 38.0
		_poly(cover, PackedVector2Array([
			Vector2(kx, -128 + i * 14), Vector2(kx + 5, -128 + i * 14),
			Vector2(kx - 12, -52 - i * 9), Vector2(kx - 17, -52 - i * 9)]),
			Color(0.52, 0.47, 0.36, 0.85))
	_poly(cover, PackedVector2Array([
		Vector2(-9, -148), Vector2(9, -148), Vector2(20, -4), Vector2(-20, -4)]),
		Color(0.01, 0.01, 0.02, 0.9))
	(mouths[0] as Node2D).visible = false
	# v0.15.1: persistent marker above the revealed entrance until the
	# hero enters the first time — discovery can no longer be walked past
	var markers := {}
	for side in 2:
		var marker := Node2D.new()
		marker.position = Vector2(ex if side == 0 else xx, GROUND_Y - 372.0)
		marker.visible = false
		marker.z_index = 40  # above fog and terrain, below HUD
		_world.add_child(marker)
		_poly(marker, PackedVector2Array([
			Vector2(-46, -40), Vector2(46, -40), Vector2(0, 36)]),
			Color(0.98, 0.8, 0.3, 0.98))
		_poly(marker, PackedVector2Array([
			Vector2(-27, -29), Vector2(27, -29), Vector2(0, 17)]),
			Color(0.35, 0.24, 0.05, 0.98))
		markers[side] = marker
	_ensure_lantern()
	_cave = { "entrance": ex, "exit": xx, "discovered": false,
		"cover": cover, "mouth_in": mouths[0], "mouth_out": mouths[1],
		"marker": markers[0], "marker_out": markers[1], "entered": false, "hint_t": 0.0,
		"open": cv.size() > 2 and bool(cv[2]) }

func _reveal_cave() -> void:
	if _cave.is_empty() or bool(_cave["discovered"]):
		return
	_cave["discovered"] = true
	(_cave["mouth_in"] as Node2D).visible = true
	if not bool(_cave.get("entered", false)):
		(_cave["marker"] as Node2D).visible = true
		(_cave["marker_out"] as Node2D).visible = true
	var cover := _cave["cover"] as Node2D
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(cover, "position:x", float(_cave["entrance"]) - 150.0, 0.7)
	tw.tween_property(cover, "modulate:a", 0.25, 0.7)
	_play("rumble", 0.8)
	_show_float_text(_tr("dog_cave_hint" if not _dog.is_empty() else "cave_hint"))

func _cave_enter(at_exit_side: bool) -> void:
	_in_cave = true
	_cave["entered"] = true
	(_cave["marker"] as Node2D).visible = false
	(_cave["marker_out"] as Node2D).visible = false
	_cave_cd = 1.0
	_px = (float(_cave["exit"]) - 95.0) if at_exit_side else (float(_cave["entrance"]) + 95.0)
	_feet = CAVE_Y
	_vy = 0.0
	_vx = 0.0
	_on_floor = true
	_support = "cave"
	_climb = {}
	if not _dog.is_empty():
		_dog["x"] = _px - _face * 105.0
		_dog["y"] = CAVE_Y
		_dog["mode"] = "follow"
	if _cave_dark != null:
		_cave_dark.visible = true
		_cave_glow.visible = true
		_cave_dark.modulate.a = 0.0
		_cave_glow.modulate.a = 0.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_cave_dark, "modulate:a", 1.0, 0.55)
		tw.tween_property(_cave_glow, "modulate:a", 1.0, 0.55)

func _cave_leave(at_exit_side: bool) -> void:
	_in_cave = false
	_cave_cd = 1.0
	_px = (float(_cave["exit"]) + 95.0) if at_exit_side else (float(_cave["entrance"]) - 95.0)
	_feet = GROUND_Y
	_vy = 0.0
	_vx = 0.0
	_on_floor = true
	_support = "ground"
	if not _dog.is_empty():
		_dog["x"] = _px - _face * 105.0
		_dog["y"] = GROUND_Y
		_dog["mode"] = "follow"
	if _cave_dark != null and is_instance_valid(_cave_dark):
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_cave_dark, "modulate:a", 0.0, 0.45)
		tw.tween_property(_cave_glow, "modulate:a", 0.0, 0.45)
		tw.chain().tween_callback(func() -> void:
			if not _in_cave and is_instance_valid(_cave_dark):
				_cave_dark.visible = false
				_cave_glow.visible = false)

## Entry/exit triggers, lantern follow + flicker, ambience crossfade.
func _update_cave(delta: float, dir: int) -> void:
	# ambience: real insects + drips fade in underground, surface bed ducks
	if _cave_amb != null:
		var want_amb := -15.0 if (_in_cave or _ch4_dark) else -60.0
		_cave_amb.volume_db = move_toward(_cave_amb.volume_db, want_amb, delta * 26.0)
	if _amb_wind != null:
		_amb_wind.volume_db = move_toward(_amb_wind.volume_db, -31.0 if (_in_cave or _ch4_dark) else (-12.0 if _mtn else -17.0), delta * 22.0)
	if _amb_crickets != null:
		_amb_crickets.volume_db = move_toward(_amb_crickets.volume_db, -38.0 if (_in_cave or _ch4_dark) else (-32.0 if _mtn else -23.0), delta * 22.0)
	if _fog_root != null and is_instance_valid(_fog_root):
		_fog_root.visible = not _in_cave and not _ch4_dark
	if _cave.is_empty():
		return
	_cave_cd = maxf(_cave_cd - delta, 0.0)
	# v0.15.1: bobbing marker over the revealed entrance until first entry
	for mk_key in ["marker", "marker_out"]:
		var mk := _cave.get(mk_key) as Node2D
		if mk != null and mk.visible:
			mk.position.y = GROUND_Y - 372.0 + sin(_time * 3.2) * 14.0
	# v0.15.2 (Muhammad missed it twice): proximity reveal that can NEVER
	# silently die. His screenshot: hero+dog idle right of the EXIT mouth
	# (the dark mound), past the old trigger window (entrance+350), so
	# discovery never fired. Now: with the dog present, coming within
	# 620px of EITHER mouth reveals the cave (dog still runs/sniffs/
	# barks as discoverer via _update_dog, but never blocks the reveal),
	# and the Arabic hint repeats until first entry.
	if not _in_cave and _alive and not _frozen \
			and (not _dog.is_empty() or bool(_cave.get("open", false))) \
			and not bool(_cave["discovered"]):
		if absf(_px - float(_cave["entrance"])) < 620.0 \
				or absf(_px - float(_cave["exit"])) < 620.0:
			if not _dog.is_empty():
				_play_bark()
			_reveal_cave()
	if not _in_cave and bool(_cave["discovered"]) \
			and not bool(_cave.get("entered", false)):
		_cave["hint_t"] = float(_cave.get("hint_t", 0.0)) - delta
		if float(_cave["hint_t"]) <= 0.0 and _alive \
				and (absf(_px - float(_cave["entrance"])) < 950.0
				or absf(_px - float(_cave["exit"])) < 950.0):
			_cave["hint_t"] = 4.5
			_show_float_text(_tr("dog_cave_hint" if not _dog.is_empty() else "cave_hint"))
	if _in_cave:
		_px = clampf(_px, float(_cave["entrance"]) + 52.0, float(_cave["exit"]) - 52.0)
		if _cave_dark != null and is_instance_valid(_cave_dark):
			var flick := 1.0 + sin(_time * 11.0) * 0.018 + sin(_time * 23.7) * 0.012
			var hero_world := Vector2(_px + _face * 36.0, _feet - 118.0)
			if not _ch4x.is_empty() and bool(_ch4x.get("dog_control", false)) and not _dog.is_empty():
				hero_world = Vector2(float(_dog["x"]), float(_dog["y"]) - 70.0)
			var mat := _cave_dark.material as ShaderMaterial
			if mat != null:
				mat.set_shader_parameter("hero_pos",
					hero_world - _cam.position + Vector2(960.0, 540.0))
				mat.set_shader_parameter("flick", flick)
			_cave_glow.position = hero_world
			_cave_glow.scale = Vector2(3.4, 2.7) * flick
		if _cave_cd <= 0.0 and _alive and not _frozen:
			if dir < 0 and _px <= float(_cave["entrance"]) + 86.0:
				_cave_leave(false)
			elif dir > 0 and _px >= float(_cave["exit"]) - 86.0:
				_cave_leave(true)
	elif _alive and not _frozen and _on_floor and _cave_cd <= 0.0:
		# generous entry zone; WALKING INTO either mouth always enters
		# (revealing first if somehow still concealed, dog present).
		# Direction toward the mouth is required so merely standing at
		# the exit mouth (fetch burrow path) never sucks the hero in.
		var ein := float(_cave["entrance"])
		var eout := float(_cave["exit"])
		if dir != 0 and absf(_px - ein) < 135.0 \
				and (absf(_px - ein) < 42.0 or signf(ein - _px) == float(dir)):
			if bool(_cave["discovered"]) or not _dog.is_empty() or bool(_cave.get("open", false)):
				_reveal_cave()
				_cave_enter(false)
		elif dir != 0 and absf(_px - eout) < 135.0 \
				and (absf(_px - eout) < 42.0 or signf(eout - _px) == float(dir)):
			if bool(_cave["discovered"]) or not _dog.is_empty() or bool(_cave.get("open", false)):
				_reveal_cave()
				_cave_enter(true)

# ---------------------------------------------------------------- chapter 4 cave (v0.19.0)

## Lantern darkness + warm glow, shared by the level-19 cave bypass and
## the chapter-4 cave levels. Screen-space shader radial falloff around
## the hero with NO sprite bounds, so no hard rectangle edge can appear.
func _ensure_lantern() -> void:
	if _cave_dark != null and is_instance_valid(_cave_dark):
		return
	var dl := CanvasLayer.new()
	dl.layer = 14
	add_child(dl)
	_cave_dark = ColorRect.new()
	_cave_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cave_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform vec2 hero_pos = vec2(960.0, 700.0);\nuniform float flick = 1.0;\nvoid fragment() { vec2 d = (FRAGCOORD.xy - hero_pos) / vec2(800.0, 580.0); float r = length(d) / flick; float a = smoothstep(0.38, 1.18, r) * 0.94; COLOR = vec4(0.0, 0.0, 0.01, a); }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_cave_dark.material = mat
	_cave_dark.visible = false
	dl.add_child(_cave_dark)
	_cave_glow = Sprite2D.new()
	_cave_glow.texture = _radial_tex(Color(1.0, 0.76, 0.4, 0.34), Color(1.0, 0.76, 0.4, 0.0))
	_cave_glow.scale = Vector2(3.4, 2.7)
	_cave_glow.z_index = 21
	_cave_glow.visible = false
	add_child(_cave_glow)
	# echo overlay ABOVE the darkness (layer 15): echo-lit platforms and
	# the bark ripple stay readable beyond the lantern radius
	var el := CanvasLayer.new()
	el.layer = 15
	add_child(el)
	_echo_layer = Node2D.new()
	el.add_child(_echo_layer)

func _set_lantern(on: bool, instant := false) -> void:
	_ensure_lantern()
	if on:
		_cave_dark.visible = true
		_cave_glow.visible = true
	if instant:
		_cave_dark.modulate.a = 1.0 if on else 0.0
		_cave_glow.modulate.a = 1.0 if on else 0.0
		_cave_dark.visible = on
		_cave_glow.visible = on
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_cave_dark, "modulate:a", 1.0 if on else 0.0, 0.6)
	tw.tween_property(_cave_glow, "modulate:a", 1.0 if on else 0.0, 0.6)
	if not on:
		tw.chain().tween_callback(func() -> void:
			if not _in_cave and not _ch4_dark and is_instance_valid(_cave_dark):
				_cave_dark.visible = false
				_cave_glow.visible = false)

func _ch4_hint(key: String) -> void:
	if _ch4_hints.has(key):
		return
	_ch4_hints[key] = true
	_show_float_text(_tr(key))

## Summit + shaft + underground backdrop for a chapter-4 cave level.
## Geometry stays on the GROUND_Y plane (all systems unchanged); the
## descent is a rope slide into darkness, then the cave stretch.
func _build_ch4_cave() -> void:
	var shaft := float(_cfg.get("shaft_x", 1450.0))
	var dark_start := bool(_cfg.get("dark_start", false))
	var cave_x := -300.0 if dark_start else shaft + 240.0
	if not dark_start:
		# summit snow line + pines before the shaft (level 31 only)
		_rect(_world, -300.0, GROUND_Y, shaft + 300.0, 7.0, Color(0.82, 0.87, 0.97, 0.9))
		for tx in [520.0, 980.0]:
			_pine_tree(tx, int(tx) % 3)
	# underground backdrop: opaque black textured rock from the shaft on
	_rect(_world, cave_x, -300.0, _world_w + 900.0 - cave_x, GROUND_Y + 800.0, Color(0.085, 0.09, 0.115))
	for i in 9:
		var sy := 60.0 + float(i) * 105.0
		_rect(_world, cave_x, sy, _world_w + 900.0 - cave_x, 30.0,
			Color(0.13, 0.135, 0.165, 0.65).lightened(0.025 * float(i % 3)))
	# jagged ceiling with stalactite silhouettes
	var ceil_pts := PackedVector2Array()
	var cx := cave_x
	ceil_pts.append(Vector2(cx, -300.0))
	while cx < _world_w + 700.0:
		ceil_pts.append(Vector2(cx + 60.0, 150.0 + _hash01(int(cx) * 3 + 7) * 130.0))
		ceil_pts.append(Vector2(cx + 120.0, 90.0 + _hash01(int(cx) + 5) * 60.0))
		cx += 120.0
	ceil_pts.append(Vector2(_world_w + 900.0, -300.0))
	_poly(_world, ceil_pts, Color(0.07, 0.075, 0.095))
	var sx := cave_x + 120.0
	while sx < _world_w + 400.0:
		var sl := 110.0 + _hash01(int(sx) * 7 + 2) * 190.0
		var sw := 22.0 + _hash01(int(sx) + 9) * 26.0
		_poly(_world, PackedVector2Array([
			Vector2(sx - sw, 120.0), Vector2(sx + sw, 120.0), Vector2(sx, 120.0 + sl)]),
			Color(0.13, 0.14, 0.17))
		sx += 150.0 + _hash01(int(sx) * 13) * 110.0
	# cave floor lip, stalagmites, puddles, faint crystals
	_rect(_world, cave_x, GROUND_Y, _world_w + 900.0 - cave_x, 12.0, Color(0.45, 0.47, 0.54))
	var gx := cave_x + 260.0
	while gx < _world_w + 200.0:
		if not _in_pit(gx):
			var gl := 70.0 + _hash01(int(gx) * 11 + 4) * 110.0
			_poly(_world, PackedVector2Array([
				Vector2(gx - 26.0, GROUND_Y + 4.0), Vector2(gx + 26.0, GROUND_Y + 4.0),
				Vector2(gx, GROUND_Y - gl)]), Color(0.11, 0.12, 0.15))
		gx += 280.0 + _hash01(int(gx) * 17) * 190.0
	var px2 := cave_x + 500.0
	while px2 < _world_w:
		if not _in_pit(px2):
			_poly(_world, _circle(100.0, px2, GROUND_Y + 8.0, 0.12), Color(0.14, 0.26, 0.4, 0.7))
			_poly(_world, _circle(54.0, px2 - 20.0, GROUND_Y + 5.0, 0.09), Color(0.5, 0.68, 0.88, 0.45))
		px2 += 1150.0
	var kx := cave_x + 700.0
	while kx < _world_w:
		if not _in_pit(kx):
			for k in 3:
				var kh := 34.0 + float(k) * 17.0
				_poly(_world, PackedVector2Array([
					Vector2(kx + float(k) * 22.0 - 9.0, GROUND_Y), Vector2(kx + float(k) * 22.0 + 9.0, GROUND_Y),
					Vector2(kx + float(k) * 22.0 + 3.0, GROUND_Y - kh), Vector2(kx + float(k) * 22.0 - 4.0, GROUND_Y - kh * 0.7)]),
					Color(0.35, 0.75, 0.9, 0.5))
		kx += 1450.0
	if not dark_start:
		# the shaft: pale rock frame, black mouth, wooden tripod + rope
		var mouth := Node2D.new()
		mouth.position = Vector2(shaft + 115.0, GROUND_Y)
		_world.add_child(mouth)
		_poly(mouth, PackedVector2Array([
			Vector2(-190, 10), Vector2(-170, -210), Vector2(-80, -330), Vector2(70, -355),
			Vector2(165, -240), Vector2(195, 10)]), Color(0.4, 0.35, 0.27))
		_poly(mouth, PackedVector2Array([
			Vector2(-150, 10), Vector2(-136, -180), Vector2(-60, -282), Vector2(56, -300),
			Vector2(132, -205), Vector2(155, 10)]), Color(0.18, 0.15, 0.11))
		_poly(mouth, PackedVector2Array([
			Vector2(-118, 10), Vector2(-108, -150), Vector2(-42, -236), Vector2(44, -250),
			Vector2(104, -172), Vector2(122, 10)]), Color(0.002, 0.002, 0.006))
		# tripod + winch + hanging rope into the dark
		var rope_x := shaft + 115.0
		_rect(_world, rope_x - 120.0, GROUND_Y - 318.0, 240.0, 14.0, Color(0.24, 0.16, 0.08))
		for lx in [-105.0, 105.0]:
			var leg := Line2D.new()
			leg.width = 13.0
			leg.default_color = Color(0.2, 0.13, 0.06)
			leg.points = PackedVector2Array([Vector2(rope_x + lx, GROUND_Y), Vector2(rope_x + lx * 0.25, GROUND_Y - 318.0)])
			_world.add_child(leg)
		_poly(_world, _circle(30.0, rope_x, GROUND_Y - 300.0, 1.0), Color(0.32, 0.22, 0.1))
		_poly(_world, _circle(15.0, rope_x, GROUND_Y - 300.0, 1.0), Color(0.16, 0.1, 0.05))
		_rect(_world, rope_x - 4.0, GROUND_Y - 300.0, 8.0, 940.0, Color(0.55, 0.44, 0.27))
		var ky := GROUND_Y - 220.0
		while ky < GROUND_Y + 600.0:
			_rect(_world, rope_x - 8.0, ky, 16.0, 8.0, Color(0.4, 0.31, 0.18))
			ky += 130.0
		# shaft interior walls below ground (seen during the descent)
		_rect(_world, shaft - 60.0, GROUND_Y, 70.0, 760.0, Color(0.05, 0.045, 0.05))
		_rect(_world, shaft + 220.0, GROUND_Y, 70.0, 760.0, Color(0.05, 0.045, 0.05))
		_rect(_world, shaft + 10.0, GROUND_Y, 210.0, 760.0, Color(0.004, 0.004, 0.01))
	# checkpoint lantern posts (cfg list, else the mid-level post)
	for ck in _cfg.get("checkpoints", []):
		var px3 := float(ck[0])
		var py3 := float(ck[1])
		_rect(_world, px3 - 6.0, py3 - 190.0, 12.0, 190.0, Color(0.2, 0.14, 0.07))
		_rect(_world, px3 - 26.0, py3 - 246.0, 52.0, 58.0, Color(0.12, 0.09, 0.05))
		_rect(_world, px3 - 17.0, py3 - 237.0, 34.0, 40.0, Color(1.0, 0.74, 0.32))
		var ck_glow2 := Sprite2D.new()
		ck_glow2.texture = _radial_tex(Color(1.0, 0.76, 0.4, 0.5), Color(1.0, 0.76, 0.4, 0.0))
		ck_glow2.position = Vector2(px3, py3 - 217.0)
		ck_glow2.scale = Vector2(1.7, 1.7)
		_world.add_child(ck_glow2)
	var ckx := _world_w * 0.5
	_rect(_world, ckx - 6.0, GROUND_Y - 190.0, 12.0, 190.0, Color(0.2, 0.14, 0.07))
	_rect(_world, ckx - 26.0, GROUND_Y - 246.0, 52.0, 58.0, Color(0.12, 0.09, 0.05))
	_rect(_world, ckx - 17.0, GROUND_Y - 237.0, 34.0, 40.0, Color(1.0, 0.74, 0.32))
	var ck_glow := Sprite2D.new()
	ck_glow.texture = _radial_tex(Color(1.0, 0.76, 0.4, 0.5), Color(1.0, 0.76, 0.4, 0.0))
	ck_glow.position = Vector2(ckx, GROUND_Y - 217.0)
	ck_glow.scale = Vector2(1.7, 1.7)
	_world.add_child(ck_glow)
	# end gate: stone arch + hanging lanterns marking the riddle gate
	var gate := Node2D.new()
	gate.position = Vector2(_end_x, GROUND_Y)
	_world.add_child(gate)
	_rect(gate, -150, -330, 42, 330, Color(0.16, 0.17, 0.22))
	_rect(gate, 108, -330, 42, 330, Color(0.16, 0.17, 0.22))
	_rect(gate, -170, -372, 340, 46, Color(0.2, 0.21, 0.27))
	_rect(gate, -170, -372, 340, 8, Color(0.85, 0.64, 0.2))
	for lx in [-90.0, 0.0, 90.0]:
		_rect(gate, lx - 2, -326, 4, 44, Color(0.3, 0.24, 0.14))
		_rect(gate, lx - 15, -282, 30, 38, Color(1.0, 0.74, 0.32))
		var lg := Sprite2D.new()
		lg.texture = _radial_tex(Color(1.0, 0.76, 0.4, 0.55), Color(1.0, 0.76, 0.4, 0.0))
		lg.position = Vector2(lx, -263)
		lg.scale = Vector2(1.5, 1.5)
		gate.add_child(lg)
	# falling stalactites (hazard state + visuals, updated in _update_ch4)
	for st_entry in _cfg.get("stalactites", []):
		var stx := float(st_entry[0]) if st_entry is Array else float(st_entry)
		var st_target := float(st_entry[1]) if st_entry is Array and (st_entry as Array).size() > 1 else GROUND_Y
		var snode := Node2D.new()
		snode.position = Vector2(stx, maxf(120.0, st_target - 830.0))
		_dyn.add_child(snode)
		_poly(snode, PackedVector2Array([
			Vector2(-34, 0), Vector2(34, 0), Vector2(16, 120), Vector2(0, 215), Vector2(-16, 120)]),
			Color(0.14, 0.15, 0.19))
		_poly(snode, PackedVector2Array([
			Vector2(-34, 0), Vector2(0, 0), Vector2(0, 215), Vector2(-16, 120)]),
			Color(0.2, 0.21, 0.26))
		_rect(snode, -30, 8, 60, 7, Color(0.42, 0.46, 0.55, 0.8))
		var shadow := Polygon2D.new()
		shadow.polygon = _circle(52.0, 0.0, 0.0, 0.16)
		shadow.color = Color(0.85, 0.8, 0.6, 0.0)
		shadow.position = Vector2(stx, st_target - 4.0)
		_dyn.add_child(shadow)
		_stalactites.append({ "x": stx, "y": maxf(120.0, st_target - 830.0),
			"home_y": maxf(120.0, st_target - 830.0), "target_y": st_target,
			"vy": 0.0, "state": "idle", "t": 0.0, "node": snode, "shadow": shadow })

## Bark echo: ripple rings from the dog + echo platforms light up and
## fade over ~3.4s. Called from _play_bark (any bark in the dark cave).
func _echo_pulse() -> void:
	_echo_t = 3.4
	if _echo_layer == null or _dog.is_empty():
		return
	for i in 2:
		var ring := Line2D.new()
		ring.width = 5.0 - float(i) * 1.5
		ring.default_color = Color(0.62, 0.92, 1.0, 0.85)
		var pts := PackedVector2Array()
		for k in 41:
			var a := TAU * float(k) / 40.0
			pts.append(Vector2(cos(a) * 60.0, sin(a) * 42.0))
		ring.points = pts
		_echo_layer.add_child(ring)
		_echo_rings.append({ "node": ring, "t": -float(i) * 0.22,
			"x": float(_dog["x"]), "y": float(_dog.get("y", GROUND_Y)) - 55.0 })

func _start_descent() -> void:
	if not _descent.is_empty() or _ch4_dark:
		return
	_descent = { "t": 0.0 }
	_vx = 0.0
	_vy = 0.0
	_on_floor = false
	_support = ""
	_climb = {}
	_release_grab()
	_play("climb", 0.8)
	if not _dog.is_empty():
		_play_bark()

func _update_descent(delta: float, dir: int) -> void:
	if bool(_descent.get("done", false)):
		return  # fading/teleporting into the cave; player update stays off
	var shaft := float(_cfg.get("shaft_x", 1450.0))
	var rope_x := shaft + 115.0
	_px = move_toward(_px, rope_x - 26.0, 420.0 * delta)
	_face = 1.0
	var spd := 250.0
	if dir > 0:
		spd = 430.0
	elif dir < 0:
		spd = -230.0
	_feet += spd * delta
	if _hero.animation != "run":
		_hero.play("run")
	_hero.speed_scale = 0.55
	_hero.flip_h = false
	_hero.position = Vector2(_px, _feet)
	if _feet > GROUND_Y + 150.0 and not _ch4_dark:
		_ch4_dark = true
		_set_lantern(true)
		_ch4_hint("hint_lantern")
	if _feet <= GROUND_Y + 2.0 and dir < 0:
		# climbed back to the summit
		_descent = {}
		_feet = GROUND_Y
		_px = shaft - 70.0
		_on_floor = true
		_support = "ground"
		if _ch4_dark:
			_ch4_dark = false
			_set_lantern(false)
		return
	if _feet >= GROUND_Y + 580.0:
		_descent = { "done": true }
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.35)
		tw.tween_callback(func() -> void:
			_descent = {}
			_px = shaft + 430.0
			_feet = GROUND_Y
			_vy = 0.0
			_vx = 0.0
			_on_floor = true
			_support = "ground"
			_cam.position.x = clampf(_px, 960.0, _world_w - 960.0)
			_cam.position.y = 540.0
			if not _dog.is_empty():
				_dog["x"] = _px - 105.0
				_dog["y"] = GROUND_Y
				_dog["mode"] = "follow"
				_play_bark()
			_ch4_hint("hint_echo"))
		tw.tween_property(_fade, "color:a", 0.0, 0.5)

func _update_ch4(delta: float, dir: int) -> void:
	var shaft := float(_cfg.get("shaft_x", 1450.0))
	# lantern follow + flame flicker (same as the level-19 cave)
	if _ch4_dark and _cave_dark != null and is_instance_valid(_cave_dark):
		var flick := 1.0 + sin(_time * 11.0) * 0.018 + sin(_time * 23.7) * 0.012
		var hero_world := Vector2(_px + _face * 36.0, _feet - 118.0)
		var mat := _cave_dark.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("hero_pos",
				hero_world - _cam.position + Vector2(960.0, 540.0))
			mat.set_shader_parameter("flick", flick)
		_cave_glow.position = hero_world
		_cave_glow.scale = Vector2(3.4, 2.7) * flick
	# descent trigger: walk right into the shaft mouth (or fall into it)
	if not _ch4_dark and not bool(_cfg.get("dark_start", false)) and _descent.is_empty() and _alive and not _frozen:
		if _px > shaft - 420.0 and _px < shaft + 60.0:
			_ch4_hint("hint_descent")
		if (dir > 0 and _px >= shaft - 46.0 and _px < shaft + 200.0 and _on_floor) \
				or (_px > shaft + 10.0 and _px < shaft + 220.0 and _feet > GROUND_Y + 12.0):
			_start_descent()
	# dog waits at the lip while the hero descends (he cannot climb rope)
	if not _descent.is_empty() and not _dog.is_empty():
		_dog["x"] = shaft - 130.0
		_dog["y"] = GROUND_Y
		var dnode := _dog.get("node") as Node2D
		if dnode != null and is_instance_valid(dnode):
			dnode.position = Vector2(shaft - 130.0, GROUND_Y)
	# echo: auto-bark near the chasm so the mechanic teaches itself;
	# any other bark (warning/distraction) pulses too via _play_bark
	_echo_cd = maxf(_echo_cd - delta, 0.0)
	_echo_t = maxf(_echo_t - delta, 0.0)
	if _ch4_dark and _descent.is_empty() and not _dog.is_empty() and _alive \
			and not _frozen and _echo_cd <= 0.0:
		for p in _echo_plats:
			if absf(_px - (float(p["x"]) + float(p["w"]) * 0.5)) < 900.0:
				_echo_cd = 4.2
				_ch4_hint("hint_echo")
				_play_bark()
				break
	# echo platform visibility: faint outline, bright while echo lasts;
	# without the dog they stay faintly visible (never a soft-lock)
	var base_a := 0.12 if not _dog.is_empty() else 0.34
	var echo_a := clampf(_echo_t / 1.2, 0.0, 1.0)
	var plat_a := maxf(base_a, echo_a)
	for p in _echo_plats:
		(p["node"] as Node2D).modulate.a = plat_a
	# screen-space echo overlay (above darkness): platform glow + rings
	if _echo_layer != null and is_instance_valid(_echo_layer):
		for c in _echo_layer.get_children():
			if c.has_meta("echo_rect"):
				c.queue_free()
		if _ch4_dark and plat_a > 0.13:
			for p in _echo_plats:
				var sp := Vector2(float(p["x"]), float(p["top"])) - _cam.position + Vector2(960.0, 540.0)
				if sp.x > -420.0 and sp.x < 2340.0:
					var r := Polygon2D.new()
					r.set_meta("echo_rect", true)
					r.polygon = PackedVector2Array([
						sp, sp + Vector2(float(p["w"]), 0), sp + Vector2(float(p["w"]) - 30.0, 46.0),
						sp + Vector2(float(p["w"]) * 0.5, 66.0), sp + Vector2(28.0, 44.0)])
					r.color = Color(0.35, 0.7, 0.9, 0.30 * plat_a)
					_echo_layer.add_child(r)
					var edge := Polygon2D.new()
					edge.set_meta("echo_rect", true)
					edge.polygon = PackedVector2Array([
						sp, sp + Vector2(float(p["w"]), 0), sp + Vector2(float(p["w"]), 9.0), sp + Vector2(0, 9.0)])
					edge.color = Color(0.75, 0.96, 1.0, 0.95 * plat_a)
					_echo_layer.add_child(edge)
		for i in range(_echo_rings.size() - 1, -1, -1):
			var rg: Dictionary = _echo_rings[i]
			rg["t"] = float(rg["t"]) + delta
			var t := float(rg["t"])
			var rnode := rg["node"] as Line2D
			if t > 1.5 or not is_instance_valid(rnode):
				if is_instance_valid(rnode):
					rnode.queue_free()
				_echo_rings.remove_at(i)
				continue
			if t < 0.0:
				rnode.visible = false
				continue
			rnode.visible = true
			var k := 1.0 + t * 4.0
			rnode.scale = Vector2(k, k)
			rnode.width = 4.5 / k
			rnode.position = Vector2(float(rg["x"]), float(rg["y"])) - _cam.position + Vector2(960.0, 540.0)
			rnode.default_color.a = 0.45 * (1.0 - t / 1.5)
	# falling stalactites: shake + growing shadow telegraph, then drop
	for st in _stalactites:
		var sd: Dictionary = st
		var snode := sd["node"] as Node2D
		var shadow := sd["shadow"] as Polygon2D
		var st_state := String(sd["state"])
		if st_state == "idle":
			if _ch4_dark and _alive and not _frozen and absf(_px - float(sd["x"])) < 150.0 \
					and absf(_feet - float(sd.get("target_y", GROUND_Y))) < 90.0:
				sd["state"] = "shake"
				sd["t"] = 0.6
				_ch4_hint("hint_stalactite")
				_play("rumble", 1.3)
		elif st_state == "shake":
			sd["t"] = float(sd["t"]) - delta
			snode.position.x = float(sd["x"]) + sin(_time * 55.0) * 3.5
			shadow.color.a = 0.5 * (1.0 - float(sd["t"]) / 0.6)
			if float(sd["t"]) <= 0.0:
				sd["state"] = "fall"
				sd["vy"] = 60.0
				snode.position.x = float(sd["x"])
		elif st_state == "fall":
			sd["vy"] = float(sd["vy"]) + 2600.0 * delta
			sd["y"] = float(sd["y"]) + float(sd["vy"]) * delta
			snode.position.y = float(sd["y"])
			shadow.color.a = 0.5
			if _alive and not _frozen and absf(_px - float(sd["x"])) < 44.0 \
					and float(sd["y"]) + 200.0 > _feet - 150.0 and float(sd["y"]) < _feet:
				_die()
			if float(sd["y"]) + 215.0 >= float(sd.get("target_y", GROUND_Y)):
				sd["state"] = "gone"
				sd["t"] = 3.2
				snode.visible = false
				shadow.color.a = 0.0
				_play("rumble", 0.7)
				_spark(Vector2(float(sd["x"]), float(sd.get("target_y", GROUND_Y)) - 8.0))
		elif st_state == "gone":
			sd["t"] = float(sd["t"]) - delta
			if float(sd["t"]) <= 0.0:
				sd["state"] = "idle"
				sd["y"] = float(sd.get("home_y", 150.0))
				sd["vy"] = 0.0
				snode.position = Vector2(float(sd["x"]), float(sd.get("home_y", 150.0)))
				snode.visible = true

# ---------------------------------------------------------------- the dog (v0.9.0)

## A drawn silhouette dog: body, head, ear, snout, four swinging legs, wagging tail.
## v0.10.0: the dog is now a rotoscoped silhouette (real dog footage traced
## into ink frames, facing +x; the figure origin stays at the feet).
func _make_dog_fig() -> Node2D:
	var fig := Node2D.new()
	var spr := AnimatedSprite2D.new()
	spr.name = "spr"
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "idle", "res://assets/dog/idle", "idle%d", 4, 5.0, true)
	_add_anim(sf, "walk", "res://assets/dog/walk", "walk%d", 6, 11.0, true)
	_add_anim(sf, "run", "res://assets/dog/run", "run%d", 5, 13.0, true)
	_add_anim(sf, "jump", "res://assets/dog/jump", "jump%d", 2, 7.0, true)
	_add_anim(sf, "swim", "res://assets/dog/run", "run%d", 5, 7.0, true)
	_add_anim(sf, "bark", "res://assets/dog/bark", "bark%d", 4, 10.0, true)
	_add_anim(sf, "dig", "res://assets/dog/dig", "dig%d", 8, 10.0, true)
	_add_anim(sf, "sit", "res://assets/dog/sit", "sit%d", 4, 5.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(DOG_SCALE, DOG_SCALE)
	spr.position = Vector2(0, -29.0 * DOG_SCALE)
	spr.play("idle")
	fig.add_child(spr)
	return fig

func _build_dog_cage(cx: float) -> void:
	var node := Node2D.new()
	node.position = Vector2(cx, GROUND_Y)
	_rect(node, -80, -152, 160, 10, Color(0.16, 0.11, 0.06))
	_rect(node, -80, -152, 10, 152, Color(0.16, 0.11, 0.06))
	_rect(node, 70, -152, 10, 152, Color(0.16, 0.11, 0.06))
	_rect(node, -80, -8, 160, 8, Color(0.16, 0.11, 0.06))
	var door := Node2D.new()
	node.add_child(door)
	for i in 5:
		_rect(door, -58.0 + float(i) * 29.0, -146.0, 6.0, 146.0, Color(0.4, 0.43, 0.5))
	_rect(door, -66.0, -146.0, 132.0, 8.0, Color(0.34, 0.37, 0.44))
	_rect(door, -66.0, -80.0, 132.0, 7.0, Color(0.34, 0.37, 0.44))
	var fig := _make_dog_fig()
	fig.scale = Vector2(0.92, 0.92)
	node.add_child(fig)
	_dyn.add_child(node)
	# v0.22.0: clear sign over the cage — 3 golden piece slots, filled = owned
	var sign := Node2D.new()
	sign.position = Vector2(0, -196)
	node.add_child(sign)
	_rect(sign, -118, -34, 236, 68, Color(0.1, 0.08, 0.05, 0.88))
	_rect(sign, -118, -34, 236, 5, Color(0.85, 0.65, 0.25))
	for i in 3:
		var owned := Save.effective_dog_piece(["11", "13", "15"][i])
		var kc := Color(1.0, 0.82, 0.3) if owned else Color(1, 1, 1, 0.22)
		_poly(sign, _circle(17.0, -64.0 + float(i) * 64.0, 0.0), kc)
		_rect(sign, -64.0 + float(i) * 64.0 - 3.0, 12.0, 6.0, 18.0, kc)
		_rect(sign, -64.0 + float(i) * 64.0 + 3.0, 22.0, 12.0, 5.0, kc)
	_dog_cage = { "x": cx, "node": node, "door": door, "fig": fig, "sign": sign, "hinted": false,
		"open": Save.dog_unlocked, "anim": 1.0 if Save.dog_unlocked else 0.0 }
	if Save.dog_unlocked:
		door.visible = false
		fig.visible = false

## v0.9.0: the fetch burrow (level 19) — a low rock mouth only the dog can
## enter; the level's diamond glints inside it.
func _build_fetch_burrow(fx: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(fx, GROUND_Y)
	_world.add_child(n)
	_poly(n, PackedVector2Array([
		Vector2(-105, 0), Vector2(-88, -52), Vector2(-40, -88), Vector2(30, -96),
		Vector2(84, -70), Vector2(105, 0)]), Color(0.08, 0.075, 0.07))
	_rect(n, -47, -56, 94, 56, Color(0.01, 0.01, 0.015))
	var gem := Node2D.new()
	gem.position = Vector2(0, -30)
	_poly(gem, PackedVector2Array([Vector2(0, -17), Vector2(12, 0), Vector2(0, 17), Vector2(-12, 0)]), Color(0.55, 0.9, 1.0))
	_poly(gem, PackedVector2Array([Vector2(0, -17), Vector2(12, 0), Vector2(-12, 0)]), Color(0.85, 0.98, 1.0))
	gem.visible = not Save.diamonds.has(str(_level_idx))
	n.add_child(gem)
	_fetch = { "x": fx, "gem": gem, "sniffed": false }

## v0.10.0: a dig spot — an earth mound hiding the level's diamond. Only the
## dog can unearth it; without him it stays buried.
## v0.11.0: every chapter-2 level has a mound now. kind "diamond" buries the
## level's diamond (levels 13/15/16/18); kind "heart" buries a heart pickup
## (the other chapter-2 levels) and is marked by a faint red pebble heart.
func _build_dig_spot(dx: float, kind := "diamond") -> void:
	var n := Node2D.new()
	n.position = Vector2(dx, GROUND_Y)
	_world.add_child(n)
	var dug := kind == "diamond" and Save.diamonds.has(str(_level_idx))
	var c1 := Color(0.13, 0.095, 0.055) if dug else Color(0.23, 0.16, 0.09)
	var c2 := Color(0.17, 0.12, 0.07) if dug else Color(0.31, 0.22, 0.12)
	_poly(n, _circle(52.0, 0, -3, 0.30), c1)
	_poly(n, _circle(34.0, -8, -6, 0.30), c2)
	_poly(n, _circle(20.0, 16, -4, 0.28), c2)
	_rect(n, -30, -10, 7, 5, c2)
	_rect(n, 12, -14, 6, 5, c1)
	_rect(n, 26, -7, 5, 4, c2)
	_rect(n, -8, -18, 5, 4, c1)
	if kind == "heart":
		var hc := Color(0.5, 0.18, 0.22)
		_poly(n, _circle(6.0, -6, -16), hc)
		_poly(n, _circle(6.0, 6, -16), hc)
		_poly(n, PackedVector2Array([Vector2(-11, -14), Vector2(11, -14), Vector2(0, -3)]), hc)
	var gem: Node2D = null
	if kind == "diamond":
		gem = Node2D.new()
		gem.position = Vector2(0, -30)
		_poly(gem, PackedVector2Array([Vector2(0, -17), Vector2(12, 0), Vector2(0, 17), Vector2(-12, 0)]), Color(0.55, 0.9, 1.0))
		_poly(gem, PackedVector2Array([Vector2(0, -17), Vector2(12, 0), Vector2(-12, 0)]), Color(0.85, 0.98, 1.0))
		gem.visible = false
		n.add_child(gem)
	var spot := { "x": dx, "node": n, "gem": gem, "kind": kind,
		"state": "done" if dug else "idle", "puff_t": 0.0, "sniffed": false }
	_digs.append(spot)
	if kind == "diamond" or _dig.is_empty():
		_dig = spot

## v0.11.0: a dug-up heart floats up and fades (the life it restores is
## applied by the dig completion in _update_dog).
func _heart_float(x: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, GROUND_Y - 44.0)
	_dyn.add_child(n)
	var col := Color(0.92, 0.3, 0.38)
	_poly(n, _circle(11.0, -10, -6), col)
	_poly(n, _circle(11.0, 10, -6), col)
	_poly(n, PackedVector2Array([Vector2(-20, -4), Vector2(20, -4), Vector2(0, 22)]), col)
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "position", Vector2(x, GROUND_Y - 120.0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(n.queue_free)

## v0.10.0: a little burst of dirt clods while the dog digs.
func _dirt_puff(x: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, GROUND_Y - 6.0)
	_dyn.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 4:
		var c := Color(0.3, 0.21, 0.11) if i % 2 == 0 else Color(0.22, 0.15, 0.08)
		_rect(n, -4.0 + float(i) * 3.0, -4.0, 5.0, 5.0, c)
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "position", Vector2(x + rng.randf_range(-46.0, -18.0), GROUND_Y - rng.randf_range(26.0, 52.0)), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "modulate:a", 0.0, 0.42)
	tw.chain().tween_callback(n.queue_free)

func _dog_pieces_count() -> int:
	return Save.effective_dog_pieces_count()

func _dog_guide_text() -> String:
	# v0.22.0 (Muhammad: «والكلب كيف احرره يجب ان يكون هناك شي واضح»)
	var n := _dog_pieces_count()
	match _level_idx:
		11:
			return _tr("dog_guide_piece") % [n]
		12:
			return _tr("dog_guide_cage") % [n]
		13:
			return _tr("dog_guide_shrine") % [n]
		15:
			return _tr("dog_guide_piece") % [n]
		16:
			return _tr("dog_guide_open") % [n]
	return ""

func _dog_pieces_complete() -> bool:
	return Save.effective_dog_piece("11") and Save.effective_dog_piece("13") and Save.effective_dog_piece("15")

func _open_dog_cage() -> void:
	_dog_cage["open"] = true
	_dog_cage["anim"] = 0.0
	(_dog_cage["fig"] as Node2D).visible = false
	Save.dog_unlocked = true
	Save.save_game()
	_play("clank")
	_spawn_dog(float(_dog_cage["x"]) + 34.0)
	_play_bark()
	_show_float_text(_tr("dog_get"))

func _spawn_dog(at_x: float) -> void:
	var fig := _make_dog_fig()
	fig.position = Vector2(at_x, GROUND_Y)
	_dyn.add_child(fig)
	_dog = { "x": at_x, "y": GROUND_Y, "node": fig, "spr": fig.get_node("spr"), "face": 1.0,
		"gait": 0.0, "mode": "follow", "t": 0.0, "anim": "idle", "bark_t": 0.0, "atk_cd": 0.0 }

func _setup_dog() -> void:
	# v0.10.0: the dog also joins in the dig-spot levels (15) even though he
	# is only freed in 17 — on a first run he is absent and the mound waits.
	# v0.11.0: the same exception covers the heart-mound levels.
	if _level_idx >= 30 or (Save.effective_dog_unlocked(_level_idx) and (_level_idx >= 16 or _cfg.has("dog_dig") or _cfg.has("dog_dig_heart"))):
		_spawn_dog(_px - 110.0)

func _show_float_text(txt: String) -> void:
	_end_label.add_theme_font_size_override("font_size", 40)
	_end_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_label.set_anchors_preset(Control.PRESET_CENTER)
	_end_label.offset_left = -760.0
	_end_label.offset_right = 760.0
	_end_label.offset_top = -300.0
	_end_label.offset_bottom = -190.0
	_end_label.text = txt
	_end_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_end_label, "modulate:a", 1.0, 0.35)
	tw.tween_interval(2.3)
	tw.tween_property(_end_label, "modulate:a", 0.0, 0.55)

## Highest surface the dog can stand on at x, ignoring surfaces more than
## 210px above his feet (so he does not snap up through a platform he is
## walking under). Returns 1e9 over a pit / open water.
func _dog_support(x: float, feet: float) -> float:
	var best := 1.0e9
	if not _in_pit(x) and not _in_fpit(x) and not _in_span(x, _water):
		best = GROUND_Y
	elif _in_fpit(x) and not _in_pit(x):
		best = GROUND_Y + BOX  # floored pit: floor one box deep
	for p in _platforms_rt:
		if String(p.get("kind", "")) == "echo_timed" and _echo_t <= 0.0 and not _dog.is_empty():
			continue
		var top := float(p["top"])
		if x > float(p["x"]) - 8.0 and x < float(p["x"]) + float(p["w"]) + 8.0 \
				and top >= feet - 210.0 and top < best:
			best = top
	for b in _boxes:
		if float(b.get("respawn_t", 0.0)) > 0.0:
			continue
		var btop := float(b["y"]) - BOX
		if absf(x - float(b["x"])) < BOX / 2.0 + 10.0 and btop >= feet - 210.0 and btop < best:
			best = btop
	return best

func _update_dog(delta: float) -> void:
	if not _dog_cage.is_empty():
		if not bool(_dog_cage["open"]) and not bool(_dog_cage.get("hinted", false)) \
				and _alive and absf(_px - float(_dog_cage["x"])) < 560.0:
			_dog_cage["hinted"] = true
			_show_float_text(_dog_guide_text())
		if not bool(_dog_cage["open"]) and _alive and absf(_px - float(_dog_cage["x"])) < 120.0 and _dog_pieces_complete():
			_open_dog_cage()
		if bool(_dog_cage["open"]) and float(_dog_cage["anim"]) < 1.0:
			_dog_cage["anim"] = minf(float(_dog_cage["anim"]) + delta / 0.9, 1.0)
			(_dog_cage["door"] as Node2D).position.x = 150.0 * float(_dog_cage["anim"])
	if _dog.is_empty():
		return
	if not _ch4x.is_empty() and bool(_ch4x.get("dog_control", false)):
		return  # burrow: the player drives the dog (_update_dog_control)
	var d := _dog
	# v0.12.1: aboard the boat the dog sits beside the hero — pinned to the
	# stern seat, no fetch/dig/lunge until the hero dismounts
	if _aboard and not _boat.is_empty():
		d["mode"] = "follow"
		d["x"] = float(_boat["x"]) - _boat_face * 80.0
		d["y"] = _boat_deck
		d["face"] = _boat_face
		(d["node"] as Node2D).visible = false
		if _boat_dog_spr != null:
			_boat_dog_spr.visible = true
		return
	# v0.20.0: boss-fight dog control — bait run, bark lure, last-moment
	# dodge, web capture (never dies), cutscene watch. The boss state
	# machine sets these modes; movement/animation handled here.
	var boss_mode := String(d.get("mode", "follow"))
	if boss_mode in ["boss_bait_go", "boss_bait", "boss_dodge", "boss_captured", "boss_watch"]:
		var btarget := float(d.get("boss_target", float(d["x"])))
		var bspd := 0.0
		var bwant := "idle"
		if boss_mode == "boss_bait_go":
			var bdist := btarget - float(d["x"])
			if absf(bdist) < 18.0:
				d["x"] = btarget
				d["mode"] = "boss_bait"
				bwant = "bark"
			else:
				bspd = clampf(bdist * 6.0, -560.0, 560.0)
				d["x"] = float(d["x"]) + bspd * delta
				d["face"] = signf(bdist)
				bwant = "run"
		elif boss_mode == "boss_bait":
			bwant = "bark"
		elif boss_mode == "boss_dodge":
			var ddist := btarget - float(d["x"])
			if absf(ddist) < 16.0:
				d["x"] = btarget
				d["mode"] = "follow"
				d["y"] = GROUND_Y
				bwant = "idle"
			else:
				bspd = clampf(ddist * 8.0, -760.0, 760.0)
				d["x"] = float(d["x"]) + bspd * delta
				d["face"] = signf(ddist)
				d["y"] = GROUND_Y - sin(clampf(1.0 - absf(ddist) / 300.0, 0.0, 1.0) * PI) * 92.0
				bwant = "jump"
		elif boss_mode == "boss_captured":
			d["y"] = GROUND_Y
			bwant = "bark"
		elif boss_mode == "boss_watch":
			var wdist := btarget - float(d["x"])
			if absf(wdist) > 22.0:
				bspd = clampf(wdist * 5.0, -430.0, 430.0)
				d["x"] = float(d["x"]) + bspd * delta
				d["face"] = signf(wdist)
				bwant = "run" if absf(bspd) > 300.0 else "walk"
			else:
				d["face"] = 1.0
				bwant = "sit"
			d["y"] = GROUND_Y
		d["x"] = clampf(float(d["x"]), 120.0, _world_w - 80.0)
		var bfig := d["node"] as Node2D
		bfig.visible = true
		var wiggle := sin(_time * 13.0) * 0.07 if boss_mode == "boss_captured" else 0.0
		bfig.position = Vector2(float(d["x"]), float(d["y"]))
		bfig.scale.x = float(d["face"])
		bfig.rotation = wiggle
		d["bark_t"] = maxf(float(d.get("bark_t", 0.0)) - delta, 0.0)
		if bwant != String(d.get("anim", "")):
			d["anim"] = bwant
			(d["spr"] as AnimatedSprite2D).play(bwant)
		(d["spr"] as AnimatedSprite2D).speed_scale = 1.0
		return
	var mode := String(d.get("mode", "follow"))
	d["atk_cd"] = maxf(float(d.get("atk_cd", 0.0)) - delta, 0.0)
	# the fetch: near the burrow with the dog free, he slips in and brings
	# the diamond back — a prize the boy alone can never reach
	if mode == "follow" and not _fetch.is_empty() and not Save.diamonds.has(str(_level_idx)) \
			and absf(_px - float(_fetch["x"])) < 170.0 and absf(float(d["x"]) - _px) < 700.0:
		d["mode"] = "fetch_out"
		mode = "fetch_out"
	# v0.15.0: the dog searches for the concealed cave entrance when the
	# hero nears the enemy cluster, sniffs it out and barks it open.
	# v0.15.1 (Muhammad: «لم اجد الكهف»): the heart dig mound at x=3250
	# hijacked the dog inside the old one-shot trigger window and the hero
	# walked past the entrance undiscovered into the cluster. Discovery
	# now preempts dig/sniff, has no walk-past deadline (it fires anywhere
	# from 1150px before the entrance until the cave exit), and the dog
	# catch-up teleports if he was left too far behind.
	# dog runs to indicate only from free modes — fetch/lunge/distraction
	# are never hijacked; the proximity reveal in _update_cave is the
	# guarantee that discovery fires regardless of dog state
	if mode in ["follow", "dig_go", "dig_bark", "sniff_go", "sniff_sit"] \
			and not _in_cave and not _cave.is_empty() \
			and not bool(_cave["discovered"]) and _alive and not _frozen \
			and ((_px > float(_cave["entrance"]) - 1150.0
					and _px < float(_cave["entrance"]) + 350.0)
				or (_px > float(_cave["exit"])
					and _px < float(_cave["exit"]) + 700.0)):
		if absf(float(d["x"]) - _px) > 1150.0:
			d["x"] = _px - _face * 105.0
		# dog indicates the NEAREST mouth (entrance or exit side)
		var near_in := absf(_px - float(_cave["entrance"])) <= absf(_px - float(_cave["exit"]))
		d["cave_target"] = (float(_cave["entrance"]) - 60.0) if near_in else (float(_cave["exit"]) + 60.0)
		d["mode"] = "cave_go"
		mode = "cave_go"
	# v0.10.0: the dig spot — near a mound with the dog free, he trots over,
	# barks once (a hint), then digs up what is buried. v0.11.0: any spot in
	# _digs counts (a diamond mound, or a heart mound in the other levels)
	if mode == "follow" and _alive and not _frozen:
		for spot in _digs:
			var spd2 := spot as Dictionary
			if String(spd2["state"]) == "idle" and absf(_px - float(spd2["x"])) < 170.0 \
					and absf(float(d["x"]) - float(spd2["x"])) < 460.0:
				d["mode"] = "dig_go"
				mode = "dig_go"
				d["dig_spot"] = spd2
				break
	# v0.11.0: spider lunge — in chapter 2 the dog dashes at a spider that
	# has descended near the ground and kills it (guards are the hero's job)
	if mode == "follow" and _cf > 1.0 and _alive and not _frozen \
			and float(d.get("atk_cd", 0.0)) <= 0.0:
		for s in _spiders:
			var sd := s as Dictionary
			if bool(sd["alive"]) and not bool(sd["guard"]) and float(sd["y"]) >= 650.0 \
					and absf(float(sd["x"]) - float(d["x"])) < 175.0:
				d["mode"] = "lunge"
				mode = "lunge"
				d["atk_target"] = sd
				d["t"] = 0.32
				break
	# v0.11.0: distraction bark — a walker chasing the hero (or a lurker
	# about to strike) near the dog gets barked at and turns on the DOG
	_dog_distract_cd = maxf(_dog_distract_cd - delta, 0.0)
	if mode in ["follow", "cave_go", "cave_sit"] and _cf > 1.0 and _alive and not _frozen and _dog_distract_cd <= 0.0:
		var fired := false
		for w in _walkers:
			var wd := w as Dictionary
			if bool(wd["alive"]) and String(wd["state"]) == "chase" \
					and absf(float(wd["x"]) - float(d["x"])) < 430.0:
				wd["distract_t"] = 2.5
				fired = true
				break
		if not fired:
			for l in _lurkers:
				var ld := l as Dictionary
				if bool(ld["alive"]) and (String(ld["state"]) == "hide" or String(ld["state"]) == "alert") \
						and absf(float(ld["x"]) - float(d["x"])) < 430.0 \
						and absf(float(ld["x"]) - _px) < 380.0:
					ld["distract_t"] = 1.2
					if String(ld["state"]) == "hide":
						ld["state"] = "alert"
						ld["t"] = 0.4
						(ld["mark"] as Node2D).visible = true
						_play("lurker_alert")
					fired = true
					break
		if not fired:
			for c in _chargers:
				var cd2 := c as Dictionary
				if bool(cd2["alive"]) and (String(cd2["state"]) == "paw" or String(cd2["state"]) == "charge") \
						and absf(float(cd2["x"]) - float(d["x"])) < 520.0:
					cd2["distract_t"] = 2.5
					fired = true
					break
		if not fired:
			for sp in _spitters:
				var spd2 := sp as Dictionary
				if bool(spd2["alive"]) and String(spd2["state"]) == "inflate" \
						and absf(float(spd2["x"]) - float(d["x"])) < 640.0:
					spd2["distract_t"] = 2.5
					fired = true
					break
		if fired:
			_dog_distract_cd = 5.0
			_play_bark()
	# v0.11.0: sniff hint — near a buried diamond (or the fetch burrow) the
	# dog trots over, sits and barks once so the hero learns where it hides
	if mode == "follow" and _alive and not _frozen:
		var sniff: Dictionary = {}
		for spot in _digs:
			var spd3 := spot as Dictionary
			if String(spd3["kind"]) == "diamond" and String(spd3["state"]) == "idle" \
					and not bool(spd3.get("sniffed", false)) \
					and absf(_px - float(spd3["x"])) < 560.0 \
					and absf(float(d["x"]) - float(spd3["x"])) < 760.0:
				sniff = spd3
				break
		if sniff.is_empty() and not _fetch.is_empty() \
				and not bool(_fetch.get("sniffed", false)) \
				and not Save.diamonds.has(str(_level_idx)) \
				and absf(_px - float(_fetch["x"])) < 560.0 \
				and absf(float(d["x"]) - float(_fetch["x"])) < 760.0:
			sniff = _fetch
		if not sniff.is_empty():
			d["mode"] = "sniff_go"
			mode = "sniff_go"
			d["sniff_target"] = sniff
	var target := _px - _face * 105.0
	var maxspd := 395.0
	if mode == "fetch_out":
		target = float(_fetch["x"])
		maxspd = 430.0
	elif mode == "fetch_back":
		target = _px
		maxspd = 430.0
	elif mode == "fetch_get":
		target = float(d["x"])
		d["t"] = float(d.get("t", 0.0)) - delta
		if float(d["t"]) <= 0.0:
			d["mode"] = "fetch_back"
			mode = "fetch_back"
			target = _px
	elif mode == "dig_go":
		var dgo: Dictionary = d.get("dig_spot", _dig)
		target = float(dgo.get("x", float(d["x"])))
		maxspd = 430.0
	elif mode == "dig_bark":
		target = float(d["x"])
		d["t"] = float(d.get("t", 0.0)) - delta
		if float(d["t"]) <= 0.0:
			d["mode"] = "dig_work"
			mode = "dig_work"
			d["t"] = 1.2
	elif mode == "dig_work":
		target = float(d["x"])
		d["t"] = float(d.get("t", 0.0)) - delta
		var spot: Dictionary = d.get("dig_spot", _dig)
		spot["puff_t"] = float(spot.get("puff_t", 0.0)) - delta
		if float(spot["puff_t"]) <= 0.0:
			spot["puff_t"] = 0.16
			_dirt_puff(float(d["x"]) + float(d["face"]) * 34.0)
		if float(d["t"]) <= 0.0:
			spot["state"] = "done"
			if String(spot["kind"]) == "diamond":
				(spot["gem"] as Node2D).visible = true
				Save.diamonds[str(_level_idx)] = true
				Save.save_game()
				_hud.set("diamonds", Save.diamonds.size())
				_play("diamond")
				_show_float_text(_tr("diamond_get"))
				_boom(Vector2(float(spot["x"]), GROUND_Y - 34.0))
			else:
				# v0.21.0 (Muhammad): a buried heart is COLLECTED into the
				# lives inventory — it accumulates and persists; it is not
				# spent instantly on a past death.
				(spot["node"] as Node2D).modulate = Color(0.55, 0.55, 0.55)
				_heart_float(float(spot["x"]))
				var added := Save.add_heart()
				_sync_hearts(true)
				_play("diamond", 1.25)
				_show_float_text(_tr("heart_get") if added else _tr("heart_full"))
			d["mode"] = "follow"
			mode = "follow"
	elif mode == "lunge":
		var tgt: Dictionary = d.get("atk_target", {})
		if tgt.is_empty() or not bool(tgt.get("alive", false)):
			d["mode"] = "follow"
			mode = "follow"
			d["atk_cd"] = 0.8
		else:
			target = float(tgt["x"])
			maxspd = 640.0
			d["t"] = float(d.get("t", 0.0)) - delta
	elif mode == "sniff_go":
		var stg: Dictionary = d.get("sniff_target", {})
		target = float(stg.get("x", float(d["x"])))
		maxspd = 430.0
	elif mode == "cave_go":
		target = float(d.get("cave_target", float(_cave["entrance"]) - 60.0))
		maxspd = 520.0
	elif mode == "cave_sit":
		# v0.15.1: the dog WAITS at the revealed entrance, re-barking and
		# re-showing the hint, until the hero arrives or enters — discovery
		# cannot be missed by running past. He only gives up once the hero
		# is well beyond the cave exit.
		target = float(d["x"])
		d["t"] = float(d.get("t", 0.0)) - delta
		if float(d["t"]) <= 0.0:
			d["t"] = 2.4
			if absf(_px - float(d.get("cave_target", 0.0))) > 300.0 and not _in_cave:
				_play_bark()
				_show_float_text(_tr("dog_cave_hint" if not _dog.is_empty() else "cave_hint"))
		if _in_cave or absf(_px - float(d.get("cave_target", 0.0))) < 260.0 \
				or _px > float(_cave["exit"]) + 100.0 \
				or _px < float(_cave["entrance"]) - 1400.0 or not _alive:
			d["mode"] = "follow"
			mode = "follow"
	elif mode == "sniff_sit":
		target = float(d["x"])
		d["t"] = float(d.get("t", 0.0)) - delta
		if float(d["t"]) <= 0.0:
			d["mode"] = "follow"
			mode = "follow"
	var dx := float(d["x"])
	var dist := target - dx
	var spd := 0.0
	if mode != "fetch_get" and absf(dist) > (26.0 if mode == "follow" else 8.0):
		spd = clampf(dist * (4.2 if mode == "follow" else 6.5), -maxspd, maxspd)
	var ndx := dx + spd * delta
	if mode == "follow" and absf(_px - ndx) > 980.0:
		ndx = _px - _face * 105.0
	if mode == "fetch_out" and absf(float(_fetch["x"]) - ndx) < 26.0:
		ndx = float(_fetch["x"])
		d["mode"] = "fetch_get"
		d["t"] = 0.7
		(_fetch["gem"] as Node2D).visible = false
	elif mode == "fetch_back" and absf(_px - ndx) < 74.0:
		Save.diamonds[str(_level_idx)] = true
		Save.save_game()
		_hud.set("diamonds", Save.diamonds.size())
		_play("diamond")
		_show_float_text(_tr("diamond_get"))
		d["mode"] = "follow"
		mode = "follow"
	if mode == "dig_go":
		var dsp: Dictionary = d.get("dig_spot", _dig)
		if absf(float(dsp.get("x", ndx)) - ndx) < 16.0:
			ndx = float(dsp["x"])
			d["mode"] = "dig_bark"
			mode = "dig_bark"
			d["t"] = 0.75
			_play_bark()
			if _cave.is_empty() or bool(_cave.get("entered", false)) or not bool(_cave.get("discovered", false)):
				_show_float_text(_tr("dog_dig_hint"))
	if mode == "lunge":
		var tgt2: Dictionary = d.get("atk_target", {})
		if tgt2.is_empty() or not bool(tgt2.get("alive", false)):
			d["mode"] = "follow"
			mode = "follow"
		elif absf(float(tgt2["x"]) - ndx) < 42.0 \
				or (float(d.get("t", 0.0)) <= 0.0 and absf(float(tgt2["x"]) - ndx) < 110.0):
			# the dog's kill is the spider's normal death (cry + boom)
			tgt2["alive"] = false
			(tgt2["spr"] as Node2D).visible = false
			(tgt2["thread"] as Line2D).visible = false
			_play("spider_die", 1.25)
			_boom(Vector2(float(tgt2["x"]), float(tgt2["y"])))
			d["atk_cd"] = 1.6
			d["mode"] = "follow"
			mode = "follow"
		elif float(d.get("t", 0.0)) <= 0.0:
			d["atk_cd"] = 1.0
			d["mode"] = "follow"
			mode = "follow"
	if mode == "cave_go" and not _cave.is_empty():
		if absf(float(d.get("cave_target", float(_cave["entrance"]) - 60.0)) - ndx) < 18.0:
			ndx = float(d.get("cave_target", float(_cave["entrance"]) - 60.0))
			d["mode"] = "cave_sit"
			mode = "cave_sit"
			d["t"] = 1.25
			_play_bark()
			_reveal_cave()
	if mode == "sniff_go":
		var stg2: Dictionary = d.get("sniff_target", {})
		if stg2.is_empty():
			d["mode"] = "follow"
			mode = "follow"
		elif absf(float(stg2.get("x", ndx)) - ndx) < 16.0:
			ndx = float(stg2["x"])
			stg2["sniffed"] = true
			d["mode"] = "sniff_sit"
			mode = "sniff_sit"
			d["t"] = 1.15
			_play_bark()
			if _cave.is_empty() or bool(_cave.get("entered", false)) or not bool(_cave.get("discovered", false)):
				_show_float_text(_tr("dog_sniff_hint"))
	if mode == "follow":
		# the dog is never harmed — it only hops back from lunging enemies
		for w in _walkers:
			if bool(w["alive"]) and String(w["state"]) == "chase" and absf(float(w["x"]) - ndx) < 78.0:
				ndx -= signf(float(w["x"]) - ndx) * 390.0 * delta
		for l in _lurkers:
			if bool(l["alive"]) and String(l["state"]) == "lunge" and absf(float(l["x"]) - ndx) < 78.0:
				ndx -= signf(float(l["x"]) - ndx) * 390.0 * delta
	d["x"] = ndx
	# v0.18.2 (Muhammad: «الكلب يقفز مع اللاعب عند الحواجز»): real jump
	# physics for the dog — he leaps with the hero, over pits/water edges
	# and up steps/platforms/crates, lands and resumes following. He used
	# to glide at ground height over everything (y lerped to GROUND_Y).
	var gy := GROUND_Y
	var swimming := false
	if _mtn and not _rise.is_empty() and bool(_rise.get("active", false)) \
			and float(d["x"]) > float(_rise["x1"]) and float(d["x"]) < float(_rise["x2"]) \
			and float(_rise["y"]) < GROUND_Y:
		gy = float(_rise["y"]) + 18.0  # the dog swims on the rising water
		swimming = true
	if _in_cave:
		gy = CAVE_Y
		ndx = clampf(ndx, float(_cave["entrance"]) + 40.0, float(_cave["exit"]) - 40.0)
		d["x"] = ndx
	elif _in_span(ndx, _water):
		gy = WATER_Y + 20.0
		swimming = true
	var dvy := float(d.get("vy", 0.0))
	var dair := bool(d.get("air", false))
	if _in_cave or swimming and not dair:
		dair = false
		dvy = 0.0
		d["y"] = lerpf(float(d["y"]), gy, clampf(delta * 7.0, 0.0, 1.0))
	else:
		var support := _dog_support(ndx, float(d["y"]))
		if not dair:
			# grounded: follow the surface (platforms/crates included)
			if support > float(d["y"]) + 26.0:
				dair = true  # walked off a ledge
				dvy = 0.0
			else:
				d["y"] = lerpf(float(d["y"]), support, clampf(delta * 14.0, 0.0, 1.0))
				# jump triggers: with the hero, or at an obstacle ahead
				var want_jump := false
				var jump_v := -900.0
				if mode == "follow" and _alive and not _on_floor and _vy < -220.0 \
						and absf(_px - ndx) < 470.0 and absf(_feet - float(d["y"])) < 260.0:
					want_jump = true
				elif absf(spd) > 55.0 and mode in ["follow", "dig_go", "sniff_go", "cave_go", "fetch_out", "fetch_back", "lunge"]:
					var ahead := ndx + signf(spd) * 78.0
					var ahead_support := _dog_support(ahead, float(d["y"]))
					if ahead_support > GROUND_Y + 40.0:
						want_jump = true  # pit / water edge ahead
					elif ahead_support < float(d["y"]) - 42.0:
						want_jump = true  # step up: crate / ledge / platform
						jump_v = -sqrt(2.0 * GRAVITY * (float(d["y"]) - ahead_support + 56.0))
				if want_jump:
					dair = true
					dvy = jump_v
		if dair:
			var prev_y := float(d["y"])
			dvy += GRAVITY * delta
			d["y"] = prev_y + dvy * delta
			if dvy > 0.0:
				var land := _dog_support(ndx, prev_y + 4.0)
				if land < 1.0e8 and float(d["y"]) >= land:
					d["y"] = land
					dair = false
					dvy = 0.0
			if float(d["y"]) > GROUND_Y + 240.0:
				# last resort: never leave him in a pit — catch up beside
				# the hero (same spirit as the 980px follow teleport)
				d["x"] = _px - _face * 105.0
				ndx = float(d["x"])
				d["y"] = _dog_support(ndx, _feet)
				if float(d["y"]) > 1.0e8:
					d["y"] = GROUND_Y
				dair = false
				dvy = 0.0
	d["vy"] = dvy
	d["air"] = dair
	var moving := absf(spd) > 12.0
	d["gait"] = float(d["gait"]) + delta * (11.0 if moving else 2.2)
	var fig := d["node"] as Node2D
	fig.position = Vector2(ndx, float(d["y"]) + (0.0 if dair else (sin(float(d["gait"]) * 2.0) * 2.2 if moving else sin(float(d["gait"])) * 0.8)))
	var df := float(d["face"])
	if absf(dist) > 8.0:
		df = signf(dist)
	d["face"] = df
	fig.scale.x = df
	# v0.18.2: body pitch through the jump arc (nose up rising, down falling)
	fig.rotation = df * clampf(dvy * 0.00034, -0.34, 0.40) if dair else 0.0
	# v0.10.0: drive the sprite from the dog's state
	d["bark_t"] = maxf(float(d.get("bark_t", 0.0)) - delta, 0.0)
	var want := "idle"
	if dair:
		want = "jump"
	elif mode == "dig_work":
		want = "dig"
	elif mode == "dig_bark" or float(d["bark_t"]) > 0.0:
		want = "bark"
	elif _in_span(ndx, _water) and not _in_cave:
		want = "swim"
	elif moving:
		want = "run" if absf(spd) > 300.0 else "walk"
	if want != String(d.get("anim", "")):
		d["anim"] = want
		(d["spr"] as AnimatedSprite2D).play(want)
	# v0.18.2: feet sync — gait speed follows actual ground speed (no sliding)
	(d["spr"] as AnimatedSprite2D).speed_scale = clampf(absf(spd) / 285.0, 0.55, 1.65) if want in ["walk", "run", "swim"] else 1.0
	# bark warning before a lurker ambush: the dog reveals the hidden crawler
	_dog_bark_cd = maxf(_dog_bark_cd - delta, 0.0)
	if mode in ["follow", "cave_go", "cave_sit"] and _alive and not _frozen:
		for l in _lurkers:
			if not bool(l["alive"]):
				continue
			if String(l["state"]) == "hide" and not bool(l.get("dog_barked", false)) \
					and absf(float(l["x"]) - _px) < 760.0 and absf(float(l["x"]) - ndx) < 620.0:
				l["dog_barked"] = true
				if _dog_bark_cd <= 0.0 and _play_bark():
					_dog_bark_cd = 2.5
					(l["mark"] as Node2D).visible = true
					var lm: Node2D = l["mark"]
					var tw := create_tween()
					tw.tween_interval(1.1)
					tw.tween_callback(func() -> void:
						if is_instance_valid(lm) and String(l["state"]) == "hide":
							lm.visible = false)
					if not _dog_hint_shown:
						_dog_hint_shown = true
						_show_float_text(_tr("dog_hint"))
			elif String(l["state"]) != "hide":
				l["dog_barked"] = false

# ---------------------------------------------------------------- grab-and-drag boxes (v0.9.0)

func _release_grab() -> void:
	if _grab >= 0 and _grab < _boxes.size():
		var b: Dictionary = _boxes[_grab]
		if b.get("node") != null:
			(b["node"] as Node2D).modulate = Color(1, 1, 1)
	_grab = -1

## Holding attack next to a box latches the grab; releasing the input, jumping,
## leaving the ground, or the box starting to fall releases it. While latched
## the box moves with the player (coupled movement lives in _update_player).
func _update_grab() -> void:
	if _grab >= 0:
		var bad := false
		if _grab >= _boxes.size():
			bad = true
		else:
			var b: Dictionary = _boxes[_grab]
			if float(b["respawn_t"]) > 0.0 or not _on_floor or not _climb.is_empty():
				bad = true
			elif _feet <= float(b["y"]) - BOX + 26.0 or _feet > float(b["y"]) + 4.0:
				bad = true
			elif float(b["y"]) < _box_support(b) - 1.0:
				bad = true
		if bad or not _attack_hold:
			_release_grab()
	if _grab < 0 and _attack_hold and _on_floor and _climb.is_empty():
		for i in _boxes.size():
			var b: Dictionary = _boxes[i]
			if float(b["respawn_t"]) > 0.0:
				continue
			if absf(float(b["x"]) - _px) < BOX / 2.0 + 52.0 and _feet > float(b["y"]) - BOX + 26.0 and _feet <= float(b["y"]) + 4.0:
				_grab = i
				(b["node"] as Node2D).modulate = Color(1.5, 1.5, 1.5)
				break

func _add_spider(sx: float, guard: bool) -> void:
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "walk", "res://assets/spider", "spider%d", 4, 9.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(3.0, 3.0)
	spr.flip_v = true
	var rest_y := 520.0 if guard else SPIDER_REST_Y
	spr.position = Vector2(sx, rest_y)
	_dyn.add_child(spr)
	spr.play("walk")
	var thread := Line2D.new()
	thread.width = 2.0
	thread.default_color = Color(0.62, 0.68, 0.78, 0.8)
	_dyn.add_child(thread)
	_spiders.append({ "x": sx, "y": rest_y, "rest": rest_y, "alive": true, "creaked": false, "guard": guard, "spr": spr, "thread": thread })

func _make_mark(spr: Node2D) -> Node2D:
	var mark := Node2D.new()
	mark.position = Vector2(0, -30)
	_poly(mark, PackedVector2Array([Vector2(-2, -13), Vector2(2, -13), Vector2(2, -3), Vector2(-2, -3)]), Color(1.0, 0.85, 0.3))
	_poly(mark, PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(2, 4), Vector2(-2, 4)]), Color(1.0, 0.85, 0.3))
	mark.visible = false
	spr.add_child(mark)
	return mark

func _add_walker(sx: float, range_: float) -> void:
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "walk", "res://assets/spider", "spider%d", 4, 10.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(3.0, 3.0)
	spr.position = Vector2(sx, GROUND_Y)
	_dyn.add_child(spr)
	spr.play("walk")
	var mark := _make_mark(spr)
	# v0.9.0: chapter-2 walkers are brutes — bigger, darker, two hits to kill
	var brute := _level_idx >= 10
	if brute:
		spr.scale = Vector2(3.6, 3.6)
		spr.modulate = Color(0.55, 0.5, 0.66)
	_walkers.append({ "x": sx, "home": sx, "range": range_, "dir": -1.0, "state": "patrol",
		"alert_t": 0.0, "lose_t": 0.0, "alive": true, "spr": spr, "mark": mark, "vx": 0.0, "turn_t": 0.0,
		"hp": 2 if brute else 1, "brute": brute })

func _add_bat(sx: float, sy: float, range_: float, cave: bool = false) -> void:
	# v0.7: drawn bat (no sprite in the pack) — body, two flapping wings, ember eyes
	var root := Node2D.new()
	root.position = Vector2(sx, sy)
	var wl := Polygon2D.new()
	wl.polygon = PackedVector2Array([Vector2(0, -4), Vector2(-56, -32), Vector2(-46, 0), Vector2(-24, -8), Vector2(-14, 12), Vector2(-2, 8)])
	wl.color = Color(0.07, 0.07, 0.13)
	root.add_child(wl)
	var wr := Polygon2D.new()
	wr.polygon = PackedVector2Array([Vector2(0, -4), Vector2(56, -32), Vector2(46, 0), Vector2(24, -8), Vector2(14, 12), Vector2(2, 8)])
	wr.color = Color(0.07, 0.07, 0.13)
	root.add_child(wr)
	_poly(root, _circle(16.0), Color(0.05, 0.05, 0.1))
	_poly(root, _circle(2.6, -6.0, -3.0), Color(0.95, 0.3, 0.25))
	_poly(root, _circle(2.6, 6.0, -3.0), Color(0.95, 0.3, 0.25))
	_dyn.add_child(root)
	_bats.append({ "x": sx, "y": sy, "home_x": sx, "base_y": sy, "range": range_, "dir": -1.0,
		"mode": "patrol", "t": randf() * TAU, "swoop_t": 0.0, "alive": true, "spr": root, "wl": wl, "wr": wr,
		"dive_t": 1.2, "cave": cave })

func _add_lurker(sx: float, range_: float, cave: bool = false) -> void:
	# v0.7: a dark crawler that crouches in the shadows and lunges in bursts
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "walk", "res://assets/spider", "spider%d", 4, 10.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(3.6, 3.6)
	spr.modulate = Color(0.52, 0.44, 0.75)
	spr.position = Vector2(sx, CAVE_Y if cave else GROUND_Y)
	_dyn.add_child(spr)
	spr.play("walk")
	spr.speed_scale = 0.35
	var mark := _make_mark(spr)
	_lurkers.append({ "x": sx, "home": sx, "range": range_, "dir": -1.0, "state": "hide",
		"t": 0.0, "vx": 0.0, "alive": true, "spr": spr, "mark": mark, "cave": cave, "ground_y": CAVE_Y if cave else GROUND_Y })


# v0.14.0 phase 3 (Muhammad): three new enemy types with genuinely
# different behaviour — a telegraphed charging boar-beast, a ceiling
# dropper that falls on the hero then crawls, and a rooted ranged spitter
# that lobs acid globs in an arc. Art drawn in the hero palette
# (assets/charger|dropper|spitter), sounds in CREDITS.md.
func _add_charger(sx: float, range_: float, no_tree := false) -> void:
	# v0.14.6 (Muhammad): a climbable tree before the boar with a long
	# branch over its whole patrol zone — a readable bypass route in
	# every charger level, so it never walls the player on flat ground.
	if not no_tree:
		_build_tree(sx - 300.0, sx - 370.0, range_ + 750.0)
	var spr := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "run", "res://assets/charger", "run%d", 6, 10.0, true)
	_add_anim(sf, "paw", "res://assets/charger", "paw%d", 4, 7.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(0.85, 0.85)
	spr.position = Vector2(sx, GROUND_Y - 72.0)
	_dyn.add_child(spr)
	spr.play("run")
	var mark := _make_mark(spr)
	mark.position = Vector2(60, -86)
	_chargers.append({ "x": sx, "home": sx, "range": range_, "dir": -1.0, "state": "patrol",
		"t": 0.0, "vx": 0.0, "alive": true, "spr": spr, "mark": mark, "hp": 2, "distract_t": 0.0, "step_t": 0.0 })

func _add_dropper(sx: float) -> void:
	var spr := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "hang", "res://assets/dropper", "hang%d", 4, 5.0, true)
	_add_anim(sf, "fall", "res://assets/dropper", "fall%d", 2, 9.0, true)
	_add_anim(sf, "crawl", "res://assets/dropper", "crawl%d", 4, 9.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(0.8, 0.8)
	spr.position = Vector2(sx, 430.0)
	_dyn.add_child(spr)
	spr.play("hang")
	var thread := Line2D.new()
	thread.width = 2.0
	thread.default_color = Color(0.62, 0.68, 0.78, 0.8)
	_dyn.add_child(thread)
	var mark := _make_mark(spr)
	mark.position = Vector2(0, -78)
	_droppers.append({ "x": sx, "home": sx, "y": 430.0, "vy": 0.0, "dir": 1.0, "state": "hang",
		"t": 0.0, "alive": true, "spr": spr, "thread": thread, "mark": mark, "distract_t": 0.0 })

# v0.14.2 (Muhammad): while the hero is on the spitter's tree — climbing
# the trunk or walking the branch over/behind it — the spitter must not
# be able to hit him, or the intended crossing is impossible.
func _spitter_crossing_safe(spx: float) -> bool:
	if bool(_cfg.get("no_tree", false)):
		return false
	if _px < spx - 480.0 or _px > spx + 280.0:
		return false
	if not _climb.is_empty() and absf(float(_climb.get("x", -99999.0)) - (spx - 300.0)) < 70.0:
		return true
	return _feet < GROUND_Y - 150.0

func _on_any_spitter_crossing() -> bool:
	for sp in _spitters:
		if _spitter_crossing_safe(float(sp["x"])):
			return true
	return false

# v0.14.1 (Muhammad): the spitter is armoured from the front — climb the
# tree beside it, walk the branch over it, drop behind it, kill it there.
# v0.14.6: the same tree/branch builder gives every charger boar a
# bypass route over its patrol zone.
func _build_spitter_tree(sx: float) -> void:
	_build_tree(sx - 300.0, sx - 370.0, 720.0)

func _build_tree(tx: float, branch_x: float, branch_w: float) -> void:
	var top := GROUND_Y - 340.0
	var node := Node2D.new()
	node.position = Vector2(tx, GROUND_Y)
	_dyn.add_child(node)
	# trunk (climbable) with bark ridges and roots
	_poly(node, PackedVector2Array([Vector2(-26, 0), Vector2(-14, -340), Vector2(16, -340), Vector2(30, 0)]), Color(0.09, 0.06, 0.035))
	for i in range(6):
		_rect(node, -16.0 + float(i % 3) * 12.0, -60.0 - float(i) * 48.0, 5, 34, Color(0.05, 0.035, 0.02))
	_poly(node, PackedVector2Array([Vector2(-26, 0), Vector2(-78, 0), Vector2(-30, -34)]), Color(0.07, 0.045, 0.025))
	_poly(node, PackedVector2Array([Vector2(30, 0), Vector2(84, 0), Vector2(32, -30)]), Color(0.07, 0.045, 0.025))
	# long branch over the enemy to behind it (walkable platform)
	var bx0 := branch_x - tx
	var bx1 := bx0 + branch_w
	_poly(node, PackedVector2Array([Vector2(bx0, -340), Vector2(bx1, -326), Vector2(bx1, -306), Vector2(bx0, -316)]), Color(0.1, 0.07, 0.04))
	_rect(node, bx0, -342, branch_w, 6, Color(0.16, 0.11, 0.06))
	# canopy blobs + hanging vines spread along the branch (silhouette)
	var nblob := maxi(4, int(branch_w / 170.0))
	for i in range(nblob):
		var cx := bx0 + 10.0 + (branch_w - 20.0) * float(i) / float(maxi(1, nblob - 1))
		var cr := 80.0 + float((i * 37) % 40)
		_poly(node, _circle(cr, cx, -440.0 - float((i * 53) % 36)), Color(0.03, 0.07, 0.04, 0.92))
	var nvine := maxi(3, int(branch_w / 200.0))
	for i in range(nvine):
		var vx := bx0 + branch_w * (float(i) + 0.5) / float(nvine)
		_rect(node, vx, -330, 5, 90, Color(0.04, 0.09, 0.05, 0.85))
	_columns.append({ "x": tx, "top": top, "bottom": GROUND_Y, "kind": "tree" })
	var bnode := Node2D.new()
	bnode.position = Vector2(branch_x, top)
	_dyn.add_child(bnode)
	_platforms_rt.append({ "x": branch_x, "top": top, "w": branch_w, "base_x": branch_x,
		"base_top": top, "axis": "", "range": 0.0, "speed": 0.0, "dx": 0.0, "dtop": 0.0, "node": bnode })

func _spark(pos: Vector2) -> void:
	var n := Node2D.new()
	n.position = pos
	_dyn.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(7):
		_rect(n, rng.randf_range(-26.0, 20.0), rng.randf_range(-30.0, 16.0), 5, 3, Color(1.0, 0.85, 0.35))
	var tw := n.create_tween()
	tw.tween_property(n, "modulate:a", 0.0, 0.28)
	tw.tween_callback(n.queue_free)

func _add_spitter(sx: float, no_tree := false) -> void:
	if not no_tree:
		_build_spitter_tree(sx)
	var spr := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "idle", "res://assets/spitter", "idle%d", 4, 5.0, true)
	_add_anim(sf, "spit", "res://assets/spitter", "spit%d", 4, 9.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(0.82, 0.82)
	spr.position = Vector2(sx, GROUND_Y - 97.0)
	_dyn.add_child(spr)
	spr.play("idle")
	var mark := _make_mark(spr)
	mark.position = Vector2(30, -118)
	_spitters.append({ "x": sx, "dir": -1.0, "state": "idle", "t": 0.0, "cd": 0.8,
		"alive": true, "spr": spr, "mark": mark, "hp": 2, "distract_t": 0.0 })

func _build_rescue_props() -> void:
	_cocoon = Node2D.new()
	_cocoon.position = Vector2(3650, 470)
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(0.7, 0.73, 0.8, 0.85)
	line.points = PackedVector2Array([Vector2(-14, -470), Vector2(0, 0), Vector2(14, -470)])
	_cocoon.add_child(line)
	_poly(_cocoon, _circle(52.0, 0, 30, 1.5), Color(0.62, 0.65, 0.72))
	_poly(_cocoon, _circle(17.0, 0, -34), Color(0.55, 0.58, 0.66))
	_dyn.add_child(_cocoon)
	_luli_fig = Node2D.new()
	_luli_fig.position = Vector2(3650, GROUND_Y)
	# v0.17.0 (Muhammad): Luli is a real character like Anas (pixel art,
	# same palette family), faces +x natively like the hero
	var lspr := AnimatedSprite2D.new()
	lspr.name = "spr"
	lspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var lsf := SpriteFrames.new()
	lsf.remove_animation("default")
	_add_anim(lsf, "idle", "res://assets/luli/idle", "idle%d", 4, 5.0, true)
	_add_anim(lsf, "walk", "res://assets/luli/walk", "walk%d", 8, 9.0, true)
	_add_anim(lsf, "reach", "res://assets/luli/reach", "reach%d", 6, 8.0, true)
	_add_anim(lsf, "carried", "res://assets/luli/carried", "carried%d", 4, 9.0, true)
	_add_anim(lsf, "happy", "res://assets/luli/happy", "happy%d", 4, 7.0, true)
	lspr.sprite_frames = lsf
	lspr.scale = Vector2(2.6, 2.6)
	lspr.position = Vector2(0, -62)
	_luli_fig.add_child(lspr)
	_luli_fig.visible = false
	_dyn.add_child(_luli_fig)
	_giant = AnimatedSprite2D.new()
	_giant.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "walk", "res://assets/spider", "spider%d", 4, 7.0, true)
	_giant.sprite_frames = sf
	_giant.scale = Vector2(8.0, 8.0)
	_giant.flip_v = true
	_giant.position = Vector2(3650, -260)
	_giant.visible = false
	_dyn.add_child(_giant)

# ---------------------------------------------------------------- physics helpers

func _surfaces() -> Array:
	var out: Array = []
	if _in_cave and not _cave.is_empty():
		out.append([CAVE_Y, _px, 100000.0, "cave", -1])
		return out
	if not _in_pit(_px) and not _in_span(_px, _water) and not _in_fpit(_px):
		out.append([GROUND_Y, _px, 100000.0, "ground", -1])
	if _in_fpit(_px):
		out.append([GROUND_Y + BOX, _px, 100000.0, "fpit", -1])
	if _log_span.size() == 2 and _slip_t <= 0.0:
		out.append([GROUND_Y - 8.0, (float(_log_span[0]) + float(_log_span[1])) / 2.0, (float(_log_span[1]) - float(_log_span[0])) / 2.0 + 20.0, "log", -1])
	for i in _platforms_rt.size():
		var p: Dictionary = _platforms_rt[i]
		if String(p.get("kind", "")) == "crumble" and String(p.get("cstate", "solid")) != "solid":
			continue
		if String(p.get("kind", "")) == "echo_timed" and _echo_t <= 0.0 and not _dog.is_empty():
			continue  # timed echo platform has faded — bark to reveal it again
		out.append([float(p["top"]), float(p["x"]) + float(p["w"]) / 2.0, float(p["w"]) / 2.0, "platform", i])
	for i in _boxes.size():
		var b: Dictionary = _boxes[i]
		if float(b["respawn_t"]) <= 0.0:
			out.append([float(b["y"]) - BOX, float(b["x"]), BOX / 2.0 + 8.0, "box", i])
	if not _boat.is_empty():
		out.append([_boat_deck, float(_boat["x"]), 129.0, "boat", -1])
	return out

func _box_support(b: Dictionary) -> float:
	var bx := float(b["x"])
	var by := float(b["y"])
	var best := 100000.0
	if _in_span(bx, _water):
		var ft := WATER_Y + 26.0
		if ft >= by - 40.0:
			best = minf(best, ft)
	elif _in_fpit(bx):
		# v0.9.0: a box dropped into a floored pit rests on the pit floor,
		# its top flush with the ground
		if GROUND_Y + BOX >= by - 1.0:
			best = minf(best, GROUND_Y + BOX)
	elif not _in_pit(bx):
		# (the BOX-deep tolerance lets a dragged box step up out of a floored pit)
		if GROUND_Y >= by - BOX - 1.0:
			best = minf(best, GROUND_Y)
	for p in _platforms_rt:
		if bx > float(p["x"]) - 10.0 and bx < float(p["x"]) + float(p["w"]) + 10.0:
			var t := float(p["top"])
			if t >= by - 1.0:
				best = minf(best, t)
	return best

# ---------------------------------------------------------------- input

func _zone(x: float) -> int:
	# v0.14.3 (Muhammad): physical left half moves left (zone 1), physical
	# right half moves right (zone 2). Coordinates are design-space screen
	# coordinates and Controls are pinned LTR, so Arabic-RTL locale cannot
	# mirror the sides.
	return 1 if x < 960.0 else 2

func _touch_excluded(pos: Vector2) -> bool:
	# Jump (bottom-left), attack (bottom-right) and pause (top-left)
	# buttons own their touches: they must never move the hero, even if a
	# movement finger drags onto them (dragging onto jump cancels the
	# movement touch, exactly as with attack/pause). Rects match the
	# designed LTR button geometry in _build_ui.
	return Rect2(40, 872, 168, 168).has_point(pos) \
		or Rect2(1712, 872, 168, 168).has_point(pos) \
		or Rect2(24, 20, 140, 64).has_point(pos)

func _touch_begin(index: int, pos: Vector2) -> void:
	if _touch_excluded(pos):
		return
	# v0.14.4: movement responds immediately on touch — no tap/hold
	# disambiguation anymore, jumping is the dedicated left-side button.
	_touches[index] = {
		"x": 480.0 if _zone(pos.x) == 1 else 1440.0,
		"pos": pos,
	}

func _touch_move(index: int, pos: Vector2) -> void:
	if not _touches.has(index):
		return
	if _touch_excluded(pos):
		_touches.erase(index)
		return
	var e := _touches[index] as Dictionary
	e["pos"] = pos
	# Crossing the centre switches direction (as before).
	e["x"] = 480.0 if _zone(pos.x) == 1 else 1440.0

func _touch_end(index: int, _pos: Vector2) -> void:
	# v0.14.4: releasing a movement touch never jumps — only the jump
	# button (and keyboard) sets _jump_buf, which downstream handles
	# running jumps and jumping off the boat / rope / tree.
	_touches.erase(index)

func _unhandled_input(event: InputEvent) -> void:
	if _puzzle_open:
		return
	if _boss_cut > 0 and _boss_cut_t > 0.9 and event is InputEventScreenTouch \
			and (event as InputEventScreenTouch).pressed:
		_boss_skip_cutscene()
		return
	# Emulated events (device == -1) are the same physical tap arriving
	# twice on Android — ignore them.
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.device == -1:
			return
		if t.pressed:
			_touch_begin(t.index, t.position)
		else:
			_touch_end(t.index, t.position)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.device == -1:
			return
		_touch_move(d.index, d.position)
	elif event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.device == -1:
			return
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed:
				_touch_begin(-2, m.position)
			else:
				_touch_end(-2, m.position)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device != -1 and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_touch_move(-2, mm.position)

func _touch_dir() -> int:
	if _puzzle_open:
		return 0
	var d := 0
	for k in _touches.keys():
		var e := _touches[k] as Dictionary
		if _zone(float(e["x"])) == 1:
			d -= 1
		else:
			d += 1
	return clampi(d, -1, 1)

## Floating arrow position for a direction zone (latest finger in it) —
## drawn at the finger and follows drags, both sides.
func _touch_indicator(zone: int) -> Variant:
	var p: Variant = null
	for k in _touches.keys():
		var e := _touches[k] as Dictionary
		if _zone(float(e["x"])) == zone and e.has("pos"):
			p = e["pos"]
	return p

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.keycode == KEY_J or k.keycode == KEY_F or k.keycode == KEY_X:
			_attack_hold = k.pressed
		if k.pressed and not k.echo:
			if _boss_cut > 0 and _boss_cut_t > 0.9:
				_boss_skip_cutscene()
			elif k.keycode == KEY_SPACE or k.keycode == KEY_UP:
				_jump_buf = 0.12
			elif k.keycode == KEY_J or k.keycode == KEY_F or k.keycode == KEY_X:
				_attack_q = true

# ---------------------------------------------------------------- combat

func _strike() -> void:
	if _strike_ch4x():
		return
	# v0.6: at the shrine, striking opens the diamond puzzle instead
	if not _shrine.is_empty() and not Save.diamonds.has(str(_level_idx)) and absf(_px - float(_shrine["x"])) < 86.0 and absf(_feet - float(_shrine["top"])) < 140.0:
		_puzzle_open = true
		_frozen = true
		_touches.clear()
		_puzzle_dim.visible = true
		_puzzle.call("open_puzzle", _level_idx % 3, _level_idx)
		return
	# v0.22.1: butterfly lever/cage — free them instead of shooting.
	# The cage hangs at branch height over the lever, so attacking from
	# the branch/platform above (feet ~640, 340 above ground) must work
	# too; the old ground-only window (|feet-GROUND_Y|<60) did nothing
	# from exactly where Muhammad stood in his screenshot.
	if not _bfly.is_empty() and not bool(_bfly["freed"]) \
			and absf(_px - float(_bfly["lever_x"])) < 175.0 and absf(_feet - GROUND_Y) < 365.0:
		_free_butterflies()
		return
	# near a closed gate's lever: pull it instead of shooting
	if not _gate_rt.is_empty() and not bool(_gate_rt["open"]) and absf(_px - float(_gate_rt["lever_x"])) < 80.0:
		_gate_rt["open"] = true
		_play("clank")
		_play("rumble")
		(_gate_rt["handle"] as Line2D).points = PackedVector2Array([Vector2(0, -24), Vector2(30, -6)])
		return
	if not Save.has_weapon:
		return
	_play("shot")
	_flash.position = Vector2(_px + _face * 105.0, _feet - (86.0 if _aboard else 108.0))
	_flash.scale.x = _face
	_flash.visible = true
	_flash_t = 0.06
	for s in _spiders:
		# v0.18.2 (Muhammad: «عندما اقفز واضرب اريده يموت»): hanging
		# spiders rest at y=430 — the old y>500 gate made them unshootable
		# until they descended. A vertical window around the gun line
		# replaces it: from the ground a hanging spider is out of the
		# window (460px above the gun), a jump brings it in (234px);
		# guard spiders at y=520 stay shootable from the ground (370px).
		if bool(s["alive"]) and absf(float(s["y"]) - (_feet - 90.0)) < 400.0:
			var sdx: float = (float(s["x"]) - _px) * _face
			if sdx > -40.0 and sdx < 350.0:
				s["alive"] = false
				(s["spr"] as Node2D).visible = false
				(s["thread"] as Line2D).visible = false
				_play("spider_die", 1.25)
				_boom(Vector2(float(s["x"]), float(s["y"])))
				if bool(s["guard"]):
					_threads_left -= 1
					if _threads_left <= 0 and _rescue_stage == 0:
						_start_rescue()
	for g in _ghosts:
		if bool(g["alive"]):
			var gdx: float = (float(g["x"]) - _px) * _face
			if gdx > -40.0 and gdx < 350.0 and absf(float(g["y"]) - (_feet - 90.0)) < 210.0:
				g["alive"] = false
				(g["spr"] as Node2D).visible = false
				_play("ghost_die")
				_boom(Vector2(float(g["x"]), float(g["y"])))
	for w in _walkers:
		if bool(w["alive"]):
			var wdx: float = (float(w["x"]) - _px) * _face
			if wdx > -40.0 and wdx < 350.0 and absf(GROUND_Y - 26.0 - (_feet - 90.0)) < 210.0:
				if int(w.get("hp", 1)) > 1:
					# v0.9.0: a brute's first hit only staggers + knocks it back
					w["hp"] = int(w["hp"]) - 1
					w["vx"] = _face * 260.0
					w["state"] = "alert"
					w["alert_t"] = 0.5
					(w["mark"] as Node2D).visible = true
					_play("walker_hit", 0.8)
					_boom(Vector2(float(w["x"]), GROUND_Y - 26.0))
				else:
					w["alive"] = false
					(w["spr"] as Node2D).visible = false
					(w["mark"] as Node2D).visible = false
					_play("brute_die" if bool(w.get("brute", false)) else "walker_die")
					_boom(Vector2(float(w["x"]), GROUND_Y - 26.0))
	for b in _bats:
		if bool(b["alive"]):
			var bdx: float = (float(b["x"]) - _px) * _face
			if bdx > -40.0 and bdx < 350.0 and absf(float(b["y"]) - (_feet - 90.0)) < 210.0:
				b["alive"] = false
				(b["spr"] as Node2D).visible = false
				_play("bat_die", 1.4)
				_boom(Vector2(float(b["x"]), float(b["y"])))
	for l in _lurkers:
		if bool(l["alive"]):
			var ldx3: float = (float(l["x"]) - _px) * _face
			if ldx3 > -40.0 and ldx3 < 350.0 and absf(float(l.get("ground_y", GROUND_Y)) - 26.0 - (_feet - 90.0)) < 210.0:
				l["alive"] = false
				(l["spr"] as Node2D).visible = false
				(l["mark"] as Node2D).visible = false
				_play("lurker_die")
				_boom(Vector2(float(l["x"]), float(l.get("ground_y", GROUND_Y)) - 26.0))

	for c in _chargers:
		if bool(c["alive"]):
			var cdx: float = (float(c["x"]) - _px) * _face
			if cdx > -60.0 and cdx < 350.0 and absf(GROUND_Y - 60.0 - (_feet - 90.0)) < 210.0:
				if int(c["hp"]) > 1:
					c["hp"] = int(c["hp"]) - 1
					c["vx"] = _face * 240.0
					c["state"] = "tired"
					c["t"] = 0.7
					(c["mark"] as Node2D).visible = false
					_play("charger_hit", 0.9)
					_boom(Vector2(float(c["x"]), GROUND_Y - 60.0))
				else:
					c["alive"] = false
					(c["spr"] as Node2D).visible = false
					(c["mark"] as Node2D).visible = false
					_play("charger_die")
					_boom(Vector2(float(c["x"]), GROUND_Y - 60.0))
	for dr in _droppers:
		# v0.18.2: droppers hang at y=430 — the old y>500 gate meant a
		# hanging dropper could NEVER be shot, even jumping at it from a
		# platform (Muhammad's screenshot). The 260px vertical window
		# below is the real aim test: ground shot misses (460px), jump
		# shot from ground (234px) or platform shot hits.
		if bool(dr["alive"]):
			var drdx: float = (float(dr["x"]) - _px) * _face
			if drdx > -50.0 and drdx < 350.0 and absf(float(dr["y"]) - (_feet - 90.0)) < 260.0:
				dr["alive"] = false
				(dr["spr"] as Node2D).visible = false
				(dr["thread"] as Line2D).visible = false
				(dr["mark"] as Node2D).visible = false
				_play("dropper_die", 1.1)
				_boom(Vector2(float(dr["x"]), float(dr["y"])))
	for sp in _spitters:
		if bool(sp["alive"]):
			var spdx: float = (float(sp["x"]) - _px) * _face
			if spdx > -60.0 and spdx < 350.0 and absf(GROUND_Y - 110.0 - (_feet - 90.0)) < 240.0:
				# v0.14.1: armoured from the front — shots spark off.
				# Vulnerable from behind (climb the tree, drop behind it)
				# or from above on the branch.
				var frontal := (_px - float(sp["x"])) * float(sp["dir"]) > 0.0 and _feet > GROUND_Y - 220.0
				if frontal:
					_play("clank", 1.6)
					_spark(Vector2(float(sp["x"]) - float(sp["dir"]) * 44.0, GROUND_Y - 118.0))
				elif int(sp["hp"]) > 1:
					sp["hp"] = int(sp["hp"]) - 1
					sp["state"] = "idle"
					sp["cd"] = 1.4
					(sp["mark"] as Node2D).visible = false
					_play("hit", 0.8)
					_boom(Vector2(float(sp["x"]), GROUND_Y - 110.0))
				else:
					sp["alive"] = false
					(sp["spr"] as Node2D).visible = false
					(sp["mark"] as Node2D).visible = false
					_play("spitter_die")
					_boom(Vector2(float(sp["x"]), GROUND_Y - 110.0))

	for e in _eagles:
		if bool(e["alive"]):
			var edx: float = (float(e["x"]) - _px) * _face
			if edx > -50.0 and edx < 360.0 and absf(float(e["y"]) - (_feet - 90.0)) < 240.0:
				e["alive"] = false
				(e["spr"] as Node2D).visible = false
				(e["mark"] as Node2D).visible = false
				_play("bat_die", 0.7)
				_boom(Vector2(float(e["x"]), float(e["y"])))
	_boss_strike()

func _boom(pos: Vector2) -> void:
	_fx.position = pos
	_fx.visible = true
	_fx.play("boom")

# ---------------------------------------------------------------- gate (riddle + fate)

func _open_gate() -> void:
	_in_gate = true
	_frozen = true
	_hero.play("idle")
	if not _fate_done.has(_level_idx):
		_show_fate()
	else:
		_show_riddle()

func _show_fate() -> void:
	_gate_mode = "fate"
	_gate_layer.visible = true
	var f: Dictionary = Data.FATE[_level_idx]
	_gate_title.text = _tr("fate_title")
	_gate_question.text = String(f["q_en" if Save.lang == "en" else "q_ar"])
	_gate_btns[0].text = String(f["a_en" if Save.lang == "en" else "a_ar"])
	_gate_btns[1].text = String(f["b_en" if Save.lang == "en" else "b_ar"])
	_gate_btns[0].visible = true
	_gate_btns[1].visible = true
	_gate_btns[2].visible = false

func _show_riddle() -> void:
	_gate_mode = "riddle"
	_gate_layer.visible = true
	var r: Dictionary = Data.RIDDLES[_level_idx]
	_gate_title.text = _tr("riddle_title")
	_gate_question.text = String(r["q_en" if Save.lang == "en" else "q_ar"])
	var opts: Array = r["opts_en" if Save.lang == "en" else "opts_ar"]
	for i in 3:
		_gate_btns[i].text = String(opts[i])
		_gate_btns[i].visible = true

func _on_gate_choice(i: int) -> void:
	if _gate_mode == "ending":
		_gate_layer.visible = false
		_in_gate = false
		_frozen = false
		Ads.set_context("map")
		emit_signal("exit_to_menu")
		return
	if _gate_mode == "fate":
		# fate answer: A (index 0) leans to the light
		_fate_done[_level_idx] = true
		Save.fate_answers[str(_level_idx)] = i
		Save.fate_seen += 1
		if i == 0:
			Save.fate_light += 1
		Save.save_game()
		_show_riddle()
		return
	if _gate_mode == "reveal":
		_gate_pass()
		return
	var r: Dictionary = Data.RIDDLES[_level_idx]
	if i == int(r["correct"]):
		_play("sting")
		_gate_pass()
	else:
		# v0.7.7 (Muhammad's call): a wrong answer NEVER restarts the level —
		# reveal the correct answer, then let him continue to the next level.
		_play("pop", 0.7)
		_show_reveal()

## شاشة كشف الإجابة بعد خطأ باللغز: تعرض الجواب الصحيح وزر متابعة يعبر للمرحلة التالية.
func _show_reveal() -> void:
	_gate_mode = "reveal"
	var r: Dictionary = Data.RIDDLES[_level_idx]
	var opts: Array = r["opts_en" if Save.lang == "en" else "opts_ar"]
	_gate_title.text = _tr("riddle_title")
	_gate_question.text = String(r["q_en" if Save.lang == "en" else "q_ar"]) + "\n\n" + _tr("gate_correct_is") + " " + String(opts[int(r["correct"])])
	_gate_btns[0].text = _tr("gate_continue")
	_gate_btns[0].visible = true
	_gate_btns[1].visible = false
	_gate_btns[2].visible = false

## عبور البوابة: فتح المرحلة التالية والانتقال لها (يُستخدم للجواب الصحيح ولمتابعة الكشف).
func _gate_pass() -> void:
	_gate_layer.visible = false
	_in_gate = false
	_frozen = false
	# v0.20.0: the summit gate (fate + riddle) stands before the boss
	# arena — passing it opens the arena, it does not end the level
	if _boss_gate:
		_boss_gate = false
		Save.boss_gate_done = true
		Save.save_game()
		_boss_hint("boss_intro")
		return
	# v0.9.0: the gate riddles of levels 12 and 16 are dog-cage pieces 1 and 3
	if _level_idx == 11 or _level_idx == 15:
		if not Save.dog_pieces.has(str(_level_idx)):
			Save.dog_pieces[str(_level_idx)] = true
			Save.save_game()
	Save.unlocked = maxi(Save.unlocked, _level_idx + 1)
	Save.save_game()
	# Interstitial only at this level-complete transition (gated in Ads).
	Ads.set_gameplay_active(false)
	Ads.context = "menu"
	Ads.try_interstitial("level_complete")
	if bool(_cfg.get("final", false)):
		_show_ending()
		return
	Ads.set_context("gameplay")
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.7)
	if _level_idx + 1 < Data.LEVELS.size():
		tw.tween_callback(func() -> void: _load_level(_level_idx + 1))
	else:
		# v0.19.0: last built level (31 prototype) — back to the map,
		# nodes 32-40 stay locked/coming-soon
		Save.clear_resume()
		_chapter_done = true
		tw.tween_callback(func() -> void: emit_signal("exit_to_menu"))
	tw.tween_property(_fade, "color:a", 0.0, 0.7)


func _update_player(delta: float, dir: int) -> void:
	# v0.20.0: web spit roots the hero briefly (shooting still allowed)
	if _root_t > 0.0:
		dir = 0
		_jump_buf = 0.0
	if dir != 0:
		_face = float(dir)
	elif _grab >= 0 and _grab < _boxes.size():
		# v0.9.0: while grab-latched and standing still, the boy faces the box
		_face = 1.0 if float(_boxes[_grab]["x"]) > _px else -1.0
	if _ckpts.is_empty():
		if _px >= _ckpt_x and _ckpt_enabled() and not _ckpt_on:
			_ckpt_on = true
			_persist_resume()
	else:
		_update_checkpoints()
	# boat
	var boat_dx := 0.0
	if not _boat.is_empty():
		var target_vx := 0.0
		if _support == "boat":
			if bool(_cfg.get("tilt_boat", false)) and absf(_tilt()) > 0.08:
				target_vx = _tilt() * 230.0
			elif dir != 0:
				target_vx = float(dir) * 150.0
			# v0.23.0 underground-river currents push/brake the boat;
			# rowing against the current brakes, with it speeds you up.
			target_vx += _current_force()
		_boat_vx = move_toward(_boat_vx, target_vx, delta * 300.0)
		var old_bx := float(_boat["x"])
		var new_bx := clampf(old_bx + _boat_vx * delta, float(_water[0]) + 132.0, float(_water[1]) - 132.0)
		boat_dx = new_bx - old_bx
		_boat["x"] = new_bx
		(_boat["node"] as Node2D).position = Vector2(new_bx, _boat_deck)
		if _support == "boat" and _on_floor and not _aboard and not _drowning:
			# v0.12.0: stepping/falling onto the deck boards the boat — the
			# hero sits on the bench and takes the oar
			_aboard = true
			_set_aboard_visuals(true)
		if _aboard:
			_px = new_bx
			_feet = _boat_deck
			if absf(_boat_vx) > 18.0:
				_boat_face = 1.0 if _boat_vx > 0.0 else -1.0
			_face = _boat_face
			var rowing := absf(_boat_vx) > 18.0 and not _attacking
			if _row_spr != null:
				_row_spr.speed_scale = clampf(absf(_boat_vx) / 130.0, 0.0, 1.25) if rowing else 0.0
				if _oar_spr != null:
					_oar_spr.frame = _row_spr.frame
					_oar_spr.speed_scale = _row_spr.speed_scale
			_wake_t -= delta
			if rowing and _wake_t <= 0.0:
				_wake_t = 0.22
				_spawn_ripple(new_bx - _boat_face * 121.0, WATER_Y + 16.0, 1.0)
				_spawn_ripple(new_bx + _boat_face * 136.0, WATER_Y + 14.0, 0.7)
			# v0.14.1: ONE real water stroke per rowing cycle, triggered on
			# the frame the blade dips in (frame 2 of 8), rotating three
			# different recorded strokes so it never loops like a drum.
			# No hull creak while rowing — it added to the drum effect.
			if rowing and _row_spr != null:
				var fr := _row_spr.frame
				if fr == 2 and _oar_frame_prev != 2:
					_oar_variant = (_oar_variant + 1) % 3
					var oname: String = ["oar", "oar2", "oar3"][_oar_variant]
					var op: AudioStreamPlayer = _sfx.get(oname)
					if op:
						op.volume_db = lerpf(-19.0, -13.0, clampf(absf(_boat_vx) / 150.0, 0.0, 1.0))
					_play(oname)
				_oar_frame_prev = fr
			else:
				_oar_frame_prev = -1
		elif _support == "boat":
			_px += boat_dx
			if absf(_boat_vx) > 20.0:
				_boat_creak_t -= delta
				if _boat_creak_t <= 0.0:
					_boat_creak_t = 1.15
					_sfx_boat_creak.play()
	# v0.12.0: walk-aboard — at a bank with the boat docked there, pressing
	# toward the water steps straight into the boat and sits at the oar
	if not _aboard and not _boat.is_empty() and _on_floor and _support == "ground" and dir != 0:
		var bx2 := float(_boat["x"])
		if dir > 0 and _px > float(_water[0]) - 78.0 and _px < float(_water[0]) + 14.0 and bx2 <= float(_water[0]) + 158.0:
			_aboard = true
			_support = "boat"
			_px = bx2
			_feet = _boat_deck
			_set_aboard_visuals(true)
		elif dir < 0 and _px < float(_water[1]) + 78.0 and _px > float(_water[1]) - 14.0 and bx2 >= float(_water[1]) - 158.0:
			_aboard = true
			_support = "boat"
			_px = bx2
			_feet = _boat_deck
			_set_aboard_visuals(true)
	# horizontal + pushing + gate block
	# v0.7: velocity ramps up/down instead of snapping — walking feels weighted
	_vx = move_toward(_vx, float(dir) * SPEED, (3400.0 if dir == 0 else 2600.0) * delta)
	var dx: float = _vx * delta
	# v0.18.0: mountain wind gusts shove the hero (full force airborne,
	# weaker with feet planted) — telegraphed by the streaks
	if _mtn and not _aboard:
		var wp := _wind_push()
		if wp != 0.0:
			dx += wp * (0.8 if not _on_floor else 0.35) * delta
	if _support == "boat" and dir != 0 and not _boat.is_empty():
		var at_bank := (dir > 0 and float(_boat["x"]) >= float(_water[1]) - 133.0) or (dir < 0 and float(_boat["x"]) <= float(_water[0]) + 133.0)
		if not at_bank:
			dx = 0.0
		elif _aboard:
			# v0.12.0: rowed to a bank and pressing toward it — step ashore
			_aboard = false
			_set_aboard_visuals(false)
			_px = (float(_water[1]) + 46.0) if dir > 0 else (float(_water[0]) - 46.0)
			_feet = GROUND_Y
			_support = "ground"
			_support_idx = -1
			_on_floor = true
			_vy = 0.0
			dx = 0.0
	if dir != 0 and _on_floor:
		for i in _boxes.size():
			if i == _grab:
				continue  # the grabbed box moves by the coupled rule below
			var b: Dictionary = _boxes[i]
			if float(b["respawn_t"]) > 0.0:
				continue
			var bx := float(b["x"])
			var by := float(b["y"])
			if _feet > by - BOX + 26.0 and _feet <= by + 4.0:
				var front := _px + float(dir) * 38.0
				var edge := bx - float(dir) * (BOX / 2.0)
				if (dir > 0 and front + dx >= edge and front <= edge + 20.0) or (dir < 0 and front + dx <= edge and front >= edge - 20.0):
					b["x"] = clampf(bx + dx * 0.85, 60.0, _world_w - 60.0)
					dx *= 0.85
					_pushing = true
	var new_px := _ch4x_block(_px, clampf(_px + dx, 90.0, _world_w - 60.0))
	if not _boss.is_empty() and bool(_boss.get("active", false)) and _boss_cut == 0:
		new_px = clampf(new_px, BOSS_ARENA_L, BOSS_ARENA_R)
	if not _gate_rt.is_empty() and not bool(_gate_rt["open"]):
		var gx := float(_gate_rt["x"])
		if _feet > GROUND_Y - 236.0:
			if _px <= gx and new_px > gx - 31.0:
				new_px = gx - 31.0
			elif _px >= gx and new_px < gx + 31.0:
				new_px = gx + 31.0
	# v0.9.0: grab-and-drag — while latched, the box shares the player's
	# horizontal movement exactly (pushing or pulling), clamped to the world
	if _grab >= 0 and _grab < _boxes.size():
		var gb: Dictionary = _boxes[_grab]
		var gbx := float(gb["x"])
		var nbx := clampf(gbx + (new_px - _px), BOX / 2.0 + 2.0, _world_w - BOX / 2.0 - 2.0)
		new_px = _px + (nbx - gbx)
		gb["x"] = nbx
	_px = new_px
	# vertical (v0.6: buffered jump + coyote time + rope/ladder grab)
	if _on_floor:
		_coyote = 0.1
	if _jump_buf > 0.0 and _on_floor:
		var gcol := _column_at(_px, _feet)
		if not gcol.is_empty() and _grab_cd <= 0.0:
			_climb = gcol
			_jump_buf = 0.0
			_release_grab()
			return
	if _jump_buf > 0.0 and (_on_floor or _coyote > 0.0):
		_release_grab()
		if _aboard:
			_aboard = false
			_set_aboard_visuals(false)
		_vy = JUMP_VEL
		_on_floor = false
		_support = ""
		_jump_buf = 0.0
		_coyote = 0.0
		_play("jump")
	if not _on_floor:
		var prev_feet := _feet
		_vy += GRAVITY * delta
		_feet += _vy * delta
		if _vy > 0.0:
			var best := -1.0
			var best_kind := ""
			var best_idx := -1
			for s in _surfaces():
				var top := float(s[0])
				if absf(_px - float(s[1])) <= float(s[2]) and prev_feet <= top + 0.5 and _feet >= top:
					if best < 0.0 or top < best:
						best = top
						best_kind = String(s[3])
						best_idx = int(s[4])
			if best >= 0.0:
				if _vy > 520.0:
					_play("land")
				_feet = best
				_vy = 0.0
				_on_floor = true
				_support = best_kind
				_support_idx = best_idx
	else:
		var supported := false
		for s in _surfaces():
			if absf(_px - float(s[1])) <= float(s[2]) and absf(_feet - float(s[0])) < 2.5:
				supported = true
				_support = String(s[3])
				_support_idx = int(s[4])
				if _support == "boat":
					_feet = _boat_deck
				break
		if not supported and _feet > GROUND_Y and _feet <= GROUND_Y + BOX + 2.5 \
				and not _in_pit(_px) and not _in_span(_px, _water) and not _in_fpit(_px):
			# v0.9.0: step up out of a floored pit (its floor is one box deep)
			_feet = GROUND_Y
			_support = "ground"
			_support_idx = -1
			supported = true
		if not supported:
			_on_floor = false
			_support = ""
			_vy = 0.0
	# balance on the log
	if _support == "log" and _on_floor:
		var corr := _tilt()
		if absf(corr) < 0.05:
			corr = float(dir) * 0.7
		_balance += delta * (sin(_time * 1.25) * 0.5 + sin(_time * 2.9 + 1.7) * 0.22)
		_balance -= corr * delta * 1.7
		_hero.rotation = _balance * 0.16
		if absf(_balance) >= 1.0:
			_on_floor = false
			_support = ""
			_vy = 40.0
			_slip_t = 0.6
			_balance = 0.0
			_hero.rotation = 0.0
	elif _support != "log":
		_balance = move_toward(_balance, 0.0, delta * 2.0)
		_hero.rotation = _balance * 0.16
	# hazards
	if _in_span(_px, _water) and _support != "boat" and _support != "box" and _feet > WATER_Y + 34.0 and not _aboard and not _in_cave:
		_start_drown()
	elif _feet > 1300.0 and not _in_cave:
		_die()
	elif _on_floor and _support == "ground":
		for sp in _spikes:
			if _px > float(sp[0]) + 6.0 and _px < float(sp[0]) + float(sp[1]) - 6.0:
				_die()
				break
	# attack / interact (v0.7: no weapon until the level-4 trial — the button
	# only interacts with shrines and levers, instantly and without the shot anim)
	# v0.9.0: while grab-latched to a box, the attack input never swings/shoots
	# v0.12.1: shooting from the seated position in the boat is allowed —
	# aim follows the boat's facing, same range/cooldown as on foot
	if _attack_q and _attack_cd <= 0.0 and not _attacking and _grab < 0:
		if not Save.has_weapon:
			_attack_cd = 0.3
			_strike()
		else:
			_attacking = true
			_attack_t = 0.0
			_struck = false
			_attack_cd = 0.45
			_hero.play("attack")
	if _attacking:
		_attack_t += delta
		if not _struck and _attack_t >= 0.1:
			_struck = true
			_strike()
		if _attack_t >= 0.3:
			_attacking = false
	# animation + steps
	if _aboard:
		pass
	elif _attacking:
		pass
	elif not _on_floor:
		var want := "jump" if _vy < 0.0 else "fall"
		if _hero.animation != want:
			_hero.play(want)
		_hero.speed_scale = 1.0
	elif absf(_vx) > 25.0:
		if _hero.animation != "run":
			_hero.play("run")
		_hero.speed_scale = clampf(absf(_vx) / SPEED, 0.35, 1.1)
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = clampf(0.27 * SPEED / maxf(absf(_vx), 80.0), 0.18, 0.42)
			_step_alt = not _step_alt
			_play("step1" if _step_alt else "step2")
		_hero.offset.y = -27.0 + sin(_time * 11.0) * 1.3
	else:
		if _hero.animation != "idle":
			_hero.play("idle")
		_hero.speed_scale = 1.0
		_hero.offset.y = -27.0
	_hero.flip_h = _face < 0.0
	_hero.position = Vector2(_px, _feet)

func _column_at(x: float, feet: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 1.0e9
	for c in _columns:
		var cx := float(c["x"])
		if absf(x - cx) < 42.0 and feet > float(c["top"]) + 26.0 and feet <= float(c["bottom"]) + 2.0:
			var d := absf(x - cx)
			if d < best_d:
				best_d = d
				best = c
	return best

func _has_surface_at(x: float, top: float) -> bool:
	if absf(top - GROUND_Y) < 3.0 and not _in_pit(x) and not _in_span(x, _water):
		return true
	for p in _platforms_rt:
		if absf(float(p["top"]) - top) < 4.0 and x > float(p["x"]) - 6.0 and x < float(p["x"]) + float(p["w"]) + 6.0:
			return true
	return false

func _update_climb(delta: float, dir: int) -> void:
	var col := _climb
	var cx := float(col["x"])
	_px = move_toward(_px, cx, 900.0 * delta)
	var cdir := 0
	if dir > 0:
		cdir = -1
	elif dir < 0:
		cdir = 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		cdir = -1
	elif Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		cdir = 1
	if _jump_buf > 0.0:
		_jump_buf = 0.0
		_climb = {}
		_grab_cd = 0.35
		_vy = JUMP_VEL * 0.88
		_on_floor = false
		_support = ""
		_hero.speed_scale = 1.0
		_play("jump")
		return
	_feet += float(cdir) * 330.0 * delta  # v0.14.7: faster climb (Muhammad: player could not get up in time)
	var top := float(col["top"])
	var bottom := float(col["bottom"])
	if _feet <= top + 2.0 and cdir < 0:
		if _has_surface_at(cx, top):
			_feet = top
			_climb = {}
			_on_floor = true
			_support = ""
			_hero.speed_scale = 1.0
		else:
			_feet = top + 30.0
	elif _feet >= bottom and cdir > 0:
		_feet = bottom
		if bottom >= GROUND_Y - 1.0 and not _in_pit(cx) and not _in_span(cx, _water):
			_climb = {}
			_on_floor = true
			_support = "ground"
			_hero.speed_scale = 1.0
	_feet = clampf(_feet, top + 2.0, bottom)
	if cdir != 0:
		if _hero.animation != "run":
			_hero.play("run")
		_hero.speed_scale = 0.75
		_climb_step_t -= delta
		if _climb_step_t <= 0.0:
			_climb_step_t = 0.3
			_play("climb")
	else:
		if _hero.animation != "idle":
			_hero.play("idle")
		_hero.speed_scale = 1.0
	_hero.flip_h = _face < 0.0
	_hero.position = Vector2(_px, _feet)


# ---------------------------------------------------------------- boss (v0.20.0)

func _boss_params() -> Dictionary:
	match Save.difficulty:
		"very_easy":
			return { "hp": 4, "stuck": 4.4, "tele": 1.3, "stalk": 92.0, "atk_cd": 3.6, "strands": 2, "bait_cd": 5.5 }
		"hard":
			return { "hp": 6, "stuck": 3.2, "tele": 1.0, "stalk": 128.0, "atk_cd": 2.6, "strands": 3, "bait_cd": 6.5 }
		"very_hard":
			return { "hp": 7, "stuck": 2.8, "tele": 0.85, "stalk": 148.0, "atk_cd": 2.2, "strands": 4, "bait_cd": 7.0 }
		_:
			return { "hp": 5, "stuck": 3.8, "tele": 1.12, "stalk": 110.0, "atk_cd": 3.0, "strands": 3, "bait_cd": 6.0 }

func _boss_hint(key: String) -> void:
	_hud.set("hint_text", _tr(key))
	_hud.set("hint_t", 4.5)

func _boss_text(key: String) -> void:
	_end_label.add_theme_font_size_override("font_size", 54)
	_end_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_label.set_anchors_preset(Control.PRESET_CENTER)
	_end_label.offset_left = -860.0
	_end_label.offset_right = 860.0
	_end_label.offset_top = -330.0
	_end_label.offset_bottom = -210.0
	_end_label.text = _tr(key)
	_end_label.modulate.a = 1.0

## Summit-nest arena: two rock pillars (lunge targets), web arch with
## Luli's cocoon, egg sacs, sealing web walls, fate/riddle gate arch and
## the pre-arena checkpoint flag. The giant spider itself is drawn
## procedurally in the game's black textured style with colored accents.
func _build_boss_arena() -> void:
	# checkpoint flag before the gate
	var flag := Node2D.new()
	flag.position = Vector2(BOSS_CKPT_X, GROUND_Y)
	_world.add_child(flag)
	_rect(flag, -4, -210, 8, 210, Color(0.16, 0.11, 0.06))
	_poly(flag, PackedVector2Array([Vector2(4, -210), Vector2(96, -182), Vector2(4, -152)]), Color(0.85, 0.62, 0.18))
	var fglow := Sprite2D.new()
	fglow.texture = _radial_tex(Color(1.0, 0.8, 0.4, 0.5), Color(1.0, 0.8, 0.4, 0.0))
	fglow.position = Vector2(30, -180)
	fglow.scale = Vector2(1.1, 1.1)
	flag.add_child(fglow)
	# fate/riddle gate arch at the arena mouth
	var arch := Node2D.new()
	arch.position = Vector2(BOSS_GATE_X, GROUND_Y)
	_world.add_child(arch)
	for side in [-1.0, 1.0]:
		_poly(arch, PackedVector2Array([
			Vector2(side * 86 - 26, 0), Vector2(side * 86 - 18, -330),
			Vector2(side * 86 + 18, -330), Vector2(side * 86 + 26, 0)]), Color(0.13, 0.14, 0.2))
		_rect(arch, side * 86 - 18, -330, 36, 9, Color(0.85, 0.9, 0.98))
	_poly(arch, PackedVector2Array([
		Vector2(-128, -330), Vector2(128, -330), Vector2(104, -392), Vector2(-104, -392)]), Color(0.11, 0.12, 0.18))
	_rect(arch, -104, -392, 208, 8, Color(0.85, 0.9, 0.98))
	for i in 5:
		_poly(arch, _circle(7.0, -72.0 + float(i) * 36.0, -358), Color(0.55, 0.9, 1.0, 0.9))
	# rock pillars the dog lures the lunge into
	for px in BOSS_PILLARS:
		var pil := Node2D.new()
		pil.position = Vector2(px, GROUND_Y)
		_world.add_child(pil)
		_poly(pil, PackedVector2Array([
			Vector2(-118, 0), Vector2(-72, -300), Vector2(-44, -560), Vector2(-12, -690),
			Vector2(30, -640), Vector2(58, -420), Vector2(96, -180), Vector2(122, 0)]),
			Color(0.1, 0.11, 0.16))
		_poly(pil, PackedVector2Array([
			Vector2(-44, -560), Vector2(-12, -690), Vector2(30, -640), Vector2(18, -540), Vector2(-24, -520)]),
			Color(0.82, 0.87, 0.97))
		for i in 7:
			var sy := -90.0 - float(i) * 74.0
			_rect(pil, -58.0 + _hash01(int(px) + i * 17) * 70.0, sy, 44.0, 6.0, Color(0.2, 0.22, 0.3))
		_poly(pil, PackedVector2Array([
			Vector2(-30, -430), Vector2(-22, -430), Vector2(-38, -250), Vector2(-46, -250)]), Color(0.04, 0.04, 0.07))
	# web arch strands between pillars and over the nest
	var web := Node2D.new()
	_world.add_child(web)
	for i in 9:
		var t := float(i) / 8.0
		var ax := lerpf(BOSS_PILLARS[0], BOSS_PILLARS[1], t)
		var ay := 300.0 + sin(t * PI) * -120.0
		var ln := Line2D.new()
		ln.width = 2.5
		ln.default_color = Color(0.78, 0.82, 0.92, 0.55)
		ln.points = PackedVector2Array([Vector2(BOSS_PILLARS[0], 330), Vector2(ax, ay + 60.0), Vector2(BOSS_PILLARS[1], 330)])
		web.add_child(ln)
	for i in 7:
		var ln2 := Line2D.new()
		ln2.width = 2.0
		ln2.default_color = Color(0.78, 0.82, 0.92, 0.4)
		var sx := 3980.0 + float(i) * 150.0
		ln2.points = PackedVector2Array([Vector2(sx, 250.0 + _hash01(i * 31) * 90.0), Vector2(sx + 90.0, GROUND_Y - 30.0)])
		web.add_child(ln2)
	# egg sacs at the nest foot
	for ex in [4680.0, 4780.0, 5240.0]:
		var egg := Node2D.new()
		egg.position = Vector2(ex, GROUND_Y)
		_world.add_child(egg)
		_poly(egg, _circle(44.0, 0, -52, 1.25), Color(0.55, 0.58, 0.68, 0.95))
		_poly(egg, _circle(30.0, -6, -68, 1.2), Color(0.66, 0.69, 0.78, 0.95))
		_poly(egg, _circle(9.0, 8, -86), Color(0.8, 0.83, 0.9))
	# sealing web walls (shown when the fight starts)
	var walls: Array = []
	for wx in [BOSS_ARENA_L - 30.0, BOSS_ARENA_R + 30.0]:
		var wall := Node2D.new()
		wall.position = Vector2(wx, GROUND_Y)
		_dyn.add_child(wall)
		for i in 6:
			var ln3 := Line2D.new()
			ln3.width = 3.0
			ln3.default_color = Color(0.82, 0.86, 0.95, 0.8)
			ln3.points = PackedVector2Array([Vector2(-46, -float(i) * 96.0), Vector2(0, -float(i) * 96.0 - 48.0), Vector2(46, -float(i) * 96.0)])
			wall.add_child(ln3)
		for i in 3:
			var ln4 := Line2D.new()
			ln4.width = 2.5
			ln4.default_color = Color(0.82, 0.86, 0.95, 0.7)
			ln4.points = PackedVector2Array([Vector2(-40.0 + float(i) * 40.0, 0), Vector2(-24.0 + float(i) * 24.0, -560)])
			wall.add_child(ln4)
		wall.visible = false
		walls.append(wall)
	# Luli's cocoon hanging in the nest — she is visible inside the silk
	_cocoon = Node2D.new()
	_cocoon.position = Vector2(5140, 470)
	var cline := Line2D.new()
	cline.width = 3.0
	cline.default_color = Color(0.78, 0.82, 0.92, 0.9)
	cline.points = PackedVector2Array([Vector2(-90, -300), Vector2(0, -60), Vector2(90, -300), Vector2(0, -60), Vector2(0, -330)])
	_cocoon.add_child(cline)
	var chalo := Sprite2D.new()
	chalo.texture = _radial_tex(Color(1.0, 0.8, 0.45, 0.55), Color(1.0, 0.8, 0.45, 0.0))
	chalo.scale = Vector2(1.6, 1.9)
	chalo.position = Vector2(0, 30)
	_cocoon.add_child(chalo)
	var cspr := AnimatedSprite2D.new()
	cspr.name = "spr"
	cspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var csf := SpriteFrames.new()
	csf.remove_animation("default")
	_add_anim(csf, "idle", "res://assets/luli/idle", "idle%d", 4, 5.0, true)
	_add_anim(csf, "reach", "res://assets/luli/reach", "reach%d", 6, 8.0, true)
	cspr.sprite_frames = csf
	cspr.scale = Vector2(1.9, 1.9)
	cspr.position = Vector2(0, 6)
	_cocoon.add_child(cspr)
	cspr.play("reach")
	_poly(_cocoon, _circle(58.0, 0, 26, 1.45), Color(0.72, 0.75, 0.84, 0.55))
	_poly(_cocoon, _circle(40.0, 0, 66, 1.3), Color(0.62, 0.65, 0.74, 0.6))
	for i in 5:
		_rect(_cocoon, -52.0, -18.0 + float(i) * 34.0, 104.0, 7.0, Color(0.82, 0.85, 0.92, 0.65))
	_dyn.add_child(_cocoon)
	# freed Luli figure (same build as the rescue finales)
	_luli_fig = Node2D.new()
	_luli_fig.position = Vector2(5140, GROUND_Y)
	var lspr := AnimatedSprite2D.new()
	lspr.name = "spr"
	lspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var lsf := SpriteFrames.new()
	lsf.remove_animation("default")
	_add_anim(lsf, "idle", "res://assets/luli/idle", "idle%d", 4, 5.0, true)
	_add_anim(lsf, "walk", "res://assets/luli/walk", "walk%d", 8, 9.0, true)
	_add_anim(lsf, "reach", "res://assets/luli/reach", "reach%d", 6, 8.0, true)
	_add_anim(lsf, "carried", "res://assets/luli/carried", "carried%d", 4, 9.0, true)
	_add_anim(lsf, "happy", "res://assets/luli/happy", "happy%d", 4, 7.0, true)
	lspr.sprite_frames = lsf
	lspr.scale = Vector2(2.6, 2.6)
	lspr.position = Vector2(0, -62)
	_luli_fig.add_child(lspr)
	_luli_fig.visible = false
	_dyn.add_child(_luli_fig)
	_giant = null
	# web-root wrap shown on the hero while rooted by web spit
	_root_node = Node2D.new()
	_poly(_root_node, _circle(46.0, 0, -34, 1.15), Color(0.78, 0.81, 0.9, 0.75))
	for i in 4:
		_rect(_root_node, -44.0, -72.0 + float(i) * 26.0, 88.0, 6.0, Color(0.88, 0.9, 0.96, 0.85))
	_root_node.visible = false
	_dyn.add_child(_root_node)
	_build_boss_spider(walls)

## The giant spider (v0.21.0, Muhammad: «اخذي عنكبوت من مصادر ولا
## ترسميه»): SOURCED animated model — Quaternius "Spider" (CC0, Easy
## Animated Enemies) rendered side-on from its real walk/idle/attack/
## jump/death clips into assets/boss_spider/, graded to Luli's black-
## shadow palette with crimson eyes. NOT hand-drawn. Silk wings, weak
## sac glow, telegraph mark/shadow and slam leg remain game overlays.
func _build_boss_spider(walls: Array) -> void:
	var p := _boss_params()
	var root := Node2D.new()
	root.position = Vector2(4520, 600)
	_dyn.add_child(root)
	# silk wings (hidden until the flight)
	var wings: Array = []
	for side in [-1.0, 1.0]:
		var wing := Node2D.new()
		wing.position = Vector2(-70, -70)
		_poly(wing, PackedVector2Array([
			Vector2(0, 0), Vector2(-300, -190 * side), Vector2(-420, -60 * side),
			Vector2(-330, 30 * side), Vector2(-150, 40 * side)]), Color(0.82, 0.86, 0.95, 0.3))
		for i in 4:
			var vein := Line2D.new()
			vein.width = 2.5
			vein.default_color = Color(0.9, 0.93, 1.0, 0.65)
			vein.points = PackedVector2Array([Vector2(0, 0), Vector2(-300.0 + float(i) * 30.0, (-170.0 + float(i) * 52.0) * side)])
			wing.add_child(vein)
		wing.visible = false
		root.add_child(wing)
		wings.append(wing)
	# sourced spider sprite — real leg animation from the model clips:
	# walk (stalk), idle (dormant/stuck struggle), attack (telegraphs,
	# slam, capture, enrage), jump (the lunge leap), death (collapse)
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "idle", "res://assets/boss_spider", "idle%d", 12, 7.0, true)
	_add_anim(sf, "walk", "res://assets/boss_spider", "walk%d", 12, 13.0, true)
	_add_anim(sf, "attack", "res://assets/boss_spider", "attack%d", 10, 11.0, true)
	_add_anim(sf, "jump", "res://assets/boss_spider", "jump%d", 10, 12.0, false)
	_add_anim(sf, "death", "res://assets/boss_spider", "death%d", 12, 7.0, false)
	spr.sprite_frames = sf
	# frame is 720x706 with feet at y~686: scale 1.22 -> ~650px body,
	# offset so feet touch the ground when the boss root y is 792
	spr.scale = Vector2(1.22, 1.22)
	spr.position = Vector2(0, -220)
	root.add_child(spr)
	spr.play("idle")
	# weak sac under the abdomen — only exposed while stuck
	var weak := Node2D.new()
	weak.position = Vector2(-28, 84)
	root.add_child(weak)
	var whalo := Sprite2D.new()
	whalo.texture = _radial_tex(Color(1.0, 0.72, 0.25, 0.75), Color(1.0, 0.72, 0.25, 0.0))
	whalo.scale = Vector2(1.15, 1.15)
	weak.add_child(whalo)
	_poly(weak, _circle(42.0, 0, 0, 0.82), Color(0.98, 0.62, 0.16))
	_poly(weak, _circle(28.0, -6, -8, 0.8), Color(1.0, 0.8, 0.32))
	_poly(weak, _circle(13.0, -10, -14), Color(1.0, 0.95, 0.72))
	weak.visible = false
	var mark := _make_mark(root)
	mark.position = Vector2(150, -130)
	mark.scale = Vector2(2.6, 2.6)
	# slam telegraph shadow + striking leg (world space)
	var shadow := Polygon2D.new()
	shadow.polygon = _circle(96.0, 0, 0, 0.22)
	shadow.color = Color(0.85, 0.16, 0.14, 0.0)
	shadow.position = Vector2(4520, GROUND_Y - 4)
	_dyn.add_child(shadow)
	var slam_leg := Line2D.new()
	slam_leg.width = 17.0
	slam_leg.default_color = Color(0.05, 0.05, 0.09)
	slam_leg.joint_mode = Line2D.LINE_JOINT_ROUND
	slam_leg.visible = false
	_dyn.add_child(slam_leg)
	_boss = {
		"active": false, "state": "dormant", "t": 0.0, "phase": 1,
		"hp": int(p["hp"]), "hp_max": int(p["hp"]),
		"x": 4520.0, "y": 600.0, "face": -1.0, "vx": 0.0,
		"node": root, "spr": spr, "abd": spr, "legs": [], "weak": weak, "eyes": [],
		"wings": wings, "mark": mark, "walls": walls,
		"shadow": shadow, "slam_leg": slam_leg, "slam_x": 0.0,
		"atk_cd": 2.2, "bait_cd": 3.2, "bait_pillar": 0.0, "bait_x": 0.0,
		"spit_left": 0, "spit_t": 0.0, "drop_cd": 5.0,
		"curl": 0.0, "tilt": 0.0, "walk_ph": 0.0, "flash_t": 0.0,
		"armor_hint": false, "weak_hint": false, "slam_hint": false,
		"dog_web_hp": 0, "dog_web": null, "bark_t": 0.0, "spark_t": 0.0,
		"scuttle_t": 0.0, "anim": "",
	}
	_boss_visual(0.0)

## v0.21.0: sourced-spider animation driver — picks the model's real
## clip per boss state, scuttle sound while its legs move, weak-point
## pulse, hit flash, silk-wing flap in the flight.
func _boss_visual(delta: float) -> void:
	if _boss.is_empty():
		return
	var b := _boss
	var node := b["node"] as Node2D
	node.position = Vector2(float(b["x"]), float(b["y"]))
	node.scale.x = float(b["face"])
	node.rotation = float(b["tilt"]) * float(b["face"])
	var spr := b["spr"] as AnimatedSprite2D
	var state := String(b["state"])
	var moving := absf(float(b["vx"])) > 8.0
	var want := "idle"
	var spd := 1.0
	if _boss_cut >= 4:
		want = "walk"
		spd = 1.5
	elif _boss_cut >= 1 or state == "defeated":
		want = "death"
		spd = 0.55
	elif state == "lunge":
		want = "jump"
		spd = 1.35
	elif state in ["bait_telegraph", "slam_telegraph", "slam", "spit_telegraph", "capture_cast", "enrage_roar", "recoil"]:
		want = "attack"
		spd = 0.85 if state == "enrage_roar" else 0.6
	elif state == "stuck":
		want = "idle"
		spd = 2.6
	elif moving:
		want = "walk"
		spd = clampf(absf(float(b["vx"])) / 110.0, 0.7, 1.8)
	if String(b.get("anim", "")) != want:
		b["anim"] = want
		spr.play(want)
	spr.speed_scale = spd
	# stuck struggle: the whole body shudders against the pillar
	if state == "stuck":
		spr.position = Vector2(sin(_time * 31.0) * 5.0, -220.0 + sin(_time * 27.0) * 4.0)
	else:
		spr.position = Vector2(0, -220)
	# real scuttling-leg sound while it stalks/lunges (not in cutscene)
	if bool(b.get("active", false)) and _boss_cut == 0 and (moving or state == "lunge"):
		b["scuttle_t"] = float(b.get("scuttle_t", 0.0)) - delta
		if float(b["scuttle_t"]) <= 0.0:
			b["scuttle_t"] = 1.25 if state == "lunge" else 1.7
			_play("boss_scuttle", 1.15 if state == "lunge" else 0.95)
	var weak := b["weak"] as Node2D
	if weak.visible:
		var pulse := 1.0 + sin(_time * 9.0) * 0.14
		weak.scale = Vector2(pulse, pulse)
	var flash := float(b["flash_t"])
	node.modulate = Color(1.9, 1.5, 1.5) if flash > 0.0 else Color(1, 1, 1)
	if _boss_cut >= 4:
		var flap := sin(_time * 7.0) * 0.38
		var wings: Array = b["wings"]
		(wings[0] as Node2D).rotation = flap
		(wings[1] as Node2D).rotation = -flap

func _boss_set_state(state: String, t: float) -> void:
	_boss["state"] = state
	_boss["t"] = t
	(_boss["mark"] as Node2D).visible = state in ["bait_telegraph", "slam_telegraph", "spit_telegraph", "capture_cast"]

func _boss_start() -> void:
	var b := _boss
	b["active"] = true
	_boss_set_state("descend", 1.4)
	for w in b["walls"]:
		(w as Node2D).visible = true
	_play("boss_screech", 0.9)
	_play("boss_hiss", 0.85)
	_play_bark()
	_boss_hint("boss_intro")
	_hud.set("boss_name", _tr("boss_name"))
	_hud.set("boss_frac", 1.0)
	# dramatic shift: the dark night theme takes over for the fight
	level_changed.emit(0)

func _boss_dog_free() -> bool:
	return not _dog.is_empty() and String(_dog.get("mode", "")) != "boss_captured"

func _boss_begin_bait() -> void:
	var b := _boss
	# lure it toward the pillar away from the hero, so the lunge path
	# never crosses him and the weak sac faces his gun
	# never flip to the pillar behind the hero: the lunge must always
	# travel away from him, even if it is a short crash
	var pillar := BOSS_PILLARS[1] if _px < float(b["x"]) else BOSS_PILLARS[0]
	b["bait_pillar"] = pillar
	var dir := signf(pillar - float(b["x"]))
	if dir == 0.0:
		dir = 1.0
	b["bait_x"] = pillar - dir * 310.0
	_dog["mode"] = "boss_bait_go"
	_dog["boss_target"] = float(b["bait_x"])
	_boss_set_state("bait_wait", 6.0)
	_boss_hint("hint_boss_bark")

func _boss_crash() -> void:
	var b := _boss
	var p := _boss_params()
	b["vx"] = 0.0
	b["tilt"] = 0.16
	(b["weak"] as Node2D).visible = true
	_boss_set_state("stuck", float(p["stuck"]))
	_play("rumble", 0.7)
	_play("walker_hit", 0.6)
	_play("boss_screech", 0.8)
	_dirt_puff(float(b["x"]) + float(b["face"]) * 170.0)
	_boom(Vector2(float(b["x"]) + float(b["face"]) * 190.0, GROUND_Y - 240.0))
	_boss_hint("hint_boss_weak")
	b["weak_hint"] = true

func _boss_weak_hit() -> void:
	var b := _boss
	b["hp"] = int(b["hp"]) - 1
	b["flash_t"] = 0.22
	b["tilt"] = -0.1
	(b["weak"] as Node2D).visible = false
	_play("hit", 0.7)
	_play("boss_screech", 0.85)
	_boom(Vector2(float(b["x"]) - float(b["face"]) * 28.0, float(b["y"]) + 84.0))
	_hud.set("boss_frac", float(int(b["hp"])) / float(int(b["hp_max"])))
	if int(b["hp"]) <= 0:
		_boss_victory()
		return
	_boss_set_state("recoil", 1.0)

func _boss_capture_dog() -> void:
	var b := _boss
	var p := _boss_params()
	b["phase"] = 2
	b["dog_web_hp"] = int(p["strands"])
	_dog["mode"] = "boss_captured"
	_dog["y"] = GROUND_Y
	var web := Node2D.new()
	web.position = Vector2(float(_dog["x"]), GROUND_Y)
	_dyn.add_child(web)
	_poly(web, _circle(58.0, 0, -40, 1.1), Color(0.76, 0.79, 0.88, 0.42))
	for i in 5:
		_rect(web, -54.0, -92.0 + float(i) * 25.0, 108.0, 6.0, Color(0.88, 0.9, 0.96, 0.75))
	for i in 4:
		var strand := Line2D.new()
		strand.width = 3.5
		strand.default_color = Color(0.85, 0.88, 0.95, 0.9)
		strand.points = PackedVector2Array([
			Vector2(-40.0 + float(i) * 27.0, -92), Vector2(-90.0 + float(i) * 60.0, -230.0 - float(i % 2) * 60.0)])
		web.add_child(strand)
	b["dog_web"] = web
	_play("spitter_splat", 0.8)
	_play_bark()
	_boss_hint("hint_boss_capture")
	b["atk_cd"] = 2.6
	_boss_set_state("stalk", 0.0)

func _boss_free_dog() -> void:
	var b := _boss
	if b.get("dog_web") != null and is_instance_valid(b["dog_web"]):
		(b["dog_web"] as Node2D).queue_free()
	b["dog_web"] = null
	_dog["mode"] = "follow"
	b["phase"] = 3
	b["bait_cd"] = 3.4
	b["atk_cd"] = 2.0
	_play_bark()
	_play("boss_screech", 0.8)
	_play("boss_creep", 0.9)
	_boss_hint("hint_boss_enrage")
	_boss_set_state("enrage_roar", 1.25)

func _boss_spit() -> void:
	var b := _boss
	var sx := float(b["x"]) + float(b["face"]) * 185.0
	var sy := float(b["y"]) + 30.0
	var tx := _px
	var ty := _feet - 70.0
	var flight: float = clampf(absf(tx - sx) / 520.0, 0.55, 1.35)
	var node := Node2D.new()
	_poly(node, _circle(19.0), Color(0.85, 0.88, 0.95, 0.95))
	_poly(node, _circle(10.0, -5, -5), Color(0.96, 0.97, 1.0, 0.95))
	node.position = Vector2(sx, sy)
	_dyn.add_child(node)
	_boss_globs.append({ "x": sx, "y": sy, "vx": (tx - sx) / flight,
		"vy": (ty - sy - 0.5 * 1500.0 * flight * flight) / flight,
		"node": node, "life": 3.0, "kind": "web" })
	_play("spitter_spit", 0.8)
	_play("boss_hiss", 1.05)

func _update_boss_globs(delta: float) -> void:
	for gi in range(_boss_globs.size() - 1, -1, -1):
		var gl: Dictionary = _boss_globs[gi]
		gl["vy"] = float(gl["vy"]) + 1500.0 * delta
		gl["x"] = float(gl["x"]) + float(gl["vx"]) * delta
		gl["y"] = float(gl["y"]) + float(gl["vy"]) * delta
		gl["life"] = float(gl["life"]) - delta
		(gl["node"] as Node2D).position = Vector2(float(gl["x"]), float(gl["y"]))
		var dead := float(gl["life"]) <= 0.0
		if not dead and _alive and not _frozen and _overlap(float(gl["x"]), float(gl["y"]), 26.0, 26.0):
			# web spit roots the hero briefly — it never kills by itself
			_root_t = 1.3
			_play("spitter_splat", 0.9)
			dead = true
		elif not dead and float(gl["y"]) >= GROUND_Y - 8.0:
			_play("spitter_splat", 0.9)
			_dirt_puff(float(gl["x"]))
			dead = true
		if dead:
			(gl["node"] as Node2D).queue_free()
			_boss_globs.remove_at(gi)

func _update_boss(delta: float) -> void:
	if _boss.is_empty() or _boss_cut > 0:
		return
	var b := _boss
	var p := _boss_params()
	b["flash_t"] = maxf(float(b["flash_t"]) - delta, 0.0)
	if not bool(b["active"]):
		# dormant guard beside the cocoon, eyes on the approach
		b["y"] = 600.0 + sin(_time * 1.4) * 10.0
		b["face"] = -1.0 if _px < float(b["x"]) else 1.0
		_boss_visual(delta)
		if _alive and not _frozen and _px > BOSS_ARENA_L + 60.0:
			_boss_start()
		return
	_update_boss_globs(delta)
	var state := String(b["state"])
	b["t"] = float(b["t"]) - delta
	b["atk_cd"] = maxf(float(b["atk_cd"]) - delta, 0.0)
	if state not in ["bait_wait", "bait_telegraph", "lunge", "stuck"]:
		b["bait_cd"] = maxf(float(b["bait_cd"]) - delta, 0.0)
	var enraged := int(b["phase"]) >= 3
	var stalk_spd := float(p["stalk"]) * (1.45 if enraged else 1.0)
	match state:
		"descend":
			b["y"] = move_toward(float(b["y"]), 792.0, 230.0 * delta)
			b["face"] = -1.0 if _px < float(b["x"]) else 1.0
			if float(b["t"]) <= 0.0:
				_boss_set_state("stalk", 0.0)
		"stalk", "bait_wait":
			var keep := 430.0
			var want_x: float = clampf(_px + signf(float(b["x"]) - _px) * keep, BOSS_ARENA_L + 260.0, BOSS_ARENA_R - 260.0)
			if state == "bait_wait":
				want_x = float(b["x"])
			var dx := want_x - float(b["x"])
			b["vx"] = clampf(dx * 2.2, -stalk_spd, stalk_spd)
			b["x"] = clampf(float(b["x"]) + float(b["vx"]) * delta, BOSS_ARENA_L + 200.0, BOSS_ARENA_R - 200.0)
			b["y"] = move_toward(float(b["y"]), 792.0 + sin(_time * 2.1) * 6.0, 160.0 * delta)
			b["face"] = -1.0 if _px < float(b["x"]) else 1.0
			b["tilt"] = move_toward(float(b["tilt"]), 0.0, delta * 2.0)
			if state == "bait_wait":
				if not _boss_dog_free():
					_boss_set_state("stalk", 0.0)
				elif String(_dog.get("mode", "")) == "boss_bait":
					_dog["face"] = 1.0 if float(b["x"]) > float(_dog["x"]) else -1.0
					_play_bark()
					b["face"] = 1.0 if float(_dog["x"]) > float(b["x"]) else -1.0
					_play("boss_hiss", 0.95)
					_boss_set_state("bait_telegraph", 0.95 * float(p["tele"]))
				elif float(b["t"]) <= 0.0:
					# dog could not reach the bait spot — never soft-lock
					_dog["mode"] = "follow"
					b["bait_cd"] = 2.0
					_boss_set_state("stalk", 0.0)
			else:
				# phase 3: droppers rain from the nest, capped
				if enraged:
					b["drop_cd"] = float(b["drop_cd"]) - delta
					if float(b["drop_cd"]) <= 0.0:
						b["drop_cd"] = 7.0
						var alive_d := 0
						for dr in _droppers:
							if bool(dr["alive"]):
								alive_d += 1
						if alive_d < 2:
							_add_dropper(clampf(float(b["x"]) + randf_range(-320.0, 320.0), BOSS_ARENA_L + 160.0, BOSS_ARENA_R - 160.0))
							_play("dropper_alert", 0.8)
				if int(b["phase"]) != 2 and _boss_dog_free() and float(b["bait_cd"]) <= 0.0:
					_boss_begin_bait()
				elif float(b["atk_cd"]) <= 0.0 and _alive and not _frozen:
					if absf(_px - float(b["x"])) < 640.0 and _feet > GROUND_Y - 240.0:
						b["slam_x"] = _px
						_play("charger_alert", 0.7)
						if not bool(b["slam_hint"]):
							b["slam_hint"] = true
							_boss_hint("hint_boss_slam")
						_boss_set_state("slam_telegraph", 0.85 * float(p["tele"]) * (0.85 if enraged else 1.0))
					else:
						b["spit_left"] = 2 if enraged else 1
						_play("hiss", 0.8)
						_boss_set_state("spit_telegraph", 0.6 * float(p["tele"]))
		"bait_telegraph":
			b["vx"] = 0.0
			b["y"] = move_toward(float(b["y"]), 828.0, 190.0 * delta)
			b["tilt"] = move_toward(float(b["tilt"]), 0.1, delta * 3.0)
			if float(b["t"]) <= 0.0:
				var dir := signf(float(b["bait_pillar"]) - float(b["x"]))
				b["face"] = dir
				b["vx"] = dir * (880.0 if enraged else 790.0)
				_play("boss_screech", 1.1)
				_play("boss_scuttle", 1.3)
				_boss_set_state("lunge", 2.2)
		"lunge":
			b["x"] = float(b["x"]) + float(b["vx"]) * delta
			b["y"] = move_toward(float(b["y"]), 800.0, 220.0 * delta)
			# the dog leaps aside at the last moment — he is never caught
			if _boss_dog_free() and String(_dog.get("mode", "")) == "boss_bait" \
					and absf(float(b["x"]) - float(_dog["x"])) < 330.0:
				_dog["mode"] = "boss_dodge"
				_dog["boss_target"] = clampf(float(_dog["x"]) - signf(float(b["vx"])) * 300.0, BOSS_ARENA_L + 90.0, BOSS_ARENA_R - 90.0)
				_play_bark()
			var dir2 := signf(float(b["vx"]))
			if (dir2 > 0.0 and float(b["x"]) >= float(b["bait_pillar"]) - 215.0) \
					or (dir2 < 0.0 and float(b["x"]) <= float(b["bait_pillar"]) + 215.0) \
					or float(b["t"]) <= 0.0:
				_boss_crash()
		"stuck":
			b["vx"] = 0.0
			b["spark_t"] = float(b["spark_t"]) - delta
			if float(b["spark_t"]) <= 0.0:
				b["spark_t"] = 0.5
				_spark(Vector2(float(b["x"]) + float(b["face"]) * 180.0, float(b["y"]) - 40.0))
			if float(b["t"]) <= 0.0:
				(b["weak"] as Node2D).visible = false
				b["tilt"] = 0.0
				b["bait_cd"] = 2.4
				b["atk_cd"] = maxf(float(b["atk_cd"]), 1.2)
				_play("walker_alert", 0.7)
				_boss_set_state("stalk", 0.0)
		"recoil":
			b["vx"] = -float(b["face"]) * 130.0
			b["x"] = clampf(float(b["x"]) + float(b["vx"]) * delta, BOSS_ARENA_L + 200.0, BOSS_ARENA_R - 200.0)
			b["tilt"] = move_toward(float(b["tilt"]), 0.0, delta * 2.4)
			if float(b["t"]) <= 0.0:
				b["vx"] = 0.0
				if int(b["phase"]) == 1 and int(b["hp"]) <= int(b["hp_max"]) - 2 and _boss_dog_free():
					_play("hiss", 0.7)
					_boss_set_state("capture_cast", 1.05 * float(p["tele"]))
				else:
					b["bait_cd"] = float(p["bait_cd"]) * (0.8 if enraged else 1.0)
					b["atk_cd"] = float(p["atk_cd"]) * 0.7
					_boss_set_state("stalk", 0.0)
		"slam_telegraph":
			b["vx"] = 0.0
			var sh := b["shadow"] as Polygon2D
			sh.position = Vector2(float(b["slam_x"]), GROUND_Y - 4)
			var f := clampf(1.0 - float(b["t"]) / (0.85 * float(p["tele"])), 0.0, 1.0)
			sh.color.a = 0.14 + f * 0.42
			sh.scale = Vector2(0.55 + f * 0.55, 1.0)
			var leg := b["slam_leg"] as Line2D
			leg.visible = true
			var hip := Vector2(float(b["x"]) + float(b["face"]) * 110.0, float(b["y"]) - 30.0)
			leg.points = PackedVector2Array([hip, Vector2((hip.x + float(b["slam_x"])) / 2.0, 470.0), Vector2(float(b["slam_x"]), 560.0)])
			if float(b["t"]) <= 0.0:
				_boss_set_state("slam", 0.42)
				_play("rumble", 0.9)
				_dirt_puff(float(b["slam_x"]))
				if _alive and not _frozen and absf(_px - float(b["slam_x"])) < 98.0 and _feet > GROUND_Y - 80.0:
					_die()
		"slam":
			var leg2 := b["slam_leg"] as Line2D
			var hip2 := Vector2(float(b["x"]) + float(b["face"]) * 110.0, float(b["y"]) - 30.0)
			leg2.points = PackedVector2Array([hip2, Vector2((hip2.x + float(b["slam_x"])) / 2.0, 600.0), Vector2(float(b["slam_x"]), GROUND_Y - 6.0)])
			if float(b["t"]) <= 0.0:
				leg2.visible = false
				(b["shadow"] as Polygon2D).color.a = 0.0
				b["atk_cd"] = float(p["atk_cd"]) * (0.8 if enraged else 1.0)
				_boss_set_state("stalk", 0.0)
		"spit_telegraph":
			b["vx"] = 0.0
			b["face"] = -1.0 if _px < float(b["x"]) else 1.0
			if float(b["t"]) <= 0.0:
				_boss_spit()
				b["spit_left"] = int(b["spit_left"]) - 1
				if int(b["spit_left"]) > 0:
					_boss_set_state("spit_telegraph", 0.45)
				else:
					b["atk_cd"] = float(p["atk_cd"])
					_boss_set_state("stalk", 0.0)
		"capture_cast":
			b["vx"] = 0.0
			if _boss_dog_free():
				b["face"] = 1.0 if float(_dog["x"]) > float(b["x"]) else -1.0
				_dog["mode"] = "boss_bait"
				_dog["face"] = 1.0 if float(b["x"]) > float(_dog["x"]) else -1.0
			if float(b["t"]) <= 0.0:
				_boss_capture_dog()
		"enrage_roar":
			b["vx"] = 0.0
			b["y"] = move_toward(float(b["y"]), 748.0, 200.0 * delta)
			b["tilt"] = move_toward(float(b["tilt"]), -0.12, delta * 3.0)
			if float(b["t"]) <= 0.0:
				b["tilt"] = 0.0
				_boss_set_state("stalk", 0.0)
	# body contact is lethal except while stuck/defeated (telegraphed)
	if _alive and not _frozen and state in ["stalk", "bait_wait", "lunge", "slam_telegraph", "spit_telegraph", "capture_cast", "enrage_roar"]:
		# a well-timed jump clears the body/legs — the 1D arena's dodge
		var contact_r := 138.0 if state == "lunge" else 168.0
		if absf(_px - float(b["x"])) < contact_r and _feet > float(b["y"]) + 64.0:
			_die()
	# captured dog struggles and barks for help (he never dies)
	if int(b["phase"]) == 2 and not _dog.is_empty() and String(_dog.get("mode", "")) == "boss_captured":
		b["bark_t"] = float(b["bark_t"]) - delta
		if float(b["bark_t"]) <= 0.0:
			b["bark_t"] = 2.6
			_play_bark()
	_boss_visual(delta)

## Shooting the boss: weak sac only while stuck; armor sparks; web
## strands around the captured dog. Called at the end of _strike so
## normal enemies in the line of fire are resolved first.
func _boss_strike() -> void:
	if _boss.is_empty() or not bool(_boss.get("active", false)) or _boss_cut > 0:
		return
	var b := _boss
	# free the dog: shoot the web strands around him
	if int(b["phase"]) == 2 and not _dog.is_empty() and String(_dog.get("mode", "")) == "boss_captured":
		var ddx: float = (float(_dog["x"]) - _px) * _face
		if ddx > -60.0 and ddx < 500.0 and absf((GROUND_Y - 60.0) - (_feet - 90.0)) < 300.0:
			b["dog_web_hp"] = int(b["dog_web_hp"]) - 1
			_play("hit", 1.1)
			_spark(Vector2(float(_dog["x"]), GROUND_Y - 70.0))
			if b.get("dog_web") != null and is_instance_valid(b["dog_web"]):
				(b["dog_web"] as Node2D).modulate.a = 0.35 + 0.65 * float(int(b["dog_web_hp"])) / float(int(_boss_params()["strands"]))
			if int(b["dog_web_hp"]) <= 0:
				_boss_free_dog()
			return
	var weak_x := float(b["x"]) - float(b["face"]) * 28.0
	var weak_y := float(b["y"]) + 84.0
	if String(b["state"]) == "stuck":
		var wdx: float = (weak_x - _px) * _face
		if wdx > -80.0 and wdx < 620.0 and absf(weak_y - (_feet - 90.0)) < 460.0:
			_boss_weak_hit()
			return
	# armored body: bullets spark off, no damage — cooperation required
	var bdx: float = (float(b["x"]) - _px) * _face
	if bdx > -120.0 and bdx < 640.0 and absf(float(b["y"]) - (_feet - 90.0)) < 420.0:
		_play("clank", 1.5)
		_spark(Vector2(float(b["x"]) + float(b["face"]) * -150.0 * signf(_px - float(b["x"])), float(b["y"]) - 20.0))
		if not bool(b["armor_hint"]):
			b["armor_hint"] = true
			_boss_hint("hint_boss_armor")

## Victory cutscene (skippable): collapse with curled legs, Luli freed
## and reunited, then the wounded spider rises, snatches her, spreads
## silk wings and flies toward the caves while Anas and the dog set off.
func _boss_victory() -> void:
	var b := _boss
	_boss_set_state("defeated", 0.0)
	b["vx"] = 0.0
	(b["weak"] as Node2D).visible = false
	(b["shadow"] as Polygon2D).color.a = 0.0
	(b["slam_leg"] as Line2D).visible = false
	for gl in _boss_globs:
		(gl["node"] as Node2D).queue_free()
	_boss_globs.clear()
	_root_t = 0.0
	_frozen = true
	_touches.clear()
	_hero.play("idle")
	_hud.set("boss_frac", -1.0)
	_play("boss_screech", 0.55)
	_play("brute_die", 0.6)
	_play("rumble", 0.6)
	level_changed.emit(29)  # back to the main theme for the reunion
	_boss_cut = 1
	_boss_cut_t = 0.0
	_boss_text("boss_down")
	if _boss_skip_btn != null:
		_boss_skip_btn.visible = true

func _boss_complete() -> void:
	Save.unlocked = maxi(Save.unlocked, 30)
	Save.chapter3_done = true
	Save.clear_resume()
	_chapter_done = true
	_hud.set("boss_frac", -1.0)
	if _boss_skip_btn != null:
		_boss_skip_btn.visible = false

func _boss_skip_cutscene() -> void:
	if _boss_cut <= 0 or _boss_cut >= 6:
		return
	_boss_cut = 6
	_boss_cut_t = 0.0
	_boss_complete()
	_end_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.7)
	tw.tween_callback(func() -> void: emit_signal("exit_to_menu"))
	tw.tween_property(_fade, "color:a", 0.0, 0.7)

func _update_boss_cut(delta: float) -> void:
	if _boss_cut <= 0 or _boss.is_empty():
		return
	var b := _boss
	_boss_cut_t += delta
	var t := _boss_cut_t
	_hero.position = Vector2(_px, _feet)
	match _boss_cut:
		1:  # collapse, legs curl
			b["curl"] = clampf(t / 1.7, 0.0, 1.0)
			b["y"] = lerpf(float(b["y"]), 862.0, delta * 2.2)
			b["tilt"] = lerpf(float(b["tilt"]), 0.22, delta * 2.0)
			_hero.flip_h = float(b["x"]) < _px
			if t > 2.3:
				_boss_cut = 2
				_boss_cut_t = 0.0
		2:  # cocoon lowers and opens
			_cocoon.position.y = lerpf(_cocoon.position.y, 838.0, delta * 1.7)
			_cocoon.position.x = lerpf(_cocoon.position.x, _px + 300.0, delta * 1.2)
			if t > 2.1:
				_cocoon.visible = false
				_luli_fig.position = Vector2(_cocoon.position.x, GROUND_Y)
				_luli_fig.visible = true
				(_luli_fig.get_node("spr") as AnimatedSprite2D).play("happy")
				_play("sting")
				_boss_text("boss_reunion")
				_boss_cut = 3
				_boss_cut_t = 0.0
		3:  # reunion — Luli hurries to Anas, dog at his side
			var lspr := _luli_fig.get_node("spr") as AnimatedSprite2D
			var lx := _luli_fig.position.x
			var side := signf(_px - lx)
			if side == 0.0:
				side = -1.0
			lspr.flip_h = side < 0.0
			_hero.flip_h = lx < _px
			var stop_x := _px - side * 62.0
			if absf(lx - stop_x) > 8.0:
				if lspr.animation != "walk":
					lspr.play("walk")
				_luli_fig.position.x = move_toward(lx, stop_x, 230.0 * delta)
			elif lspr.animation != "happy":
				lspr.play("happy")
				_play_bark()
			if not _dog.is_empty():
				_dog["mode"] = "boss_watch"
				_dog["boss_target"] = _px + side * 120.0
			if t > 3.1:
				_boss_cut = 4
				_boss_cut_t = 0.0
				_boss_text("boss_snatch")
				_play("boss_screech", 0.85)
				_play("boss_hiss", 0.8)
				for w in b["walls"]:
					(w as Node2D).visible = false
		4:  # wounded spider rises and snatches Luli
			b["curl"] = clampf(1.0 - t / 1.1, 0.0, 1.0)
			b["tilt"] = lerpf(float(b["tilt"]), 0.0, delta * 2.4)
			b["x"] = lerpf(float(b["x"]), _luli_fig.position.x, delta * 1.9)
			b["y"] = lerpf(float(b["y"]), 648.0, delta * 1.9)
			b["face"] = 1.0
			if t > 1.5:
				var lspr4 := _luli_fig.get_node("spr") as AnimatedSprite2D
				if lspr4.animation != "carried":
					lspr4.play("carried")
					_play("spider_alert", 0.7)
					for w in b["wings"]:
						(w as Node2D).visible = true
				_luli_fig.position.x = float(b["x"]) + 40.0
				_luli_fig.position.y = float(b["y"]) + 190.0
			if t > 2.5:
				_boss_cut = 5
				_boss_cut_t = 0.0
				_boss_text("boss_setoff")
				_play_bark()
		5:  # silk-wing flight toward the caves; Anas + dog watch, set off
			b["x"] = float(b["x"]) + 430.0 * delta
			b["y"] = float(b["y"]) - 255.0 * delta
			b["face"] = 1.0
			_luli_fig.position.x = float(b["x"]) + 40.0
			_luli_fig.position.y = float(b["y"]) + 190.0
			_hero.flip_h = false
			_px = minf(_px + 95.0 * delta, BOSS_ARENA_R - 160.0)
			if not _dog.is_empty():
				_dog["mode"] = "boss_watch"
				_dog["boss_target"] = _px - 115.0
			if t > 2.9:
				_boss_cut = 6
				_boss_cut_t = 0.0
				_boss_complete()
				_boss_text("ch3_done_title")
				_play("sting", 0.9)
		6:  # chapter banner, then back to the map (level 31 unlocked)
			if t > 2.3 and not bool(b.get("exit_sent", false)):
				b["exit_sent"] = true
				var tw := create_tween()
				tw.tween_property(_end_label, "modulate:a", 0.0, 0.5)
				tw.tween_property(_fade, "color:a", 1.0, 0.9)
				tw.tween_callback(func() -> void: emit_signal("exit_to_menu"))
				tw.tween_property(_fade, "color:a", 0.0, 0.7)
	_boss_visual(delta)

# ---------------------------------------------------------------- rescue

func _start_rescue() -> void:
	_rescue_stage = 1
	_rescue_t = 0.0
	_frozen = true
	_hero.play("idle")

func _update_rescue(delta: float) -> void:
	if _rescue_stage == 0:
		return
	_rescue_t += delta
	if _rescue_stage == 1:
		_cocoon.position.y = lerpf(_cocoon.position.y, 830.0, delta * 1.6)
		if _rescue_t > 2.2:
			_rescue_stage = 2
			_rescue_t = 0.0
			_cocoon.visible = false
			_luli_fig.visible = true
			(_luli_fig.get_node("spr") as AnimatedSprite2D).play("happy")
			_end_label.add_theme_font_size_override("font_size", 72)
			_end_label.text = _tr("rescue_text")
			_play("sting")
			var tw := create_tween()
			tw.tween_property(_end_label, "modulate:a", 1.0, 0.5)
	elif _rescue_stage == 2:
		# v0.10.0: Luli hurries toward her brother, reaching out to him, then
		# waits beside him with her arm still stretched out
		var lspr2 := _luli_fig.get_node("spr") as AnimatedSprite2D
		var lx := _luli_fig.position.x
		var side := signf(_px - lx)
		if side == 0.0:
			side = -1.0
		lspr2.flip_h = side < 0.0
		var stop_x := _px - side * 56.0
		if absf(lx - stop_x) > 8.0:
			if lspr2.animation != "walk" or not lspr2.is_playing():
				lspr2.play("walk")
			_luli_fig.position.x = move_toward(lx, stop_x, 215.0 * delta)
		elif lspr2.animation != "happy":
			lspr2.play("happy")
		if _rescue_t > 3.0:
			_rescue_stage = 3
			_rescue_t = 0.0
			_end_label.text = _tr("snatch_text")
			_giant.position.x = _luli_fig.position.x
			_giant.visible = true
			_giant.play("walk")
	elif _rescue_stage == 3:
		_giant.position.y = lerpf(_giant.position.y, 640.0, delta * 1.8)
		if _rescue_t > 2.0:
			_rescue_stage = 4
			_rescue_t = 0.0
	elif _rescue_stage == 4:
		var lspr4 := _luli_fig.get_node("spr") as AnimatedSprite2D
		if lspr4.animation != "carried":
			lspr4.play("carried")
		_giant.position.y -= 260.0 * delta
		_luli_fig.position.y -= 260.0 * delta
		_luli_fig.position.x = _giant.position.x
		if _rescue_t > 2.6:
			_rescue_stage = 5
			_chapter_done = true
			if _level_idx >= 29:
				Save.unlocked = maxi(Save.unlocked, 30)
				Save.chapter3_done = true
			elif _level_idx >= 19:
				Save.unlocked = maxi(Save.unlocked, 20)
				Save.chapter2_done = true
			else:
				Save.unlocked = maxi(Save.unlocked, 10)
				Save.chapter1_done = true
			Save.clear_resume()
			var tw := create_tween()
			tw.tween_property(_end_label, "modulate:a", 0.0, 0.5)
			tw.tween_property(_fade, "color:a", 1.0, 1.0)
			tw.tween_callback(func() -> void: emit_signal("exit_to_menu"))

# ---------------------------------------------------------------- main loop

func _process(delta: float) -> void:
	_time += delta
	_sync_aboard_visuals()  # v0.22.1: boat/hero visibility invariant
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_jump_buf = maxf(_jump_buf - delta, 0.0)
	_coyote = maxf(_coyote - delta, 0.0)
	_grab_cd = maxf(_grab_cd - delta, 0.0)
	_slip_t = maxf(_slip_t - delta, 0.0)
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash.visible = false
	_boat_deck = WATER_Y - 8.0 + sin(_time * 1.7) * 3.0
	_update_rescue(delta)
	_update_boss(delta)
	_update_boss_cut(delta)
	if _root_t > 0.0:
		_root_t = maxf(_root_t - delta, 0.0)
	if _root_node != null and is_instance_valid(_root_node):
		_root_node.visible = _root_t > 0.0
		if _root_node.visible:
			_root_node.position = Vector2(_px, _feet)
	_update_water_fx(delta)
	# v0.12.2: mist banks drift slowly in the world, each band at its own
	# speed, with a gentle alpha breathing — never tied to the player
	if _fog_root != null and _fog_root.visible:
		for fb in _fog_banks:
			var fspr := fb["spr"] as Sprite2D
			var ph := _time * float(fb["spd"]) + float(fb["phase"])
			fspr.position.x = float(fb["x"]) + sin(ph) * float(fb["drift"])
			fspr.position.y = float(fb["y"]) + sin(ph * 0.63 + 1.7) * 7.0
			fspr.modulate.a = float(fb["a"]) * (0.94 + 0.06 * sin(ph * 1.31))
	# moving platforms
	for i in _platforms_rt.size():
		var p: Dictionary = _platforms_rt[i]
		var old_x := float(p["x"])
		var old_top := float(p["top"])
		if String(p["axis"]) == "x":
			p["x"] = float(p["base_x"]) + sin(_time * float(p["speed"])) * float(p["range"])
		elif String(p["axis"]) == "y":
			p["top"] = float(p["base_top"]) + sin(_time * float(p["speed"])) * float(p["range"])
		p["dx"] = float(p["x"]) - old_x
		p["dtop"] = float(p["top"]) - old_top
		(p["node"] as Node2D).position = Vector2(float(p["x"]), float(p["top"]))
		if _support == "platform" and i == _support_idx and _on_floor:
			_px += float(p["dx"])
			_feet += float(p["dtop"])
	# gate animation
	if not _gate_rt.is_empty() and bool(_gate_rt["open"]) and float(_gate_rt["anim"]) < 1.0:
		_gate_rt["anim"] = minf(float(_gate_rt["anim"]) + delta / 1.2, 1.0)
		(_gate_rt["node"] as Node2D).position.y = GROUND_Y - 236.0 * float(_gate_rt["anim"])

	var dir := _touch_dir()
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		dir = 1
	elif Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		dir = -1

	_pushing = false
	if _drowning:
		_update_drown(delta)
	_update_ripples(delta)
	if not _boat.is_empty():
		var bnode := _boat["node"] as Node2D
		bnode.position = Vector2(float(_boat["x"]), _boat_deck)
		bnode.rotation = sin(_time * 1.7 + 1.0) * 0.018 - clampf(_boat_vx, -160.0, 160.0) * 0.0001
		bnode.scale.x = _boat_face
	if _alive and not _won and not _frozen and not _drowning and not _ch4x.is_empty() and bool(_ch4x.get("dog_control", false)):
		_update_dog_control(delta, dir)
	elif _alive and not _won and not _frozen and not _drowning and not _descent.is_empty():
		_update_descent(delta, dir)
	elif _alive and not _won and not _frozen and not _drowning:
		_update_grab()
		if _climb.is_empty() and not _on_floor and _grab_cd <= 0.0:
			var acol := _column_at(_px, _feet)
			if not acol.is_empty():
				_climb = acol
				_vy = 0.0
		if not _climb.is_empty():
			_update_climb(delta, dir)
		else:
			_update_player(delta, dir)
	# v0.22.0 (Muhammad): remember the last safe ground every frame so a
	# heart death continues THERE (death spot / pit edge), never restart
	_invuln_t = maxf(_invuln_t - delta, 0.0)
	if _hero != null and is_instance_valid(_hero):
		_hero.modulate.a = 0.45 + 0.55 * absf(sin(_time * 14.0)) if _invuln_t > 0.0 else 1.0
	if _alive and _on_floor and not _aboard and _climb.is_empty() \
			and _support in ["ground", "cave", "platform", "box"] \
			and not _in_pit(_px) and not _in_span(_px, _water):
		var on_spikes := false
		for spk in _spikes:
			if _px > float(spk[0]) - 10.0 and _px < float(spk[0]) + float(spk[1]) + 10.0 and absf(_feet - GROUND_Y) < 30.0:
				on_spikes = true
		if not on_spikes:
			_safe_x = _px
			_safe_feet = _feet
			_safe_cave = _in_cave
	_attack_q = false
	if _pushing:
		var sc: AudioStreamPlayer = _sfx["scrape"]
		if not sc.playing:
			sc.play()
	if _hud != null:
		_hud.set("dog_pieces", _dog_pieces_count() if not Save.effective_dog_unlocked(_level_idx) and _level_idx >= 10 and _level_idx <= 16 else -1)
		_hud.set("ind_l", _touch_indicator(1))
		_hud.set("ind_r", _touch_indicator(2))
	# boxes physics
	for b in _boxes:
		if float(b["respawn_t"]) > 0.0:
			b["respawn_t"] = float(b["respawn_t"]) - delta
			if float(b["respawn_t"]) <= 0.0:
				b["x"] = float(b["home"])
				b["y"] = GROUND_Y
				b["vy"] = 0.0
				(b["node"] as Node2D).visible = true
			continue
		var sup := _box_support(b)
		if float(b["y"]) < sup - 0.5:
			b["vy"] = float(b["vy"]) + GRAVITY * delta
			var ny: float = float(b["y"]) + float(b["vy"]) * delta
			if _in_span(float(b["x"]), _water) and not bool(b["splashed"]) and ny >= WATER_Y + 10.0:
				b["splashed"] = true
				_play("splash")
			if ny >= sup:
				ny = sup
				b["vy"] = 0.0
				if sup < 9000.0:
					b["splashed"] = false
			b["y"] = ny
			if ny > 1350.0:
				b["respawn_t"] = 0.8
				(b["node"] as Node2D).visible = false
		else:
			b["y"] = sup
			b["vy"] = 0.0
			b["splashed"] = false
		# v0.9.0: a floating box bobs gently — visual only, physics y untouched
		var bob := 0.0
		if sup == WATER_Y + 26.0:
			bob = sin(_time * 1.8 + float(b["x"]) * 0.013) * 2.5
		(b["node"] as Node2D).position = Vector2(float(b["x"]), float(b["y"]) + bob)
	# spiders
	var mult := float(_diff["mult"])
	var em := mult * _cf   # v0.9.0: chapter factor (1.2 in chapter 2, 1.0 in chapter 1)
	for s in _spiders:
		if not bool(s["alive"]):
			continue
		var sdx: float = absf(_px - float(s["x"]))
		var target := float(s["rest"])
		# v0.10.0: in chapter 2 the dog scares spiders back up their thread
		var dog_scare := false
		if _cf > 1.0 and not _dog.is_empty():
			dog_scare = absf(float(_dog["x"]) - float(s["x"])) < 230.0
		if _alive and not _frozen and not _in_cave and sdx < 380.0 and not dog_scare:
			target = SPIDER_LOW_Y
			if not bool(s["creaked"]):
				s["creaked"] = true
				_sfx_creak.play()
				_play("spider_alert")
		elif sdx > 560.0:
			s["creaked"] = false
		var spd: float = (300.0 if target > float(s["y"]) else 180.0) * em
		s["y"] = move_toward(float(s["y"]), target, spd * delta)
		(s["spr"] as Node2D).position.y = float(s["y"])
		(s["thread"] as Line2D).points = PackedVector2Array([Vector2(float(s["x"]), 40), Vector2(float(s["x"]), float(s["y"]) - 26)])
		if not bool(s["guard"]) and float(s["y"]) >= SPIDER_LOW_Y - 4.0 and _alive and not _frozen and sdx < 170.0 and not dog_scare:
			# v0.6 ambush: a descended spider drops and becomes a ground chaser
			s["alive"] = false
			var spr2 := s["spr"] as AnimatedSprite2D
			spr2.flip_v = false
			(s["thread"] as Line2D).visible = false
			var mark2 := _make_mark(spr2)
			mark2.visible = true
			_walkers.append({ "x": float(s["x"]), "home": float(s["x"]), "range": 260.0, "spider": true,
				"dir": 1.0 if _px > float(s["x"]) else -1.0, "state": "alert", "alert_t": 0.45,
				"lose_t": 0.0, "alive": true, "spr": spr2, "mark": mark2, "vx": 0.0, "turn_t": 0.0,
				"hp": 1, "brute": false, "burst_t": 0.55 if _cf > 1.0 else 0.0 })
			_play("spider_alert", 1.2)
			continue
		if _alive and not _won and not _frozen and _overlap(float(s["x"]), float(s["y"]), 46.0, 30.0):
			_die()
	# ghosts
	for g in _ghosts:
		if not bool(g["alive"]):
			continue
		var gdx: float = _px - float(g["x"])
		if _alive and not _frozen and _in_cave == bool(g.get("cave", false)) and absf(gdx) < 540.0:
			if not bool(g["chasing"]):
				g["chasing"] = true
				_play("ghost_wail", 0.85)
			# v0.9.0: chapter-2 ghosts LUNGE — a short dash at mid-range, on a cooldown
			g["lunge_cd"] = maxf(float(g.get("lunge_cd", 0.0)) - delta, 0.0)
			if float(g.get("lunge_t", 0.0)) > 0.0:
				g["lunge_t"] = float(g["lunge_t"]) - delta
				g["x"] = float(g["x"]) + signf(gdx) * 215.0 * em * delta
				var lty: float = _feet - 130.0 + sin(_time * 2.2) * 16.0
				g["y"] = move_toward(float(g["y"]), lty, delta * 130.0 * em)
			else:
				if _cf > 1.0 and float(g["lunge_cd"]) <= 0.0 and absf(gdx) > 170.0 and absf(gdx) < 430.0:
					g["lunge_t"] = 0.45
					g["lunge_cd"] = 2.8
					_play("ghost_lunge")
				# v0.7: glide toward the tier speed instead of snapping between tiers
				var want_spd := 78.0 if absf(gdx) > 300.0 else (46.0 if absf(gdx) < 140.0 else 62.0)
				g["spd"] = lerpf(float(g.get("spd", 0.0)), want_spd, clampf(delta * 2.5, 0.0, 1.0))
				g["x"] = float(g["x"]) + clampf(gdx, -1.0, 1.0) * float(g["spd"]) * em * delta
				var target_y: float = _feet - 130.0 + sin(_time * 2.2) * 16.0
				g["y"] = move_toward(float(g["y"]), target_y, delta * 42.0 * em)
		else:
			g["chasing"] = false
			g["spd"] = lerpf(float(g.get("spd", 0.0)), 0.0, clampf(delta * 2.5, 0.0, 1.0))
			g["y"] = float(g.get("home_y", 830.0)) + sin(_time * 1.8) * 14.0
		(g["spr"] as Node2D).position = Vector2(float(g["x"]), float(g["y"]))
		# v0.14.2 (Muhammad): the ghost sprite natively faces LEFT, so
		# flip only when the hero is on its right — face the player
		(g["spr"] as AnimatedSprite2D).flip_h = gdx > 0.0
		if _alive and not _won and not _frozen and _overlap(float(g["x"]), float(g["y"]), 42.0, 60.0, bool(g.get("cave", false))):
			_die()
	# v0.7: bats — sine-wave patrol, swoop at the hero, then climb back
	for b in _bats:
		if not bool(b["alive"]):
			continue
		b["t"] = float(b["t"]) + delta
		var bt := float(b["t"])
		var bx := float(b["x"])
		var by := float(b["y"])
		var flap := sin(bt * 11.0) * 0.5
		(b["wl"] as Node2D).rotation = flap
		(b["wr"] as Node2D).rotation = -flap
		var bmode := String(b["mode"])
		if bmode == "patrol":
			bx += float(b["dir"]) * 95.0 * em * delta
			if bx < float(b["home_x"]) - float(b["range"]) or bx > float(b["home_x"]) + float(b["range"]):
				b["dir"] = -float(b["dir"])
			by = move_toward(by, float(b["base_y"]) + sin(bt * 2.1) * 30.0, 130.0 * delta)
			# v0.9.0: chapter-2 bats also dive at the hero from farther out, on a timer
			if _cf > 1.0 and _alive and not _frozen:
				b["dive_t"] = float(b.get("dive_t", 1.2)) - delta
				if float(b["dive_t"]) <= 0.0:
					if _in_cave == bool(b.get("cave", false)) and absf(_px - bx) < 620.0 and _feet - by > 110.0 and _feet - by < 720.0:
						b["mode"] = "swoop"
						b["swoop_t"] = 0.0
						b["dive_t"] = 3.5
						_play("bat_swoop", 1.35)
					else:
						b["dive_t"] = 0.6
			if _alive and not _frozen and _in_cave == bool(b.get("cave", false)) and absf(_px - bx) < 300.0 and _feet - by > 110.0 and _feet - by < 720.0:
				b["mode"] = "swoop"
				b["swoop_t"] = 0.0
				_play("bat_swoop", 1.35)
		elif bmode == "swoop":
			b["swoop_t"] = float(b["swoop_t"]) + delta
			var dv := Vector2(_px - bx, _feet - 120.0 - by)
			if dv.length() < 34.0 or float(b["swoop_t"]) > 1.15:
				b["mode"] = "return"
			else:
				var vv := dv.normalized() * 285.0 * em
				bx += vv.x * delta
				by += vv.y * delta
				if absf(vv.x) > 1.0:
					b["dir"] = signf(vv.x)
		else:
			by = move_toward(by, float(b["base_y"]) + sin(bt * 2.1) * 30.0, 210.0 * delta)
			bx = move_toward(bx, float(b["home_x"]), 150.0 * delta)
			if absf(by - (float(b["base_y"]) + sin(bt * 2.1) * 30.0)) < 10.0 and absf(bx - float(b["home_x"])) < 30.0:
				b["mode"] = "patrol"
		b["x"] = bx
		b["y"] = by
		var bspr := b["spr"] as Node2D
		bspr.position = Vector2(bx, by)
		bspr.scale.x = -1.0 if float(b["dir"]) < 0.0 else 1.0
		if _alive and not _won and not _frozen and _overlap(bx, by, 44.0, 26.0, bool(b.get("cave", false))):
			_die()
	# v0.7: lurkers — crouch hidden, alert, then lunge in bursts
	for l in _lurkers:
		if not bool(l["alive"]):
			continue
		if float(l.get("distract_t", 0.0)) > 0.0:
			l["distract_t"] = float(l["distract_t"]) - delta
		var lx := float(l["x"])
		var ldx := _px - lx
		var lgy := float(l.get("ground_y", GROUND_Y))
		var lnear := _alive and not _frozen and _in_cave == bool(l.get("cave", false)) and absf(ldx) < 330.0 and absf(_feet - lgy) < 210.0
		var lst := String(l["state"])
		var ltarget := 0.0
		if lst == "hide":
			if lnear:
				l["state"] = "alert"
				l["t"] = 0.4
				(l["mark"] as Node2D).visible = true
				_play("lurker_alert")
		elif lst == "alert":
			# v0.11.0: while distracted by the dog's bark it aims at the dog
			if float(l.get("distract_t", 0.0)) > 0.0 and not _dog.is_empty():
				l["dir"] = 1.0 if float(_dog["x"]) > lx else -1.0
			else:
				l["dir"] = 1.0 if ldx > 0.0 else -1.0
			l["t"] = float(l["t"]) - delta
			if float(l["t"]) <= 0.0:
				l["state"] = "lunge"
				l["t"] = 0.45
				(l["mark"] as Node2D).visible = false
				_play("lurker_lunge")
		elif lst == "lunge":
			ltarget = float(l["dir"]) * 430.0 * em
			l["t"] = float(l["t"]) - delta
			if float(l["t"]) <= 0.0:
				l["state"] = "rest"
				l["t"] = 0.45 if _cf > 1.0 else 0.9
		elif lst == "rest":
			l["t"] = float(l["t"]) - delta
			if float(l["t"]) <= 0.0:
				if lnear:
					l["state"] = "alert"
					l["t"] = 0.3
					(l["mark"] as Node2D).visible = true
					_play("lurker_alert")
				elif _cf > 1.0:
					l["state"] = "stalk"
				else:
					l["state"] = "return"
		elif lst == "stalk":
			# v0.9.0: chapter-2 lurkers stalk the hero and re-hide near him —
			# a missed ambush is not the end of the hunt (home travels with
			# the stalk so the range clamp follows it to the new ambush spot)
			l["home"] = lx
			var sdir := 1.0 if ldx > 0.0 else -1.0
			l["dir"] = sdir
			if absf(ldx) < 300.0:
				l["state"] = "hide"
				l["home"] = lx
			else:
				ltarget = sdir * 150.0 * em
		elif lst == "return":
			var hdx2 := float(l["home"]) - lx
			if absf(hdx2) < 10.0:
				l["state"] = "hide"
			else:
				l["dir"] = 1.0 if hdx2 > 0.0 else -1.0
				ltarget = float(l["dir"]) * 110.0 * em
			if lnear:
				l["state"] = "alert"
				l["t"] = 0.35
				(l["mark"] as Node2D).visible = true
				_play("lurker_alert")
				ltarget = 0.0
		l["vx"] = move_toward(float(l.get("vx", 0.0)), ltarget, 1500.0 * delta)
		var nlx := clampf(lx + float(l["vx"]) * delta, float(l["home"]) - float(l["range"]) - 160.0, float(l["home"]) + float(l["range"]) + 160.0)
		if float(l["vx"]) != 0.0 and not bool(l.get("cave", false)) and _in_pit(nlx + signf(float(l["vx"])) * 36.0):
			nlx = lx
			if lst == "lunge":
				l["state"] = "rest"
				l["t"] = 0.6
		l["x"] = nlx
		var lspr := l["spr"] as AnimatedSprite2D
		lspr.position = Vector2(nlx, lgy)
		lspr.flip_h = float(l["dir"]) < 0.0
		lspr.speed_scale = 0.35 if lst == "hide" else clampf(absf(float(l["vx"])) / 150.0, 0.4, 2.2)
		if _alive and not _won and not _frozen and float(l.get("distract_t", 0.0)) <= 0.0 and _overlap(nlx, lgy - 26.0, 46.0, 30.0, bool(l.get("cave", false))):
			_die()
	# ground walkers — patrol, alert, chase (slower than the hero), give up, return
	# v0.7: velocity ramps toward each state's speed and the walker pauses to
	# turn at patrol edges, instead of snapping direction and speed instantly
	for w in _walkers:
		if not bool(w["alive"]):
			continue
		if float(w.get("distract_t", 0.0)) > 0.0:
			w["distract_t"] = float(w["distract_t"]) - delta
		var wx := float(w["x"])
		var home := float(w["home"])
		var rng := float(w["range"])
		var dxp := _px - wx
		var player_near := _alive and not _frozen and absf(dxp) < 280.0 and absf(_feet - GROUND_Y) < 210.0
		var st := String(w["state"])
		var target_vx := 0.0
		if float(w.get("burst_t", 0.0)) > 0.0:
			w["burst_t"] = float(w["burst_t"]) - delta
		if st == "patrol":
			target_vx = float(w["dir"]) * 62.0 * em
			var ahead := wx + float(w["dir"]) * 44.0
			if ahead < home - rng or ahead > home + rng or _in_pit(ahead):
				w["state"] = "turn"
				w["turn_t"] = 0.35
				target_vx = 0.0
			elif player_near:
				w["state"] = "alert"
				w["alert_t"] = 0.5
				(w["mark"] as Node2D).visible = true
				_play("spider_alert", 1.15) if bool(w.get("spider", false)) else _play("walker_alert", 0.85 if bool(w.get("brute", false)) else 1.0)
				target_vx = 0.0
		elif st == "turn":
			w["turn_t"] = float(w["turn_t"]) - delta
			if float(w["turn_t"]) <= 0.0:
				w["dir"] = -float(w["dir"])
				w["state"] = "patrol"
			if player_near:
				w["state"] = "alert"
				w["alert_t"] = 0.5
				(w["mark"] as Node2D).visible = true
				_play("spider_alert", 1.15) if bool(w.get("spider", false)) else _play("walker_alert", 0.85 if bool(w.get("brute", false)) else 1.0)
		elif st == "alert":
			w["dir"] = 1.0 if dxp > 0.0 else -1.0
			w["alert_t"] = float(w["alert_t"]) - delta
			if float(w["alert_t"]) <= 0.0:
				w["state"] = "chase"
				w["lose_t"] = 0.0
				(w["mark"] as Node2D).visible = false
		elif st == "chase":
			if float(w.get("distract_t", 0.0)) > 0.0 and not _dog.is_empty():
				# v0.11.0: barked at by the dog — it charges the DOG, not the
				# hero, for as long as the distraction lasts
				var ddir := 1.0 if float(_dog["x"]) > wx else -1.0
				w["dir"] = ddir
				w["lose_t"] = 0.0
				var dspd := 345.0 if float(w.get("burst_t", 0.0)) > 0.0 else 248.0
				target_vx = ddir * dspd * em
				if _in_pit(wx + ddir * 40.0):
					target_vx = 0.0
			elif absf(dxp) > 480.0:
				w["lose_t"] = float(w["lose_t"]) + delta
				if float(w["lose_t"]) > 1.2:
					w["state"] = "return"
			else:
				w["lose_t"] = 0.0
			if String(w["state"]) == "chase" and float(w.get("distract_t", 0.0)) <= 0.0:
				var cdir := 1.0 if dxp > 0.0 else -1.0
				w["dir"] = cdir
				# v0.9.0: a freshly-landed chapter-2 spider bursts forward briefly
				var cspd := 345.0 if float(w.get("burst_t", 0.0)) > 0.0 else 248.0
				target_vx = cdir * cspd * em
				if _in_pit(wx + cdir * 40.0):
					target_vx = 0.0
		elif st == "return":
			var hdx := home - wx
			if absf(hdx) < 9.0:
				w["state"] = "patrol"
			else:
				var rdir := 1.0 if hdx > 0.0 else -1.0
				w["dir"] = rdir
				target_vx = rdir * 125.0 * em
				if _in_pit(wx + rdir * 40.0):
					target_vx = 0.0
			if player_near:
				w["state"] = "alert"
				w["alert_t"] = 0.35
				(w["mark"] as Node2D).visible = true
				_play("spider_alert", 1.15) if bool(w.get("spider", false)) else _play("walker_alert", 0.85 if bool(w.get("brute", false)) else 1.0)
				target_vx = 0.0
		w["vx"] = move_toward(float(w.get("vx", 0.0)), target_vx, 650.0 * delta)
		var nwx := wx + float(w["vx"]) * delta
		if st == "chase":
			nwx = clampf(nwx, home - rng - 280.0, home + rng + 280.0)
		if float(w["vx"]) != 0.0 and _in_pit(nwx + signf(float(w["vx"])) * 34.0):
			nwx = wx
		w["x"] = nwx
		# v0.13.0: heavy footsteps while a walker/brute charges nearby
		if st == "chase" and absf(float(w["vx"])) > 120.0 and absf(dxp) < 620.0:
			w["step_t"] = float(w.get("step_t", 0.0)) - delta
			if float(w["step_t"]) <= 0.0:
				w["step_t"] = 0.44 if bool(w.get("brute", false)) else 0.36
				_play("walker_step", 0.8 if bool(w.get("brute", false)) else 1.05)
		var wspr := w["spr"] as AnimatedSprite2D
		wspr.position = Vector2(float(w["x"]), GROUND_Y)
		wspr.flip_h = float(w["dir"]) < 0.0
		wspr.speed_scale = clampf(absf(float(w["vx"])) / 110.0, 0.25, 1.8)
		if _alive and not _won and not _frozen and float(w.get("distract_t", 0.0)) <= 0.0 and _overlap(float(w["x"]), GROUND_Y - 26.0, 46.0, 30.0):
			_die()
	# v0.14.0 phase 3: chargers — patrol, paw-the-ground telegraph, then a
	# fast straight charge; tired and vulnerable afterwards
	for c in _chargers:
		if not bool(c["alive"]):
			continue
		if float(c.get("distract_t", 0.0)) > 0.0:
			c["distract_t"] = float(c["distract_t"]) - delta
		var cx := float(c["x"])
		var chome := float(c["home"])
		var crng := float(c["range"])
		var cdxp := _px - cx
		# v0.14.6: climbing the bypass tree (or standing on its branch,
		# 340 above ground) never triggers the boar — the route is safe.
		var cnear := _alive and not _frozen and _climb.is_empty() and absf(cdxp) < 460.0 and absf(_feet - GROUND_Y) < 210.0
		var cst := String(c["state"])
		var ctarget := 0.0
		if cst == "patrol":
			ctarget = float(c["dir"]) * 55.0 * em
			var cahead := cx + float(c["dir"]) * 70.0
			if cahead < chome - crng or cahead > chome + crng or _in_pit(cahead) or _in_span(cahead, _water):
				c["dir"] = -float(c["dir"])
				ctarget = float(c["dir"]) * 55.0 * em
			elif cnear:
				c["state"] = "paw"
				c["t"] = 0.9
				c["dir"] = 1.0 if cdxp > 0.0 else -1.0
				(c["mark"] as Node2D).visible = true
				_play("charger_alert")
				ctarget = 0.0
		elif cst == "paw":
			# telegraph: paws the ground, aims at the hero (or the dog that
			# barked at it — distraction turns the charge on the dog)
			if float(c.get("distract_t", 0.0)) > 0.0 and not _dog.is_empty():
				c["dir"] = 1.0 if float(_dog["x"]) > cx else -1.0
			elif _alive:
				c["dir"] = 1.0 if cdxp > 0.0 else -1.0
			c["t"] = float(c["t"]) - delta
			if float(c["t"]) <= 0.0:
				c["state"] = "charge"
				c["t"] = 1.15
				(c["mark"] as Node2D).visible = false
				_play("charger_attack")
		elif cst == "charge":
			ctarget = float(c["dir"]) * 500.0 * em
			c["t"] = float(c["t"]) - delta
			var chead := cx + float(c["dir"]) * 80.0
			if float(c["t"]) <= 0.0 or _in_pit(chead) or _in_span(chead, _water) \
					or cx < chome - crng - 460.0 or cx > chome + crng + 460.0:
				c["state"] = "tired"
				c["t"] = 1.4
				ctarget = 0.0
			# heavy hoofbeats while charging nearby
			if absf(cdxp) < 700.0:
				c["step_t"] = float(c.get("step_t", 0.0)) - delta
				if float(c["step_t"]) <= 0.0:
					c["step_t"] = 0.22
					_play("walker_step", 0.7)
		elif cst == "tired":
			c["t"] = float(c["t"]) - delta
			if float(c["t"]) <= 0.0:
				c["state"] = "return" if absf(cx - chome) > crng else "patrol"
		elif cst == "return":
			var chdx := chome - cx
			if absf(chdx) < 12.0:
				c["state"] = "patrol"
			else:
				c["dir"] = 1.0 if chdx > 0.0 else -1.0
				ctarget = float(c["dir"]) * 110.0 * em
				if _in_pit(cx + float(c["dir"]) * 60.0) or _in_span(cx + float(c["dir"]) * 60.0, _water):
					ctarget = 0.0
					c["state"] = "patrol"
			if cnear and String(c["state"]) == "return":
				c["state"] = "paw"
				c["t"] = 0.75
				(c["mark"] as Node2D).visible = true
				_play("charger_alert")
				ctarget = 0.0
		var caccel := 2400.0 if cst == "charge" else 700.0
		c["vx"] = move_toward(float(c.get("vx", 0.0)), ctarget, caccel * delta)
		var ncx := cx + float(c["vx"]) * delta
		if float(c["vx"]) != 0.0 and (_in_pit(ncx + signf(float(c["vx"])) * 60.0) or _in_span(ncx + signf(float(c["vx"])) * 60.0, _water)):
			ncx = cx
			if cst == "charge":
				c["state"] = "tired"
				c["t"] = 1.4
		# v0.23.0: a charging charger smashes crystal walls it reaches
		if cst == "charge" and not _ch4x.is_empty():
			for wall in _ch4x.get("walls", []):
				if not bool(wall["broken"]) and absf(ncx - float(wall["x"])) < 95.0:
					_break_crystal(wall)
					c["state"] = "tired"
					c["t"] = 1.6
					ctarget = 0.0
					ncx = float(wall["x"]) - float(c["dir"]) * 110.0
		c["x"] = ncx
		var cspr := c["spr"] as AnimatedSprite2D
		cspr.position = Vector2(ncx, GROUND_Y - 72.0)
		cspr.flip_h = float(c["dir"]) < 0.0
		var cwant := "paw" if (cst == "paw" or cst == "tired") else "run"
		if cspr.animation != cwant:
			cspr.play(cwant)
		cspr.speed_scale = 0.55 if cst == "tired" else clampf(absf(float(c["vx"])) / 150.0, 0.5, 2.4)
		if _alive and not _won and not _frozen and _climb.is_empty() and float(c.get("distract_t", 0.0)) <= 0.0 and _overlap(ncx, GROUND_Y - 60.0, 74.0, 52.0):
			_die()
	# v0.14.0 phase 3: droppers — hang head-down, shake (telegraph), drop on
	# the hero, crawl after him, then climb back up their thread
	for dr in _droppers:
		if not bool(dr["alive"]):
			continue
		if float(dr.get("distract_t", 0.0)) > 0.0:
			dr["distract_t"] = float(dr["distract_t"]) - delta
		var drx := float(dr["x"])
		var dry := float(dr["y"])
		var drst := String(dr["state"])
		if drst == "hang":
			drx = float(dr["home"]) + sin(_time * 1.3 + float(dr["home"]) * 0.01) * 14.0
			dry = move_toward(dry, 430.0, 160.0 * delta)
			if _alive and not _frozen and not _in_cave and absf(_px - drx) < 115.0 and _feet > 700.0:
				dr["state"] = "shake"
				dr["t"] = 0.42
				(dr["mark"] as Node2D).visible = true
				_play("dropper_alert")
		elif drst == "shake":
			# telegraph: trembles and sinks a little (now shootable)
			drx += randf_range(-3.0, 3.0)
			dry = move_toward(dry, 545.0, 260.0 * delta)
			dr["t"] = float(dr["t"]) - delta
			if float(dr["t"]) <= 0.0:
				dr["state"] = "fall"
				dr["vy"] = 60.0
				(dr["mark"] as Node2D).visible = false
				_play("dropper_attack")
		elif drst == "fall":
			dr["vy"] = float(dr["vy"]) + 2600.0 * delta
			dry += float(dr["vy"]) * delta
			if dry >= GROUND_Y - 86.0:
				dry = GROUND_Y - 86.0
				dr["state"] = "crawl"
				dr["t"] = 2.6
				_play("spitter_splat", 0.7)
		elif drst == "crawl":
			var drdir := 1.0 if _px > drx else -1.0
			if float(dr.get("distract_t", 0.0)) > 0.0 and not _dog.is_empty():
				drdir = 1.0 if float(_dog["x"]) > drx else -1.0
			dr["dir"] = drdir
			var drnx := drx + drdir * 125.0 * em * delta
			if not _in_pit(drnx + drdir * 44.0) and not _in_span(drnx + drdir * 44.0, _water):
				drx = drnx
			dr["t"] = float(dr["t"]) - delta
			if float(dr["t"]) <= 0.0:
				dr["state"] = "climb"
		elif drst == "climb":
			drx = move_toward(drx, float(dr["home"]), 130.0 * delta)
			dry = move_toward(dry, 430.0, 190.0 * delta)
			if dry <= 434.0 and absf(drx - float(dr["home"])) < 8.0:
				dr["state"] = "hang"
		dr["x"] = drx
		dr["y"] = dry
		var drspr := dr["spr"] as AnimatedSprite2D
		drspr.position = Vector2(drx, dry)
		var drwant := "hang" if (drst == "hang" or drst == "shake" or drst == "climb") else ("fall" if drst == "fall" else "crawl")
		if drspr.animation != drwant:
			drspr.play(drwant)
		drspr.flip_h = drst == "crawl" and float(dr["dir"]) < 0.0
		(dr["thread"] as Line2D).points = PackedVector2Array([Vector2(float(dr["home"]), 40), Vector2(drx, dry - 66)])
		if _alive and not _won and not _frozen and float(dr.get("distract_t", 0.0)) <= 0.0 \
				and (drst == "fall" or drst == "crawl") and _overlap(drx, dry, 52.0, 54.0):
			_die()
	# v0.14.0 phase 3: spitters — rooted plant-beasts that inflate
	# (telegraph) then lob an acid glob in an arc at the hero
	for sp in _spitters:
		if not bool(sp["alive"]):
			continue
		if float(sp.get("distract_t", 0.0)) > 0.0:
			sp["distract_t"] = float(sp["distract_t"]) - delta
		var spx := float(sp["x"])
		var spdxp := _px - spx
		var spst := String(sp["state"])
		sp["cd"] = maxf(float(sp.get("cd", 0.0)) - delta, 0.0)
		if spst == "idle":
			# v0.14.1: rooted — turning to face a hero behind it is SLOW,
			# so the tree route gives a real window to kill it from behind
			if _alive and not _frozen and spdxp * float(sp["dir"]) < 0.0 and absf(spdxp) < 640.0:
				sp["turn_t"] = float(sp.get("turn_t", 0.0)) + delta
				if float(sp["turn_t"]) > 1.15:
					sp["dir"] = -float(sp["dir"])
					sp["turn_t"] = 0.0
					sp["cd"] = maxf(float(sp["cd"]), 0.7)
			else:
				sp["turn_t"] = maxf(float(sp.get("turn_t", 0.0)) - delta, 0.0)
			if _alive and not _frozen and spdxp * float(sp["dir"]) > 150.0 and absf(spdxp) < 640.0 \
					and absf(_feet - GROUND_Y) < 300.0 and float(sp["cd"]) <= 0.0 \
					and not _spitter_crossing_safe(spx):
				sp["state"] = "inflate"
				sp["t"] = 0.55
				(sp["mark"] as Node2D).visible = true
		elif spst == "inflate" and _spitter_crossing_safe(spx) \
				and float(sp.get("distract_t", 0.0)) <= 0.0:
			# hero reached the tree/branch: swallow the glob, no shot
			sp["state"] = "idle"
			sp["cd"] = maxf(float(sp["cd"]), 0.9)
			(sp["mark"] as Node2D).visible = false
		elif spst == "inflate":
			if float(sp.get("distract_t", 0.0)) > 0.0 and not _dog.is_empty() \
					and (float(_dog["x"]) - spx) * float(sp["dir"]) > 0.0:
				pass  # already facing the distracting dog
			elif _alive and spdxp * float(sp["dir"]) > 0.0:
				pass  # rooted: aim stays on the front side only
			sp["t"] = float(sp["t"]) - delta
			if float(sp["t"]) <= 0.0:
				sp["state"] = "idle"
				sp["cd"] = 2.4
				(sp["mark"] as Node2D).visible = false
				# lob the glob at the hero (or the distracting dog)
				var tx := _px
				var ty := _feet - 80.0
				if float(sp.get("distract_t", 0.0)) > 0.0 and not _dog.is_empty():
					tx = float(_dog["x"])
					ty = GROUND_Y - 40.0
				if (tx - spx) * float(sp["dir"]) < 0.0:
					tx = spx + float(sp["dir"]) * 420.0
					ty = GROUND_Y - 80.0
				var sx0 := spx + float(sp["dir"]) * 66.0
				var sy0 := GROUND_Y - 128.0
				var flight: float = clampf(absf(tx - sx0) / 430.0, 0.55, 1.5)
				var gvx := (tx - sx0) / flight
				var gvy := (ty - sy0 - 0.5 * 1500.0 * flight * flight) / flight
				var gnode := Node2D.new()
				_poly(gnode, _circle(15.0), Color(0.35, 0.85, 0.3, 0.95))
				_poly(gnode, _circle(7.0, -4.0, -4.0), Color(0.65, 1.0, 0.55, 0.95))
				gnode.position = Vector2(sx0, sy0)
				_dyn.add_child(gnode)
				_globs.append({ "x": sx0, "y": sy0, "vx": gvx, "vy": gvy, "node": gnode, "life": 3.0 })
				_play("spitter_spit")
		var spspr := sp["spr"] as AnimatedSprite2D
		spspr.flip_h = float(sp["dir"]) < 0.0
		var spwant := "spit" if spst == "inflate" else "idle"
		if spspr.animation != spwant:
			spspr.play(spwant)
		if _alive and not _won and not _frozen and float(sp.get("distract_t", 0.0)) <= 0.0 and _overlap(spx, GROUND_Y - 90.0, 56.0, 80.0):
			_die()
	# acid globs in flight
	for gi in range(_globs.size() - 1, -1, -1):
		var gl: Dictionary = _globs[gi]
		gl["vy"] = float(gl["vy"]) + 1500.0 * delta
		gl["x"] = float(gl["x"]) + float(gl["vx"]) * delta
		gl["y"] = float(gl["y"]) + float(gl["vy"]) * delta
		gl["life"] = float(gl["life"]) - delta
		(gl["node"] as Node2D).position = Vector2(float(gl["x"]), float(gl["y"]))
		var gl_dead := float(gl["life"]) <= 0.0
		# v0.14.2: globs splat on the spitter-tree branch instead of
		# arcing through it onto the crossing hero
		if float(gl["vy"]) > 0.0 and float(gl["y"]) >= GROUND_Y - 346.0 \
				and float(gl["y"]) <= GROUND_Y - 296.0:
			for sp2 in _spitters:
				if float(gl["x"]) > float(sp2["x"]) - 430.0 and float(gl["x"]) < float(sp2["x"]) + 230.0:
					_play("spitter_splat", 0.8)
					gl_dead = true
		if gl_dead:
			pass
		elif float(gl["y"]) >= GROUND_Y - 8.0:
			_play("spitter_splat")
			gl_dead = true
		elif _alive and not _won and not _frozen and _overlap(float(gl["x"]), float(gl["y"]), 22.0, 22.0):
			gl_dead = true
			if _on_any_spitter_crossing():
				_play("spitter_splat", 0.8)  # branch cover: splat, no hit
			else:
				_die()
		if gl_dead:
			(gl["node"] as Node2D).queue_free()
			_globs.remove_at(gi)
	_update_dog(delta)
	_update_butterflies(delta)
	_update_cave(delta, dir)
	if _ch4:
		_update_ch4(delta, dir)
		_update_ch4x(delta, dir)
	if _mtn:
		_update_mountain(delta)
	# camera + parallax + fog (v0.6: dead zone + lookahead — the hero walks in the world)
	var want := _cam.position.x
	if _boss_cut > 0:
		want = clampf(_px * 0.45 + float(_boss.get("x", _px)) * 0.55, 960.0, _world_w - 960.0)
	elif not _boss.is_empty() and bool(_boss.get("active", false)):
		want = clampf(_px * 0.55 + float(_boss["x"]) * 0.45, 960.0, _world_w - 960.0)
	elif _rescue_stage > 0:
		want = 3650.0
	else:
		var focus_x := _px
		if not _ch4x.is_empty() and bool(_ch4x.get("dog_control", false)) and not _dog.is_empty():
			focus_x = float(_dog["x"])
		if focus_x > _cam.position.x + 260.0:
			want = focus_x - 260.0 + _face * 30.0
		elif focus_x < _cam.position.x - 260.0:
			want = focus_x + 260.0 + _face * 30.0
	var cam_x: float = clampf(want, 960.0, _world_w - 960.0)
	_cam.position.x = lerpf(_cam.position.x, cam_x, delta * 2.6)
	var cam_y := 1075.0 if _in_cave else 540.0
	if not _descent.is_empty():
		cam_y = clampf(_feet - 430.0, 540.0, 1180.0)
	_cam.position.y = lerpf(_cam.position.y, cam_y, delta * 2.6)
	for l in _layers:
		# v0.13.0 fix (Muhammad's screenshot): the old offset
		# (-cam*f + 960*f) scrolled the background FASTER than the world
		# (1+f) and the tiles ran out mid-level, leaving bare sky patches
		# and hard layer edges. Correct parallax: shift the layer WITH
		# the camera by (1-f) so it appears to scroll at f of world speed.
		(l["node"] as Node2D).position.x = (_cam.position.x - 960.0) * (1.0 - float(l["f"]))
	# gate trigger (39: butterflies first; 40: escape stage first)
	var gate_ready := true
	if String(_cfg.get("mech", "")) == "butterfly" and (_bfly.is_empty() or not bool(_bfly.get("freed", false))):
		gate_ready = false
	if bool(_cfg.get("final", false)):
		var fin: Dictionary = _ch4x.get("final", {})
		gate_ready = String(fin.get("stage", "")) == "escape"
	if _alive and not _won and not _rescue and not _in_gate and _px >= _end_x and gate_ready:
		_open_gate()
	# v0.20.0: fate+riddle gate at the boss arena mouth (once, persisted)
	if _alive and not _won and not _in_gate and bool(_cfg.get("boss", false)) \
			and not Save.boss_gate_done and _px >= BOSS_GATE_X - 40.0 and _boss_cut == 0:
		_boss_gate = true
		_open_gate()

## v0.22.1 (Muhammad's screenshot: seated rower AND standing hero both
## visible in the boat): ONE invariant, re-applied every frame and on
## every path, derived from state — never from a caller's argument.
##   aboard & not drowning -> row/oar/boat-dog visible, hero hidden
##   drowning              -> hero/row/oar hidden (drown sprite shows)
##   otherwise             -> hero visible, row/oar/boat-dog hidden
## The bug: heart-continue respawn set _hero.visible=true while _aboard
## stayed true, so the next frame teleported him back into the boat
## standing next to his seated self.
func _sync_aboard_visuals() -> void:
	var seated := _aboard and not _drowning
	if _row_spr != null and is_instance_valid(_row_spr):
		_row_spr.visible = seated
	if _oar_spr != null and is_instance_valid(_oar_spr):
		_oar_spr.visible = seated
	if _hero != null and is_instance_valid(_hero):
		_hero.visible = not seated and not _drowning
	var has_dog := not _dog.is_empty()
	if _boat_dog_spr != null and is_instance_valid(_boat_dog_spr):
		_boat_dog_spr.visible = seated and has_dog
	if has_dog and _dog.get("node") != null and is_instance_valid(_dog["node"]):
		(_dog["node"] as Node2D).visible = not seated
		if seated:
			_dog["mode"] = "follow"

## v0.12.0: show/hide the seated rowing hero vs the standing hero.
## Kept for call sites; state (_aboard/_drowning) is the source of truth.
func _set_aboard_visuals(_on: bool) -> void:
	_sync_aboard_visuals()

## v0.12.0: falling into deep water no longer kills instantly — the hero
## struggles and sinks for ~1.7s (arms flailing, ripples spreading), then
## the normal death/respawn sequence runs. Death counting is unchanged.
func _start_drown(at_y := WATER_Y) -> void:
	if _drowning or not _alive or _frozen:
		return
	_release_grab()
	_aboard = false
	_set_aboard_visuals(false)
	_drowning = true
	_drown_t = 0.0
	_alive = false
	_vx = 0.0
	_vy = 0.0
	_play("splash")
	_sync_aboard_visuals()
	_drown_spr.visible = true
	_drown_spr.modulate.a = 1.0
	_drown_spr.flip_h = _face < 0.0
	_drown_spr.play("drown")
	_drown_y = at_y
	_drown_spr.position = Vector2(_px, at_y - 6.0)
	_spawn_ripple(_px, at_y + 14.0, 1.4)
	_spawn_ripple(_px, at_y + 20.0, 1.0)

func _update_drown(delta: float) -> void:
	_drown_t += delta
	var t := _drown_t
	var sink := clampf((t - 0.55) / 1.05, 0.0, 1.0)
	sink = sink * sink * (3.0 - 2.0 * sink)
	var bob := sin(t * 7.0) * 4.0 * (1.0 - sink)
	_drown_spr.position = Vector2(_px, _drown_y - 6.0 + bob + sink * 58.0)
	_drown_spr.rotation = sin(t * 3.4) * 0.14 * (1.0 - sink)
	_drown_spr.modulate.a = 1.0 - clampf((t - 1.25) / 0.45, 0.0, 1.0)
	_wake_t -= delta
	if _wake_t <= 0.0 and t < 1.45:
		_wake_t = 0.3
		_spawn_ripple(_px + randf_range(-26.0, 26.0), _drown_y + 14.0, 1.1)
	if t >= 1.7:
		_drowning = false
		_aboard = false
		_drown_spr.visible = false
		_sync_aboard_visuals()
		_die(true)

## v0.12.0: expanding fading ellipse ripples (boat wake + drowning rings).
func _spawn_ripple(x: float, y: float, sc: float) -> void:
	var ln := Line2D.new()
	ln.width = 3.0
	ln.default_color = Color(0.85, 0.95, 1.0, 0.55)
	var pts := PackedVector2Array()
	for i in 25:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a) * 30.0, sin(a) * 7.0))
	ln.points = pts
	ln.position = Vector2(x, y)
	ln.scale = Vector2(sc, sc)
	_dyn.add_child(ln)
	_ripples.append({ "node": ln, "t": 0.0, "sc": sc })

func _update_ripples(delta: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		var r: Dictionary = _ripples[i]
		r["t"] = float(r["t"]) + delta
		var t := float(r["t"])
		var ln := r["node"] as Line2D
		if not is_instance_valid(ln) or t > 0.9:
			if is_instance_valid(ln):
				ln.queue_free()
			_ripples.remove_at(i)
			continue
		var k := 1.0 + t * 2.6
		ln.scale = Vector2(float(r["sc"]) * k, float(r["sc"]) * k)
		ln.default_color.a = 0.55 * (1.0 - t / 0.9)

func _die(force := false) -> void:
	if _frozen or _drowning:
		return
	if _invuln_t > 0.0 and not force:
		return  # heart-continue grace: same enemy cannot chain-kill
	if _power_t > 0.0 and not force and _feet <= 1300.0:
		return  # butterfly power: invincible (pits/water still count)
	if not _alive and not force:
		return
	_release_grab()
	_alive = false
	# v0.22.0 (Muhammad): hearts are spare lives — a fatal hit spends
	# ONE heart and the hero CONTINUES at the last safe ground where he
	# died (pit/water: the edge before it), NOT the level start. Only
	# when hearts are exhausted does the old rule apply.
	_last_death_used_heart = Save.consume_heart()
	if _last_death_used_heart:
		_sync_hearts(true)
		if Save.hearts > 0:
			_show_float_text(_tr("heart_lost"))
		_persist_resume()
	else:
		_deaths += 1
		_sync_hearts()
		if _deaths < 3:
			_persist_resume()
	if not _last_death_used_heart and _deaths >= 3:
		# Level-failure transition interstitial (gated in Ads; no gameplay ads).
		Ads.set_gameplay_active(false)
		Ads.context = "menu"
		Ads.try_interstitial("level_failure")
		Ads.set_context("gameplay")
	_hero.play("hurt")
	_play("pop", 0.6)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.22)
	tw.tween_callback(_respawn)
	tw.tween_property(_fade, "color:a", 0.0, 0.6)

func _respawn() -> void:
	if _last_death_used_heart:
		# v0.22.0: continue in place at last safe ground — level, enemies,
		# dog and progress untouched; brief invulnerability to walk away
		_last_death_used_heart = false
		# v0.22.1: death while aboard must NOT respawn still aboard —
		# safe ground is never recorded aboard, so he continues ashore
		# as the standing hero and the seated rower/oar hide.
		_aboard = false
		_drowning = false
		_boat_vx = 0.0
		_px = _safe_x
		_feet = _safe_feet
		_in_cave = _safe_cave
		_vx = 0.0
		_vy = 0.0
		_on_floor = true
		_support = "cave" if _in_cave else "ground"
		_alive = true
		_invuln_t = 1.6
		_sync_aboard_visuals()
		if _cave_dark != null and is_instance_valid(_cave_dark):
			var dark_on := _in_cave or _ch4_dark
			_cave_dark.visible = dark_on
			_cave_glow.visible = dark_on
			_cave_dark.modulate.a = 1.0 if dark_on else 0.0
			_cave_glow.modulate.a = 1.0 if dark_on else 0.0
		if not _dog.is_empty():
			_dog["x"] = _px - _face * 105.0
			_dog["y"] = _feet
			_dog["mode"] = "follow"
	elif _deaths >= 3 and not bool(_cfg.get("final", false)):
		# v0.6: three deaths restart the whole level (never on the final)
		_load_level(_level_idx)
	elif _ckpt_enabled() and _ckpt_on:
		_deaths = 0 if _deaths >= 3 else _deaths
		_load_level(_level_idx, _ckpt_x, true)
	else:
		_load_level(_level_idx, -1.0, true)

# ---------------------------------------------------------------- chapter 4 levels 32-40 (v0.23.0)
## Distinct mechanics per level, built on the existing systems: timed
## echo platforms (32), true/false voices (33), river currents (34),
## charger-vs-crystal walls (35), vertical well (36), player-controls-dog
## burrow (37), rising-water route choice (38), quiet butterflies (39),
## and the final cocoon nest with mercy/kill + 3 endings (40).

func _ckpt_enabled() -> bool:
	# Final level: checkpoints on every difficulty (never a full restart);
	# difficulty instead scales timers/enemy speed (see _diff mult).
	return bool(_diff.get("ckpt", false)) or bool(_cfg.get("final", false))

func _setup_checkpoints(start_override: float) -> void:
	_ckpts = []
	for c in _cfg.get("checkpoints", []):
		_ckpts.append([float(c[0]), float(c[1])])
	if _ckpts.is_empty():
		_ckpt_x = BOSS_CKPT_X if bool(_cfg.get("boss", false)) else _world_w * 0.5
		_ckpt_y = GROUND_Y
		_ckpt_on = start_override >= _ckpt_x
		return
	_ckpt_x = float(_cfg["start_x"])
	_ckpt_y = GROUND_Y
	_ckpt_on = false
	for c in _ckpts:
		if start_override >= float(c[0]):
			_ckpt_x = float(c[0])
			_ckpt_y = float(c[1])
			_ckpt_on = true

func _update_checkpoints() -> void:
	if not _ckpt_enabled() or _ckpts.is_empty():
		return
	for c in _ckpts:
		if _px >= float(c[0]) and float(c[0]) > _ckpt_x:
			_ckpt_x = float(c[0])
			_ckpt_y = float(c[1])
			_ckpt_on = true
			_persist_resume()
			_play("diamond", 1.3)
			if bool(_cfg.get("final", false)):
				Save.final_checkpoint = _final_stage_name_for_x(_ckpt_x)
				Save.save_game()

func _final_stage_name_for_x(x: float) -> String:
	if x >= 7300.0:
		return "escape"
	if x >= 5700.0:
		return "nest"
	if x >= 4500.0:
		return "crystal"
	if x >= 2300.0:
		return "voices"
	return ""

func _crystal_cluster(parent: Node, x: float, y: float, big := 1.0) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(x, y)
	parent.add_child(n)
	var cols := [Color(0.35, 0.8, 1.0, 0.95), Color(0.55, 0.92, 1.0, 0.95), Color(0.25, 0.6, 0.95, 0.9)]
	for i in 5:
		var h := (70.0 + float(i % 3) * 46.0) * big
		var bx := (float(i) - 2.0) * 30.0 * big
		_poly(n, PackedVector2Array([Vector2(bx - 15 * big, 0), Vector2(bx + 15 * big, 0),
			Vector2(bx + 5 * big, -h), Vector2(bx - 6 * big, -h * 0.72)]), cols[i % 3])
	var glow := Sprite2D.new()
	glow.texture = _radial_tex(Color(0.45, 0.85, 1.0, 0.5), Color(0.45, 0.85, 1.0, 0.0))
	glow.position = Vector2(0, -60 * big)
	glow.scale = Vector2(1.3, 1.3) * big
	n.add_child(glow)
	return n

func _voice_node(x: float, warm: bool) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(x, GROUND_Y - 260.0)
	n.z_index = 44
	_dyn.add_child(n)
	var col := Color(1.0, 0.82, 0.45, 0.95) if warm else Color(0.62, 0.78, 1.0, 0.9)
	var glow := Sprite2D.new()
	glow.texture = _radial_tex(Color(col.r, col.g, col.b, 0.55), Color(col.r, col.g, col.b, 0.0))
	glow.scale = Vector2(1.5, 1.5)
	n.add_child(glow)
	# voice waves: concentric arcs + a small Luli-like silhouette head
	for i in 3:
		var ring := Line2D.new()
		ring.width = 4.0
		ring.default_color = Color(col.r, col.g, col.b, 0.85 - float(i) * 0.2)
		var pts := PackedVector2Array()
		for k in 25:
			var a := -0.9 + float(k) / 24.0 * 1.8
			pts.append(Vector2(cos(a) * (34.0 + float(i) * 24.0), sin(a) * (34.0 + float(i) * 24.0)))
		ring.points = pts
		n.add_child(ring)
	_poly(n, _circle(17.0, -6.0, -8.0), col)
	_poly(n, PackedVector2Array([Vector2(-22, 34), Vector2(10, 34), Vector2(-2, 2), Vector2(-16, 2)]), col)
	return n

func _build_ch4x() -> void:
	_ch4x = { "mech": String(_cfg.get("mech", "")), "voices": [], "walls": [],
		"dog_control": false, "burrow": {}, "route": "", "globs": [],
		"final": {}, "route_heart": {}, "hinted": false }
	if not _ch4:
		return
	# true/false voice markers + scent trail for the true voice
	for v in _cfg.get("voices", []):
		var vx := float(v[0])
		var warm := bool(v[1])
		var node := _voice_node(vx, warm)
		if warm:
			for i in 6:
				_poly(_dyn, _circle(7.0, vx - 260.0 + float(i) * 52.0, GROUND_Y - 14.0, 0.5),
					Color(1.0, 0.82, 0.45, 0.75))
		_ch4x["voices"].append({ "x": vx, "warm": warm, "done": false, "node": node })
	# crystal walls (block ground route; mercy route goes over the top)
	for wx in _cfg.get("crystal_walls", []):
		var node := Node2D.new()
		node.position = Vector2(float(wx), GROUND_Y)
		node.z_index = 6
		_dyn.add_child(node)
		for i in 7:
			var h := 300.0 - absf(float(i) - 3.0) * 26.0
			var bx := (float(i) - 3.0) * 26.0
			_poly(node, PackedVector2Array([Vector2(bx - 17, 0), Vector2(bx + 17, 0),
				Vector2(bx + 6, -h), Vector2(bx - 7, -h * 0.78)]),
				Color(0.4, 0.85, 1.0, 0.96) if i % 2 == 0 else Color(0.6, 0.94, 1.0, 0.96))
		var glow := Sprite2D.new()
		glow.texture = _radial_tex(Color(0.45, 0.85, 1.0, 0.55), Color(0.45, 0.85, 1.0, 0.0))
		glow.position = Vector2(0, -150)
		glow.scale = Vector2(1.8, 2.2)
		node.add_child(glow)
		_ch4x["walls"].append({ "x": float(wx), "broken": false, "node": node })
	# river current arrows
	for cz in _cfg.get("currents", []):
		var x1 := float(cz[0])
		var x2 := float(cz[1])
		var force := float(cz[2])
		var ax := x1 + 120.0
		while ax < x2 - 60.0:
			var n := Node2D.new()
			n.position = Vector2(ax, WATER_Y + 34.0)
			n.z_index = 5
			_dyn.add_child(n)
			var d := signf(force)
			_poly(n, PackedVector2Array([Vector2(-34 * d, -9), Vector2(18 * d, -9),
				Vector2(18 * d, -20), Vector2(46 * d, 0), Vector2(18 * d, 20),
				Vector2(18 * d, 9), Vector2(-34 * d, 9)]),
				Color(0.75, 0.93, 1.0, 0.8))
			ax += 260.0
	# dog burrow: low tunnel mouth, key inside, crystal/wood gate
	var bur: Array = _cfg.get("burrow", [])
	if bur.size() == 3:
		var bx := float(bur[0])
		var gx := float(bur[1])
		var kx := float(bur[2])
		var tunnel := Node2D.new()
		tunnel.position = Vector2((bx + gx) * 0.5, GROUND_Y)
		tunnel.z_index = 3
		_dyn.add_child(tunnel)
		var tw := gx - bx
		_rect(tunnel, -tw * 0.5, -118.0, tw, 26.0, Color(0.16, 0.13, 0.1))
		_rect(tunnel, -tw * 0.5, -118.0, tw, 7.0, Color(0.45, 0.38, 0.26))
		for i in int(tw / 90.0):
			_poly(tunnel, PackedVector2Array([Vector2(-tw * 0.5 + float(i) * 90.0, -118),
				Vector2(-tw * 0.5 + float(i) * 90.0 + 45, -152),
				Vector2(-tw * 0.5 + float(i) * 90.0 + 90, -118)]), Color(0.2, 0.17, 0.13))
		var key := Node2D.new()
		key.position = Vector2(kx, GROUND_Y - 42.0)
		key.z_index = 44
		_dyn.add_child(key)
		_poly(key, _circle(17.0, -18.0, 0.0), Color(1.0, 0.82, 0.3))
		_poly(key, _circle(9.0, -18.0, 0.0), Color(0.08, 0.07, 0.05))
		_rect(key, -4.0, -5.0, 48.0, 10.0, Color(1.0, 0.82, 0.3))
		_rect(key, 30.0, 4.0, 9.0, 17.0, Color(1.0, 0.82, 0.3))
		_rect(key, 14.0, 4.0, 9.0, 13.0, Color(1.0, 0.82, 0.3))
		var gate := Node2D.new()
		gate.position = Vector2(gx, GROUND_Y)
		gate.z_index = 6
		_dyn.add_child(gate)
		for i in 6:
			_rect(gate, -30.0 + float(i) * 12.0, -300.0, 7.0, 300.0, Color(0.5, 0.55, 0.66))
		_rect(gate, -36.0, -308.0, 72.0, 12.0, Color(0.4, 0.44, 0.54))
		_poly(gate, _circle(20.0, 0.0, -150.0), Color(1.0, 0.82, 0.3))
		_poly(gate, _circle(10.0, 0.0, -150.0), Color(0.1, 0.09, 0.06))
		_ch4x["burrow"] = { "x": bx, "gate_x": gx, "key_x": kx, "key": key,
			"gate": gate, "has_key": false, "open": false, "started": false }
	# lower-route heart (final level river route)
	var rh: Array = _cfg.get("route_heart", [])
	if rh.size() == 2:
		var hn := Node2D.new()
		hn.position = Vector2(float(rh[0]), float(rh[1]))
		hn.z_index = 44
		_dyn.add_child(hn)
		_poly(hn, _circle(21.0, -14.0, -10.0), Color(0.95, 0.32, 0.4))
		_poly(hn, _circle(21.0, 14.0, -10.0), Color(0.95, 0.32, 0.4))
		_poly(hn, PackedVector2Array([Vector2(-32, -2), Vector2(32, -2), Vector2(0, 42)]), Color(0.9, 0.26, 0.36))
		_ch4x["route_heart"] = { "x": float(rh[0]), "y": float(rh[1]), "node": hn, "got": false }
	if bool(_cfg.get("final", false)):
		_build_final_nest()

func _build_final_nest() -> void:
	# cocoon with Luli visible inside, hanging over the nest
	_cocoon = Node2D.new()
	_cocoon.position = Vector2(6600, 620)
	_cocoon.z_index = 8
	_dyn.add_child(_cocoon)
	var cline := Line2D.new()
	cline.width = 4.0
	cline.default_color = Color(0.82, 0.86, 0.95, 0.95)
	cline.points = PackedVector2Array([Vector2(-120, -420), Vector2(0, -70), Vector2(120, -420), Vector2(0, -70), Vector2(0, -460)])
	_cocoon.add_child(cline)
	var chalo := Sprite2D.new()
	chalo.texture = _radial_tex(Color(1.0, 0.8, 0.45, 0.55), Color(1.0, 0.8, 0.45, 0.0))
	chalo.scale = Vector2(1.6, 1.9)
	chalo.position = Vector2(0, 30)
	_cocoon.add_child(chalo)
	var cspr := AnimatedSprite2D.new()
	cspr.name = "spr"
	cspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var csf := SpriteFrames.new()
	csf.remove_animation("default")
	_add_anim(csf, "idle", "res://assets/luli/idle", "idle%d", 4, 5.0, true)
	_add_anim(csf, "reach", "res://assets/luli/reach", "reach%d", 6, 8.0, true)
	cspr.sprite_frames = csf
	cspr.scale = Vector2(2.2, 2.2)
	cspr.position = Vector2(0, 10)
	_cocoon.add_child(cspr)
	cspr.play("reach")
	_poly(_cocoon, _circle(66.0, 0, 34, 1.45), Color(0.74, 0.77, 0.86, 0.30))
	_poly(_cocoon, _circle(46.0, 0, 78, 1.3), Color(0.64, 0.67, 0.76, 0.34))
	for i in 6:
		_rect(_cocoon, -60.0, -24.0 + float(i) * 36.0, 120.0, 8.0, Color(0.86, 0.89, 0.96, 0.7))
	# freed Luli (follows during the escape)
	_luli_fig = Node2D.new()
	_luli_fig.position = Vector2(6600, GROUND_Y)
	_luli_fig.z_index = 9
	_dyn.add_child(_luli_fig)
	var lspr := AnimatedSprite2D.new()
	lspr.name = "spr"
	lspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var lsf := SpriteFrames.new()
	lsf.remove_animation("default")
	_add_anim(lsf, "idle", "res://assets/luli/idle", "idle%d", 4, 5.0, true)
	_add_anim(lsf, "walk", "res://assets/luli/walk", "walk%d", 8, 9.0, true)
	_add_anim(lsf, "happy", "res://assets/luli/happy", "happy%d", 4, 7.0, true)
	lspr.sprite_frames = lsf
	lspr.scale = Vector2(2.6, 2.6)
	lspr.position = Vector2(0, -62)
	_luli_fig.add_child(lspr)
	_luli_fig.visible = false
	# wounded giant spider (sourced boss model, scarred/tinted)
	var root := Node2D.new()
	root.position = Vector2(6850, 800)
	root.z_index = 7
	_dyn.add_child(root)
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "idle", "res://assets/boss_spider", "idle%d", 12, 7.0, true)
	_add_anim(sf, "walk", "res://assets/boss_spider", "walk%d", 12, 13.0, true)
	_add_anim(sf, "attack", "res://assets/boss_spider", "attack%d", 10, 11.0, true)
	_add_anim(sf, "death", "res://assets/boss_spider", "death%d", 12, 7.0, false)
	spr.sprite_frames = sf
	spr.scale = Vector2(1.15, 1.15)
	spr.position = Vector2(0, -210)
	spr.modulate = Color(1.05, 0.82, 0.85)
	root.add_child(spr)
	spr.play("idle")
	# glowing red eyes so the wounded guardian reads in the dark
	for ex in [-46.0, -18.0, 18.0, 46.0]:
		_poly(root, _circle(7.0, ex, -128.0), Color(1.0, 0.22, 0.18, 0.95))
	var sac := Node2D.new()
	sac.position = Vector2(-30, 70)
	root.add_child(sac)
	var shalo := Sprite2D.new()
	shalo.texture = _radial_tex(Color(1.0, 0.72, 0.25, 0.8), Color(1.0, 0.72, 0.25, 0.0))
	shalo.scale = Vector2(1.2, 1.2)
	sac.add_child(shalo)
	_poly(sac, _circle(44.0, 0, 0, 0.82), Color(0.98, 0.62, 0.16))
	_poly(sac, _circle(29.0, -6, -8, 0.8), Color(1.0, 0.8, 0.32))
	_poly(sac, _circle(13.0, -10, -14), Color(1.0, 0.95, 0.72))
	var mark := _make_mark(root)
	mark.position = Vector2(150, -140)
	mark.scale = Vector2(2.6, 2.6)
	var shadow := Polygon2D.new()
	shadow.polygon = _circle(100.0, 0, 0, 0.22)
	shadow.color = Color(0.85, 0.16, 0.14, 0.0)
	shadow.position = Vector2(6850, GROUND_Y - 4)
	_dyn.add_child(shadow)
	# dawn exit glow at the far end
	var dawn := Sprite2D.new()
	dawn.texture = _radial_tex(Color(1.0, 0.8, 0.45, 0.95), Color(1.0, 0.65, 0.3, 0.0))
	dawn.position = Vector2(_end_x + 160.0, GROUND_Y - 320.0)
	dawn.scale = Vector2(4.2, 3.6)
	dawn.z_index = 2
	_dyn.add_child(dawn)
	_poly(_dyn, _circle(120.0, _end_x + 160.0, GROUND_Y - 320.0), Color(1.0, 0.88, 0.55, 0.9))
	var mult := float(_diff.get("mult", 1.0))
	_ch4x["final"] = { "stage": "approach", "x": 6850.0, "y": 800.0, "face": -1.0,
		"node": root, "spr": spr, "sac": sac, "mark": mark, "shadow": shadow,
		"sac_hp": 3, "threads": 3, "t": 0.0, "atk_cd": 2.4 / mult,
		"dog_web_hp": 0, "dog_web": null, "mercy": "", "luli_free": false,
		"dog_free": true, "anim": "idle" }
	_hud.set("boss_frac", -1.0)

func _final_restore(start_override: float) -> void:
	if not bool(_cfg.get("final", false)) or _ch4x.is_empty():
		return
	var f: Dictionary = _ch4x["final"]
	if f.is_empty():
		return
	if start_override >= 7300.0:
		# after-freeing/escape checkpoint: Luli + dog free, choice kept
		f["stage"] = "escape"
		f["luli_free"] = true
		f["dog_free"] = true
		f["mercy"] = Save.mercy_choice if Save.mercy_choice != "" else "mercy"
		_cocoon.visible = false
		_luli_fig.visible = true
		_luli_fig.position = Vector2(_px - 90.0, GROUND_Y)
		(f["node"] as Node2D).visible = f["mercy"] == "mercy"
		(f["node"] as Node2D).position = Vector2(7150, 860)
		if not _rise.is_empty():
			_rise["active"] = true
			_rise["speed"] = 26.0 * float(_diff.get("mult", 1.0))
	elif start_override >= 5700.0:
		f["stage"] = "nest"

func _break_crystal(wall: Dictionary) -> void:
	if bool(wall["broken"]):
		return
	wall["broken"] = true
	var node := wall["node"] as Node2D
	_boom(Vector2(float(wall["x"]), GROUND_Y - 160.0))
	_spark(Vector2(float(wall["x"]), GROUND_Y - 240.0))
	_play("rumble", 0.8)
	_play("clank", 0.7)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "position:y", GROUND_Y + 260.0, 0.7)
	tw.tween_property(node, "modulate:a", 0.0, 0.7)
	_ch4_hint("hint_crystal_broken")
	if bool(_cfg.get("final", false)):
		Save.final_checkpoint = "crystal"
		Save.save_game()

func _ch4x_block(old_px: float, new_px: float) -> float:
	if _ch4x.is_empty():
		return new_px
	for wall in _ch4x.get("walls", []):
		if bool(wall["broken"]):
			continue
		var wx := float(wall["x"])
		if _feet > GROUND_Y - 300.0:
			if old_px <= wx and new_px > wx - 42.0:
				new_px = wx - 42.0
				_ch4_hint("hint_crystal")
			elif old_px >= wx and new_px < wx + 42.0:
				new_px = wx + 42.0
	var bur: Dictionary = _ch4x.get("burrow", {})
	if not bur.is_empty() and not bool(bur["open"]):
		var gx := float(bur["gate_x"])
		if old_px <= gx and new_px > gx - 42.0:
			new_px = gx - 42.0
	return new_px

func _current_force() -> float:
	if _boat.is_empty():
		return 0.0
	for cz in _cfg.get("currents", []):
		if float(_boat["x"]) > float(cz[0]) and float(_boat["x"]) < float(cz[1]):
			return float(cz[2]) * float(_diff.get("mult", 1.0))
	return 0.0

func _spawn_false_ghost(gx: float) -> void:
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add_anim(sf, "fly", "res://assets/ghost", "Ghost%d", 4, 7.0, true)
	spr.sprite_frames = sf
	spr.scale = Vector2(3.0, 3.0)
	spr.position = Vector2(gx, 830.0)
	_dyn.add_child(spr)
	spr.play("fly")
	_ghosts.append({ "x": gx, "y": 830.0, "home_y": 830.0, "cave": false,
		"alive": true, "chasing": false, "spr": spr, "spd": 0.0 })

func _update_dog_control(delta: float, dir: int) -> void:
	var bur: Dictionary = _ch4x["burrow"]
	_hero.play("idle")
	_hero.position = Vector2(_px, _feet)
	if _dog.is_empty():
		return
	var d := _dog
	var dx := float(d["x"]) + float(dir) * 330.0 * delta
	dx = clampf(dx, float(bur["x"]) - 60.0, float(bur["gate_x"]) + 40.0)
	d["x"] = dx
	if dir != 0:
		d["face"] = float(dir)
	var dy := GROUND_Y
	if _jump_buf > 0.0:
		_jump_buf = 0.0
		d["vy"] = -620.0
		d["air"] = true
	if bool(d.get("air", false)):
		d["vy"] = float(d.get("vy", 0.0)) + GRAVITY * delta
		d["y"] = float(d["y"]) + float(d["vy"]) * delta
		if float(d["y"]) >= GROUND_Y:
			d["y"] = GROUND_Y
			d["air"] = false
	else:
		d["y"] = dy
	if _attack_q:
		_attack_q = false
		_play_bark()
		_dirt_puff(dx + float(d["face"]) * 40.0)
	var fig := d["node"] as Node2D
	fig.position = Vector2(dx, float(d["y"]))
	fig.scale.x = float(d["face"])
	var want := "jump" if bool(d.get("air", false)) else ("run" if dir != 0 else "idle")
	if want != String(d.get("anim", "")):
		d["anim"] = want
		(d["spr"] as AnimatedSprite2D).play(want)
	# fetch the key, then bring it to the gate
	if not bool(bur["has_key"]) and absf(dx - float(bur["key_x"])) < 56.0:
		bur["has_key"] = true
		(bur["key"] as Node2D).visible = false
		_play("diamond", 1.2)
		_show_float_text(_tr("hint_burrow_key"))
	if bool(bur["has_key"]) and not bool(bur["open"]) and dx >= float(bur["gate_x"]) - 90.0:
		bur["open"] = true
		_ch4x["dog_control"] = false
		d["mode"] = "follow"
		var gate := bur["gate"] as Node2D
		var tw := create_tween()
		tw.tween_property(gate, "position:y", GROUND_Y - 320.0, 0.9)
		_play("clank")
		_play_bark()
		_show_float_text(_tr("hint_burrow_open"))

func _ending_for(light: int, mercy: bool) -> String:
	if mercy and light >= 22:
		return "dawn"
	if not mercy and light < 18:
		return "shadow"
	return "twilight"

func _show_ending() -> void:
	var f: Dictionary = _ch4x.get("final", {})
	var mercy := String(f.get("mercy", Save.mercy_choice)) == "mercy"
	var ending := _ending_for(Save.fate_light, mercy)
	Save.ending = ending
	Save.mercy_choice = "mercy" if mercy else "kill"
	Save.chapter4_done = true
	Save.unlocked = maxi(Save.unlocked, 40)
	Save.clear_resume()
	_chapter_done = true
	_gate_mode = "ending"
	_gate_layer.visible = true
	_in_gate = true
	_frozen = true
	_gate_title.text = _tr("ending_" + ending + "_title")
	_gate_question.text = _tr("ending_" + ending) + "\n\n" + _tr("ch4_done_l2")
	_gate_btns[0].text = _tr("gate_continue")
	_gate_btns[0].visible = true
	_gate_btns[1].visible = false
	_gate_btns[2].visible = false
	_play("sting")

func _final_free_luli() -> void:
	var f: Dictionary = _ch4x["final"]
	if bool(f["luli_free"]):
		return
	f["luli_free"] = true
	f["stage"] = "dog_capture"
	_cocoon.visible = false
	_luli_fig.visible = true
	_luli_fig.position = Vector2(6600, GROUND_Y)
	(_luli_fig.get_node("spr") as AnimatedSprite2D).play("happy")
	_play("sting")
	_boom(Vector2(6600, 700))
	# the wounded spider webs the dog — free him by shooting or reaching him
	f["dog_free"] = false
	f["dog_web_hp"] = 2
	if not _dog.is_empty():
		_dog["mode"] = "boss_captured"
		var web := Node2D.new()
		web.position = Vector2(float(_dog["x"]), GROUND_Y)
		web.z_index = 10
		_dyn.add_child(web)
		_poly(web, _circle(58.0, 0, -40, 1.1), Color(0.76, 0.79, 0.88, 0.42))
		for i in 5:
			_rect(web, -54.0, -92.0 + float(i) * 25.0, 108.0, 6.0, Color(0.88, 0.9, 0.96, 0.75))
		f["dog_web"] = web
		_play_bark()
	_show_float_text(_tr("hint_final_dog"))
	_hud.set("boss_frac", -1.0)

func _final_free_dog() -> void:
	var f: Dictionary = _ch4x["final"]
	if bool(f["dog_free"]):
		return
	f["dog_free"] = true
	f["stage"] = "choice"
	if f.get("dog_web") != null and is_instance_valid(f["dog_web"]):
		(f["dog_web"] as Node2D).queue_free()
	f["dog_web"] = null
	if not _dog.is_empty():
		_dog["mode"] = "follow"
	_play_bark()
	_show_float_text(_tr("hint_final_choice"))

func _final_begin_escape(mercy: bool) -> void:
	var f: Dictionary = _ch4x["final"]
	if String(f["stage"]) == "escape":
		return
	f["mercy"] = "mercy" if mercy else "kill"
	f["stage"] = "escape"
	Save.mercy_choice = String(f["mercy"])
	Save.final_checkpoint = "escape"
	Save.save_game()
	if mercy:
		(f["node"] as Node2D).position = Vector2(7150, 860)
		(f["spr"] as AnimatedSprite2D).play("idle")
	else:
		(f["spr"] as AnimatedSprite2D).play("death")
		_play("brute_die", 0.6)
		_boom(Vector2(float(f["x"]), 760))
	if not _rise.is_empty():
		_rise["active"] = true
		_rise["speed"] = 26.0 * float(_diff.get("mult", 1.0))
	_play("rumble", 0.6)
	_show_float_text(_tr("hint_final_escape"))

func _strike_ch4x() -> bool:
	if _ch4x.is_empty():
		return false
	# crystal wall: bullets spark off (teach the charger/mercy routes)
	for wall in _ch4x.get("walls", []):
		if not bool(wall["broken"]):
			var wdx: float = (float(wall["x"]) - _px) * _face
			if wdx > -40.0 and wdx < 360.0 and _feet > GROUND_Y - 320.0:
				_play("clank", 1.6)
				_spark(Vector2(float(wall["x"]) - _face * 40.0, _feet - 110.0))
				_ch4_hint("hint_crystal")
				return true
	if not bool(_cfg.get("final", false)):
		return false
	var f: Dictionary = _ch4x["final"]
	if f.is_empty():
		return false
	var stage := String(f["stage"])
	if stage == "dog_capture" and not _dog.is_empty():
		var ddx: float = (float(_dog["x"]) - _px) * _face
		if ddx > -60.0 and ddx < 520.0:
			f["dog_web_hp"] = int(f["dog_web_hp"]) - 1
			_play("hit", 1.1)
			_spark(Vector2(float(_dog["x"]), GROUND_Y - 70.0))
			if int(f["dog_web_hp"]) <= 0:
				_final_free_dog()
			return true
	if stage == "choice":
		var sdx2: float = (float(f["x"]) - _px) * _face
		if sdx2 > -80.0 and sdx2 < 560.0:
			_final_begin_escape(false)  # shooting the wounded spider = kill
			return true
		return false
	if stage != "nest":
		return false
	# nest choice by position: platform height -> cocoon threads,
	# ground -> glowing sac. Both free Luli; the sac path wounds it more.
	var cx: float = (6600.0 - _px) * _face
	if _feet <= 820.0 and cx > -80.0 and cx < 620.0:
		f["threads"] = int(f["threads"]) - 1
		_play("hit", 1.25)
		_spark(Vector2(6600, 600))
		_cocoon.position.y += 46.0
		_cocoon.modulate.a = 0.45 + 0.55 * float(int(f["threads"])) / 3.0
		if int(f["threads"]) <= 0:
			_final_free_luli()
		return true
	var sdx: float = (float(f["x"]) - _px) * _face
	if sdx > -80.0 and sdx < 620.0 and _feet > 820.0:
		f["sac_hp"] = int(f["sac_hp"]) - 1
		_play("hit", 0.75)
		_play("boss_screech", 0.85)
		_boom(Vector2(float(f["x"]) - 30.0, 870))
		_hud.set("boss_frac", float(int(f["sac_hp"])) / 3.0)
		if int(f["sac_hp"]) <= 0:
			(f["node"] as Node2D).position = Vector2(7050, 860)
			f["x"] = 7050.0
			_final_free_luli()
		return true
	return false

func _update_final(delta: float) -> void:
	var f: Dictionary = _ch4x["final"]
	if f.is_empty():
		return
	var stage := String(f["stage"])
	var mult := float(_diff.get("mult", 1.0))
	# Luli follows once free (escape companion, never left behind)
	if bool(f["luli_free"]) and _luli_fig != null and is_instance_valid(_luli_fig):
		var target := Vector2(_px - _face * 95.0, _feet)
		var lp := _luli_fig.position
		if lp.distance_to(target) > 900.0:
			lp = target
		else:
			lp = lp.move_toward(target, 430.0 * delta)
		_luli_fig.position = lp
		var lspr := _luli_fig.get_node("spr") as AnimatedSprite2D
		lspr.flip_h = target.x < lp.x
		var want := "walk" if lp.distance_to(target) > 24.0 else "happy"
		if lspr.animation != want:
			lspr.play(want)
	if stage == "approach":
		if _px > 5750.0:
			f["stage"] = "nest"
			_ch4_hint("hint_final_nest")
			_hud.set("boss_name", _tr("boss_name"))
			_hud.set("boss_frac", 1.0)
			_play("boss_screech", 0.8)
		return
	if stage == "dog_capture":
		if not _dog.is_empty() and absf(_px - float(_dog["x"])) < 86.0 and absf(_feet - GROUND_Y) < 80.0:
			_final_free_dog()
		return
	if stage == "choice":
		# walking past the wounded spider (to its right) = mercy
		if _px > float(f["x"]) + 260.0:
			_final_begin_escape(true)
		return
	if stage == "escape":
		if int(_time * 2.0) % 3 == 0 and randf() < delta * 0.7:
			_dirt_puff(_px + randf_range(-500.0, 700.0))
			_play("rumble", randf_range(0.6, 0.9))
		return
	if stage != "nest":
		return
	# wounded guardian: stalks, telegraphs a slam, spits web (roots only)
	f["t"] = float(f["t"]) + delta
	f["atk_cd"] = maxf(float(f["atk_cd"]) - delta, 0.0)
	var fx := float(f["x"])
	var dir_to := signf(_px - fx)
	if dir_to == 0.0:
		dir_to = -1.0
	f["face"] = dir_to
	var node := f["node"] as Node2D
	var spr := f["spr"] as AnimatedSprite2D
	var shadow := f["shadow"] as Polygon2D
	var mark := f["mark"] as Node2D
	if float(f["atk_cd"]) <= 0.0:
		# alternate slam telegraph and web spit by distance
		if absf(_px - fx) < 520.0:
			shadow.position.x = _px
			shadow.color.a = 0.55
			mark.visible = true
			spr.play("attack")
			f["atk_cd"] = 2.6 / mult
			var slam_x := _px
			var tw := create_tween()
			tw.tween_interval(0.75 / mult)
			tw.tween_callback(func() -> void:
				if is_instance_valid(shadow):
					shadow.color.a = 0.0
				if is_instance_valid(mark):
					mark.visible = false
				_play("rumble", 0.9)
				_dirt_puff(slam_x)
				if _alive and not _frozen and absf(_px - slam_x) < 92.0 and _feet > GROUND_Y - 90.0:
					_die())
		else:
			mark.visible = false
			spr.play("attack")
			f["atk_cd"] = 3.0 / mult
			var sx := fx + dir_to * 180.0
			var sy := 800.0
			var flight: float = clampf(absf(_px - sx) / 520.0, 0.55, 1.35)
			var gnode := Node2D.new()
			_poly(gnode, _circle(19.0), Color(0.85, 0.88, 0.95, 0.95))
			_poly(gnode, _circle(10.0, -5, -5), Color(0.96, 0.97, 1.0, 0.95))
			gnode.position = Vector2(sx, sy)
			gnode.z_index = 9
			_dyn.add_child(gnode)
			_ch4x["globs"].append({ "x": sx, "y": sy, "vx": (_px - sx) / flight,
				"vy": ((_feet - 70.0) - sy - 0.5 * 1500.0 * flight * flight) / flight,
				"node": gnode, "life": 3.0 })
			_play("spitter_spit", 0.8)
	else:
		var spd := 105.0 * mult
		fx = clampf(fx + dir_to * spd * delta, 6000.0, 7120.0)
		f["x"] = fx
		if spr.animation != "walk":
			spr.play("walk")
	node.position = Vector2(fx, 800.0 + sin(_time * 2.2) * 6.0)
	node.scale.x = dir_to
	if _alive and not _frozen and absf(_px - fx) < 150.0 and _feet > GROUND_Y - 170.0:
		_die()
	# web globs root, never kill
	for gi in range((_ch4x["globs"] as Array).size() - 1, -1, -1):
		var gl: Dictionary = _ch4x["globs"][gi]
		gl["vy"] = float(gl["vy"]) + 1500.0 * delta
		gl["x"] = float(gl["x"]) + float(gl["vx"]) * delta
		gl["y"] = float(gl["y"]) + float(gl["vy"]) * delta
		gl["life"] = float(gl["life"]) - delta
		(gl["node"] as Node2D).position = Vector2(float(gl["x"]), float(gl["y"]))
		var dead := float(gl["life"]) <= 0.0 or float(gl["y"]) >= GROUND_Y - 8.0
		if not dead and _alive and _overlap(float(gl["x"]), float(gl["y"]), 26.0, 26.0):
			_root_t = 1.3
			_play("spitter_splat", 0.9)
			dead = true
		if dead:
			(gl["node"] as Node2D).queue_free()
			(_ch4x["globs"] as Array).remove_at(gi)

func _update_ch4x(delta: float, _dir: int) -> void:
	if _ch4x.is_empty() or not _ch4:
		return
	var mech := String(_ch4x.get("mech", ""))
	_update_checkpoints()
	# one-time mechanic teaching hint on entry
	if not bool(_ch4x.get("hinted", false)) and _alive and _px > 700.0:
		_ch4x["hinted"] = true
		match mech:
			"echo":
				_ch4_hint("hint_echo_timed")
			"voices":
				_ch4_hint("hint_voices")
			"river":
				_ch4_hint("hint_current")
			"crystal":
				_ch4_hint("hint_crystal")
			"well":
				_ch4_hint("hint_well")
			"rise_routes":
				_ch4_hint("hint_rise_routes")
			"butterfly":
				_ch4_hint("hint_butterfly_calm")
			"final":
				_ch4_hint("hint_final_voices")
	# voices: false spawns a ghost and teaches; true = dog scent + warmth
	for v in _ch4x.get("voices", []):
		var node := v["node"] as Node2D
		if is_instance_valid(node):
			var pulse := 1.0 + sin(_time * 3.4 + float(v["x"]) * 0.01) * 0.12
			node.scale = Vector2(pulse, pulse)
			node.position.y = GROUND_Y - 260.0 + sin(_time * 1.8 + float(v["x"]) * 0.01) * 12.0
		if not bool(v["done"]) and _alive and not _frozen and _px > float(v["x"]) - 520.0:
			v["done"] = true
			if bool(v["warm"]):
				_play_bark()
				_show_float_text(_tr("hint_voice_true"))
				_spark(Vector2(float(v["x"]), GROUND_Y - 220.0))
			else:
				_spawn_false_ghost(float(v["x"]) + 320.0)
				_play("ghost_wail", 0.8)
				_show_float_text(_tr("hint_voice_false"))
	# burrow entry: hero waits, player controls the dog
	var bur: Dictionary = _ch4x.get("burrow", {})
	if not bur.is_empty() and not bool(bur["started"]) and not bool(bur["open"]) \
			and _alive and not _frozen and _px >= float(bur["x"]) - 120.0 and _px < float(bur["gate_x"]) and not _dog.is_empty():
		bur["started"] = true
		_ch4x["dog_control"] = true
		_px = float(bur["x"]) - 160.0
		_feet = GROUND_Y
		_vx = 0.0
		_dog["x"] = float(bur["x"]) + 40.0
		_dog["y"] = GROUND_Y
		_dog["mode"] = "burrow"
		_play_bark()
		_show_float_text(_tr("hint_burrow"))
	# route heart collect (river route)
	var rh: Dictionary = _ch4x.get("route_heart", {})
	if not rh.is_empty() and not bool(rh["got"]):
		(rh["node"] as Node2D).position.y = float(rh["y"]) + sin(_time * 2.6) * 10.0
		if _alive and absf(_px - float(rh["x"])) < 90.0 and absf(_feet - float(rh["y"])) < 170.0:
			rh["got"] = true
			(rh["node"] as Node2D).visible = false
			var added := Save.add_heart()
			_sync_hearts(true)
			_play("diamond", 1.25)
			_show_float_text(_tr("heart_get") if added else _tr("heart_full"))
	# rising-water route readout (38) + final route hint
	if mech == "rise_routes" and _px > 1500.0 and _px < 5400.0:
		_ch4x["route"] = "upper" if _feet <= 700.0 else "lower"
	if mech == "final" and _px > 2150.0 and _px < 2400.0:
		_ch4_hint("hint_final_routes")
	if bool(_cfg.get("final", false)):
		_update_final(delta)
