extends Node
## Ads — test-safe AdMob structure for Luli (v0.23.0).
##
## IMPORTANT: there is currently NO AdMob plugin/SDK in this project and
## NO real Luli AdMob app or ad-unit IDs. The REAL_* placeholders below
## are intentionally empty. Do not invent IDs. Until Muhammad creates a
## Luli app in AdMob (banner + interstitial + rewarded units), installs a
## trusted Godot AdMob plugin, and puts the AdMob app ID in the Android
## manifest, every real-ad call here gracefully no-ops: no banner space is
## reserved, interstitial transitions proceed immediately, and rewarded
## offers stay hidden. Google TEST ids are used only in debug/test mode.
##
## Gate rules (Muhammad): never during active gameplay / boss / escape;
## banner only on map/menus and collapses when unfilled/no SDK;
## interstitial only on level-complete / level-failure transitions, none
## in the first 60s of a session, >=120s between shown interstitials,
## max 3 shown per session, only *shown* ads count; rewarded grants ONLY
## on the earned callback (never on close/failure). House ads for
## Masalla/Nator are labelled «إعلان» and live only in menus/map.

signal rewarded_earned
signal rewarded_closed(earned: bool)

# --- Real IDs: fill ONLY from Muhammad's own AdMob console. Empty = off.
const REAL_APP_ID := ""
const REAL_BANNER_ID := ""
const REAL_INTERSTITIAL_ID := ""
const REAL_REWARDED_ID := ""

# --- Google's official sample/test IDs (debug/test mode only, never ship
#     as production IDs; they only ever serve test ads).
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_BANNER_ID := "ca-app-pub-3940256099942544/6300978111"
const TEST_INTERSTITIAL_ID := "ca-app-pub-3940256099942544/1033173712"
const TEST_REWARDED_ID := "ca-app-pub-3940256099942544/5224354917"

const FIRST_INTERSTITIAL_AFTER_MS := 60000
const INTERSTITIAL_INTERVAL_MS := 120000
const INTERSTITIAL_SESSION_CAP := 3
const BANNER_HEIGHT := 90.0

var context := "menu"            # "menu" | "map" | "gameplay"
var gameplay_active := false     # true during play, boss and escape alike
var session_start_ms := 0
var last_interstitial_shown_ms := -1
var interstitials_shown := 0
var banner_filled := false
var house_dismissed := {}        # house-ad id -> true (this session)
# Test-driver simulation hooks (never set in production paths): pretend a
# plugin/SDK is present and choose the rewarded outcome, so gate logic and
# earned-only granting can be proven headlessly without any real SDK.
var simulate_sdk := false
var simulate_rewarded_outcome := "earned"  # "earned" | "closed" | "failed"
var _rewarded_pending: Callable = Callable()
var _banner_layer: CanvasLayer = null
var _banner_rect: ColorRect = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	session_start_ms = Time.get_ticks_msec()

func reset_session(now_ms: int = -1) -> void:
	session_start_ms = Time.get_ticks_msec() if now_ms < 0 else now_ms
	last_interstitial_shown_ms = -1
	interstitials_shown = 0
	house_dismissed = {}
	banner_filled = false

func test_mode() -> bool:
	return OS.is_debug_build()

func app_id() -> String:
	if REAL_APP_ID != "":
		return REAL_APP_ID
	return TEST_APP_ID if test_mode() else ""

func banner_id() -> String:
	if REAL_BANNER_ID != "":
		return REAL_BANNER_ID
	return TEST_BANNER_ID if test_mode() else ""

func interstitial_id() -> String:
	if REAL_INTERSTITIAL_ID != "":
		return REAL_INTERSTITIAL_ID
	return TEST_INTERSTITIAL_ID if test_mode() else ""

func rewarded_id() -> String:
	if REAL_REWARDED_ID != "":
		return REAL_REWARDED_ID
	return TEST_REWARDED_ID if test_mode() else ""

## A real plugin would register an engine singleton; none is installed, so
## this is false on Android today and every ad path no-ops gracefully.
func sdk_available() -> bool:
	if simulate_sdk:
		return true
	return Engine.has_singleton("AdMob") or Engine.has_singleton("GodotAdMob")

func setup_status() -> String:
	if sdk_available() and REAL_APP_ID != "":
		return "ready"
	return "missing: create a Luli app in AdMob + banner/interstitial/rewarded units, install a trusted Godot AdMob plugin, set the AdMob app ID in the Android manifest, then fill REAL_* IDs in ads.gd"

func set_context(ctx: String) -> void:
	context = ctx
	gameplay_active = ctx == "gameplay"
	_refresh_banner()

func set_gameplay_active(on: bool) -> void:
	gameplay_active = on
	if on:
		context = "gameplay"
	_refresh_banner()

# ------------------------------------------------------------------ banner
func banner_should_show(ctx: String = "") -> bool:
	var c := context if ctx == "" else ctx
	if gameplay_active or c == "gameplay":
		return false
	if c != "map" and c != "menu":
		return false
	return sdk_available() and banner_id() != "" and banner_filled

## Collapses to 0 (no blank space) whenever no ad is actually filled.
func banner_height(ctx: String = "") -> float:
	return BANNER_HEIGHT if banner_should_show(ctx) else 0.0

func _refresh_banner() -> void:
	if _banner_layer == null:
		_banner_layer = CanvasLayer.new()
		_banner_layer.layer = 18
		add_child(_banner_layer)
		_banner_rect = ColorRect.new()
		_banner_rect.color = Color(0.03, 0.05, 0.1, 0.92)
		_banner_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_banner_rect.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_banner_rect.offset_top = -BANNER_HEIGHT
		_banner_layer.add_child(_banner_rect)
	# Without a filled ad the placeholder is fully collapsed/hidden.
	_banner_layer.visible = banner_should_show()

# ------------------------------------------------------------- interstitial
func interstitial_block_reason(transition: String, now_ms: int = -1) -> String:
	if transition != "level_complete" and transition != "level_failure":
		return "not_a_transition"
	if gameplay_active or context == "gameplay":
		# Callers invoke this *at* the transition after clearing gameplay;
		# a direct call mid-gameplay/boss/escape is always refused.
		return "gameplay"
	var now := Time.get_ticks_msec() if now_ms < 0 else now_ms
	if now - session_start_ms < FIRST_INTERSTITIAL_AFTER_MS:
		return "first_60s"
	if interstitials_shown >= INTERSTITIAL_SESSION_CAP:
		return "session_cap"
	if last_interstitial_shown_ms >= 0 and now - last_interstitial_shown_ms < INTERSTITIAL_INTERVAL_MS:
		return "interval_120s"
	if not sdk_available() or interstitial_id() == "":
		return "unavailable"
	return ""

## Returns true only if an interstitial was actually shown. Unavailable or
## gated-out calls return false and the caller's flow proceeds at once;
## they never count toward the cap/interval.
func try_interstitial(transition: String, now_ms: int = -1) -> bool:
	if interstitial_block_reason(transition, now_ms) != "":
		return false
	# A real plugin show() would go here; simulation counts as shown so
	# the caps can be tested. Only shown ads are recorded.
	var now := Time.get_ticks_msec() if now_ms < 0 else now_ms
	interstitials_shown += 1
	last_interstitial_shown_ms = now
	return true

# ---------------------------------------------------------------- rewarded
func rewarded_available() -> bool:
	return sdk_available() and rewarded_id() != "" and not gameplay_active

## Optional rewarded offer (extra heart / revive / hint). on_earned is
## called ONLY from the earned callback — closing or failing grants
## nothing. With no SDK this returns false and grants nothing.
func show_rewarded(on_earned: Callable, on_closed: Callable = Callable()) -> bool:
	if not rewarded_available():
		if on_closed.is_valid():
			on_closed.call(false)
		return false
	_rewarded_pending = on_earned
	if simulate_sdk:
		if simulate_rewarded_outcome == "earned":
			_on_rewarded_earned()
			if on_closed.is_valid():
				on_closed.call(true)
		else:
			_rewarded_pending = Callable()
			rewarded_closed.emit(false)
			if on_closed.is_valid():
				on_closed.call(false)
		return true
	# Real plugin rewarded show() would go here and call
	# _on_rewarded_earned() from its earned-reward callback only.
	return true

func _on_rewarded_earned() -> void:
	var cb := _rewarded_pending
	_rewarded_pending = Callable()
	rewarded_earned.emit()
	rewarded_closed.emit(true)
	if cb.is_valid():
		cb.call()

# --------------------------------------------------------------- house ads
## Muhammad's own apps, shown in menus/map only, always labelled «إعلان».
func house_ads() -> Array:
	return [
		{ "id": "masalla", "label_ar": "إعلان", "label_en": "Ad",
			"name_ar": "مسلة دليل العراق", "name_en": "Masalla — Iraq Guide",
			"package": "iq.daleel.app",
			"url": "https://play.google.com/store/apps/details?id=iq.daleel.app" },
		{ "id": "nator", "label_ar": "إعلان", "label_en": "Ad",
			"name_ar": "ناطور — حاسبة التقاعد", "name_en": "Nator — Pension Calculator",
			"package": "iq.nator.app",
			"url": "https://play.google.com/store/apps/details?id=iq.nator.app" },
	]

func house_ad_visible(id: String, ctx: String = "") -> bool:
	var c := context if ctx == "" else ctx
	if gameplay_active or c == "gameplay":
		return false
	if c != "map" and c != "menu":
		return false
	return not bool(house_dismissed.get(id, false))

func dismiss_house_ad(id: String) -> void:
	house_dismissed[id] = true

func open_house_ad(id: String) -> bool:
	for ad in house_ads():
		if String(ad["id"]) == id and house_ad_visible(id):
			OS.shell_open(String(ad["url"]))
			return true
	return false
