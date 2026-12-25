extends Node2D
## Screen-space UI for the walkable map: drawn with primitives only (no Controls).
## map.gd owns the state; this node only draws and hit-tests.

var font: Font
var t := 0.0
var enter_visible := false
var celebrate := false   # v0.8.0: chapter-1-complete banner
var celebrate2 := false  # v0.9.0: chapter-2-complete banner
var celebrate3 := false  # v0.18.0: chapter-3-complete banner
var celebrate4 := false  # v0.23.0: chapter-4-complete banner
var confirm_reset := false  # v0.18.3: reset-progress confirmation dialog

const ENTER_C := Vector2(1752, 892)
const ENTER_R := 88.0
# v0.18.1 (Muhammad): language selector at the TOP of the map as an
# explicit «العربية | English» pair (active one highlighted), intro
# replay top-left. The old bottom-corner buttons overlapped the
# gameplay JUMP/SHOOT circles whenever a HUD leaked over the map.
const LANG_AR_RECT := Rect2(1420, 28, 210, 62)
const LANG_EN_RECT := Rect2(1642, 28, 238, 62)
const INTRO_RECT := Rect2(40, 28, 210, 62)
const RESET_RECT := Rect2(40, 104, 250, 62)
const RESET_PANEL := Rect2(460, 300, 1000, 420)
const RESET_CONFIRM_RECT := Rect2(560, 570, 380, 92)
const RESET_CANCEL_RECT := Rect2(980, 570, 380, 92)
# v0.23.0 house ads (Masalla/Nator) — map/menu only, labelled «إعلان»,
# dismissible with the x; never shown during gameplay.
const HOUSE_RECT := Rect2(1240, 232, 560, 104)
const HOUSE_CLOSE_RECT := Rect2(1732, 238, 56, 56)

func _tr(key: String) -> String:
	return Data.s(key, Save.lang if Save.lang != "" else "ar")

func _style(bg: Color, border: Color, radius: int, bw := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb

func _text(txt: String, center: Vector2, size: int, color: Color) -> void:
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, center + Vector2(-w / 2.0, size * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _tablet_rect(i: int) -> Rect2:
	return Rect2(542 + i * 212, 150, 200, 56)

func _draw() -> void:
	if font == null:
		return
	_text(_tr("title"), Vector2(960, 84), 62, Color(0.95, 0.8, 0.4))
	# difficulty tablets
	for i in Data.DIFF_ORDER.size():
		var key: String = Data.DIFF_ORDER[i]
		var r := _tablet_rect(i)
		if key == Save.difficulty:
			draw_style_box(_style(Color(0.35, 0.26, 0.05, 0.95), Color(0.95, 0.8, 0.4), 14, 3), r)
			_text(_tr("diff_" + key), r.get_center(), 24, Color(1, 1, 1, 0.97))
		else:
			draw_style_box(_style(Color(0.05, 0.08, 0.16, 0.8), Color(1, 1, 1, 0.3), 14), r)
			_text(_tr("diff_" + key), r.get_center(), 24, Color(1, 1, 1, 0.85))
	# language selector (top-right) + intro replay (top-left)
	var cur := Save.lang if Save.lang != "" else "ar"
	for pair in [[LANG_AR_RECT, "العربية", "ar"], [LANG_EN_RECT, "English", "en"]]:
		var r: Rect2 = pair[0]
		if cur == String(pair[2]):
			draw_style_box(_style(Color(0.35, 0.26, 0.05, 0.95), Color(0.95, 0.8, 0.4), 14, 3), r)
			_text(String(pair[1]), r.get_center(), 26, Color(1, 1, 1, 0.97))
		else:
			draw_style_box(_style(Color(0.05, 0.08, 0.16, 0.8), Color(1, 1, 1, 0.3), 14), r)
			_text(String(pair[1]), r.get_center(), 26, Color(1, 1, 1, 0.85))
	if Save.test_unlock_all or Save.story_seen or Save.intro_seen:
		draw_style_box(_style(Color(0.05, 0.08, 0.16, 0.8), Color(1, 1, 1, 0.3), 14), INTRO_RECT)
		_text(_tr("intro_replay"), INTRO_RECT.get_center(), 26, Color(1, 1, 1, 0.9))
	# TEST BUILD badge: unmistakable, and explains tap-a-stone travel.
	if Save.test_unlock_all:
		var br := Rect2(640, 218, 560, 68)
		draw_style_box(_style(Color(0.03, 0.14, 0.16, 0.92), Color(0.45, 0.9, 1.0, 0.9), 14, 2), br)
		if Save.lang == "en":
			_text("TEST \u2022 ALL 40 LEVELS UNLOCKED", br.get_center() + Vector2(0, -12), 27, Color(0.75, 0.98, 1.0, 0.98))
			_text("Tap a level stone to jump to it", br.get_center() + Vector2(0, 20), 21, Color(1, 1, 1, 0.8))
		else:
			_text("TEST \u2022 كل المراحل الأربعين مفتوحة", br.get_center() + Vector2(0, -12), 27, Color(0.75, 0.98, 1.0, 0.98))
			_text("اضغط على حجر مرحلة للانتقال إليها", br.get_center() + Vector2(0, 20), 21, Color(1, 1, 1, 0.8))
	# v0.8.0: chapter-1-complete celebration panel
	if celebrate:
		var r := Rect2(360, 300, 1200, 330)
		draw_style_box(_style(Color(0.04, 0.06, 0.12, 0.96), Color(0.95, 0.8, 0.4), 22, 3), r)
		_text(_tr("ch1_done_title"), Vector2(960, 388), 46, Color(0.95, 0.8, 0.4))
		_text(_tr("ch1_done_l1"), Vector2(960, 462), 30, Color(1, 1, 1, 0.95))
		_text(_tr("ch1_done_l2"), Vector2(960, 518), 30, Color(1, 1, 1, 0.8))
		_text(_tr("tap_continue"), Vector2(960, 588), 24, Color(1, 1, 1, 0.55))
	# v0.9.0: chapter-2-complete celebration panel
	if celebrate2:
		var r := Rect2(360, 300, 1200, 330)
		draw_style_box(_style(Color(0.04, 0.06, 0.12, 0.96), Color(0.95, 0.8, 0.4), 22, 3), r)
		_text(_tr("ch2_done_title"), Vector2(960, 388), 46, Color(0.95, 0.8, 0.4))
		_text(_tr("ch2_done_l1"), Vector2(960, 462), 30, Color(1, 1, 1, 0.95))
		_text(_tr("ch2_done_l2"), Vector2(960, 518), 30, Color(1, 1, 1, 0.8))
		_text(_tr("tap_continue"), Vector2(960, 588), 24, Color(1, 1, 1, 0.55))
	# v0.18.0: chapter-3-complete celebration panel
	if celebrate3:
		var r := Rect2(360, 300, 1200, 330)
		draw_style_box(_style(Color(0.04, 0.06, 0.12, 0.96), Color(0.95, 0.8, 0.4), 22, 3), r)
		_text(_tr("ch3_done_title"), Vector2(960, 388), 46, Color(0.95, 0.8, 0.4))
		_text(_tr("ch3_done_l1"), Vector2(960, 462), 30, Color(1, 1, 1, 0.95))
		_text(_tr("ch3_done_l2"), Vector2(960, 518), 30, Color(1, 1, 1, 0.8))
		_text(_tr("tap_continue"), Vector2(960, 588), 24, Color(1, 1, 1, 0.55))
	if celebrate4:
		var r4 := Rect2(360, 300, 1200, 330)
		draw_style_box(_style(Color(0.04, 0.06, 0.12, 0.96), Color(0.95, 0.8, 0.4), 22, 3), r4)
		_text(_tr("ch4_done_title"), Vector2(960, 388), 46, Color(0.95, 0.8, 0.4))
		_text(_tr("ch4_done_l1"), Vector2(960, 462), 30, Color(1, 1, 1, 0.95))
		_text(_tr("ch4_done_l2"), Vector2(960, 518), 30, Color(1, 1, 1, 0.8))
		_text(_tr("tap_continue"), Vector2(960, 588), 24, Color(1, 1, 1, 0.55))
	# house ad card (bottom-right, clear of the enter button at 1752,892)
	var house := _house_ad()
	if not house.is_empty():
		draw_style_box(_style(Color(0.05, 0.09, 0.14, 0.94), Color(0.55, 0.85, 0.95, 0.85), 16, 2), HOUSE_RECT)
		var label := String(house["label_ar"] if Save.lang != "en" else house["label_en"])
		draw_style_box(_style(Color(0.95, 0.8, 0.4, 0.95), Color(0.95, 0.8, 0.4), 8, 1), Rect2(HOUSE_RECT.position + Vector2(14, 12), Vector2(86, 34)))
		_text(label, HOUSE_RECT.position + Vector2(57, 29), 22, Color(0.08, 0.06, 0.02))
		_text(String(house["name_ar"] if Save.lang != "en" else house["name_en"]), HOUSE_RECT.get_center() + Vector2(-30, 22), 30, Color(1, 1, 1, 0.97))
		_text("×", HOUSE_CLOSE_RECT.get_center(), 40, Color(1, 1, 1, 0.8))
	# v0.18.3: reset progress (top-left, under intro) + confirmation dialog
	draw_style_box(_style(Color(0.16, 0.05, 0.05, 0.85), Color(0.9, 0.45, 0.4, 0.75), 14), RESET_RECT)
	_text(_tr("reset_progress"), RESET_RECT.get_center(), 25, Color(1, 0.88, 0.85, 0.95))
	if confirm_reset:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.72))
		draw_style_box(_style(Color(0.04, 0.06, 0.12, 0.98), Color(0.95, 0.8, 0.4), 22, 3), RESET_PANEL)
		_text(_tr("reset_title"), Vector2(960, 400), 44, Color(0.95, 0.8, 0.4))
		_text(_tr("reset_body"), Vector2(960, 492), 27, Color(1, 1, 1, 0.92))
		draw_style_box(_style(Color(0.35, 0.08, 0.06, 0.98), Color(0.95, 0.5, 0.45), 16, 3), RESET_CONFIRM_RECT)
		_text(_tr("reset_confirm"), RESET_CONFIRM_RECT.get_center(), 29, Color(1, 1, 1, 0.98))
		draw_style_box(_style(Color(0.05, 0.08, 0.16, 0.95), Color(1, 1, 1, 0.4), 16, 2), RESET_CANCEL_RECT)
		_text(_tr("cancel"), RESET_CANCEL_RECT.get_center(), 29, Color(1, 1, 1, 0.95))
	# v0.22.0: dog freedom progress on the map (until the dog is freed)
	if not Save.test_unlock_all and not Save.dog_unlocked and Save.unlocked >= 11:
		var dn := 0
		for k in ["11", "13", "15"]:
			if Save.dog_pieces.has(k):
				dn += 1
		var dr := Rect2(44, 952, 560, 64)
		draw_style_box(_style(Color(0.05, 0.08, 0.16, 0.88), Color(0.95, 0.8, 0.4, 0.8), 14, 2), dr)
		for i in 3:
			var kc := Color(1.0, 0.82, 0.3) if i < dn else Color(1, 1, 1, 0.22)
			draw_circle(Vector2(96 + i * 54, 976), 14.0, kc)
			draw_rect(Rect2(93 + i * 54, 987, 6, 15), kc)
			draw_rect(Rect2(99 + i * 54, 995, 11, 5), kc)
		_text(_tr("dog_guide_map") % [dn], Vector2(420, 986), 25, Color(1, 0.95, 0.85, 0.97))
	# enter button
	if enter_visible:
		var pulse := 1.0 + sin(t * 3.2) * 0.035
		draw_circle(ENTER_C, ENTER_R * pulse + 10.0, Color(0.95, 0.8, 0.4, 0.13))
		draw_circle(ENTER_C, ENTER_R * pulse, Color(0.05, 0.07, 0.13, 0.88))
		draw_arc(ENTER_C, ENTER_R * pulse, 0.0, TAU, 48, Color(0.95, 0.8, 0.4, 0.95), 3.5, true)
		_text(_tr("enter"), ENTER_C, 40, Color(1, 1, 1, 0.97))

func _house_ad() -> Dictionary:
	# Rotate Masalla/Nator by day; dismissed ads stay hidden this session.
	var ads: Array = Ads.house_ads()
	var idx := int(Time.get_unix_time_from_system() / 86400.0) % ads.size()
	for i in ads.size():
		var ad: Dictionary = ads[(idx + i) % ads.size()]
		if Ads.house_ad_visible(String(ad["id"]), "map"):
			return ad
	return {}

func action_at(p: Vector2) -> String:
	var house := _house_ad()
	if not house.is_empty():
		if HOUSE_CLOSE_RECT.has_point(p):
			return "house_dismiss:" + String(house["id"])
		if HOUSE_RECT.has_point(p):
			return "house_open:" + String(house["id"])
	if confirm_reset:
		if RESET_CONFIRM_RECT.has_point(p):
			return "reset_confirm"
		if RESET_CANCEL_RECT.has_point(p):
			return "reset_cancel"
		return ""
	if RESET_RECT.has_point(p):
		return "reset"
	if enter_visible and p.distance_to(ENTER_C) <= ENTER_R + 14.0:
		return "enter"
	for i in Data.DIFF_ORDER.size():
		if _tablet_rect(i).has_point(p):
			return "diff_" + str(i)
	if LANG_AR_RECT.has_point(p):
		return "lang_ar"
	if LANG_EN_RECT.has_point(p):
		return "lang_en"
	if (Save.test_unlock_all or Save.story_seen or Save.intro_seen) and INTRO_RECT.has_point(p):
		return "intro"
	return ""
