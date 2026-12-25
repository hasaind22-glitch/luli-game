extends Node
## v0.15.0 tests: dog-discovered cave bypass under the level-18 cluster.

var g: Node

func _check(name: String, cond: bool) -> void:
	print("TEST ", name, " = ", "PASS" if cond else "FAIL")

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _poll(sec: float, fn: Callable) -> bool:
	var t := 0.0
	while t < sec:
		if bool(fn.call()):
			return true
		await _wait(0.05)
		t += 0.05
	return bool(fn.call())

func _place(x: float, feet := 980.0) -> void:
	g.set("_px", x)
	g.set("_feet", feet)
	g.set("_on_floor", true)
	g.set("_vy", 0.0)
	g.set("_vx", 0.0)
	g.set("_support", "ground")
	g.set("_alive", true)

func _press(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 540)
	ev.pressed = true
	g.call("_unhandled_input", ev)

func _release(idx: int, x: float) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = Vector2(x, 540)
	ev.pressed = false
	g.call("_unhandled_input", ev)

func _ready() -> void:
	Save.lang = "ar"
	Save.difficulty = "easy"
	Save.diamonds = {}
	Save.has_weapon = true
	Save.dog_unlocked = true
	g = get_parent()
	await _wait(0.4)

	g.start_level(18)
	await _wait(0.4)
	var cave: Dictionary = g.get("_cave")
	_check("cave_exists_level18", not cave.is_empty()
		and float(cave["entrance"]) == 3450.0 and float(cave["exit"]) == 4250.0)
	_check("cave_concealed_initially", not bool(cave["discovered"])
		and not (cave["mouth_in"] as Node2D).visible
		and (cave["cover"] as Node2D).visible)
	_check("cave_ambience_wired", g.get("_cave_amb") != null
		and (g.get("_cave_amb") as AudioStreamPlayer).stream != null
		and ResourceLoader.exists("res://audio/pro_cave_amb.ogg"))

	# dog searches and discovers when hero approaches
	_place(3100.0)
	var found := await _poll(4.0, func() -> bool:
		return bool((g.get("_cave") as Dictionary)["discovered"]))
	_check("dog_discovers_cave", found)
	_check("entrance_revealed", (cave["mouth_in"] as Node2D).visible)

	# enter the cave by walking into the entrance mouth
	_place(3280.0)
	_press(0, 1500.0)
	var entered := await _poll(2.5, func() -> bool: return bool(g.get("_in_cave")))
	_release(0, 1500.0)
	_check("hero_enters_cave", entered and absf(float(g.get("_feet")) - 1460.0) < 2.0)
	_check("lantern_darkness_on", (g.get("_cave_dark") as CanvasItem).visible
		and (g.get("_cave_glow") as Sprite2D).visible)

	# traverse underneath the cluster (lurker 3650 / ghost 3700 / spitter 3950)
	_press(0, 1500.0)
	var crossed := await _poll(6.0, func() -> bool:
		return float(g.get("_px")) > 4100.0)
	_release(0, 1500.0)
	_check("traverse_under_cluster", crossed and bool(g.get("_alive"))
		and bool(g.get("_in_cave")))

	# surface enemies cannot kill inside the cave
	_check("enemies_cannot_reach_cave", not bool(g.call("_overlap", float(g.get("_px")), 900.0, 60.0, 80.0)))

	# exit behind the cluster
	await _wait(1.1)
	_press(0, 1500.0)
	var exited := await _poll(3.0, func() -> bool:
		return not bool(g.get("_in_cave")) and float(g.get("_px")) > 4250.0)
	_release(0, 1500.0)
	_check("exit_behind_cluster", exited
		and absf(float(g.get("_feet")) - 980.0) < 2.0 and bool(g.get("_alive")))

	# re-enter from the exit side and leave by the entrance (bidirectional)
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats", "_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
	await _wait(1.1)
	_place(4420.0)
	_press(0, 400.0)
	var reentered := await _poll(2.5, func() -> bool: return bool(g.get("_in_cave")))
	_release(0, 400.0)
	_check("reenter_from_exit", reentered)
	await _wait(1.1)
	_press(0, 400.0)
	var back_out := await _poll(7.0, func() -> bool:
		return not bool(g.get("_in_cave")) and float(g.get("_px")) < 3450.0 and float(g.get("_px")) > 3000.0)
	_release(0, 400.0)
	_check("leave_by_entrance", back_out and bool(g.get("_alive")))

	# v0.15.1 regression (Muhammad: «لم اجد الكهف»): NORMAL approach —
	# hero dismounts the boat at the far bank and runs right nonstop;
	# discovery + entry must happen without any teleport to the trigger
	g.start_level(18)
	await _wait(0.4)
	_place(2860.0)
	var d1: Dictionary = g.get("_dog")
	d1["x"] = 2755.0
	d1["mode"] = "follow"
	_press(0, 1500.0)
	var ran_in := await _poll(5.0, func() -> bool:
		return (bool((g.get("_cave") as Dictionary)["discovered"])
			and bool(g.get("_in_cave"))))
	_release(0, 1500.0)
	_check("normal_approach_discovers_and_enters", ran_in)

	# v0.15.1 regression: the heart dig mound (x=3250) hijacking the dog
	# must not eat the discovery — cave search preempts digging and has
	# no walk-past deadline
	g.start_level(18)
	await _wait(0.4)
	_place(3100.0)
	var d2: Dictionary = g.get("_dog")
	d2["x"] = 2995.0
	for spot in g.get("_digs"):
		var sd := spot as Dictionary
		if absf(float(sd["x"]) - 3250.0) < 1.0:
			d2["mode"] = "dig_go"
			d2["dig_spot"] = sd
	_press(0, 1500.0)
	var dig_safe := await _poll(5.0, func() -> bool:
		return (bool((g.get("_cave") as Dictionary)["discovered"])
			and bool(g.get("_in_cave")) and bool(g.get("_alive"))))
	_release(0, 1500.0)
	_check("dig_hijack_cannot_eat_discovery", dig_safe)

	# v0.15.1: marker shows over the revealed entrance until first entry,
	# and the dog waits there instead of wandering off
	g.start_level(18)
	await _wait(0.4)
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats", "_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
	_place(2900.0)
	var d3: Dictionary = g.get("_dog")
	d3["x"] = 2795.0
	d3["mode"] = "follow"
	var revealed := await _poll(4.0, func() -> bool:
		return bool((g.get("_cave") as Dictionary)["discovered"]))
	var cave3: Dictionary = g.get("_cave")
	_check("marker_visible_until_entry", revealed
		and (cave3["marker"] as Node2D).visible
		and not bool(g.get("_in_cave")))
	await _wait(3.0)
	_check("dog_waits_at_entrance",
		absf(float((g.get("_dog") as Dictionary)["x"]) - 3404.0) < 60.0
		and (cave3["marker"] as Node2D).visible)

	# v0.15.2 regression (Muhammad screenshot): hero+dog idle RIGHT of the
	# exit mouth, past the cluster and past the old trigger window —
	# discovery + exit marker must fire anyway, entry by walking in
	g.start_level(18)
	await _wait(0.4)
	for key in ["_ghosts", "_walkers", "_spiders", "_lurkers", "_bats", "_chargers", "_droppers", "_spitters"]:
		for e in g.get(key):
			(e as Dictionary)["alive"] = false
	_place(4600.0)
	var d4: Dictionary = g.get("_dog")
	d4["x"] = 4710.0
	d4["mode"] = "follow"
	var shot_found := await _poll(3.0, func() -> bool:
		return bool((g.get("_cave") as Dictionary)["discovered"]))
	var cave4: Dictionary = g.get("_cave")
	_check("screenshot_state_discovers", shot_found
		and (cave4["marker_out"] as Node2D).visible
		and (cave4["marker"] as Node2D).visible)
	_press(0, 400.0)
	var shot_entered := await _poll(4.0, func() -> bool: return bool(g.get("_in_cave")))
	_release(0, 400.0)
	_check("screenshot_state_walks_in_exit", shot_entered and bool(g.get("_alive")))
	await _wait(1.1)
	_press(0, 400.0)
	var shot_crossed := await _poll(8.0, func() -> bool:
		return not bool(g.get("_in_cave")) and float(g.get("_px")) < 3450.0)
	_release(0, 400.0)
	_check("screenshot_state_crosses_under", shot_crossed and bool(g.get("_alive")))

	# v0.15.2: dog busy in ANY state (dig_work) cannot block reveal
	g.start_level(18)
	await _wait(0.4)
	_place(3100.0)
	var d5: Dictionary = g.get("_dog")
	d5["x"] = 2995.0
	d5["mode"] = "dig_work"
	d5["t"] = 99.0
	var busy_found := await _poll(3.0, func() -> bool:
		return bool((g.get("_cave") as Dictionary)["discovered"]))
	_check("busy_dog_cannot_block_reveal", busy_found)

	# no-dog safety: entrance stays concealed, level still completable on top
	Save.dog_unlocked = false
	g.start_level(18)
	await _wait(0.4)
	_place(3100.0)
	await _wait(1.2)
	var cave2: Dictionary = g.get("_cave")
	_check("no_dog_no_discovery_no_softlock", not bool(cave2["discovered"])
		and (g.get("_dog") as Dictionary).is_empty())
	Save.dog_unlocked = true

	print("TEST cave_suite_done = PASS")
	get_tree().quit()
