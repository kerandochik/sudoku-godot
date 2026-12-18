extends SceneTree

var view
var game
var fails := 0

func _initialize():
	run.call_deferred()

func wait(t: float):
	await create_timer(t).timeout

func frames(n := 2):
	for i in n:
		await process_frame

func check(cond: bool, msg: String):
	if cond:
		print("  ok  ", msg)
	else:
		fails += 1
		print("FAIL  ", msg)

func click(id: String):
	if not view.hit_rects.has(id):
		fails += 1
		print("FAIL  no hit rect for ", id)
		return
	var p: Vector2 = view.hit_rects[id].get_center()
	await click_at(p, id)

func click_at(p: Vector2, label := ""):
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = p + view.ui_origin
	view._gui_input(ev)
	await frames(2)
	var ev2 := InputEventMouseButton.new()
	ev2.button_index = MOUSE_BUTTON_LEFT
	ev2.pressed = false
	ev2.position = p + view.ui_origin
	view._gui_input(ev2)
	await frames(3)

func run():
	view = preload("res://main.tscn").instantiate()
	game = view.game
	game.storage = false
	root.add_child(view)
	await frames(4)
	check(view.screen == "home", "starts on home")
	check(view.hit_rects.has("level0") and view.hit_rects.has("settings") and view.hit_rects.has("stats"), "home hit rects registered")

	# Home: hover stats.
	var st: Vector2 = view.hit_rects["stats"].get_center()
	var mv := InputEventMouseMotion.new()
	mv.position = st + view.ui_origin
	view._gui_input(mv)
	await frames(2)
	check(view.hover == "stats", "hover stats")

	# Open stats via click, then close via backdrop / X.
	await click("stats")
	await wait(0.34)
	check(view.modal == "stats", "stats opened by click")
	var computed: Rect2 = view._modal_rect("stats")
	await click_at(Vector2(computed.position.x + computed.size.x - 31.0, computed.position.y + 34.0))
	await wait(0.25)
	check(view.modal == "", "stats closed by X click")

	# Start level by clicking row.
	await click("level0")
	await wait(0.4)
	check(view.screen == "game" and view.playing(), "level started by click")
	check(view.hit_rects.has("pause") and view.hit_rects.has("cell0") and view.hit_rects.has("num1"), "game hit rects registered")

	# Select an empty cell and input the correct digit via numpad.
	var m = game.match_data
	var pos := -1
	for i in 81:
		if not m.fixed[i] and m.values[i] == 0:
			pos = i
			break
	await click("cell" + str(pos))
	check(int(m.selected) == pos, "cell selected by click")
	var d: int = m.answer[pos]
	await click("num" + str(d))
	check(m.values[pos] == d, "digit placed via numpad click")
	await wait(0.1)
	check(int(m.score) > 0, "score awarded")

	# Pause via tool, then open settings inside modal, interact.
	await click("pause")
	await wait(0.4)
	check(view.modal == "pause", "pause opened by click")
	await click("settings")
	await wait(0.4)
	check(view.modal == "settings", "settings opened from pause by click")
	var before: bool = game.prefs[2]
	await click("pref2")
	await wait(0.2)
	check(game.prefs[2] != before, "pref toggled by row click")
	# Slider drag: click at 25% of the volume track.
	var tr: Rect2 = view.volume_track_rect
	check(tr.size.x > 100.0, "volume track recorded in frame space")
	var click_x := tr.position.x + 11.0 + (tr.size.x - 22.0) * 0.25
	await click_at(Vector2(click_x, tr.position.y + tr.size.y * 0.5))
	check(absf(float(game.progress.volume) - 0.25) < 0.03, "volume set by slider click (%.2f)" % float(game.progress.volume))
	# Close settings -> returns to pause.
	await click("close")
	await wait(0.4)
	check(view.modal == "pause", "back to pause from settings")
	await click("close")
	await wait(0.3)
	check(view.playing(), "resumed by Продолжить click")

	# Home button in header, then help link.
	await click("home")
	await wait(0.4)
	check(view.screen == "home" and view.modal == "", "home tool returned to menu")
	await click("help")
	await wait(0.4)
	check(view.modal == "help", "help opened by click")
	await click("help_ok")
	await wait(0.3)
	check(view.modal == "", "help closed by button")

	# Active home: level row opens replace modal.
	await click("level1")
	await wait(0.4)
	check(view.modal == "replace", "replace modal on active game")
	await click("confirm")
	await wait(0.4)
	check(view.playing() and int(game.match_data.level) == 1, "confirm starts new level")
	# Pencil toggle + erase via toolbar clicks.
	await click("pencil")
	check(bool(game.match_data.pencil), "pencil toggled by click")
	var m2 = game.match_data
	var empty_pos := -1
	for i in 81:
		if not m2.fixed[i] and m2.values[i] == 0:
			empty_pos = i
			break
	await click("cell" + str(empty_pos))
	await click("num" + str(m2.answer[empty_pos]))
	var note_bit: int = 1 << (int(m2.answer[empty_pos]) - 1)
	check(m2.values[empty_pos] == 0 and (int(m2.notes[empty_pos]) & note_bit) != 0, "pencil mark placed instead of digit")
	await click("pencil")
	check(not bool(m2.pencil), "pencil toggled off by click")
	await click("erase")
	check((int(m2.notes[empty_pos]) & note_bit) == 0, "pencil mark erased")

	# Keyboard: digit placement, arrow navigation, pause shortcut.
	view.action("cell" + str(empty_pos))
	var key_d := int(m2.answer[empty_pos])
	var ev := InputEventKey.new()
	ev.keycode = KEY_1 + key_d - 1
	ev.pressed = true
	view._unhandled_input(ev)
	await frames(1)
	check(m2.values[empty_pos] == key_d, "digit placed via keyboard")
	var before_sel := int(m2.selected)
	var evr := InputEventKey.new()
	evr.keycode = KEY_RIGHT
	evr.pressed = true
	view._unhandled_input(evr)
	await frames(1)
	check(int(m2.selected) == mini(8, before_sel % 9 + 1) + (before_sel / 9) * 9, "arrow key moves selection")
	var evp := InputEventKey.new()
	evp.keycode = KEY_P
	evp.pressed = true
	view._unhandled_input(evp)
	await frames(1)
	check(view.modal == "pause", "P pauses the game")
	view.back()
	await frames(1)

	print("INPUT FAILS: ", fails)
	quit(1 if fails > 0 else 0)
