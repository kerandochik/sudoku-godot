extends SceneTree

var view
var game

func _initialize():
	run.call_deferred()

func wait(t: float):
	await create_timer(t).timeout

func snap(name: String):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/qa_" + name + ".png")

func play_correct(n: int, delay := 0.12):
	var m = game.match_data
	for k in n:
		var pos = -1
		for i in 81:
			var idx = (int(m.selected) + 1 + i) % 81
			if m.values[idx] == 0:
				pos = idx
				break
		if pos < 0: break
		view.action("cell" + str(pos))
		await wait(0.08)
		view.enter(m.answer[pos])
		await wait(delay)

func run():
	view = preload("res://main.tscn").instantiate()
	game = view.game
	game.storage = false
	root.add_child(view)
	await wait(1.0)
	await snap("menu")
	# Hovered level row.
	view.hover = "level1"
	await wait(0.22)
	await snap("menu_hover")
	view.hover = ""
	await wait(0.15)

	# Settings.
	view.action("settings")
	view.modal_time = 0.34
	await wait(0.08)
	view.action("pref2")
	await wait(0.28)
	await snap("settings")
	view.action("pref2")
	await wait(0.25)
	view.back()
	await wait(0.30)

	# Gameplay board with some solved cells.
	game.start(0)
	view.resume()
	view.screen_time = 1.0
	await wait(0.55)
	await snap("board_start")
	await play_correct(4, 0.55)
	await snap("board_progress")
	# Trigger a move and capture its popup + wave.
	await play_correct(1, 0.09)
	await snap("board_pop")
	await wait(0.9)

	# Pause.
	view.action("pause")
	view.modal_time = 0.34
	await wait(0.22)
	await snap("pause")
	view.action("close")
	await wait(0.26)

	# Help from home.
	view.go_home()
	view.screen_time = 1.0
	await wait(0.55)
	view.show_modal("help")
	view.modal_time = 0.34
	await wait(0.20)
	await snap("help")
	view.back()
	await wait(0.26)

	# Stats with sample progress.
	var keep: Dictionary = game.progress.duplicate(true)
	game.progress.wins = 7
	game.progress.daily = 1
	game.progress.weekly = 4
	game.progress.by_level = [4, 2, 1, 0]
	game.progress.records = [185, 342, 0, 0]
	view.show_modal("stats")
	await wait(1.15)
	await snap("stats")
	view.close_modal()
	await wait(0.28)
	game.progress = keep
	await snap("menu_restored")

	# Replace modal.
	view.action("level1")
	view.modal_time = 0.34
	await wait(0.20)
	await snap("replace")
	view.back()
	await wait(0.26)

	# Gameplay: lost modal.
	game.start(0)
	view.resume()
	view.screen_time = 1.0
	await wait(0.50)
	var m = game.match_data
	for k in 3:
		var pos = m.values.find(0)
		view.action("cell" + str(pos))
		await wait(0.06)
		view.enter(m.answer[pos] % 9 + 1)
		await wait(0.12)
	view.modal_time = 0.34
	await wait(0.20)
	await snap("lost")

	# Загрузка настоящей рекламы (состояние adload).
	view.ad_type = "second_chance"
	view.show_modal("adload", "lost")
	view.modal_time = 0.5
	await wait(0.10)
	await snap("adload")
	view.back()
	await wait(0.08)

	# Ошибка рекламы: возврат к «Трём ошибкам» с уведомлением поверх модалки.
	view._set_notice("Реклама пока недоступна. Попробуйте позже")
	view.modal_time = 0.34
	await wait(0.30)
	await snap("ad_error")
	view.notice_time = 0.0

	# Rewarded ad simulator (waiting, then ready).
	view.action("chance")
	view.modal_time = 1.35
	await wait(0.08)
	await snap("ad_wait")
	view.modal_time = 3.2
	await wait(0.12)
	await snap("ad_ready")
	view.action("claim")
	await wait(0.26)
	await snap("second_chance")

	# Win state.
	view.go_home()
	view.screen_time = 1.0
	await wait(0.3)
	game.start(0)
	view.resume()
	view.screen_time = 1.0
	m = game.match_data
	for i in 81:
		if not game.correct(i):
			m.selected = i
			var eff = game.move(m.answer[i])
	view.show_modal("won")
	view.modal_time = 1.25
	await wait(0.18)
	await snap("won")
	view.action("share")
	await wait(0.15)
	await snap("won_copied")

	# Active home after win? Use mid-game state.
	view.go_home()
	game.start(1)
	view.resume()
	await play_correct(2, 0.1)
	view.go_home()
	view.screen_time = 1.0
	await wait(0.85)
	await snap("home_active")
	print("VISUAL DONE")
	quit()
