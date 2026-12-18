extends SceneTree

var view
var game
func _initialize():
	run.call_deferred()

func snapshot(name):
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/"+name+".png")

func run():
	view = preload("res://main.tscn").instantiate()
	game = view.game
	game.storage = false
	root.add_child(view)
	await snapshot("menu")
	view.action("settings")
	await snapshot("settings")
	view.back()
	for k in 4:
		var t := Time.get_ticks_msec()
		game.start(k)
		var m = game.match_data
		var verifier = game.Generator.new()
		for i in 81:
			if m.fixed[i]: verifier.put(i,m.fixed[i])
		assert(verifier.search(2) == 1)
		for group in game.units:
			for d in range(1,10):
				assert(group.any(func(i): return m.answer[i] == d))
		print("Level ", k, "  clues ", 81-m.fixed.count(0), "  ms ", Time.get_ticks_msec()-t)
	game.start(0)
	view.resume()
	var m = game.match_data
	var first: int = m.selected
	var d: int = m.answer[first]
	var neighbor = game.units[first/9].filter(func(j): return j != first and not m.fixed[j])
	if neighbor.size():
		view.action("cell"+str(neighbor[0]))
		view.action("pencil")
		view.enter(d)
		view.action("pencil")
		view.action("cell"+str(first))
		view.enter(d)
		assert(not m.notes[neighbor[0]])
		view.action("undo")
		assert(m.notes[neighbor[0]])
		view.action("redo")
		assert(game.correct(first))
	await snapshot("board")
	view.action("pause")
	await snapshot("pause")
	view.action("close")
	for n in 3: view.action("bulb")
	assert(m.hints == 0)
	view.action("bulb")
	assert(view.ad_type == "hint")
	view.modal_time = 3.1
	view.action("claim")
	assert(m.hints == 1)
	for n in 3:
		var pos = m.values.find(0)
		view.action("cell"+str(pos))
		view.enter(m.answer[pos]%9+1)
	assert(m.state=="lost")
	await snapshot("lost")
	view.action("chance")
	view.modal_time = 3.1
	view.action("claim")
	assert(m.errors == 2 and view.playing())
	game.save_path = "res://.godot/test-match.dat"
	game.storage = true
	game.save()
	m.seconds = 334.0
	game.save()
	game.storage = false
	var restored = preload("res://game.gd").new()
	restored.save_path = game.save_path
	restored.load_data()
	assert(restored.match_data == m)
	print("Save and reload OK")
	view.go_home()
	await snapshot("active")
	view.resume()
	for i in 81:
		if not game.correct(i):
			m.selected = i
			game.move(m.answer[i])
	assert(m.state=="won" and game.progress.wins==1)
	view.show_modal("won")
	view.modal_time = 1.1
	await snapshot("win")
	print("PASS")
	quit()
