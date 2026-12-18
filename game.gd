@tool
extends RefCounted

const Generator = preload("res://generator.gd")
const LEVELS = ["Легко", "Средне", "Сложно", "Эксперт"]
const PROBABILITY = [87, 65, 38, 12]
const RANKS = ["Новичок", "Любитель", "Знаток", "Мастер"]
const STEPS = [0, 3, 10, 30]
const SETTINGS = ["Звук", "Вибрация", "Подсветка областей", "Одинаковые цифры", "Анимации"]
const COMBO_CAP = 5
var save_path := "user://sudoku-v1.dat"

var match_data := {}
var prefs := [true, true, true, true, true]
var progress := {"wins": 0, "day": "", "week": -1, "daily": 0, "weekly": 0,
	"records": [0, 0, 0, 0], "by_level": [0, 0, 0, 0]}
var units := []
var related := []
var storage := true

func _init():
	for k in 27: units.append([])
	for i in 81:
		var groups := [i / 9, 9 + i % 9, 18 + i / 27 * 3 + i % 9 / 3]
		related.append(groups)
		for g in groups: units[g].append(i)

func load_data():
	if storage and FileAccess.file_exists(save_path):
		var file := FileAccess.open(save_path, FileAccess.READ)
		if file:
			var data = file.get_var()
			if data is Array and data.size() == 3:
				match_data = data[0]
				progress = data[1]
				prefs = data[2]
		if match_data is Dictionary and not match_data.is_empty():
			if not match_data.has("score"): match_data["score"] = 0
			if not match_data.has("combo"): match_data["combo"] = 0
		if not progress.has("volume"): progress["volume"] = 0.8
	refresh_dates()

func save():
	if not storage: return
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if not file:
		push_warning("Не удалось открыть файл сохранения")
		return
	file.store_var([match_data, progress, prefs])
	file.close()
	if DirAccess.rename_absolute(save_path + ".tmp", save_path) != OK:
		push_warning("Не удалось обновить сохранение")

func refresh_dates():
	var day := Time.get_date_string_from_system()
	var monday: int = Time.get_unix_time_from_datetime_string(day) - ((Time.get_date_dict_from_system().weekday + 6) % 7) * 86400
	if progress.day != day:
		progress.day = day
		progress.daily = 0
	if progress.week != monday:
		progress.week = monday
		progress.weekly = 0

func rank_index() -> int:
	for i in range(3, -1, -1):
		if progress.wins >= STEPS[i]: return i
	return 0

func rank_text() -> String:
	var k := rank_index()
	if k == 3: return "Все звания получены!"
	var n: int = STEPS[k+1] - progress.wins
	var word := "побед"
	if n == 1: word = "победа"
	elif n in [2,3,4]: word = "победы"
	return "До звания «%s»: ещё %d %s" % [RANKS[k+1], n, word]

static func clock(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func start(level: int, number := 1):
	var p := Generator.new().generate([36,32,28,24][level])
	var notes := PackedInt32Array()
	notes.resize(81)
	match_data = {"level": level, "number": number, "answer": p.solution, "fixed": p.givens,
		"values": p.givens.duplicate(), "notes": notes, "selected": p.givens.find(0),
		"seconds": 0.0, "errors": 0, "hints": 3, "used": 0, "pencil": false,
		"score": 0, "combo": 0, "best_combo": 0,
		"undo": [], "redo": [], "state": "playing"}
	save()

func peers(i: int, j: int) -> bool:
	for g in related[i]:
		if g in related[j]: return true
	return false

func correct(i: int) -> bool:
	return match_data.values[i] == match_data.answer[i]

func complete(d: int) -> bool:
	for i in 81:
		if match_data.answer[i] == d and not correct(i): return false
	return true

func snapshot():
	var m := match_data
	return [m.values.duplicate(), m.notes.duplicate(), m.selected]

# Undo changes the board only. Mistakes and spent hints belong to the match.
func history(undo: bool):
	var m := match_data
	var source: Array = m.undo if undo else m.redo
	if source.is_empty() or m.state != "playing": return
	var target: Array = m.redo if undo else m.undo
	target.append(snapshot())
	var s: Array = source.pop_back()
	m.values = s[0]
	m.notes = s[1]
	m.selected = s[2]
	m["combo"] = 0
	save()

func move(d: int, hint := false) -> Dictionary:
	var m := match_data
	if m.state != "playing" or (hint and m.hints <= 0): return {}
	var i: int = m.selected
	if hint:
		for offset in 81:
			i = (m.selected + offset) % 81
			if not correct(i): break
		d = m.answer[i]
		m.selected = i
	if m.fixed[i] or (d and complete(d)): return {}
	var pencil: bool = d > 0 and m.pencil and not hint
	if pencil and m.values[i]: return {}
	if d == m.values[i] and not m.notes[i]: return {}
	m.undo.append(snapshot())
	m.redo.clear()
	var effect := {"type":"tap", "cell":i, "delays":{}, "points":0, "combo":int(m.get("combo",0)),
		"multiplier":1, "lines":0, "line_ids":[], "digit_done":false, "digit":d, "hint":hint, "win":false}
	if pencil:
		m.notes[i] ^= 1 << (d-1)
	else:
		m.values[i] = d
		m.notes[i] = 0
		if hint:
			m.hints -= 1
			m.used += 1
		if d and not correct(i):
			m.errors += 1
			m["combo"] = 0
			effect.type = "error"
			if m.errors == 3: m.state = "lost"
		elif d:
			effect.type = "pop"
			var lines: int = 0
			for g in related[i]:
				for j in units[g]: m.notes[j] &= ~(1 << (d-1))
				if units[g].all(correct):
					lines += 1
					effect.line_ids.append(g)
					for k in 9:
						var j: int = units[g][k]
						var delay: float = k * 0.035
						if not effect.delays.has(j) or delay < effect.delays[j]:
							effect.delays[j] = delay
			var digit_done: bool = complete(d)
			if digit_done:
				for j in 81:
					if m.answer[j] == d:
						var ddelay: float = (abs(j % 9 - i % 9) + abs(j / 9 - i / 9)) * 0.022
						if not effect.delays.has(j) or ddelay < effect.delays[j]:
							effect.delays[j] = ddelay
			var win_now: bool = m.values == m.answer
			var combo: int = int(m.get("combo", 0))
			var mult: int = 1
			var points: int = 0
			if hint:
				points = 50
			else:
				combo += 1
				m["combo"] = combo
				m["best_combo"] = maxi(int(m.get("best_combo", 0)), combo)
				mult = mini(combo, COMBO_CAP)
				points = 100 * mult
			if lines > 0: points += 150 * lines
			if digit_done: points += 200
			if win_now: points += 1000
			m["score"] = int(m.get("score", 0)) + points
			effect.points = points
			effect.combo = combo
			effect.multiplier = mult
			effect.lines = lines
			effect.digit_done = digit_done
			effect.win = win_now
			if win_now: win()
	save()
	return effect

func win():
	var m := match_data
	m.state = "won"
	refresh_dates()
	progress.wins += 1
	progress.daily += 1
	progress.weekly += 1
	progress.by_level[m.level] += 1
	var old: int = progress.records[m.level]
	var seconds := maxi(1, int(m.seconds))
	m["new_record"] = old == 0 or seconds < old
	progress.records[m.level] = mini(old, seconds) if old else seconds

func reward(kind: String):
	var m := match_data
	if kind == "hint" and m.state == "playing":
		m.hints += 1
	elif kind == "second_chance" and m.state == "lost":
		m.errors = 2
		m["combo"] = 0
		m.values[m.selected] = 0
		if not m.undo.is_empty():
			var s: Array = m.undo.pop_back()
			m.notes[m.selected] = int(s[1][m.selected])
		m.state = "playing"
		m.redo.clear()
	save()
