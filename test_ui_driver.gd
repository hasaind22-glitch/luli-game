extends Node
## Functional tests for Luli v0.10.1 (Muhammad's device report on the S26):
## 1) touch Controls pinned to LTR layout direction (no RTL mirroring),
## 2) pause Control can never overlap the drawn diamond counter,
## 3) the level title has a single render path (drawn by hud.gd, no Label)
##    and is NOT re-shown on checkpoint respawns.

var g: Node
var _fails := 0

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")
	if not cond:
		_fails += 1

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _labels_with(txt: String) -> Array:
	var out: Array = []
	var stack: Array = [g]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and (n as Label).text == txt:
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"   # easy has checkpoints enabled
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_unlocked = false
	g = get_parent()
	await _wait(0.4)
	g.start_level(6)
	await _wait(0.3)
	var hud: Node = g.get("_hud")
	# ---------------- 1: LTR pinning + designed positions ----------------
	var atk: Button = g.get("_atk_btn")
	var pb: Button = g.get("_pause_btn")
	var jmp: Button = g.get("_jump_btn")
	_check("ui_atk_ltr", atk != null and atk.layout_direction == Control.LAYOUT_DIRECTION_LTR)
	_check("ui_jump_ltr", jmp != null and jmp.layout_direction == Control.LAYOUT_DIRECTION_LTR)
	_check("ui_pause_ltr", pb != null and pb.layout_direction == Control.LAYOUT_DIRECTION_LTR)
	await get_tree().process_frame
	var atk_r := atk.get_global_rect()
	var pb_r := pb.get_global_rect()
	# attack designed bottom-right: x 1712..1880, y 872..1040
	_check("ui_atk_bottom_right", atk_r.position.x > 1600.0 and atk_r.position.y > 800.0)
	# pause designed top-left: x 24..164, y 20..84
	_check("ui_pause_top_left", pb_r.position.x < 200.0 and pb_r.position.y < 100.0)
	# jump designed bottom-left mirroring attack: x 40..208, y 872..1040,
	# physically left even on RTL phones (LTR-pinned)
	var jmp_r := jmp.get_global_rect()
	_check("ui_jump_bottom_left", jmp_r.position.x < 200.0 and jmp_r.position.y > 800.0 \
		and absf(jmp_r.size.x - atk_r.size.x) < 1.0 and absf(jmp_r.size.y - atk_r.size.y) < 1.0 \
		and absf(jmp_r.position.y - atk_r.position.y) < 1.0)
	# every Control in the whole game tree is pinned LTR
	var non_ltr := 0
	var stack: Array = [g]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control and (n as Control).layout_direction != Control.LAYOUT_DIRECTION_LTR:
			non_ltr += 1
		for c in n.get_children():
			stack.append(c)
	_check("ui_all_controls_ltr", non_ltr == 0)
	# ---------------- 2: counter separation in BOTH layouts ----------------
	var counter_rect: Rect2 = (load("res://hud.gd") as GDScript).COUNTER_RECT
	_check("ui_counter_clear_ltr", not pb_r.intersects(counter_rect))
	# simulate the unfixed RTL device: mirror the pause button by hand
	pb.layout_direction = Control.LAYOUT_DIRECTION_RTL
	await get_tree().process_frame
	await get_tree().process_frame
	var pb_rtl := pb.get_global_rect()
	_check("ui_pause_mirrors_when_rtl", pb_rtl.position.x > 1600.0)  # sanity: mirror really happened
	_check("ui_counter_clear_rtl", not pb_rtl.intersects(counter_rect))
	pb.layout_direction = Control.LAYOUT_DIRECTION_LTR
	await get_tree().process_frame
	# ---------------- 3: title single path + once-only ----------------
	_check("title_no_label", _labels_with(g.call("_lname")).is_empty())
	_check("title_drawn_state", String(hud.get("title_text")) == g.call("_lname")
		and float(hud.get("title_t")) > 2.0)
	# let the title expire, then die at the checkpoint: title must stay gone
	hud.set("title_t", 0.0)
	g.set("_ckpt_on", true)
	g.set("_deaths", 1)
	g.call("_die")
	var respawned := false
	for i in 30:
		await _wait(0.1)
		if bool(g.get("_alive")) and float(g.get("_px")) >= float(g.get("_ckpt_x")) - 1.0:
			respawned = true
			break
	_check("respawn_at_checkpoint", respawned)
	_check("title_not_reshown_on_respawn", float(hud.get("title_t")) <= 0.0
		and _labels_with(g.call("_lname")).is_empty())
	# a fresh entry shows the title again
	g.start_level(6)
	await _wait(0.3)
	_check("title_shown_on_fresh_entry", float(hud.get("title_t")) > 2.0
		and String(hud.get("title_text")) == g.call("_lname"))
	print("ALL UI TESTS DONE fails=", _fails)
	get_tree().quit()
