extends SceneTree
## Headless end-to-end check: rewarded ads ("Второй шанс" and "Подсказка" при 0 подсказок)
## через путь Android SDK. FakeNative повторяет контракт SudokuAds.java:
## request_ad принимает только "rewarded" / "interstitial", иначе сразу "error".

class FakeNative:
	extends RefCounted
	signal ad_result(id: String, outcome: String)
	var kinds: Array = []
	var ids: Array = []

	func mode() -> String:
		return "live"

	func request_ad(kind: String, id: String) -> void:
		if not (kind in ["rewarded", "interstitial"]):
			ad_result.emit(id, "error")
			return
		kinds.append(kind)
		ids.append(id)

	func cancel_request(_id: String) -> void:
		pass

	func show_banner() -> void:
		pass

	func hide_banner() -> void:
		pass

	func finish(outcome: String) -> void:
		ad_result.emit(ids.back(), outcome)

var view

func _initialize():
	run.call_deferred()

func run():
	view = preload("res://main.tscn").instantiate()
	var game = view.game
	game.storage = false
	root.add_child(view)
	await process_frame
	var ads = view.ads
	var fake := FakeNative.new()
	ads.native = fake
	fake.ad_result.connect(ads._on_native_result)
	assert(ads.has_sdk())

	# Start a level and lose by making three mistakes.
	view._start_level(0, 1)
	var m = game.match_data
	for n in 3:
		var pos: int = m.values.find(0)
		view.action("cell" + str(pos))
		view.enter(int(m.answer[pos]) % 9 + 1)
	assert(m.state == "lost" and view.modal == "lost")

	# "Второй шанс": native SDK must receive a rewarded request.
	view.action("chance")
	assert(fake.kinds == ["rewarded"], "native kind: %s" % str(fake.kinds))
	assert(view.modal == "adload" and view.ad_type == "second_chance")

	# SDK reward callback completes the reward and returns to the game.
	var wrong_cell: int = m.selected
	fake.finish("complete")
	await process_frame
	assert(m.state == "playing" and m.errors == 2 and m.values[wrong_cell] == 0)
	assert(view.playing() and view.modal == "")

	# Cancel: back to lost, nothing granted, notice explains why.
	var pos2: int = m.values.find(0)
	view.action("cell" + str(pos2))
	view.enter(int(m.answer[pos2]) % 9 + 1)
	assert(m.state == "lost")
	view.action("chance")
	assert(fake.kinds.back() == "rewarded" and view.modal == "adload")
	fake.finish("cancel")
	await process_frame
	assert(m.state == "lost" and view.modal == "lost")
	assert(view.notice.find("не начислена") >= 0, "notice: %s" % view.notice)

	# Error: stays on lost with an unavailable notice.
	view.action("chance")
	fake.finish("error")
	await process_frame
	assert(m.state == "lost" and view.modal == "lost")
	assert(view.notice.find("недоступна") >= 0, "notice: %s" % view.notice)

	# Hint with zero hints uses the same rewarded block.
	view._start_level(0, 1)
	m = game.match_data
	m.hints = 0
	view.action("bulb")
	assert(fake.kinds.back() == "rewarded" and view.modal == "adload" and view.ad_type == "hint")
	fake.finish("complete")
	await process_frame
	assert(m.hints == 1 and view.modal == "")
	print("REWARD PASS")
	quit()
