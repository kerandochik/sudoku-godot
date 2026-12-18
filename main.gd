@tool
extends Control

const Game = preload("res://game.gd")
const Sound = preload("res://sound.gd")
const Ad = preload("res://ad_manager.gd")
const UI = preload("res://ui_kit.gd")
const ICONS = preload("res://icons.svg")
const LOGO = preload("res://icon.svg")
const SYMBOLS = ["back","right","pause","sound","mute","undo","redo","erase","pencil","bulb","cup","stats","settings","help","close","play","video","sun","calendar","medal","sad"]

const W := 440.0
const H := 854.0
const TOP := 178.0
const BOARD_X := 8.0
const BOARD_Y := 184.0
const BOARD_SIZE := 424.0
const CELL := 424.0 / 9.0
const HERO_RECT := Rect2(22, 98, 396, 156)
const GOALS_RECT := Rect2(22, 266, 396, 128)

const ROYAL := Color("#2364E0")
const ROYAL_DARK := Color("#173F9E")
const ROYAL_SOFT := Color("#E8F1FF")
const NAVY := Color("#10264D")
const INK := Color("#14213A")
const SLATE := Color("#5A6C86")
const MUTED := Color("#7B8CA5")
const PALE := Color("#F1F6FD")
const BORDER := Color("#DCE6F3")
const GOLD := Color("#FFC83D")
const GOLD_BRIGHT := Color("#FFD95A")
const GOLD_DEEP := Color("#E59400")
const GOLD_SOFT := Color("#FFF5D8")
const GOLD_BORDER := Color("#FFE2A0")
const EMERALD := Color("#0FAE7A")
const EMERALD_DARK := Color("#07845D")
const EMERALD_SOFT := Color("#E1F7EF")
const CORAL := Color("#EF476F")
const CORAL_DARK := Color("#C92A52")
const CORAL_SOFT := Color("#FFE8ED")
const VIOLET := Color("#7C5CE6")
const CYAN := Color("#22B8E6")
const WHITE := Color.WHITE

var game = Game.new()
var sound
var ads
var normal: Font
var bold: Font
var screen := "home"
var modal := ""
var previous := ""
var closing_modal := ""
var closing_time := 0.0
var hits := []
var hit_rects := {}
var hover := ""
var pressed := ""
var press_point := Vector2.ZERO
var slider_drag := false
var volume_track_rect := Rect2()
var effect := {}
var effect_time := 0.0
var modal_time := 0.0
var notice := ""
var notice_time := 0.0
var ad_type := ""
var ad_action: Callable
var particles := []
var fx_sparks := []
var ripples := []
var popups := []
var styles := {}
var pending := -1
var anim := {}
var ui_origin := Vector2.ZERO
var base_shift := Vector2.ZERO
var ga := 1.0
var parent_xf := Transform2D.IDENTITY
var cur_xf := Transform2D.IDENTITY
var record_hits := true
var win_delay := -1.0
var share_time := 0.0
var cursor_hand := false
var t_anim := 0.0
var screen_time := 0.0
var home_time := 0.0
var date_timer := 0.0
var highlight_time := 99.0
var highlight_cell := -1
var display_score := 0.0
var score_bump := 0.0
var toggle_anim := {0: 1.0, 1: 1.0, 2: 1.0, 3: 1.0, 4: 1.0}
var volume_anim := 0.8
var motes := []
var hero_sparkles := []
var title_root: Control
var title_shadow: Label
var title_front: Label
var title_mat: ShaderMaterial
var level_accents := [Color("#2364E0"), Color("#7C5CE6"), Color("#F08C12"), Color("#EF476F")]
var _seed := RandomNumberGenerator.new()

func _ready():
	_seed.seed = 1234567
	normal = SystemFont.new()
	normal.font_names = PackedStringArray(["Segoe UI","Roboto","Arial","Noto Sans"])
	normal.font_weight = 500
	bold = SystemFont.new()
	bold.font_names = normal.font_names
	bold.font_weight = 700
	if Engine.is_editor_hint(): return
	sound = Sound.new()
	add_child(sound)
	ads = Ad.new()
	add_child(ads)
	game.load_data()
	_seed_decor()
	_build_title()
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_on_mouse_exited)
	for i in 5:
		toggle_anim[i] = 1.0 if game.prefs[i] else 0.0
	volume_anim = float(game.progress.get("volume", 0.8))
	display_score = float(game.match_data.get("score", 0)) if game.match_data is Dictionary else 0.0
	_sync_music()
	resized.connect(_on_resized)
	get_window().min_size = Vector2i(250,400)
	_on_resized()
	queue_redraw()

func _on_resized():
	ui_origin = (size - Vector2(W, H)) / 2.0
	queue_redraw()

func _seed_decor():
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123
	for i in 18:
		motes.append({
			"x": rng.randf_range(170, 378), "y": rng.randf_range(18, 128),
			"ph": rng.randf_range(0, TAU), "sp": rng.randf_range(0.35, 0.8),
			"r": rng.randf_range(0.9, 2.1), "warm": rng.randf() > 0.35
		})
	for i in 7:
		hero_sparkles.append({
			"x": rng.randf_range(240, 392), "y": rng.randf_range(20, 110),
			"ph": rng.randf_range(0, TAU), "sp": rng.randf_range(0.8, 1.6), "r": rng.randf_range(2.5, 4.5)
		})

func _build_title():
	title_root = Control.new()
	title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_root.size = Vector2(240, 46)
	title_root.pivot_offset = Vector2(120, 23)
	title_root.z_index = 3
	add_child(title_root)

	title_shadow = Label.new()
	title_shadow.text = "СУДОКУ"
	title_shadow.position = Vector2(1.4, 2.8)
	title_shadow.size = Vector2(240, 46)
	title_shadow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_shadow.add_theme_font_override("font", bold)
	title_shadow.add_theme_font_size_override("font_size", 35)
	title_shadow.add_theme_color_override("font_color", Color(0.03, 0.10, 0.25, 0.24))
	title_shadow.add_theme_color_override("font_outline_color", Color(0.03, 0.10, 0.25, 0.15))
	title_shadow.add_theme_constant_override("outline_size", 5)
	title_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_root.add_child(title_shadow)

	title_front = Label.new()
	title_front.text = "СУДОКУ"
	title_front.position = Vector2.ZERO
	title_front.size = Vector2(240, 46)
	title_front.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_front.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_front.add_theme_font_override("font", bold)
	title_front.add_theme_font_size_override("font_size", 35)
	title_front.add_theme_color_override("font_color", Color.WHITE)
	title_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 grade_top : source_color = vec4(0.055, 0.16, 0.40, 1.0);
uniform vec4 grade_bottom : source_color = vec4(0.11, 0.40, 0.88, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.76, 0.20, 1.0);
uniform vec4 shine : source_color = vec4(1.0, 0.96, 0.78, 1.0);
uniform float sweep = -0.3;
uniform float opacity = 1.0;
uniform vec2 box = vec2(240.0, 46.0);
varying vec2 local_pos;
void vertex() {
	local_pos = VERTEX;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 p = local_pos / box;
	float gy = clamp(p.y, 0.0, 1.0);
	vec3 base = mix(grade_top.rgb, grade_bottom.rgb, smoothstep(0.05, 0.95, gy));
	base = mix(base, gold.rgb, smoothstep(0.68, 1.0, gy) * 0.52);
	float diag = p.x * 0.92 + (1.0 - gy) * 0.26;
	float band = 1.0 - smoothstep(0.0, 0.085, abs(diag - sweep));
	base = mix(base, mix(gold.rgb, shine.rgb, 0.72), band * 0.96);
	float band2 = 1.0 - smoothstep(0.0, 0.026, abs(diag - sweep + 0.115));
	base = mix(base, shine.rgb, band2 * 0.9);
	COLOR = vec4(base, tex.a * opacity);
}
"""
	title_mat = ShaderMaterial.new()
	title_mat.shader = sh
	title_mat.set_shader_parameter("box", Vector2(240, 46))
	title_front.material = title_mat
	title_root.add_child(title_front)
	title_root.visible = screen == "home"

func _update_title():
	if not title_root: return
	var show_it: bool = screen == "home" and modal == "" and closing_modal == ""
	title_root.visible = show_it
	if not show_it: return
	var slide := 0.0
	var op := clampf(screen_time / 0.24, 0.0, 1.0)
	if game.prefs[4]:
		slide = (1.0 - UI.ease_out_cubic(clampf(screen_time / 0.34, 0.0, 1.0))) * 16.0
	title_root.position = ui_origin + Vector2(74, 21 + slide)
	var breathe := 1.0 + 0.024 * sin(t_anim * 2.15) if game.prefs[4] else 1.0
	title_root.scale = Vector2(breathe, breathe)
	title_mat.set_shader_parameter("opacity", op)
	title_mat.set_shader_parameter("sweep", fmod(t_anim * 0.34, 1.62) - 0.26)
	title_shadow.modulate.a = op

func _notification(what):
	if Engine.is_editor_hint() or not is_node_ready(): return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if playing(): show_modal("pause")
		game.save()
		if sound and sound.music and sound.music.playing:
			sound.music.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_sync_music()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		game.save()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()

func playing():
	return screen == "game" and modal == "" and not game.match_data.is_empty() and game.match_data.get("state", "") == "playing"

func _process(delta):
	if Engine.is_editor_hint(): return
	delta = minf(delta, 0.05)
	t_anim += delta
	modal_time += delta
	effect_time += delta
	highlight_time += delta
	screen_time += delta
	if screen == "home":
		home_time += delta
		date_timer += delta
		if date_timer >= 30.0:
			date_timer = 0.0
			game.refresh_dates()
	if closing_modal != "":
		closing_time += delta
		if closing_time >= 0.16 or not game.prefs[4]:
			closing_modal = ""
	if notice_time > 0:
		notice_time = maxf(0.0, notice_time - delta)
	if share_time > 0:
		share_time = maxf(0.0, share_time - delta)
	if win_delay >= 0.0 and screen == "game" and modal == "":
		win_delay -= delta
		if win_delay <= 0.0 and game.match_data is Dictionary and game.match_data.get("state", "") == "won":
			win_delay = -1.0
			show_modal("won")
	if screen == "game" and playing():
		var m = game.match_data
		var second := int(m.seconds)
		m.seconds += delta
		if second != int(m.seconds):
			if int(m.seconds) % 5 == 0: game.save()
	# Плавное «прокручивание» счётчика очков.
	if screen == "game" and game.match_data is Dictionary:
		var target := float(game.match_data.get("score", 0))
		if not game.prefs[4]:
			display_score = target
		else:
			display_score = lerpf(display_score, target, 1.0 - exp(-11.0 * delta))
			if absf(display_score - target) < 0.35: display_score = target
	score_bump = maxf(0.0, score_bump - delta * 3.0)
	# Пружины кнопок.
	for id in anim.keys():
		var a: Dictionary = anim[id]
		var th := 1.0 if str(id) == hover else 0.0
		var tp := 1.0 if str(id) == pressed else 0.0
		if not game.prefs[4]:
			a.h = th
			a.p = tp
		else:
			a.h = lerpf(float(a.h), th, 1.0 - exp(-16.0 * delta))
			a.p = lerpf(float(a.p), tp, 1.0 - exp(-30.0 * delta))
		a.rel = float(a.rel) + delta
	# Переключатели и слайдер.
	for i in 5:
		var tgt := 1.0 if game.prefs[i] else 0.0
		if game.prefs[4] and modal == "settings":
			toggle_anim[i] = lerpf(float(toggle_anim[i]), tgt, 1.0 - exp(-15.0 * delta))
			if absf(float(toggle_anim[i]) - tgt) < 0.005: toggle_anim[i] = tgt
		else:
			toggle_anim[i] = tgt
	var vt := float(game.progress.get("volume", 0.8))
	if game.prefs[4]:
		volume_anim = lerpf(volume_anim, vt, 1.0 - exp(-22.0 * delta))
		if absf(volume_anim - vt) < 0.003: volume_anim = vt
	else:
		volume_anim = vt
	_update_fx(delta)
	_update_title()
	queue_redraw()

func _update_fx(delta):
	var i := 0
	while i < fx_sparks.size():
		var p: Dictionary = fx_sparks[i]
		if float(p.delay) > 0.0:
			p.delay = float(p.delay) - delta
			i += 1
			continue
		p.life = float(p.life) + delta
		if float(p.life) >= float(p.max):
			fx_sparks.remove_at(i)
			continue
		p.p = p.p + p.v * delta
		p.v.y = float(p.v.y) + float(p.g) * delta
		p.v = p.v * exp(-1.7 * delta)
		p.rot = float(p.rot) + float(p.vr) * delta
		i += 1
	i = 0
	while i < ripples.size():
		var r: Dictionary = ripples[i]
		r.t = float(r.t) + delta
		if float(r.t) >= float(r.life): ripples.remove_at(i)
		else: i += 1
	i = 0
	while i < popups.size():
		var q: Dictionary = popups[i]
		q.t = float(q.t) + delta
		if float(q.t) >= float(q.life): popups.remove_at(i)
		else: i += 1

# ---------- Базовые помощники рисования ----------

func col(c: Color, a := 1.0) -> Color:
	return Color(c.r, c.g, c.b, clampf(c.a * ga * a, 0.0, 1.0))

func _set_local(xf: Transform2D) -> void:
	cur_xf = xf
	draw_set_transform_matrix(Transform2D(0.0, ui_origin) * parent_xf * xf)

func push_base():
	_set_local(Transform2D(0.0, base_shift))

func push_pivot(pivot: Vector2, scale: float, offset := Vector2.ZERO):
	_set_local(Transform2D(0.0, Vector2(scale, scale), 0.0, base_shift + pivot + offset))

func _frame_rect(rect: Rect2) -> Rect2:
	var full := parent_xf * cur_xf
	var a := full * rect.position
	var b := full * rect.end
	return Rect2(minf(a.x, b.x), minf(a.y, b.y), absf(b.x - a.x), absf(b.y - a.y))

func panel(rect: Rect2, color: Color, radius := 0, border := Color.TRANSPARENT, shadow := false, sh_alpha := -1.0, sh_size := -1.0, sh_off_y := -1.0, border_w := 1) -> void:
	var c2 := col(color)
	var b2 := col(border)
	var sa := (0.12 if sh_alpha < 0.0 else sh_alpha) * ga
	var ss := (10.0 if sh_size < 0.0 else sh_size)
	var so := (5.0 if sh_off_y < 0.0 else sh_off_y)
	var key := [c2.to_rgba32(), radius, b2.to_rgba32(), shadow, int(round(sa * 1000.0)), int(ss), int(so), border_w]
	if not styles.has(key):
		var st := StyleBoxFlat.new()
		st.bg_color = c2
		st.set_corner_radius_all(radius)
		if b2.a > 0.0:
			st.border_color = b2
			st.set_border_width_all(border_w)
		if shadow:
			st.shadow_color = Color(0.05, 0.14, 0.30, sa)
			st.shadow_size = int(round(ss))
			st.shadow_offset = Vector2(0, so)
		styles[key] = st
	draw_style_box(styles[key], rect)

func panel_radii(rect: Rect2, color: Color, radii: Array, border := Color.TRANSPARENT, border_w := 1) -> void:
	var c2 := col(color)
	var b2 := col(border)
	var key := ["rr", c2.to_rgba32(), b2.to_rgba32(), radii[0], radii[1], radii[2], radii[3], border_w]
	if not styles.has(key):
		var st := StyleBoxFlat.new()
		st.bg_color = c2
		st.corner_radius_top_left = radii[0]
		st.corner_radius_top_right = radii[1]
		st.corner_radius_bottom_right = radii[2]
		st.corner_radius_bottom_left = radii[3]
		if b2.a > 0.0:
			st.border_color = b2
			st.set_border_width_all(border_w)
		styles[key] = st
	draw_style_box(styles[key], rect)

func text_w(s, fs: int, is_bold := false) -> float:
	var f: Font = bold if is_bold else normal
	return f.get_string_size(str(s), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

func txt(s, x: float, y: float, fs: int, color: Color = INK, is_bold := false, align := 0, max_width := 0.0, outline := 0, outline_color := Color.TRANSPARENT) -> void:
	var f: Font = bold if is_bold else normal
	var t := str(s)
	var width := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if max_width > 0.0 and width > max_width:
		fs = maxi(8, floori(fs * max_width / width))
		width = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var px := x
	if align == 1: px = x - width * 0.5
	elif align == 2: px = x - width
	var pos := Vector2(px, y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5).round()
	if outline > 0:
		draw_string_outline(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, col(outline_color))
	draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col(color))

func label(s, x: float, y: float, fs: int, color: Color = INK, is_bold := false, centered := false, max_width := 440.0) -> void:
	txt(s, x, y, fs, color, is_bold, 1 if centered else 0, max_width)

func icon(id, x: float, y: float, side := 24.0, color: Color = NAVY) -> void:
	var idx: int = SYMBOLS.find(id)
	if idx < 0: idx = 0
	var src := Rect2(idx * 72.0, 0, 72, 72)
	draw_texture_rect_region(ICONS, Rect2(x - side * 0.5, y - side * 0.5, side, side), src, col(color))

func hit(id: String, rect: Rect2) -> void:
	if not record_hits: return
	var fr := _frame_rect(rect)
	hits.append([str(id), fr])
	hit_rects[str(id)] = fr
	if not anim.has(id):
		anim[id] = {"h": 0.0, "p": 0.0, "rel": 9.0}

func item_h(id: String) -> float:
	if not anim.has(id): return 1.0 if id == hover else 0.0
	return float(anim[id].h)

func item_scale(id: String) -> float:
	if not game.prefs[4]: return 1.0
	var a: Dictionary = anim.get(id, {"h": 1.0 if id == hover else 0.0, "p": 0.0, "rel": 9.0})
	var s := 1.0 + 0.05 * float(a.h) - 0.11 * float(a.p)
	var rel: float = float(a.rel)
	if rel < 0.55:
		s += 0.115 * exp(-rel * 9.5) * sin(rel * 25.0)
	return s

func push_item(id: String, center: Vector2) -> float:
	var s := item_scale(id)
	var lift := Vector2.ZERO
	if game.prefs[4]:
		lift = Vector2(0, -2.0 * item_h(id) + 1.2 * float(anim.get(id, {}).get("p", 0.0)))
	push_pivot(center, s, lift)
	return item_h(id)

func star(center: Vector2, outer: float, color: Color, inner_ratio := 0.46, rot := -PI / 2.0, n := 5) -> void:
	draw_colored_polygon(UI.star_points(center.x, center.y, outer, outer * inner_ratio, n, rot), col(color))

func sparkle(center: Vector2, r: float, color: Color, rot := 0.0) -> void:
	draw_colored_polygon(UI.sparkle_points(center.x, center.y, r, 0.24, rot), col(color))

func soft_blob(c: Vector2, r: float, color: Color, strength := 1.0) -> void:
	for i in 6:
		var rr := r * (1.0 - i * 0.14)
		draw_circle(c, rr, col(color, 0.028 * strength))

func spawn_sparks(pos: Vector2, count: int, colors: Array, vmin := 55.0, vmax := 175.0, size := 3.2, grav := 160.0, kind := "dot", delay_spread := 0.0, life := 0.55, dir := -PI / 2.0, spread := PI * 0.9, delay_base := 0.0) -> void:
	for i in count:
		var ang := dir + _seed.randf_range(-spread * 0.5, spread * 0.5)
		var sp := _seed.randf_range(vmin, vmax)
		fx_sparks.append({
			"p": pos + Vector2(_seed.randf_range(-3, 3), _seed.randf_range(-3, 3)),
			"v": Vector2(cos(ang), sin(ang)) * sp,
			"life": 0.0, "max": life * _seed.randf_range(0.75, 1.25),
			"c": colors[_seed.randi() % colors.size()], "size": size * _seed.randf_range(0.65, 1.3),
			"kind": kind, "g": grav, "rot": _seed.randf_range(0, TAU), "vr": _seed.randf_range(-7, 7),
			"delay": delay_base + _seed.randf_range(0.0, delay_spread)
		})

func spawn_ripple(pos: Vector2, color: Color, strength := 1.0) -> void:
	ripples.append({"p": pos, "t": 0.0, "life": 0.38, "c": color, "s": strength})

# === SECTION: HOME ===

func _draw():
	if not normal: return
	hits.clear()
	hit_rects.clear()
	# Фон за пределами игрового кадра (планшеты, широкие окна).
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#E9F1FB"))
	if size.x > W + 1.0 or size.y > H + 1.0:
		var side := (size.x - W) * 0.5
		var top := (size.y - H) * 0.5
		var glow := Color("#D7E7FB")
		if side > 4.0:
			draw_rect(Rect2(0, 0, side, size.y), Color("#E3EEFA"))
			draw_rect(Rect2(size.x - side, 0, side, size.y), Color("#E3EEFA"))
			draw_circle(Vector2(side * 0.45, size.y * 0.28), 150, UI.alpha(glow, 0.45))
			draw_circle(Vector2(size.x - side * 0.45, size.y * 0.7), 170, UI.alpha(glow, 0.4))
		if top > 4.0:
			draw_rect(Rect2(0, 0, size.x, top), Color("#E3EEFA"))
			draw_rect(Rect2(0, size.y - top, size.x, top), Color("#E3EEFA"))
	ui_origin = (size - Vector2(W, H)) * 0.5
	record_hits = true
	parent_xf = Transform2D.IDENTITY
	var slide := 0.0
	ga = 1.0
	if game.prefs[4] and screen_time < 0.36:
		slide = (1.0 - UI.ease_out_cubic(clampf(screen_time / 0.36, 0.0, 1.0))) * 18.0
		ga = clampf(screen_time / 0.22, 0.0, 1.0)
	base_shift = Vector2(0, slide)
	push_base()
	_draw_page_bg()
	if screen == "home": _draw_home()
	else: _draw_game()
	# Закрывающийся призрак модального окна (плавное закрытие).
	base_shift = Vector2.ZERO
	ga = 1.0
	parent_xf = Transform2D.IDENTITY
	push_base()
	if closing_modal != "" and modal == "":
		var keep_hits := hits
		var keep_rects := hit_rects
		hits = []
		hit_rects = {}
		record_hits = false
		var cp := clampf(closing_time / 0.16, 0.0, 1.0)
		var ce := UI.ease_in_cubic(cp)
		_draw_modal_backdrop(1.0 - ce)
		ga = 1.0 - ce
		var grow := 1.0 - 0.055 * ce
		var slide_down := 14.0 * ce
		var gm := _modal_geom(closing_modal)
		var gp := Vector2(W * 0.5, gm[0] + gm[1] * 0.5)
		var pos := gp + Vector2(0, slide_down) - gp * grow
		parent_xf = Transform2D(0.0, Vector2(grow, grow), 0.0, pos)
		base_shift = Vector2.ZERO
		push_base()
		_draw_modal_content(closing_modal)
		parent_xf = Transform2D.IDENTITY
		ga = 1.0
		base_shift = Vector2.ZERO
		push_base()
		record_hits = true
		hits = keep_hits
		hit_rects = keep_rects
	if modal != "":
		parent_xf = Transform2D.IDENTITY
		hits.clear()
		hit_rects.clear()
		base_shift = Vector2.ZERO
		ga = 1.0
		_draw_modal_scene(modal)
		parent_xf = Transform2D.IDENTITY
		base_shift = Vector2.ZERO
		ga = 1.0
		push_base()
	# Уведомления рисуются поверх модальных окон, чтобы ошибки рекламы были видны и из «Трёх ошибок».
	_draw_toast()
	_draw_fx_overlays()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_page_bg():
	base_shift = Vector2.ZERO if base_shift == Vector2.ZERO else base_shift
	var top := -base_shift.y - 4.0
	var bottom_col := Color("#EAF2FC")
	for i in 18:
		var u := float(i) / 17.0
		var c := UI.BG_TOP.lerp(bottom_col, UI.ease_in_out(u))
		draw_rect(Rect2(-base_shift.x, top + u * (H + 8.0), W, H / 17.0 + 1.5), col(c))
	if screen == "home":
		soft_blob(Vector2(392, 112), 190, Color("#76ACFF"), 0.95)
		soft_blob(Vector2(26, 452), 160, Color("#FFD36A"), 0.75)
		soft_blob(Vector2(392, 792), 160, Color("#7E8DFF"), 0.55)
		soft_blob(Vector2(66, 80), 100, Color("#8CC8FF"), 0.5)
	else:
		soft_blob(Vector2(402, 58), 180, Color("#72A8FF"), 0.85)
		soft_blob(Vector2(12, 430), 180, Color("#9188FF"), 0.42)
		soft_blob(Vector2(428, 716), 130, Color("#FFD36A"), 0.5)
		soft_blob(Vector2(220, 812), 160, Color("#78C5FF"), 0.38)

func _draw_fx_overlays():
	base_shift = Vector2.ZERO
	push_base()
	ga = 1.0
	# Волны от нажатий.
	for r in ripples:
		var p: float = clampf(float(r.t) / float(r.life), 0.0, 1.0)
		var e := UI.ease_out_cubic(p)
		var rad := lerpf(7.0, 42.0, e) * float(r.s)
		var a := pow(1.0 - p, 2.0)
		var rc: Color = r.c
		draw_circle(r.p, rad, col(rc, 0.10 * a))
		draw_arc(r.p, rad, 0.0, TAU, 36, col(rc, 0.62 * a), 2.4, true)
	# Искры и частицы.
	for s in fx_sparks:
		if float(s.delay) > 0.0: continue
		var u: float = clampf(float(s.life) / float(s.max), 0.0, 1.0)
		var a2: float = pow(1.0 - u, 1.25)
		var sc: Color = s.c
		var rad2: float = float(s.size) * (1.0 - 0.45 * u)
		match s.kind:
			"star":
				draw_colored_polygon(UI.sparkle_points(s.p.x, s.p.y, rad2 * 1.5, 0.26, float(s.rot)), col(sc, a2))
			"ring":
				draw_arc(s.p, rad2 * 2.8, 0.0, TAU, 20, col(sc, a2 * 0.8), 2.0, true)
			"rect":
				draw_set_transform(ui_origin + s.p, float(s.rot), Vector2.ONE)
				draw_rect(Rect2(-rad2, -rad2 * 0.55, rad2 * 2.0, rad2 * 1.1), col(sc, a2))
				push_base()
			_:
				draw_circle(s.p, rad2, col(sc, a2))
	push_base()

func item_lift_offset(id: String) -> Vector2:
	if not game.prefs[4]: return Vector2.ZERO
	var a: Dictionary = anim.get(id, {"h": 0.0, "p": 0.0})
	return Vector2(0, -2.0 * float(a.h) + 1.2 * float(a.p))

func draw_button(id: String, rect: Rect2, title: String, style := "primary", symbol := "", sub := "", radius := 18.0, idle := false, fs := 18) -> void:
	hit(id, rect)
	var center := rect.get_center()
	var s := item_scale(id)
	if not anim.has(id): anim[id] = {"h": 0.0, "p": 0.0, "rel": 9.0}
	var lift := item_lift_offset(id) if id != pressed else Vector2.ZERO
	push_pivot(center, s, lift)
	var h := item_h(id)
	var w := rect.size.x
	var hh := rect.size.y
	var pulse := (0.5 + 0.5 * sin(t_anim * 2.2)) if game.prefs[4] else 0.4
	var bg := ROYAL
	var fg := WHITE
	var border := Color(1, 1, 1, 0.18)
	var gloss := 0.15
	var halo := Color(ROYAL, 0.0)
	var sh_a := 0.0
	var sh_s := 8.0
	var sh_y := 4.0
	match style:
		"primary":
			bg = ROYAL.lerp(Color("#3A7CF4"), 0.22 + 0.38 * h)
			fg = WHITE
			halo = UI.alpha(ROYAL, 0.15 + 0.05 * pulse + 0.10 * h)
			sh_a = 0.25
			sh_s = 13.0 + 5.0 * h
			sh_y = 6.0 + 1.5 * h
		"gold":
			bg = GOLD.lerp(GOLD_BRIGHT, 0.35 + 0.35 * h)
			fg = Color("#3A2500")
			border = Color(1, 1, 1, 0.5)
			gloss = 0.38
			halo = UI.alpha(GOLD, 0.2 + 0.06 * pulse + 0.1 * h)
			sh_a = 0.24
			sh_s = 13.0 + 5.0 * h
			sh_y = 6.0 + 1.5 * h
		"secondary":
			bg = Color("#EAF2FF").lerp(Color("#DCE9FF"), 0.4 + 0.5 * h)
			fg = ROYAL_DARK
			border = BORDER.lerp(UI.alpha(ROYAL, 0.5), h)
			gloss = 0.0
			sh_a = 0.07 + 0.05 * h
			sh_s = 8.0 + 4.0 * h
			sh_y = 4.0
		"white":
			bg = WHITE.lerp(Color("#F5F9FF"), h)
			fg = INK
			border = BORDER.lerp(UI.alpha(ROYAL, 0.5), h)
			gloss = 0.0
			sh_a = 0.09 + 0.06 * h
			sh_s = 10.0 + 4.0 * h
			sh_y = 5.0
		"ghost":
			bg = UI.alpha(ROYAL, 0.0).lerp(UI.alpha(ROYAL, 0.09), h)
			fg = ROYAL.lerp(ROYAL_DARK, h)
			border = Color.TRANSPARENT
			gloss = 0.0
		"dark":
			bg = Color("#183B7A").lerp(Color("#1E4B96"), h)
			fg = WHITE
			halo = UI.alpha(Color("#0B1F46"), 0.18 + 0.08 * h)
			sh_a = 0.22
			sh_s = 12.0
			sh_y = 6.0
	if halo.a > 0.0:
		panel(Rect2(-w * 0.5 - 2.0, -hh * 0.5 - 1.0, w + 4.0, hh + 4.0), halo, radius + 3.0)
	panel(Rect2(-w * 0.5, -hh * 0.5, w, hh), bg, radius, border, sh_a > 0.0, sh_a, sh_s, sh_y)
	if gloss > 0.0:
		panel_radii(Rect2(-w * 0.5 + 5.0, -hh * 0.5 + 3.0, w - 10.0, maxf(10.0, hh * 0.40)), Color(1, 1, 1, gloss), [int(radius) - 4, int(radius) - 4, 8, 8])
	# Периодический блик на главных кнопках и подсветка при наведении.
	if (idle or h > 0.30) and game.prefs[4]:
		var sweep_t := 0.0
		var da := 0.0
		if idle:
			var cyc := fmod(t_anim * 0.36 + 0.18, 1.0)
			if cyc < 0.34:
				sweep_t = cyc / 0.34
				da = sin(sweep_t * PI) * 0.30
		if h > 0.30:
			var cyc2 := fmod(t_anim * 0.55 + 0.35, 1.0)
			var a_h := UI.ease_in_out(clampf((h - 0.30) / 0.35, 0.0, 1.0)) * 0.13
			da = maxf(da, a_h * (0.55 + 0.45 * sin(cyc2 * PI * 2.0)))
			if da > 0.0 and sweep_t == 0.0: sweep_t = cyc2
		if da > 0.01:
			var x_start := -w * 0.5 + 26.0
			var x_end := w * 0.5 - 26.0
			var cx := lerpf(x_start, x_end, UI.ease_in_out(sweep_t))
			var half := 9.0 + w * 0.035
			var slant := 11.0
			var top_y := -hh * 0.5 + 4.5
			var bot_y := hh * 0.5 - 4.5
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx + slant - half, top_y), Vector2(cx + slant + half, top_y),
				Vector2(cx + half, bot_y), Vector2(cx - half, bot_y)
			]), col(Color(1, 1, 1, da)))
	if symbol != "":
		var icx := -w * 0.5 + 34.0
		var bubble := Color(1, 1, 1, 0.19) if style in ["primary", "dark"] else (Color(1, 1, 1, 0.42) if style == "gold" else UI.alpha(ROYAL, 0.10))
		draw_circle(Vector2(icx, 0), 15.5, col(bubble))
		icon(symbol, icx, 0, 18.0, fg)
	var tx := 8.0 if symbol != "" else 0.0
	var maxw := w - (76.0 if symbol != "" else 28.0)
	if sub == "":
		txt(title, tx, 0, fs, fg, true, 1, maxw)
	else:
		txt(title, tx, -9.0, fs - 1, fg, true, 1, maxw)
		txt(sub, tx, 11.0, 11, UI.alpha(fg, 0.86), true, 1, maxw)
	push_base()

func draw_tool(id: String, symbol: String, center: Vector2, card := true, tint_color := NAVY, side := 44.0, radius := 14.0, disabled := false, badge := "", active := false, caption := "", badge_color := CORAL) -> void:
	var r := Rect2(center.x - side * 0.5, center.y - side * 0.5, side, side)
	if not disabled: hit(id, r)
	var s := item_scale(id) if not disabled else 1.0
	var lift := item_lift_offset(id) if not disabled else Vector2.ZERO
	push_pivot(center, s, lift)
	var h := item_h(id) if not disabled else 0.0
	var half := side * 0.5
	if card or h > 0.01 or disabled:
		var bg := WHITE.lerp(Color("#F1F7FF"), h)
		var bc := BORDER.lerp(UI.alpha(ROYAL, 0.55), h)
		var sh_a := 0.09 + 0.07 * h
		if active:
			bg = ROYAL.lerp(Color("#3A7CF4"), 0.25 + 0.4 * h)
			bc = ROYAL.lerp(Color("#5C97FF"), h)
			sh_a = 0.28
		if disabled:
			bg = Color("#F6F9FD")
			bc = Color("#E8EFF8")
		panel(Rect2(-half, -half, side, side), bg, radius, bc, not disabled, sh_a, (12.0 if active else 8.0) + 4.0 * h, (5.0 if active else 4.0) + 1.5 * h)
	else:
		panel(Rect2(-half, -half, side, side), UI.alpha(ROYAL, 0.08 * h), radius)
	var ic := tint_color
	if disabled: ic = Color("#A9B8CC")
	elif active: ic = WHITE
	elif card: ic = tint_color.lerp(ROYAL, 0.55 * h)
	var ic_y := -7.0 if caption != "" else 0.0
	icon(symbol, 0, ic_y, (side * 0.42 if caption != "" else side * 0.5), ic)
	if caption != "":
		var cc: Color = Color(1, 1, 1, 0.94) if active else (Color("#A9B8CC") if disabled else SLATE.lerp(ROYAL_DARK, 0.7 * h))
		txt(caption, 0, 15.0, 10, cc, true, 1, side - 4.0)
	if badge != "":
		var bw := maxf(20.0, text_w(badge, 10, true) + 11.0)
		var by := -half - 2.0 if caption == "" else -half + 1.0
		panel(Rect2(half - bw + 2.0, by, bw, 17.0), badge_color, 8.5, WHITE, false, 0.0, 0.0, 0.0, 2)
		txt(badge, half - bw * 0.5 + 2.0, by + 8.5, 10, WHITE, true, 1)
	push_base()

func _draw_goals(rect: Rect2, compact := false) -> void:
	if compact:
		_draw_goals_compact(rect)
		return
	panel(rect, WHITE, 22, BORDER, true, 0.085, 13, 6)
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var rp: Dictionary = game.progress
	var p_anim := 1.0
	if game.prefs[4]:
		var base_t := home_time if screen == "home" and modal == "" else modal_time
		p_anim = UI.ease_out_cubic(clampf(base_t / 0.85, 0.0, 1.0))
		if base_t > 0.85: p_anim = 1.0 + 0.0 * sin(t_anim)
	var rows := [
		["sun", "Цель дня", int(rp.daily), 2, GOLD_DEEP, GOLD_SOFT],
		["calendar", "Цель недели", int(rp.weekly), 10, EMERALD, EMERALD_SOFT],
	]
	for k in 2:
		var row: Array = rows[k]
		var cy: float = y + (29.0 if k == 0 else 80.0)
		var accent: Color = row[4]
		panel(Rect2(x + 16.0, cy - 18.0, 36.0, 36.0), row[5], 12)
		icon(row[0], x + 34.0, cy, 19.0, accent)
		txt(row[1], x + 62.0, cy - 1.0, 16, INK, true, 0, w - 180.0)
		txt("%d / %d" % [row[2], row[3]], x + w - 18.0, cy - 1.0, 15, accent, true, 2)
		var track := Rect2(x + 62.0, cy + 17.0, w - 80.0, 9.0)
		panel(track, Color("#E8F0F9"), 5)
		var frac := clampf(float(row[2]) / float(row[3]), 0.0, 1.0) * p_anim
		# Лёгкая пульсация, когда цель выполнена.
		if frac >= 0.999 and game.prefs[4]:
			var glow := 0.12 + 0.10 * (0.5 + 0.5 * sin(t_anim * 3.0 + k))
			panel(Rect2(track.position.x - 1.0, track.position.y - 2.0, track.size.x + 2.0, track.size.y + 4.0), UI.alpha(accent, glow), 7)
		if frac > 0.02:
			var fw := maxf(12.0, track.size.x * frac)
			panel(Rect2(track.position.x, track.position.y, fw, 9.0), accent, 5)
			panel(Rect2(track.position.x + 2.5, track.position.y + 1.5, maxf(4.0, fw - 5.0), 2.5), Color(1, 1, 1, 0.30), 2)
			if game.prefs[4] and frac >= 0.999:
				var sx := fmod(t_anim * 70.0, maxf(1.0, fw - 16.0)) + track.position.x + 4.0
				draw_circle(Vector2(sx, track.position.y + 4.5), 2.0, col(Color(1, 1, 1, 0.55)))
		else:
			# Маленькая точка-старт, чтобы пустой трек выглядел живым.
			draw_circle(Vector2(track.position.x + 4.5, track.position.y + 4.5), 2.6, col(UI.alpha(accent, 0.35)))

func _draw_goals_compact(rect: Rect2) -> void:
	panel(rect, PALE, 18, BORDER, false)
	var rp: Dictionary = game.progress
	var p_anim := 1.0
	if game.prefs[4]:
		p_anim = UI.ease_out_cubic(clampf((modal_time - 0.15) / 0.7, 0.0, 1.0))
	var rows := [
		["Цель дня", int(rp.daily), 2, GOLD_DEEP, GOLD],
		["Цель недели", int(rp.weekly), 10, EMERALD, EMERALD],
	]
	for k in 2:
		var row: Array = rows[k]
		var cy: float = rect.position.y + 21.0 + k * 28.0
		var accent: Color = row[3]
		txt(row[0], rect.position.x + 40.0, cy, 13, Color("#27456F"), true, 0, 150.0)
		txt("%d / %d" % [row[1], row[2]], rect.position.x + rect.size.x - 16.0, cy, 13, accent, true, 2)
		var track := Rect2(rect.position.x + 40.0, cy + 9.0, rect.size.x - 56.0, 5.0)
		panel(track, Color("#DCE8F7"), 3)
		var frac := clampf(float(row[1]) / float(row[2]), 0.0, 1.0) * p_anim
		if frac > 0.02:
			panel(Rect2(track.position.x, track.position.y, maxf(6.0, track.size.x * frac), 5.0), row[4], 3)

func _draw_help_link(center: Vector2) -> void:
	var r := Rect2(center.x - 82.0, center.y - 22.0, 164.0, 44.0)
	hit("help", r)
	push_item("help", center)
	var h := item_h("help")
	if h > 0.02:
		panel(Rect2(-82.0, -20.0, 164.0, 40.0), UI.alpha(ROYAL, 0.07 * h), 20)
	icon("help", -52.0, 0.0, 19.0, ROYAL.lerp(ROYAL_DARK, h))
	txt("Как играть", -38.0, 0.0, 15, ROYAL.lerp(ROYAL_DARK, h), true)
	push_base()

func _draw_home():
	if ads: ads.banner(false)
	var m = game.match_data
	var active: bool = not m.is_empty() and m.state != "won"
	# Шапка.
	panel(Rect2(20.0, 30.0, 48.0, 42.0), UI.alpha(ROYAL, 0.16), 14, Color.TRANSPARENT, true, 0.24, 11, 5)
	draw_texture_rect(LOGO, Rect2(24, 27, 42, 42), false, col(WHITE))
	draw_tool("stats", "stats", Vector2(342, 49), true, NAVY, 44.0, 14.0, false)
	draw_tool("settings", "settings", Vector2(396, 49), true, NAVY, 44.0, 14.0, false)
	_draw_hero(HERO_RECT)
	_draw_goals(GOALS_RECT, false)
	if active:
		draw_button("continue", Rect2(22, 420, 396, 58), "Продолжить игру", "primary", "play", "", 18.0, true, 19)
		var meta := "%s  ·  %s" % [Game.LEVELS[m.level], Game.clock(m.seconds)]
		txt(meta, 220, 498, 13, SLATE, true, 1)
		var sy := 527.0
		txt("Новая", 24, sy, 21, NAVY, true, 0, 90)
		txt("игра", 24.0 + text_w("Новая", 21, true) + 5.0, sy, 21, ROYAL, true, 0, 90)
		var top := 545.0
		for k in 4:
			_draw_level_row("level" + str(k), Game.LEVELS[k], k, Rect2(22, top + k * 61.0, 396, 54.0))
		_draw_help_link(Vector2(220, 822))
	else:
		var sy := 432.0
		txt("Новая", 24, sy, 21, NAVY, true, 0, 90)
		txt("игра", 24.0 + text_w("Новая", 21, true) + 5.0, sy, 21, ROYAL, true, 0, 90)
		var top := 456.0
		for k in 4:
			_draw_level_row("level" + str(k), Game.LEVELS[k], k, Rect2(22, top + k * 82.0, 396, 66.0))
		_draw_help_link(Vector2(220, 808))

func _draw_level_row(id: String, title: String, level: int, rect: Rect2) -> void:
	hit(id, rect)
	var center := rect.get_center()
	push_pivot(center, item_scale(id), item_lift_offset(id))
	var h := item_h(id)
	var w := rect.size.x
	var hh := rect.size.y
	var accent: Color = level_accents[level]
	panel(Rect2(-w * 0.5, -hh * 0.5, w, hh), WHITE.lerp(Color("#F7FAFF"), h), 18, BORDER.lerp(UI.alpha(ROYAL, 0.5), h), true, 0.085 + 0.07 * h, 11.0 + 5.0 * h, 5.0 + 2.0 * h)
	var ix := -w * 0.5 + 32.0
	panel(Rect2(ix - 18.0, -18.0, 36.0, 36.0), UI.alpha(accent, 0.10 + 0.06 * h), 11)
	for j in 4:
		var bh := 5.0 + j * 3.4
		var bx := ix - 9.0 + j * 5.0
		panel(Rect2(bx, 9.0 - bh, 3.6, bh), (accent if j <= level else UI.alpha(accent, 0.24)), 2)
	txt(title, -w * 0.5 + 62.0, 0.0, 18, INK, true, 0, w - 140.0)
	var cx := w * 0.5 - 33.0 + 3.5 * h
	panel(Rect2(cx - 14.0, -14.0, 28.0, 28.0), PALE.lerp(UI.alpha(accent, 0.14), h), 14)
	icon("right", cx + 0.5, 0.0, 16.0, accent.lerp(ROYAL, h * 0.5))
	push_base()

# === SECTION: HERO ===

func _hp(ox: float, oy: float, lx: float, ly: float) -> Vector2:
	return Vector2(ox + lx, oy + ly)

func _hpoly(ox: float, oy: float, arr: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in arr:
		pts.append(Vector2(ox + float(p[0]), oy + float(p[1])))
	return pts

func _hero_band_color(u: float) -> Color:
	if u < 0.52:
		return Color("#EAF6FF").lerp(Color("#C3E2FF"), u / 0.52)
	elif u < 0.68:
		return Color("#C3E2FF").lerp(Color("#EAF7FF"), (u - 0.52) / 0.16)
	elif u < 0.80:
		return Color("#EAF7FF").lerp(Color("#5FA1EC"), (u - 0.68) / 0.12)
	return Color("#5FA1EC").lerp(Color("#2D66C9"), (u - 0.80) / 0.20)

func _draw_hero(rect: Rect2) -> void:
	var ox := rect.position.x
	var oy := rect.position.y
	var w := rect.size.x
	var hh := rect.size.y
	var t := t_anim if game.prefs[4] else 1.7
	# Основа сцены: глубокий синий цвет у нижних скруглённых углов.
	panel(rect, Color("#1B4B9A"), 24)
	# Вертикальный градиент неба и озера полосами (верхние углы скруглены).
	for i in 42:
		var u := float(i) / 41.0
		var c := _hero_band_color(u)
		panel_radii(Rect2(ox, oy + i * 3.1, w, 3.45), c, [24, 24, 0, 0])
	# Солнце: мягкое пульсирующее свечение и медленное вращение лучей.
	var sun := _hp(ox, oy, 336.0 + sin(t * 0.23) * 5.0, 49.0 + cos(t * 0.17) * 2.6)
	var sun_pulse := 0.5 + 0.5 * sin(t * 1.55)
	var sun_r := 17.5 + sun_pulse * 1.2
	for k in 4:
		var gr := sun_r + 46.0 - k * 9.0
		draw_circle(sun, gr, col(Color(1.0, 0.83, 0.43), 0.045 + 0.028 * k))
	for k in 10:
		var ang := t * 0.20 + float(k) * TAU / 10.0
		var r0 := sun_r + 11.0 + 1.5 * sin(t * 1.2 + k * 1.3)
		var r1 := r0 + 5.0 + 3.5 * (0.5 + 0.5 * sin(t * 1.1 + k * 1.9))
		draw_line(sun + Vector2(cos(ang), sin(ang)) * r0, sun + Vector2(cos(ang), sin(ang)) * r1, col(Color("#FFE7A6"), 0.42), 1.8, true)
	draw_circle(sun, sun_r, col(Color("#FFD166")))
	draw_circle(sun + Vector2(-3.5, -3.0), sun_r * 0.62, col(Color("#FFE9AE")))
	draw_arc(sun, sun_r - 0.6, 0.0, TAU, 34, col(Color(1, 1, 1, 0.35)), 1.2, true)
	# Облака, лениво дрейфующие вправо-влево.
	var c1 := _hp(ox, oy, 236.0 + sin(t * 0.075) * 9.0, 25.0 + sin(t * 0.21) * 1.2)
	UI.cloud(self, c1, 0.82, col(Color(1, 1, 1, 0.62)))
	var c2 := _hp(ox, oy, 322.0 + sin(t * 0.055 + 1.2) * 11.0, 70.0 + cos(t * 0.19) * 1.3)
	UI.cloud(self, c2, 0.56, col(Color(1, 1, 1, 0.56)))
	var c3 := _hp(ox, oy, 276.0 + sin(t * 0.09 + 2.1) * 7.0, 43.0 + sin(t * 0.25 + 0.7) * 1.0)
	UI.cloud(self, c3, 0.44, col(Color(1, 1, 1, 0.38)))
	# Птицы: плавно парят и машут крыльями.
	for k in 3:
		var bx := 196.0 + float(k) * 13.0 + sin(t * 0.22 + k * 1.7) * 16.0
		var by := 31.0 + float(k % 2) * 9.0 + cos(t * 0.55 + k * 1.4) * 3.0
		var flap := sin(t * 4.6 + k * 1.2) * 1.5
		var p := _hp(ox, oy, bx, by)
		var wing_col := col(Color("#3A6EB5"), 0.62)
		draw_polyline(PackedVector2Array([
			p + Vector2(-4.5, 0.5 - flap), p + Vector2(-1.8, -0.9 - flap * 0.3), p,
			p + Vector2(1.8, -0.9 - flap * 0.3), p + Vector2(4.5, 0.5 - flap)
		]), wing_col, 1.25, true)
	# Дальние хребты.
	draw_colored_polygon(_hpoly(ox, oy, [
		[116, 132], [156, 110], [188, 91], [212, 99], [240, 86], [266, 96], [296, 84], [322, 95],
		[348, 84], [372, 96], [390, 88], [390, 146], [116, 146]
	]), col(Color("#A8CFFA"), 0.92))
	draw_colored_polygon(_hpoly(ox, oy, [
		[286, 136], [318, 110], [338, 101], [358, 111], [374, 98], [388, 106], [388, 146], [286, 146]
	]), col(Color("#8EBCF5"), 0.95))
	# Главная гора: светлая и теневая грани, снежная шапка.
	draw_colored_polygon(_hpoly(ox, oy, [
		[142, 149], [186, 123], [214, 102], [242, 82], [258, 63], [282, 33],
		[298, 52], [310, 60], [330, 78], [348, 99], [370, 127], [334, 149]
	]), col(Color("#6FA6F1")))
	draw_colored_polygon(_hpoly(ox, oy, [
		[282, 33], [298, 52], [310, 60], [330, 78], [348, 99], [370, 127], [334, 149],
		[314, 133], [320, 106], [303, 82], [295, 66], [300, 60], [288, 46]
	]), col(Color("#4B86E2")))
	draw_colored_polygon(_hpoly(ox, oy, [
		[282, 33], [298, 52], [310, 60], [322, 73], [307, 64], [311, 73], [294, 59], [297, 68],
		[282, 54], [278, 66], [267, 61], [256, 73], [250, 67], [258, 57], [263, 55], [270, 50]
	]), col(Color("#F9FDFF")))
	draw_colored_polygon(_hpoly(ox, oy, [
		[154, 147], [190, 124], [216, 103], [244, 83], [260, 64], [281, 35], [276, 62], [252, 94],
		[226, 116], [196, 136], [170, 149]
	]), col(Color(1, 1, 1, 0.10)))
	draw_polyline(_hpoly(ox, oy, [[281, 36], [260, 66], [242, 84], [214, 104], [186, 125], [148, 149]]), col(Color(1, 1, 1, 0.38)), 1.4, true)
	# Искры на снегу.
	for sp in hero_sparkles:
		var tw := 0.5 + 0.5 * sin(t * float(sp.sp) + float(sp.ph))
		var pos := _hp(ox, oy, float(sp.x) + sin(t * 0.3 + float(sp.ph)) * 3.0, float(sp.y))
		sparkle(pos, float(sp.r) * (0.55 + 0.55 * tw), col(Color(1, 1, 1, 0.25 + 0.65 * tw)), 0.3 + t * 0.12)
	# Отражения и блики на воде.
	for k in 6:
		var lw := 26.0 + 16.0 * sin(t * 0.8 + k * 1.6)
		var lx := 190.0 + float(k) * 27.0 + sin(t * 0.33 + k * 1.1) * 5.0
		var ly := 126.5 + float(k % 3) * 3.0
		panel(Rect2(ox + lx - lw * 0.5, oy + ly, lw, 1.7), Color(1, 1, 1, 0.20 + 0.08 * sin(t * 1.1 + k)), 1)
	for k in 3:
		var gl := 14.0 + 7.0 * sin(t * 1.3 + k * 1.4)
		panel(Rect2(ox + 327.0 - gl * 0.5 + sin(t * 0.5 + k) * 2.2, oy + 130.0 + k * 3.6, gl, 1.9), Color("#FFE08A", 0.42 + 0.16 * sin(t * 1.6 + k)), 1)
	# Лодка с парусом? Маленькая точка-парусник на озере для настроения.
	var boat_x := 232.0 + sin(t * 0.18) * 5.0
	var boat_y := 128.0 + sin(t * 1.3) * 0.8
	draw_colored_polygon(_hpoly(ox, oy, [[boat_x - 7, boat_y], [boat_x + 7, boat_y], [boat_x + 4.5, boat_y + 3.0], [boat_x - 4.5, boat_y + 3.0]]), col(Color("#153E86")))
	draw_colored_polygon(_hpoly(ox, oy, [[boat_x, boat_y - 1], [boat_x, boat_y - 12], [boat_x + 7, boat_y - 2]]), col(Color(1, 1, 1, 0.92)))
	draw_colored_polygon(_hpoly(ox, oy, [[boat_x - 1.2, boat_y - 1], [boat_x - 1.2, boat_y - 9], [boat_x - 6, boat_y - 2]]), col(Color("#E7F3FF", 0.85)))
	# Берег и поющие на ветру сосны.
	draw_colored_polygon(_hpoly(ox, oy, [
		[238, 151], [268, 143], [298, 136], [324, 131], [348, 129], [368, 132], [380, 138],
		[376, 145], [344, 149], [296, 150], [258, 152]
	]), col(Color("#1C4FA2")))
	var pines := [
		[255, 147, 15, 8, 0],
		[287, 145, 23, 10, 1],
		[300, 142, 30, 12, 0],
		[317, 145, 41, 15, 1],
		[333, 147, 31, 13, 2],
		[348, 143, 46, 17, 0],
		[363, 142, 35, 14, 1],
		[377, 143, 52, 19, 2],
		[385, 141, 30, 11, 0],
	]
	var pine_cols := [Color("#1B50A9"), Color("#154592"), Color("#2762C1")]
	for pn in pines:
		var bx: float = pn[0]
		var by: float = pn[1]
		var ph: float = pn[2]
		var pw: float = pn[3]
		var sway := (sin(t * 1.55 + bx * 0.075) * (0.8 + ph * 0.05) + sin(t * 0.62 + bx * 0.03) * 0.55) * (pw / 15.0)
		UI.pine(self, _hp(ox, oy, bx, by), ph, pw, col(pine_cols[int(pn[4])]), sway)
	# Флаг на вершине: процедурная волна по сегментам.
	var px := 286.0
	var flag_l := 35.0
	var segs := 10
	var top_pts: Array = []
	var bot_pts: Array = []
	for i in segs + 1:
		var u := float(i) / float(segs)
		var wave := sin(u * 2.15 * PI - t * 5.3) * 2.9 * u + sin(u * 1.05 * PI - t * 3.15 + 0.6) * 1.15 * u
		var droop := u * 1.1
		top_pts.append(_hp(ox, oy, px + 1.5 + u * flag_l, 8.0 + wave + droop * 0.35))
		bot_pts.append(_hp(ox, oy, px + 1.5 + u * flag_l, 20.5 + wave + droop))
	for i in segs:
		var u0 := float(i) / float(segs)
		var c := Color("#2A67DF").lerp(Color("#4A98F8"), u0)
		draw_colored_polygon(PackedVector2Array([top_pts[i], top_pts[i + 1], bot_pts[i + 1], bot_pts[i]]), col(c))
		# Золотая полоса по нижнему краю.
		var q0: Vector2 = (top_pts[i] as Vector2).lerp(bot_pts[i] as Vector2, 0.76)
		var q1: Vector2 = (top_pts[i + 1] as Vector2).lerp(bot_pts[i + 1] as Vector2, 0.76)
		draw_colored_polygon(PackedVector2Array([q0, q1, bot_pts[i + 1], bot_pts[i]]), col(Color("#FFD15C")))
	# Эмблема-звезда на полотнище.
	var eu := 0.40
	var ew := sin(eu * 2.15 * PI - t * 5.3) * 2.9 * eu + sin(eu * 1.05 * PI - t * 3.15 + 0.6) * 1.15 * eu
	var emblem := _hp(ox, oy, px + 1.5 + eu * flag_l, 14.2 + ew + eu * 0.7)
	star(emblem, 3.6, Color("#FFE6A0"), 0.45, -PI / 2.0 + sin(t * 3.0 + eu) * 0.18, 5)
	# Древко и навершие.
	draw_line(_hp(ox, oy, px, 35.0), _hp(ox, oy, px, 7.0), col(Color("#27529A")), 2.0, true)
	draw_line(_hp(ox, oy, px - 0.5, 34.0), _hp(ox, oy, px - 0.5, 8.0), col(Color(1, 1, 1, 0.28)), 0.8, true)
	draw_circle(_hp(ox, oy, px, 6.4), 2.2, col(Color("#FFD15C")))
	# Пылинки / снежные искры, парящие в воздухе.
	for mt in motes:
		var mx := float(mt.x) + sin(t * float(mt.sp) + float(mt.ph)) * 11.0
		var my := float(mt.y) + cos(t * float(mt.sp) * 0.7 + float(mt.ph)) * 7.0 + fmod(t * 2.2 + float(mt.x), 18.0) * 0.35 - 3.0
		if my > 140.0: my = 140.0
		var tw2 := 0.45 + 0.45 * sin(t * 1.9 + float(mt.ph))
		var mc := Color("#FFE7A8") if mt.warm else Color("#FFFFFF")
		draw_circle(_hp(ox, oy, mx, my), float(mt.r) * (0.7 + 0.3 * tw2), col(mc, 0.22 + 0.42 * tw2))
	# Текст поверх сцены.
	panel(Rect2(ox + 22.0, oy + 15.0, 130.0, 24.0), Color(1, 1, 1, 0.74), 12, Color(1, 1, 1, 0.55))
	icon("medal", ox + 37.0, oy + 27.0, 15.0, ROYAL_DARK)
	txt("Ваше звание", ox + 47.0, oy + 27.0, 12, Color("#284C80"), true, 0, 98.0)
	var rank_name: String = Game.RANKS[game.rank_index()]
	txt(rank_name, ox + 26.0, oy + 63.0, 31, NAVY, true, 0, 225.0, 3, Color(1, 1, 1, 0.38))
	var rw := minf(text_w(rank_name, 31, true), 225.0)
	sparkle(Vector2(ox + 32.0 + rw, oy + 61.0), 4.2, Color(1.0, 0.82, 0.32, 0.9), t * 0.4)
	txt(game.rank_text(), ox + 27.0, oy + 92.0, 12, Color("#1E4277"), true, 0, 278.0)
	# Тонкая светлая рамка и глянцевый блик сверху.
	panel_radii(Rect2(ox + 3.0, oy + 3.0, w - 6.0, 30.0), Color(1, 1, 1, 0.07), [21, 21, 14, 14])
	panel(rect, Color.TRANSPARENT, 24, Color(1, 1, 1, 0.55))

# === SECTION: GAME ===

func _pulse_highlight(i: int) -> void:
	highlight_time = 0.0
	highlight_cell = i

func _draw_game():
	if ads: ads.banner(true)
	var m = game.match_data
	# Шапка.
	draw_tool("home", "back", Vector2(30, 32), true, NAVY, 38.0, 13.0, false)
	txt(Game.LEVELS[m.level], 220, 32, 25, NAVY, true, 1, 205.0)
	draw_tool("sound", "sound" if game.prefs[0] else "mute", Vector2(356, 32), true, NAVY, 38.0, 13.0, false)
	draw_tool("pause", "pause", Vector2(402, 32), true, NAVY, 38.0, 13.0, false)
	_draw_chips()
	_draw_hud_stats()
	_draw_board()
	_draw_toolbar()
	_draw_numpad()
	_draw_ad_slot()
	_draw_popups()

func _draw_chips() -> void:
	var m = game.match_data
	# Чип очков с плавным «прокручиванием» и подпрыгиванием при начислении.
	var center := Vector2(85, 77.5)
	var bump := UI.ease_out_cubic(clampf(score_bump, 0.0, 1.0)) if game.prefs[4] else 0.0
	push_pivot(center, 1.0 + 0.085 * bump, Vector2.ZERO)
	if bump > 0.03:
		panel(Rect2(-71.0 - 2.0, -16.5 - 2.0, 146.0, 37.0), UI.alpha(GOLD, 0.28 * bump), 19)
	panel(Rect2(-71.0, -16.5, 142.0, 33.0), GOLD_SOFT.lerp(Color("#FFEDB8"), 0.5 * bump), 16.5, GOLD_BORDER, true, 0.10, 7, 3)
	star(Vector2(-51.0, 0.0), 8.5, Color("#F0A500"), 0.46, -PI / 2.0 + 0.08 * bump, 5)
	star(Vector2(-51.0, -0.4), 4.2, Color("#FFE07A"), 0.46, -PI / 2.0, 5)
	txt("ОЧКИ", -37.0, 0.0, 10, Color("#8B5B00"), true, 0)
	txt(UI.format_num(roundi(display_score)), 62.0, 0.0, 17, Color("#4A2D00").lerp(Color("#7A4700"), 0.3 * bump), true, 2, 76.0)
	push_base()
	# Чип вероятности.
	panel(Rect2(166.0, 61.0, 260.0, 33.0), PALE, 16.5, BORDER)
	var dot_c := EMERALD if m.level <= 1 else (GOLD_DEEP if m.level == 2 else CORAL)
	draw_circle(Vector2(183.0, 77.5), 6.5, col(UI.alpha(dot_c, 0.18)))
	draw_circle(Vector2(183.0, 77.5), 3.4, col(dot_c))
	txt("≈ %d%% решают это поле" % Game.PROBABILITY[m.level], 300.0, 77.5, 13, Color("#254A80"), true, 1, 214.0)

func _draw_hud_stats() -> void:
	var m = game.match_data
	var titles := ["Ошибки", "Время", "Заполнено"]
	var filled: int = 81 - m.values.count(0)
	var values := ["%d/3" % m.errors, Game.clock(m.seconds), "%d/81" % filled]
	var colors := [CORAL if m.errors > 0 else EMERALD_DARK, NAVY, ROYAL]
	var x0 := 14.0
	var gap := 8.0
	var cw := (W - x0 * 2.0 - gap * 2.0) / 3.0
	for k in 3:
		var left := x0 + k * (cw + gap)
		var rect := Rect2(left, 101.0, cw, 56.0)
		panel(rect, WHITE, 18, BORDER, true, 0.075, 9, 5)
		txt(values[k], left + cw * 0.5, 121.0, 21, colors[k], true, 1, cw - 14.0)
		txt(titles[k], left + cw * 0.5, 143.0, 11, SLATE, true, 1, cw - 14.0)

func _cell_center(i: int) -> Vector2:
	return Vector2(BOARD_X + (i % 9 + 0.5) * CELL, BOARD_Y + (i / 9 + 0.5) * CELL)

func _draw_board() -> void:
	var m = game.match_data
	var sel: int = m.selected
	var anim_on: bool = game.prefs[4]
	var active_fx: bool = anim_on and effect_time < 1.0 and not effect.is_empty()
	var etype: String = str(effect.get("type", "")) if not effect.is_empty() else ""
	var sel_val: int = m.values[sel] if sel >= 0 and sel < 81 else 0
	var has_sel_val: bool = sel_val > 0
	# Рамка-карточка поля.
	panel(Rect2(2, 178, 436, 436), WHITE, 23, BORDER, true, 0.12, 15, 8)
	panel(Rect2(BOARD_X - 1.6, BOARD_Y - 1.6, BOARD_SIZE + 3.2, BOARD_SIZE + 3.2), Color("#DCE8F7"), 14)
	# Линии, разделяющие квадраты 3×3 (видны в зазорах между плитками).
	for k in [1, 2]:
		var sx: float = BOARD_X + float(k) * 3.0 * CELL
		draw_line(Vector2(sx, BOARD_Y + 1.0), Vector2(sx, BOARD_Y + BOARD_SIZE - 1.0), col(Color("#A8BFDD")), 2.4)
		var sy: float = BOARD_Y + float(k) * 3.0 * CELL
		draw_line(Vector2(BOARD_X + 1.0, sy), Vector2(BOARD_X + BOARD_SIZE - 1.0, sy), col(Color("#A8BFDD")), 2.4)
	var pulse_active: bool = anim_on and highlight_time < 0.56 and highlight_cell >= 0 and highlight_cell < 81
	var pcol: int = highlight_cell % 9
	var prow: int = highlight_cell / 9
	for i in 81:
		var r := i / 9
		var c := i % 9
		var tile := Rect2(BOARD_X + c * CELL + 1.3, BOARD_Y + r * CELL + 1.3, CELL - 2.6, CELL - 2.6)
		var digit: int = m.values[i]
		var fixed: bool = m.fixed[i]
		var bad: bool = digit > 0 and not game.correct(i)
		var is_sel: bool = i == sel
		var is_hover: bool = str(hover) == "cell" + str(i) and modal == ""
		var is_peer: bool = game.peers(i, sel)
		var is_same: bool = has_sel_val and digit == sel_val
		# Базовый цвет плитки.
		var bg: Color = Color("#F2F6FC") if fixed else WHITE
		if is_hover and not is_sel and not bad:
			bg = Color("#F1F7FF")
		if game.prefs[2] and is_peer and not is_sel:
			bg = Color("#E8F2FF")
		if game.prefs[3] and is_same and not is_sel:
			bg = Color("#FFF3CE")
		if bad:
			bg = Color("#FFE2E8")
		if is_sel:
			bg = Color("#CFE3FF")
		# Волна подсветки строки, столбца и квадрата при выборе/вводе.
		if pulse_active and is_peer and not is_sel:
			var dist: int = absi(c - pcol) + absi(r - prow)
			var wt: float = highlight_time - float(dist) * 0.035
			if wt > 0.0 and wt < 0.30:
				var wv: float = sin(clampf(wt / 0.30, 0.0, 1.0) * PI) * (1.0 - clampf(highlight_time / 0.56, 0.0, 1.0) * 0.45)
				var target_wave: Color = Color("#F9D98B") if is_same or (highlight_cell >= 0 and highlight_cell < 81 and m.values[highlight_cell] == digit and digit > 0) else Color("#9FCBFF")
				bg = bg.lerp(target_wave, wv * 0.72)
		# Анимация появления / ошибки / каскада.
		var pop_t := 0.0
		var is_pop := active_fx and etype == "pop" and int(effect.cell) == i and effect_time < 0.36
		if is_pop:
			pop_t = clampf(effect_time / 0.36, 0.0, 1.0)
			bg = bg.lerp(Color("#FFE9A6"), pow(1.0 - pop_t, 1.5) * 0.75)
		var err_dx := 0.0
		if active_fx and etype == "error" and int(effect.cell) == i and effect_time < 0.42:
			var et: float = clampf(effect_time / 0.42, 0.0, 1.0)
			err_dx = 5.5 * sin(et * PI * 7.0) * (1.0 - et)
			bg = bg.lerp(CORAL, 0.28 * (1.0 - et))
		var wave_t := -1.0
		if active_fx and etype == "pop" and effect.delays.has(i):
			var raw_t: float = (effect_time - float(effect.delays[i])) / 0.42
			if raw_t >= 0.0 and raw_t <= 1.0:
				wave_t = raw_t
				bg = bg.lerp(Color("#FFE08A"), sin(raw_t * PI) * 0.82)
		panel(tile, bg, 8.0)
		if bad:
			panel(tile, Color.TRANSPARENT, 8.0, UI.alpha(CORAL, 0.75), false, 0.0, 0.0, 0.0, 1)
		if wave_t >= 0.0:
			panel(tile, Color.TRANSPARENT, 8.0, UI.alpha(GOLD_DEEP, 0.85 * sin(wave_t * PI)), false, 0.0, 0.0, 0.0, 2)
		if is_sel:
			panel(tile.grow(0.4), Color.TRANSPARENT, 8.6, UI.alpha(ROYAL, 0.45), true, 0.24, 10, 0, 2)
			panel(tile, Color.TRANSPARENT, 8.0, ROYAL, false, 0.0, 0.0, 0.0, 2)
		hit("cell" + str(i), Rect2(BOARD_X + c * CELL, BOARD_Y + r * CELL, CELL, CELL))
		if digit > 0:
			var dcol: Color = CORAL_DARK if bad else (INK if fixed else ROYAL)
			if is_same and not is_sel and not bad:
				dcol = Color("#A65B00") if fixed else Color("#1B52C4")
			var fs := 33.0
			if is_pop:
				fs = 33.0 * (0.45 + 0.55 * UI.ease_out_back(clampf(effect_time / 0.30, 0.0, 1.0)))
			elif wave_t >= 0.0:
				fs = 33.0 * (1.0 + 0.16 * sin(wave_t * PI))
			var ctr := _cell_center(i)
			if is_same and not is_sel and not bad and fs == 33.0:
				txt(digit, ctr.x + err_dx, ctr.y - 0.8, roundi(fs), dcol, true, 1, 0.0, 4, Color(1.0, 0.76, 0.22, 0.38))
			else:
				txt(digit, ctr.x + err_dx, ctr.y - 0.8, roundi(fs), dcol, true, 1)
			if is_pop and pop_t < 0.5:
				sparkle(ctr + Vector2(tile.size.x * 0.33, -tile.size.y * 0.30), 5.0 * sin(pop_t * PI * 2.0) + 2.0, Color(1, 1, 1, 0.85 * (1.0 - pop_t * 2.0)), 0.4)
			elif is_sel and game.prefs[4]:
				# Мягкое дыхание звёздочки у выбранной клетки.
				var gl := 0.4 + 0.3 * sin(t_anim * 2.6)
				draw_circle(tile.position + Vector2(tile.size.x - 7.0, 7.0), 2.2, col(GOLD, gl))
		elif m.notes[i]:
			for d in 9:
				if m.notes[i] & (1 << d):
					var nx := tile.position.x + (float(d % 3) + 0.5) * tile.size.x / 3.0
					var ny := tile.position.y + (float(d / 3) + 0.5) * tile.size.y / 3.0
					var note_col: Color = SLATE
					var note_bold := false
					if has_sel_val and d + 1 == sel_val:
						note_col = GOLD_DEEP
						note_bold = true
					txt(d + 1, nx, ny, 12, note_col, note_bold, 1)
	# Лёгкая рамка поверх поля для завершённости.
	panel(Rect2(BOARD_X, BOARD_Y, BOARD_SIZE, BOARD_SIZE), Color.TRANSPARENT, 13, Color.TRANSPARENT)

# === SECTION: GAME CONTROLS ===

func _draw_toolbar() -> void:
	var m = game.match_data
	var sel: int = m.selected
	var undo_off: bool = m.undo.is_empty()
	var redo_off: bool = m.redo.is_empty()
	var erase_off: bool = sel < 0 or sel >= 81 or m.fixed[sel] or (m.values[sel] == 0 and m.notes[sel] == 0)
	var hint_badge: String = str(m.hints) if m.hints > 0 else "+"
	var hint_color: Color = CORAL if m.hints > 0 else GOLD_DEEP
	draw_tool("undo", "undo", Vector2(60, 651), true, NAVY, 62.0, 17.0, undo_off, "", false, "Отмена")
	draw_tool("redo", "redo", Vector2(140, 651), true, NAVY, 62.0, 17.0, redo_off, "", false, "Вернуть")
	draw_tool("erase", "erase", Vector2(220, 651), true, NAVY, 62.0, 17.0, erase_off, "", false, "Стереть")
	draw_tool("pencil", "pencil", Vector2(300, 651), true, NAVY, 62.0, 17.0, false, "", bool(m.pencil), "Заметки")
	draw_tool("bulb", "bulb", Vector2(380, 651), true, NAVY, 62.0, 17.0, false, hint_badge, false, "Подсказка", hint_color)

func _draw_numpad() -> void:
	var m = game.match_data
	var sel: int = m.selected
	var sel_val: int = m.values[sel] if sel >= 0 and sel < 81 else 0
	var top := 694.0
	var hh := 62.0
	var gap := 3.5
	var left := 12.0
	var bw := (W - left * 2.0 - gap * 8.0) / 9.0
	var r := 13.0
	for d in range(1, 10):
		var id := "num" + str(d)
		var bx := left + (d - 1) * (bw + gap)
		var rect := Rect2(bx, top, bw, hh)
		var center := rect.get_center()
		var remaining := 0
		for j in 81:
			if m.answer[j] == d and m.values[j] != d:
				remaining += 1
		var done := remaining == 0
		if not done:
			hit(id, rect)
		var s := item_scale(id) if not done else 1.0
		var lift := item_lift_offset(id) if not done else Vector2.ZERO
		push_pivot(center, s, lift)
		var hv := item_h(id) if not done else 0.0
		var bg := WHITE.lerp(Color("#F0F6FF"), hv)
		var bc := BORDER.lerp(UI.alpha(ROYAL, 0.55), hv)
		var tc := NAVY.lerp(ROYAL, 0.55 + 0.35 * hv)
		var sub_c := SLATE
		var sha := 0.10 + 0.07 * hv
		if done:
			bg = EMERALD_SOFT
			bc = Color("#BDEBDD")
			tc = UI.alpha(EMERALD_DARK, 0.42)
			sub_c = EMERALD_DARK
			sha = 0.0
		elif d == sel_val:
			bg = GOLD_SOFT
			bc = GOLD_DEEP
			tc = Color("#8A5200")
			sub_c = Color("#9A6A10")
			sha = 0.22
		panel(Rect2(-bw * 0.5, -hh * 0.5, bw, hh), bg, r, bc, not done, sha, 9.0 + 3.0 * hv, 4.0 + 1.5 * hv)
		if not done and d == sel_val:
			panel(Rect2(-bw * 0.5, -hh * 0.5, bw, hh), Color.TRANSPARENT, r, GOLD_BORDER, false, 0.0, 0.0, 0.0, 1)
		txt(d, 0, -8.0, 27, tc, true, 1)
		if done:
			draw_polyline(PackedVector2Array([Vector2(-5.0, 16.0), Vector2(-1.3, 19.8), Vector2(5.8, 12.4)]), col(sub_c), 2.0, true)
		else:
			txt(remaining, 0, 19.5, 9, sub_c, true, 1)
		push_base()

func _draw_ad_slot() -> void:
	if ads and ads.has_sdk():
		return
	var r := Rect2(14.0, 806.0, 412.0, 42.0)
	panel(r, Color(1, 1, 1, 0.50), 13, UI.alpha(BORDER, 0.9))
	panel(Rect2(r.position.x + 9.0, r.position.y + 10.0, 64.0, 22.0), UI.alpha(Color("#253C66"), 0.09), 8)
	txt("РЕКЛАМА", r.position.x + 41.0, r.position.y + 21.0, 8, Color("#4C6285"), true, 1)
	txt("Яндекс Реклама  ·  место для баннера", r.position.x + 86.0, r.position.y + 21.0, 11, UI.alpha(SLATE, 0.78), true, 0, 300.0)

func _draw_popups() -> void:
	for q in popups:
		var life: float = float(q.life)
		var t: float = clampf(float(q.t) / maxf(0.01, life), 0.0, 1.0)
		var e := UI.ease_out_cubic(clampf(t / 0.82, 0.0, 1.0))
		var alpha := 1.0 if t < 0.68 else 1.0 - pow((t - 0.68) / 0.32, 1.5)
		alpha = clampf(alpha, 0.0, 1.0)
		if alpha <= 0.0: continue
		var rise := 58.0 * e
		var pos: Vector2 = q.p + Vector2(0.0, -rise)
		var main_c: Color = q.color
		var main_col := Color(main_c.r, main_c.g, main_c.b, alpha)
		var sub_c: Color = q.get("sub_color", WHITE)
		var sub_col := Color(sub_c.r, sub_c.g, sub_c.b, alpha)
		var mw := text_w(q.main, 27, true)
		var sw := text_w(q.sub, 12, true) if str(q.sub) != "" else 0.0
		var half_w := maxf(mw, sw) * 0.5 + 8.0
		pos.x = clampf(pos.x, minf(half_w + 6.0, W * 0.5), maxf(W - half_w - 6.0, W * 0.5))
		pos.y = maxf(pos.y, 124.0)
		var sc := 1.0
		if game.prefs[4]:
			if t < 0.22:
				sc = 0.55 + 0.45 * UI.ease_out_back(clampf(t / 0.22, 0.0, 1.0))
			else:
				sc = 1.0 + 0.035 * sin(t * PI * 2.0)
		push_pivot(pos, sc, Vector2.ZERO)
		txt(q.main, 0, 0, 27, main_col, true, 1, 0.0, 7, Color(0.20, 0.12, 0.0, 0.92 * alpha))
		sparkle(Vector2(-mw * 0.5 - 8.0, -4.0), 5.0, Color(1, 1, 0.86, 0.9 * alpha), t * 2.4)
		sparkle(Vector2(mw * 0.5 + 8.0, -2.0), 3.6, Color(1, 0.86, 0.42, 0.85 * alpha), -t * 2.0 + 0.4)
		if str(q.sub) != "":
			txt(q.sub, 0, 22.0, 12, sub_col, true, 1, 300.0, 5, Color(0.06, 0.12, 0.26, 0.92 * alpha))
		push_base()

func _draw_toast() -> void:
	if notice_time <= 0.0 or notice == "": return
	var t_in := clampf((2.2 - notice_time) / 0.16, 0.0, 1.0)
	var t_out := clampf(notice_time / 0.22, 0.0, 1.0)
	var a := minf(t_in, t_out)
	var slide := (1.0 - UI.ease_out_cubic(t_in)) * -8.0 if game.prefs[4] else 0.0
	var tw := minf(396.0, text_w(notice, 13, true) + 56.0)
	var r := Rect2((W - tw) * 0.5, 167.0 + slide, tw, 34.0)
	panel(r, Color(0.07, 0.15, 0.31, 0.94 * a), 17, Color(1, 1, 1, 0.16 * a), true, 0.25 * a, 12, 5)
	sparkle(Vector2(r.position.x + 19.0, r.position.y + 17.0), 5.5, Color(1.0, 0.82, 0.32, a), 0.2)
	txt(notice, r.position.x + 30.0, r.position.y + 17.0, 13, Color(1, 1, 1, a), true, 0, tw - 42.0)

# === SECTION: EFFECTS ===

func _set_notice(s: String, duration := 2.2) -> void:
	notice = s
	notice_time = duration

func _vol() -> float:
	return clampf(float(game.progress.get("volume", 0.8)), 0.0, 1.0)

func _sync_music() -> void:
	if sound:
		sound.sync_music(bool(game.prefs[0]), _vol())

func _cue(kind: String, mult := 1.0) -> void:
	if not game.prefs[0]: return
	var v := _vol() * mult
	if v <= 0.01: return
	if sound: sound.play_cue(kind, clampf(v, 0.05, 1.0))

func _vib(ms: int) -> void:
	if game.prefs[1]:
		Input.vibrate_handheld(ms)

func _lines_word(n: int) -> String:
	if n == 1: return "ЛИНИЯ"
	if n >= 2 and n <= 4: return "ЛИНИИ"
	return "ЛИНИЙ"

func _lines_bonus_label(n: int) -> String:
	if n == 1: return "ЛИНИЯ +150"
	return "%d %s +%d" % [n, _lines_word(n), 150 * n]

func _apply_effect(eff: Dictionary) -> void:
	if eff.is_empty(): return
	effect = eff
	effect_time = 0.0
	var cell := int(eff.get("cell", -1))
	var ctr := _cell_center(cell) if cell >= 0 and cell < 81 else Vector2(W * 0.5, 400.0)
	var kind := str(eff.get("type", "tap"))
	var m = game.match_data
	_pulse_highlight(cell)
	if kind == "pop":
		var lines := int(eff.get("lines", 0))
		var dd := bool(eff.get("digit_done", false))
		var win_now := bool(eff.get("win", false))
		var hint := bool(eff.get("hint", false))
		var combo := int(eff.get("combo", 0))
		var mult := int(eff.get("multiplier", 1))
		var points := int(eff.get("points", 0))
		var digit := int(eff.get("digit", 0))
		var delays: Dictionary = eff.get("delays", {})
		if not hint: score_bump = 1.0
		var golds := [GOLD, GOLD_BRIGHT, WHITE, Color("#FFE9A8")]
		if hint:
			spawn_ripple(ctr, CYAN, 1.0)
			spawn_sparks(ctr + Vector2(0, -2), 8, [Color("#8FF5D6"), EMERALD, WHITE, CYAN], 55, 150, 2.8, 160, "star", 0.0, 0.5, -PI / 2.0, PI * 1.2)
		else:
			spawn_ripple(ctr, GOLD, 1.0)
			spawn_sparks(ctr + Vector2(0, -2), 10, golds + [EMERALD], 65, 185, 3.1, 185, "star" if (dd or lines > 0) else "dot", 0.0, 0.56, -PI / 2.0, PI * 1.25)
			spawn_sparks(ctr, 6, [WHITE, GOLD_BRIGHT], 35, 95, 2.1, 90, "dot", 0.0, 0.45)
		# Каскадные искры по клеткам, которых касается волна.
		for key in delays.keys():
			var j := int(key)
			if j == cell: continue
			var dj: float = float(delays[key])
			if dj <= 0.001: continue
			spawn_sparks(_cell_center(j), 2, golds + [Color("#BFE3FF")], 28, 82, 1.9, 70, "star", 0.0, 0.42, -PI / 2.0, PI * 1.1, dj + 0.06)
		# Всплеск в центре каждой закрытой линии.
		if not hint:
			for g in eff.get("line_ids", []):
				var unit: Array = game.units[int(g)]
				var lc := Vector2.ZERO
				for j in unit:
					lc += _cell_center(int(j))
				lc /= 9.0
				spawn_sparks(lc, 12, golds, 70, 170, 2.8, 120, "star", 0.0, 0.62, -PI / 2.0, PI * 1.6, 0.16)
				spawn_ripple(lc, GOLD, 1.35)
			if dd and not win_now:
				for j in 81:
					if m.answer[j] == digit and m.values[j] == digit:
						spawn_sparks(_cell_center(j), 4, [Color("#8FF5D6"), GOLD_BRIGHT, WHITE], 45, 135, 2.4, 110, "star", 0.0, 0.5, -PI / 2.0, PI * 1.4, float(delays.get(j, 0.0)) + 0.10)
		var sub := ""
		if hint:
			sub = "ПОДСКАЗКА"
		elif win_now:
			sub = "ПОБЕДА!"
		elif dd and lines > 0:
			sub = "ЦИФРА И %s!" % _lines_word(lines)
		elif dd:
			sub = "ЦИФРА %d ГОТОВА!" % digit
		elif lines > 0:
			sub = _lines_bonus_label(lines)
		elif combo >= 2:
			sub = "КОМБО ×%d" % mult
		var main_color := Color("#9FF6DC") if hint else Color("#FFD83D")
		var sub_color := Color("#C9FFF0") if hint else Color(1.0, 0.95, 0.78)
		var pop_pos := ctr + Vector2(0.0, -8.0)
		# Старые всплывающие очки рядом с новыми быстро растворяются, чтобы не накладываться.
		for prev in popups:
			var pp: Vector2 = prev.p
			if absf(pp.x - pop_pos.x) < 88.0 and absf(pp.y - pop_pos.y) < 72.0:
				prev.life = minf(float(prev.life), float(prev.t) + 0.07)
		popups.append({
			"p": pop_pos, "t": 0.0, "life": 1.08,
			"main": "+" + UI.format_num(points), "sub": sub,
			"color": main_color, "sub_color": sub_color
		})
		if win_now:
			_cue("win", 0.92)
			_vib(40)
			win_delay = 1.25
			var board_mid := Vector2(W * 0.5, 396.0)
			var fest := [GOLD, GOLD_BRIGHT, WHITE, CORAL, EMERALD, CYAN, VIOLET]
			for k in 4:
				spawn_ripple(board_mid, [GOLD, GOLD_BRIGHT, WHITE, CORAL][k], 1.6 + k * 0.7 + 0.0)
			spawn_sparks(board_mid, 48, fest, 130, 360, 4.2, 230, "star", 0.14, 1.15, -PI / 2.0, TAU)
			spawn_sparks(board_mid, 26, [GOLD, GOLD_BRIGHT, WHITE], 90, 260, 3.4, 180, "dot", 0.08, 0.95, -PI / 2.0, TAU)
		elif hint:
			_cue("pop", 0.78)
			_vib(12)
		elif lines > 0:
			_cue("line", 0.86)
			if dd: _cue("coin", 0.55)
			_vib(22)
		elif dd:
			_cue("coin", 0.86)
			_vib(22)
		elif combo >= 2:
			_cue("coin", 0.72)
		else:
			_cue("pop", 0.86)
	elif kind == "error":
		score_bump = 0.0
		spawn_ripple(ctr, CORAL, 1.0)
		spawn_sparks(ctr, 9, [CORAL, CORAL_DARK, Color("#FFB3C4")], 55, 145, 2.8, 190, "dot", 0.0, 0.48, -PI / 2.0, PI * 1.5)
		_cue("error", 0.92)
		var lost: bool = m.state == "lost"
		_vib(60 if lost else 26)
		if lost:
			show_modal("lost")
	else:
		spawn_ripple(ctr, ROYAL, 0.65)
		_cue("tap", 0.72)

# === SECTION: MODALS BASE ===

func txt_wrap(s, x: float, y: float, max_w: float, fs: int, color: Color = INK, is_bold := false, line_h := 0.0, align := 0, max_lines := 0, outline := 0, outline_color := Color.TRANSPARENT) -> float:
	var f: Font = bold if is_bold else normal
	var lh := line_h if line_h > 0.0 else roundf(fs * 1.38)
	var words := str(s).split(" ", false)
	var lines: Array = []
	var cur := ""
	for w in words:
		var test: String = str(w) if cur == "" else cur + " " + str(w)
		if cur == "" or f.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= max_w:
			cur = test
		else:
			lines.append(cur)
			cur = str(w)
	if cur != "": lines.append(cur)
	var count := lines.size()
	if max_lines > 0 and count > max_lines:
		count = max_lines
		lines = lines.slice(0, max_lines)
	for i in count:
		txt(lines[i], x, y + i * lh, fs, color, is_bold, align, max_w, outline, outline_color)
	return count * lh

func _modal_geom(name: String) -> Array:
	match name:
		"settings": return [176.0, 506.0]
		"help": return [112.0, 632.0]
		"stats": return [126.0, 602.0]
		"pause": return [215.0, 424.0]
		"replace": return [286.0, 280.0]
		"lost": return [226.0, 400.0]
		"ad": return [150.0, 554.0]
		"adload": return [313.0, 228.0]
		"won": return [140.0, 574.0]
	return [260.0, 330.0]

func _modal_rect(name: String) -> Rect2:
	var g := _modal_geom(name)
	var w := 380.0
	match name:
		"settings": w = 396.0
		"help": w = 404.0
		"stats": w = 392.0
		"pause": w = 348.0
		"replace": w = 356.0
		"lost": w = 368.0
		"ad": w = 376.0
		"adload": w = 304.0
		"won": w = 384.0
	return Rect2((W - w) * 0.5, g[0], w, g[1])

func _draw_modal_backdrop(amount: float, fade := 1.0) -> void:
	var a := clampf(amount * fade, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.08, 0.18, 0.58 * a))
	# Мягкие цветные пятна, чтобы затемнение не выглядело плоским.
	draw_circle(Vector2(size.x * 0.16, size.y * 0.16), minf(size.x, size.y) * 0.34, Color(0.25, 0.45, 0.95, 0.10 * a))
	draw_circle(Vector2(size.x * 0.88, size.y * 0.82), minf(size.x, size.y) * 0.32, Color(0.45, 0.33, 0.95, 0.08 * a))
	draw_set_transform(ui_origin, 0.0, Vector2.ONE)

func _draw_modal_scene(name: String) -> void:
	var p := 1.0
	if game.prefs[4]:
		p = clampf(modal_time / 0.30, 0.0, 1.0)
	_draw_modal_backdrop(UI.ease_out_cubic(p))
	parent_xf = Transform2D.IDENTITY
	base_shift = Vector2.ZERO
	ga = 1.0
	var g := _modal_geom(name)
	var pivot := Vector2(W * 0.5, g[0] + g[1] * 0.5)
	var sc := 1.0
	var slide := 0.0
	if game.prefs[4]:
		sc = 0.90 + 0.10 * UI.ease_out_back(p)
		slide = (1.0 - UI.ease_out_cubic(p)) * 26.0
	var pos := pivot + Vector2(0.0, slide) - pivot * sc
	parent_xf = Transform2D(0.0, Vector2(sc, sc), 0.0, pos)
	push_base()
	_draw_modal_content(name)
	parent_xf = Transform2D.IDENTITY
	base_shift = Vector2.ZERO
	ga = 1.0

func _modal_close_button(rect: Rect2) -> void:
	draw_tool("close", "close", Vector2(rect.position.x + rect.size.x - 31.0, rect.position.y + 34.0), true, NAVY, 36.0, 18.0)

func _draw_modal_content(name: String) -> void:
	match name:
		"settings": _modal_settings()
		"help": _modal_help()
		"stats": _modal_stats()
		"pause": _modal_pause()
		"replace": _modal_replace()
		"lost": _modal_lost()
		"ad": _modal_ad()
		"adload": _modal_adload()
		"won": _modal_won()

func _modal_card(rect: Rect2, radius := 28.0) -> void:
	panel(rect, WHITE, radius, Color(1, 1, 1, 0.9), true, 0.28, 28, 14, 1)

# === SECTION: MODAL SETTINGS ===

func _modal_settings() -> void:
	var r := _modal_rect("settings")
	_modal_card(r, 28.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	panel(Rect2(x + 20.0, y + 18.0, 40.0, 40.0), UI.alpha(ROYAL, 0.11), 13)
	icon("settings", x + 40.0, y + 38.0, 21.0, ROYAL)
	txt("Настройки", x + 70.0, y + 32.0, 23, NAVY, true)
	txt("Звук, вибрация, подсветка и анимации", x + 70.0, y + 52.0, 11, SLATE, false)
	_modal_close_button(r)
	var row_x := x + 18.0
	var row_w := w - 36.0
	var row_h := 47.0
	var start := y + 78.0
	var step := 55.0
	for i in 5:
		var id := "pref" + str(i)
		var ry := start + i * step
		var rect := Rect2(row_x, ry, row_w, row_h)
		var center := rect.get_center()
		hit(id, rect)
		var h := item_h(id)
		var a: Dictionary = anim.get(id, {})
		var pressed_amt := float(a.get("p", 0.0))
		# Подсветка строки при наведении.
		push_pivot(center, 1.0 + 0.008 * h, Vector2.ZERO)
		var bg := Color("#F5F8FD").lerp(WHITE, h)
		var bc := Color("#E8EFF8").lerp(UI.alpha(ROYAL, 0.35), h)
		panel(Rect2(-row_w * 0.5, -row_h * 0.5, row_w, row_h), bg, 14, bc, h > 0.05, 0.06 + 0.06 * h, 8, 3)
		var lbl: String = Game.SETTINGS[i]
		txt(lbl, -row_w * 0.5 + 17.0, 0.0, 15, NAVY.lerp(ROYAL_DARK, 0.3 * h), true, 0, row_w - 92.0)
		# Аккуратный переключатель.
		var t: float = clampf(float(toggle_anim.get(i, 1.0 if game.prefs[i] else 0.0)), 0.0, 1.0)
		var te := UI.ease_in_out(t)
		var track := Rect2(row_w * 0.5 - 64.0, -14.0, 48.0, 28.0)
		var off_c := Color("#C7D6E9")
		var on_c := ROYAL
		var tc := off_c.lerp(on_c, te)
		if pressed_amt > 0.01:
			tc = tc.darkened(0.08 * pressed_amt)
		panel(track, tc, 14, Color.TRANSPARENT, true, 0.16, 6, 2)
		panel_radii(Rect2(track.position.x + 3.0, track.position.y + 2.5, track.size.x - 6.0, 10.0), Color(1, 1, 1, 0.12), [10, 10, 6, 6])
		var kx := track.position.x + 14.0 + 20.0 * te
		var ky := 0.0
		draw_circle(Vector2(kx, ky + 1.6), 11.0, col(Color(0.04, 0.12, 0.26, 0.22)))
		draw_circle(Vector2(kx, ky), 11.0, col(Color.WHITE))
		draw_arc(Vector2(kx, ky), 11.0, 0.0, TAU, 28, col(UI.alpha(ROYAL, 0.2 * te)), 1.0, true)
		if te > 0.55:
			draw_circle(Vector2(kx, ky), 3.0, col(UI.alpha(ROYAL, (te - 0.55) * 1.8)))
		push_base()
	# Громкость.
	var vol_rect := Rect2(x + 18.0, y + 364.0, w - 36.0, 88.0)
	panel(vol_rect, Color("#F5F8FD"), 16, Color("#E8EFF8"), false)
	icon("sound", vol_rect.position.x + 24.0, vol_rect.position.y + 26.0, 18.0, ROYAL)
	txt("Громкость", vol_rect.position.x + 40.0, vol_rect.position.y + 26.0, 15, NAVY, true)
	txt("%d%%" % roundi(_vol() * 100.0), vol_rect.position.x + vol_rect.size.x - 18.0, vol_rect.position.y + 26.0, 15, ROYAL, true, 2)
	var track := Rect2(vol_rect.position.x + 18.0, vol_rect.position.y + 56.0, vol_rect.size.x - 36.0, 10.0)
	volume_track_rect = _frame_rect(track)
	var v: float = clampf(volume_anim, 0.0, 1.0)
	var knob_x := track.position.x + 11.0 + (track.size.x - 22.0) * v
	panel(track, Color("#D7E3F3"), 5)
	var fill_w := maxf(10.0, knob_x - track.position.x)
	panel(Rect2(track.position.x, track.position.y, fill_w, track.size.y), ROYAL.lerp(Color("#3A7CF4"), 0.25), 5)
	panel(Rect2(track.position.x + 3.0, track.position.y + 1.5, maxf(2.0, fill_w - 6.0), 2.6), Color(1, 1, 1, 0.28), 2)
	# Деления шкалы.
	for i in 5:
		var tx := track.position.x + 11.0 + (track.size.x - 22.0) * (float(i) / 4.0)
		draw_circle(Vector2(tx, track.position.y + 5.0), 1.3, col(Color(1, 1, 1, 0.65 if i / 4.0 <= v else 0.0)))
	draw_circle(Vector2(knob_x, track.position.y + 6.0), 12.5, col(Color(0.05, 0.16, 0.35, 0.20)))
	draw_circle(Vector2(knob_x, track.position.y + 5.0), 11.0, col(WHITE))
	draw_arc(Vector2(knob_x, track.position.y + 5.0), 10.5, 0.0, TAU, 30, col(ROYAL), 2.2, true)
	draw_circle(Vector2(knob_x, track.position.y + 5.0), 3.2, col(ROYAL))
	hit("volume", Rect2(track.position.x - 12.0, track.position.y - 17.0, track.size.x + 24.0, 44.0))
	icon("sound", vol_rect.position.x + 26.0, vol_rect.position.y + 71.0, 11.0, UI.alpha(MUTED, 0.8))
	txt("Тише", vol_rect.position.x + 36.0, vol_rect.position.y + 71.0, 10, MUTED, true)
	txt("Громче", vol_rect.position.x + vol_rect.size.x - 18.0, vol_rect.position.y + 71.0, 10, MUTED, true, 2)
	txt("Изменения сохраняются автоматически", x + w * 0.5, y + 478.0, 11, MUTED, false, true, w - 40.0)

# === SECTION: MODAL STATS ===

func _modal_stats() -> void:
	var r := _modal_rect("stats")
	_modal_card(r, 28.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var an := 1.0
	if game.prefs[4]:
		an = UI.ease_out_cubic(clampf((modal_time - 0.06) / 0.85, 0.0, 1.0))
	panel(Rect2(x + 20.0, y + 18.0, 40.0, 40.0), UI.alpha(EMERALD, 0.12), 13)
	icon("stats", x + 40.0, y + 38.0, 21.0, EMERALD_DARK)
	txt("Статистика", x + 70.0, y + 32.0, 23, NAVY, true)
	txt("Победы, звание и рекорды", x + 70.0, y + 52.0, 11, SLATE)
	_modal_close_button(r)
	# Главная карточка с общим числом побед.
	var hero := Rect2(x + 18.0, y + 74.0, w - 36.0, 132.0)
	panel(hero, Color("#1F56C6"), 22, Color.TRANSPARENT, true, 0.26, 14, 7)
	panel_radii(Rect2(hero.position.x + 4.0, hero.position.y + 4.0, hero.size.x - 8.0, 50.0), Color(1, 1, 1, 0.07), [18, 18, 8, 8])
	draw_circle(Vector2(hero.position.x + hero.size.x - 26.0, hero.position.y + 54.0), 40.0, col(Color(1.0, 0.82, 0.30, 0.08)))
	draw_circle(Vector2(hero.position.x + 20.0, hero.position.y + 126.0), 46.0, col(Color(0.45, 0.36, 0.95, 0.18)))
	txt("ПОБЕД ВСЕГО", hero.position.x + 22.0, hero.position.y + 25.0, 10, Color(1, 1, 1, 0.72), true)
	var wins: int = int(game.progress.wins)
	txt(UI.format_num(roundi(wins * an)), hero.position.x + 20.0, hero.position.y + 59.0, 42, WHITE, true, 0, 180.0)
	# Эмблема звания справа.
	var ec := Vector2(hero.position.x + hero.size.x - 48.0, hero.position.y + 44.0)
	panel(Rect2(ec.x - 25.0, ec.y - 25.0, 50.0, 50.0), Color(1, 1, 1, 0.13), 18, Color(1, 1, 1, 0.18))
	icon("medal", ec.x, ec.y, 26.0, GOLD_BRIGHT)
	txt("ЗВАНИЕ", ec.x, hero.position.y + 78.0, 9, Color(1, 1, 1, 0.62), true, 1)
	var rname: String = Game.RANKS[game.rank_index()]
	txt(rname, ec.x, hero.position.y + 95.0, 15, GOLD_BRIGHT, true, 1, 96.0)
	# Прогресс до следующего звания.
	var k: int = game.rank_index()
	var frac := 1.0
	var cap := "Максимальное звание достигнуто!"
	if k < 3:
		var lo: int = Game.STEPS[k]
		var hi: int = Game.STEPS[k + 1]
		frac = clampf(float(wins - lo) / float(hi - lo), 0.0, 1.0)
		cap = "До звания «%s»: %d %s" % [Game.RANKS[k + 1], maxi(0, hi - wins), _wins_word(maxi(0, hi - wins))]
	var track := Rect2(hero.position.x + 22.0, hero.position.y + 107.0, hero.size.x - 44.0, 8.0)
	panel(track, Color(1, 1, 1, 0.18), 4)
	var fw := track.size.x * frac * an
	if fw > 2.0:
		panel(Rect2(track.position.x, track.position.y, maxf(8.0, fw), 8.0), GOLD_BRIGHT, 4)
		panel(Rect2(track.position.x + 2.0, track.position.y + 1.5, maxf(0.0, fw - 4.0), 2.2), Color(1, 1, 1, 0.35), 1)
		if game.prefs[4] and an >= 0.999:
			var gx := track.position.x + fmod(t_anim * 55.0, maxf(1.0, fw - 6.0)) + 3.0
			draw_circle(Vector2(gx, track.position.y + 4.0), 1.8, Color(1, 1, 1, 0.7))
	txt(cap, hero.position.x + 22.0, hero.position.y + 123.0, 10, Color(1, 1, 1, 0.84), true, 0, hero.size.x - 44.0)
	# Цели.
	_draw_goals_compact(Rect2(x + 18.0, y + 218.0, w - 36.0, 84.0))
	# Рекорды по уровням.
	txt("По уровням", x + 24.0, y + 330.0, 15, NAVY, true)
	txt("Победы   ·   Рекорд", x + w - 24.0, y + 330.0, 11, SLATE, true, 2)
	var by_level: Array = game.progress.by_level
	var records: Array = game.progress.records
	var max_wins := 1
	for v in by_level:
		max_wins = maxi(max_wins, int(v))
	for i in 4:
		var accent: Color = level_accents[i]
		var row := Rect2(x + 18.0, y + 344.0 + i * 52.0, w - 36.0, 47.0)
		panel(row, Color("#F7FAFF"), 14, Color("#E8EFF8"))
		# Маленькая иконка уровня.
		panel(Rect2(row.position.x + 11.0, row.position.y + 10.0, 27.0, 27.0), UI.alpha(accent, 0.11), 9)
		for j in 4:
			var bh := 4.0 + j * 2.6
			panel(Rect2(row.position.x + 18.0 + j * 3.6, row.position.y + 29.5 - bh, 2.6, bh), accent if j <= i else UI.alpha(accent, 0.25), 1)
		txt(Game.LEVELS[i], row.position.x + 47.0, row.position.y + 16.0, 14, INK, true)
		var lw := int(by_level[i])
		txt(str(roundi(lw * an)), row.position.x + row.size.x - 112.0, row.position.y + 16.0, 15, accent if lw > 0 else MUTED, true, 2)
		var rec := int(records[i])
		txt(Game.clock(rec) if rec > 0 else "—", row.position.x + row.size.x - 14.0, row.position.y + 16.0, 13, NAVY if rec > 0 else MUTED, true, 2)
		var btrack := Rect2(row.position.x + 47.0, row.position.y + 31.0, row.size.x - 182.0, 5.0)
		panel(btrack, Color("#E1EAF6"), 2.5)
		var bfrac := clampf(float(lw) / float(max_wins), 0.0, 1.0) * an
		if bfrac > 0.01:
			panel(Rect2(btrack.position.x, btrack.position.y, maxf(3.0, btrack.size.x * bfrac), 5.0), accent, 2.5)
	txt("Цели дня и недели обновляются автоматически", x + w * 0.5, y + 578.0, 11, MUTED, false, true, w - 40.0)

func _wins_word(n: int) -> String:
	if n % 10 == 1 and n % 100 != 11: return "победа"
	if n % 10 in [2, 3, 4] and not (n % 100 in [12, 13, 14]): return "победы"
	return "побед"

# === SECTION: MODAL HELP ===

func _modal_help() -> void:
	var r := _modal_rect("help")
	_modal_card(r, 28.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	panel(Rect2(x + 20.0, y + 18.0, 40.0, 40.0), UI.alpha(VIOLET, 0.12), 13)
	icon("help", x + 40.0, y + 38.0, 21.0, VIOLET)
	txt("Как играть", x + 70.0, y + 32.0, 23, NAVY, true)
	txt("Правила судоку и полезные советы", x + 70.0, y + 52.0, 11, SLATE)
	_modal_close_button(r)
	var tips := [
		["Правило строк и квадратов", "В строке, столбце и квадрате 3×3 цифры от 1 до 9 не повторяются.", ROYAL, ROYAL_SOFT],
		["Как поставить цифру", "Выберите клетку и нажмите цифру внизу. Ошибку можно стереть.", CYAN, Color("#E4F7FD")],
		["Заметки карандашом", "Карандаш записывает в клетку маленькие цифры-кандидаты.", VIOLET, Color("#EFEAFF")],
		["Подсказки и ошибки", "Три ошибки — конец игры. Подсказка даёт цифру, реклама — второй шанс.", CORAL, CORAL_SOFT],
		["Комбо и очки", "Верные ходы без ошибок растят множитель, а закрытые линии дают бонусы.", GOLD_DEEP, GOLD_SOFT],
		["Управление", "Стрелки отменяют ход. Пауза сохраняет партию — к ней можно вернуться.", EMERALD, EMERALD_SOFT],
	]
	var top := y + 74.0
	for i in tips.size():
		var tip: Array = tips[i]
		var accent: Color = tip[2]
		var card := Rect2(x + 18.0, top + i * 78.0, w - 36.0, 70.0)
		panel(card, Color("#F7FAFF"), 16, Color("#E8EFF8"))
		draw_circle(Vector2(card.position.x + 30.0, card.position.y + 35.0), 16.0, col(tip[3]))
		txt(str(i + 1), card.position.x + 30.0, card.position.y + 35.0, 14, accent, true, 1)
		txt(tip[0], card.position.x + 58.0, card.position.y + 18.0, 14, NAVY, true, 0, card.size.x - 72.0)
		txt_wrap(tip[1], card.position.x + 58.0, card.position.y + 38.0, card.size.x - 74.0, 12, SLATE, false, 15.0, 0, 2)
	draw_button("help_ok", Rect2(x + 22.0, y + 552.0, w - 44.0, 52.0), "Понятно", "primary", "", "", 17.0, false, 16)

# === SECTION: MODAL PAUSE ===

func _modal_pause() -> void:
	var r := _modal_rect("pause")
	_modal_card(r, 30.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var cx := W * 0.5
	draw_circle(Vector2(cx, y + 50.0), 44.0, col(UI.alpha(ROYAL, 0.08)))
	panel(Rect2(cx - 30.0, y + 20.0, 60.0, 60.0), ROYAL_SOFT, 21, BORDER)
	icon("pause", cx, y + 50.0, 26.0, ROYAL)
	txt("Пауза", cx, y + 106.0, 28, NAVY, true, 1)
	txt("Игра сохранена — можно перевести дух", cx, y + 130.0, 12, SLATE, false, true, w - 36.0)
	var m = game.match_data
	var vals := [Game.LEVELS[int(m.level)], Game.clock(m.seconds), UI.format_num(int(m.get("score", 0)))]
	var titles := ["Уровень", "Время", "Очки"]
	var cols := [ROYAL, NAVY, GOLD_DEEP]
	var cw := (w - 44.0 - 16.0) / 3.0
	for k in 3:
		var left := x + 22.0 + k * (cw + 8.0)
		var tile := Rect2(left, y + 148.0, cw, 52.0)
		panel(tile, PALE, 14, Color("#E4EDF8"))
		txt(vals[k], left + cw * 0.5, tile.position.y + 17.0, 15, cols[k], true, 1, cw - 8.0)
		txt(titles[k], left + cw * 0.5, tile.position.y + 38.0, 10, SLATE, true, 1, cw - 8.0)
	draw_button("close", Rect2(x + 22.0, y + 216.0, w - 44.0, 52.0), "Продолжить", "primary", "play", "", 18.0, true, 18)
	var bw := (w - 44.0 - 10.0) / 2.0
	draw_button("restart", Rect2(x + 22.0, y + 280.0, bw, 50.0), "Заново", "secondary", "", "", 15.0, false, 15)
	draw_button("settings", Rect2(x + 22.0 + bw + 10.0, y + 280.0, bw, 50.0), "Настройки", "secondary", "", "", 15.0, false, 15)
	draw_button("home", Rect2(x + 22.0, y + 342.0, w - 44.0, 46.0), "В главное меню", "white", "back", "", 15.0, false, 15)

# === SECTION: MODAL REPLACE ===

func _modal_replace() -> void:
	var r := _modal_rect("replace")
	_modal_card(r, 28.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var cx := W * 0.5
	panel(Rect2(cx - 27.0, y + 22.0, 54.0, 54.0), GOLD_SOFT, 19, GOLD_BORDER)
	icon("help", cx, y + 49.0, 25.0, GOLD_DEEP)
	txt("Начать новую игру?", cx, y + 104.0, 22, NAVY, true, 1, w - 40.0)
	var lvl: String = Game.LEVELS[clampi(pending, 0, 3)] if pending >= 0 else Game.LEVELS[0]
	var msg := "Текущая партия будет заменена новой игрой уровня «%s». Её результат не сохранится." % lvl
	txt_wrap(msg, cx, y + 132.0, w - 56.0, 13, SLATE, false, 18.0, 1, 3)
	var bw := (w - 48.0 - 12.0) / 2.0
	draw_button("close", Rect2(x + 24.0, y + 190.0, bw, 50.0), "Отмена", "white", "", "", 15.0, false, 15)
	draw_button("confirm", Rect2(x + 24.0 + bw + 12.0, y + 190.0, bw, 50.0), "Начать", "primary", "play", "", 15.0, true, 16)

# === SECTION: MODAL LOST ===

func _modal_lost() -> void:
	var r := _modal_rect("lost")
	_modal_card(r, 30.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var cx := W * 0.5
	draw_circle(Vector2(cx, y + 54.0), 60.0, col(Color(CORAL, 0.055)))
	draw_circle(Vector2(cx, y + 54.0), 47.0, col(Color(CORAL, 0.085)))
	panel(Rect2(cx - 33.0, y + 21.0, 66.0, 66.0), CORAL_SOFT, 24, Color("#FFD1DB"), true, 0.12, 10, 4)
	icon("sad", cx, y + 54.0, 32.0, CORAL_DARK)
	txt("Три ошибки", cx, y + 116.0, 27, NAVY, true, 1)
	txt("Так бывает! Попробуйте ещё раз — партия сохранена.", cx, y + 141.0, 12, SLATE, false, true, w - 40.0)
	var m = game.match_data
	var filled: int = 81 - m.values.count(0)
	var vals := ["%d/81" % filled, Game.clock(m.seconds), UI.format_num(int(m.get("score", 0)))]
	var titles := ["Заполнено", "Время", "Очки"]
	var cols := [ROYAL, NAVY, GOLD_DEEP]
	var cw := (w - 44.0 - 16.0) / 3.0
	for k in 3:
		var left := x + 22.0 + k * (cw + 8.0)
		var tile := Rect2(left, y + 158.0, cw, 56.0)
		panel(tile, PALE, 14, Color("#E4EDF8"))
		txt(vals[k], left + cw * 0.5, tile.position.y + 18.0, 17, cols[k], true, 1, cw - 8.0)
		txt(titles[k], left + cw * 0.5, tile.position.y + 40.0, 10, SLATE, true, 1, cw - 8.0)
	draw_button("chance", Rect2(x + 22.0, y + 232.0, w - 44.0, 64.0), "Второй шанс", "gold", "video", "За просмотр рекламы · +1 попытка", 18.0, true, 17)
	var bw := (w - 44.0 - 10.0) / 2.0
	draw_button("restart", Rect2(x + 22.0, y + 308.0, bw, 48.0), "Заново", "secondary", "", "", 15.0, false, 15)
	draw_button("home", Rect2(x + 22.0 + bw + 10.0, y + 308.0, bw, 48.0), "В меню", "white", "back", "", 15.0, false, 15)

# === SECTION: MODAL AD ===

func _modal_ad() -> void:
	var r := _modal_rect("ad")
	_modal_card(r, 28.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var cx := W * 0.5
	panel(Rect2(x + 20.0, y + 20.0, 88.0, 24.0), Color("#152A52"), 8)
	draw_circle(Vector2(x + 34.0, y + 32.0), 3.0, col(GOLD))
	txt("РЕКЛАМА", x + 68.0, y + 32.0, 9, WHITE, true, 1)
	draw_tool("close", "close", Vector2(x + w - 31.0, y + 34.0), true, NAVY, 36.0, 18.0)
	txt("Рекламный ролик", x + 22.0, y + 68.0, 21, NAVY, true)
	txt("Досмотрите до конца, чтобы получить награду", x + 22.0, y + 90.0, 12, SLATE, false, 0, w - 44.0)
	var video := Rect2(x + 20.0, y + 108.0, w - 40.0, 252.0)
	panel(video, Color("#14306B"), 20, Color("#254B9D"), true, 0.26, 14, 7)
	# Мягкие цветовые пятна и блики внутри «ролика».
	draw_circle(Vector2(video.position.x + 70.0, video.position.y + 66.0), 54.0, col(Color("#4D7FFF", 0.22)))
	draw_circle(Vector2(video.position.x + video.size.x - 76.0, video.position.y + 190.0), 64.0, col(Color("#7C5CE6", 0.26)))
	draw_circle(Vector2(video.position.x + video.size.x - 112.0, video.position.y + 54.0), 30.0, col(Color("#22B8E6", 0.20)))
	draw_circle(Vector2(video.position.x + 120.0, video.position.y + 212.0), 22.0, col(Color("#FFC83D", 0.16)))
	# Медленный глянцевый блик.
	if game.prefs[4]:
		var sh := fmod(modal_time * 0.32 + 0.12, 1.0)
		var sx := lerpf(video.position.x - 50.0, video.position.x + video.size.x + 50.0, UI.ease_in_out(sh))
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx, video.position.y + 7.0), Vector2(sx + 26.0, video.position.y + 7.0),
			Vector2(sx + 4.0, video.position.y + video.size.y - 7.0), Vector2(sx - 22.0, video.position.y + video.size.y - 7.0)
		]), col(Color(1, 1, 1, 0.055)))
	txt("Яндекс Реклама", video.position.x + 18.0, video.position.y + 22.0, 10, Color(1, 1, 1, 0.74), true)
	panel(Rect2(video.position.x + video.size.x - 62.0, video.position.y + 11.0, 46.0, 22.0), Color(1, 1, 1, 0.15), 11)
	txt("0:03", video.position.x + video.size.x - 39.0, video.position.y + 22.0, 10, WHITE, true, 1)
	var vc := Vector2(cx, video.position.y + 132.0)
	var pulse := 1.0 + (0.045 * sin(t_anim * 3.0) if game.prefs[4] else 0.0)
	draw_circle(vc, 42.0 * pulse, col(Color(1, 1, 1, 0.13)))
	draw_circle(vc, 32.0 * pulse, col(Color(1, 1, 1, 0.92)))
	UI.play_icon(self, vc + Vector2(2.5, 0.0), 16.0, col(Color("#173F9E")))
	var prog := clampf(modal_time / 3.0, 0.0, 1.0)
	var ptrack := Rect2(video.position.x + 18.0, video.position.y + video.size.y - 24.0, video.size.x - 36.0, 6.0)
	panel(ptrack, Color(1, 1, 1, 0.24), 3)
	if prog > 0.01:
		panel(Rect2(ptrack.position.x, ptrack.position.y, maxf(6.0, ptrack.size.x * prog), 6.0), GOLD_BRIGHT, 3)
		draw_circle(Vector2(ptrack.position.x + ptrack.size.x * prog, ptrack.position.y + 3.0), 4.0, col(WHITE))
	# Плашка награды.
	var reward := Rect2(x + 20.0, y + 372.0, w - 40.0, 62.0)
	panel(reward, GOLD_SOFT, 16, GOLD_BORDER)
	panel(Rect2(reward.position.x + 14.0, reward.position.y + 13.0, 36.0, 36.0), WHITE, 12)
	if ad_type == "hint":
		icon("bulb", reward.position.x + 32.0, reward.position.y + 31.0, 21.0, GOLD_DEEP)
		txt("Награда: +1 подсказка", reward.position.x + 62.0, reward.position.y + 23.0, 15, NAVY, true, 0, reward.size.x - 76.0)
		txt("Открывает верную цифру в подходящей клетке", reward.position.x + 62.0, reward.position.y + 42.0, 11, SLATE, false, 0, reward.size.x - 74.0)
	else:
		icon("play", reward.position.x + 32.0, reward.position.y + 31.0, 19.0, GOLD_DEEP)
		txt("Награда: второй шанс", reward.position.x + 62.0, reward.position.y + 23.0, 15, NAVY, true, 0, reward.size.x - 76.0)
		txt("Вернёт в игру и оставит одну ошибку в запасе", reward.position.x + 62.0, reward.position.y + 42.0, 11, SLATE, false, 0, reward.size.x - 74.0)
	# Кнопка получения награды / таймер.
	var btn := Rect2(x + 20.0, y + 450.0, w - 40.0, 54.0)
	var left := maxf(0.0, 3.0 - modal_time)
	if left > 0.001:
		panel(btn, PALE, 18, BORDER)
		panel(Rect2(btn.position.x + 5.0, btn.position.y + 5.0, maxf(12.0, (btn.size.x - 10.0) * prog), btn.size.y - 10.0), UI.alpha(ROYAL, 0.12), 14)
		txt("Награда через %d с…" % int(ceil(left)), cx, btn.position.y + btn.size.y * 0.5, 16, Color("#35527D"), true, 1)
	else:
		draw_button("claim", btn, "Получить награду", "gold", "medal", "", 18.0, true, 18)
	txt("Награда начислится сразу после просмотра", cx, y + 526.0, 11, MUTED, false, true, w - 40.0)

func _modal_adload() -> void:
	var r := _modal_rect("adload")
	_modal_card(r, 26.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var cx := W * 0.5
	draw_circle(Vector2(cx, y + 64.0), 29.0, col(PALE))
	var a0 := t_anim * 4.2 - PI * 0.5
	draw_arc(Vector2(cx, y + 64.0), 24.0, a0, a0 + PI * 1.25, 30, col(ROYAL), 4.6, true)
	draw_circle(Vector2(cx + cos(a0) * 24.0, y + 64.0 + sin(a0) * 24.0), 3.4, col(GOLD))
	txt("Загружаем рекламу…", cx, y + 120.0, 19, NAVY, true, 1, w - 28.0)
	txt("Это займёт несколько секунд", cx, y + 143.0, 12, SLATE, false, true, w - 36.0)
	panel(Rect2(cx - 84.0, y + 164.0, 168.0, 32.0), GOLD_SOFT, 16, GOLD_BORDER)
	var rew := "+1 подсказка" if ad_type == "hint" else "Второй шанс"
	txt(rew, cx, y + 180.0, 12, GOLD_DEEP, true, 1, 150.0)

# === SECTION: MODAL WON ===

func _modal_won() -> void:
	var r := _modal_rect("won")
	_modal_card(r, 30.0)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var cx := W * 0.5
	var m = game.match_data
	# Золотой баннер с медалью, лучами и конфетти.
	var banner := Rect2(x + 18.0, y + 16.0, w - 36.0, 124.0)
	panel(banner, Color("#FFF3CE"), 24, GOLD_BORDER)
	var mc := Vector2(cx, y + 66.0)
	for k in 14:
		var a := t_anim * 0.26 + k * TAU / 14.0
		var r0 := 41.0
		var r1 := 53.0 + 6.0 * sin(t_anim * 2.2 + k * 1.1)
		draw_line(mc + Vector2(cos(a), sin(a)) * r0, mc + Vector2(cos(a), sin(a)) * r1, col(Color("#FFB800", 0.42)), 2.2, true)
	var fest := [CORAL, CYAN, EMERALD, VIOLET, ROYAL, GOLD_DEEP]
	for k in 16:
		var fx := banner.position.x + 18.0 + fposmod(k * 61.7 + t_anim * 8.0 * (1.0 if k % 2 == 0 else -1.0), banner.size.x - 36.0)
		var fy := banner.position.y + 12.0 + fposmod(k * 39.3 + t_anim * 7.0, banner.size.y - 24.0)
		if Vector2(fx, fy).distance_to(mc) < 44.0:
			fy = banner.position.y + 12.0 + fposmod(fy - banner.position.y + 50.0, banner.size.y - 24.0)
		sparkle(Vector2(fx, fy), 2.6 + (k % 3) * 0.7, Color(fest[k % fest.size()], 0.55), t_anim * 0.9 + k)
	draw_circle(mc, 45.0, col(Color(GOLD, 0.17)))
	draw_circle(mc, 35.0, col(GOLD))
	draw_circle(mc, 30.0, col(Color("#FFD95A")))
	draw_circle(mc + Vector2(-8.0, -9.0), 12.0, col(Color(1, 1, 1, 0.22)))
	draw_arc(mc, 35.0, 0.0, TAU, 40, col(Color("#FFF1BF")), 2.0, true)
	icon("cup", mc.x, mc.y, 32.0, Color("#7A4A00"))
	# Заголовок-стикер.
	txt("Победа!", cx, y + 171.0, 35, Color("#FFC107"), true, 1, 300.0, 6, Color("#4B2E00"))
	txt("Уровень «%s»  ·  Поле №%d" % [Game.LEVELS[int(m.level)], int(m.number)], cx, y + 201.0, 13, SLATE, true, 1, w - 40.0)
	# Плашка рекорда.
	if bool(m.get("new_record", false)):
		var pr := Rect2(cx - 66.0, y + 214.0, 132.0, 24.0)
		panel(pr, EMERALD_SOFT, 12, Color("#BDEBDD"))
		icon("medal", pr.position.x + 18.0, pr.position.y + 12.0, 13.0, EMERALD_DARK)
		txt("Новый рекорд!", pr.position.x + 72.0, pr.position.y + 12.0, 11, EMERALD_DARK, true, 1, 98.0)
	# Карточка с очками.
	var score_rect := Rect2(x + 22.0, y + 248.0, w - 44.0, 98.0)
	panel(score_rect, Color("#FFF8E4"), 20, GOLD_BORDER, true, 0.10, 10, 5)
	txt("НАБРАНО ОЧКОВ", cx, score_rect.position.y + 20.0, 10, GOLD_DEEP, true, 1)
	var w_an := 1.0
	if game.prefs[4]:
		w_an = UI.ease_out_cubic(clampf((modal_time - 0.12) / 0.75, 0.0, 1.0))
	var total_score := int(m.get("score", 0))
	var shown := roundi(total_score * w_an)
	txt(UI.format_num(shown), cx, score_rect.position.y + 58.0, 42, Color("#FFB800"), true, 1, score_rect.size.x - 24.0, 6, Color("#4D3000"))
	var sw := text_w(UI.format_num(shown), 42, true)
	sparkle(Vector2(cx - sw * 0.5 - 12.0, score_rect.position.y + 52.0), 5.5, Color("#FFC107", 0.95), t_anim * 0.6)
	sparkle(Vector2(cx + sw * 0.5 + 12.0, score_rect.position.y + 62.0), 4.2, Color("#FFC107", 0.85), -t_anim * 0.5 + 0.3)
	# Мини-статистика.
	var vals := [Game.clock(m.seconds), "%d/3" % int(m.errors), str(int(m.used))]
	var titles := ["Время", "Ошибки", "Подсказки"]
	var cols := [NAVY, EMERALD_DARK if int(m.errors) == 0 else CORAL_DARK, GOLD_DEEP]
	var cw := (w - 44.0 - 16.0) / 3.0
	for k in 3:
		var left := x + 22.0 + k * (cw + 8.0)
		var tile := Rect2(left, y + 356.0, cw, 58.0)
		panel(tile, PALE, 15, Color("#E4EDF8"))
		txt(vals[k], left + cw * 0.5, tile.position.y + 19.0, 18, cols[k], true, 1, cw - 8.0)
		txt(titles[k], left + cw * 0.5, tile.position.y + 41.0, 10, SLATE, true, 1, cw - 8.0)
	# Кнопки.
	draw_button("next", Rect2(x + 22.0, y + 430.0, w - 44.0, 56.0), "Следующая игра", "primary", "play", "", 18.0, true, 18)
	var bw := (w - 44.0 - 10.0) / 2.0
	draw_button("home", Rect2(x + 22.0, y + 498.0, bw, 46.0), "В меню", "white", "back", "", 14.0, false, 14)
	draw_button("share", Rect2(x + 22.0 + bw + 10.0, y + 498.0, bw, 46.0), "Скопировано!" if share_time > 0.0 else "Поделиться", "secondary" if share_time <= 0.0 else "primary", "", "", 14.0, false, 14)

# === SECTION: INPUT & ACTIONS ===

func _frame_pos(p: Vector2) -> Vector2:
	return p - ui_origin

func _hit_at(p: Vector2) -> String:
	for i in range(hits.size() - 1, -1, -1):
		var it = hits[i]
		var rr: Rect2 = it[1]
		if rr.has_point(p):
			return str(it[0])
	return ""

func _hit_center(id: String, fallback := Vector2(W * 0.5, H * 0.5)) -> Vector2:
	if hit_rects.has(id):
		var rr: Rect2 = hit_rects[id]
		return rr.get_center()
	return fallback

func _update_cursor() -> void:
	if Engine.is_editor_hint(): return
	var want: bool = hover != "" or slider_drag
	if want != cursor_hand:
		cursor_hand = want
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if want else Input.CURSOR_ARROW)

func _on_mouse_exited() -> void:
	if Engine.is_editor_hint(): return
	hover = ""
	_update_cursor()

func _update_hover(p: Vector2) -> void:
	hover = _hit_at(p)
	_update_cursor()

func _set_volume_from_x(x: float) -> void:
	var tr := volume_track_rect
	if tr.size.x <= 0.0: return
	var v := clampf((x - (tr.position.x + 11.0)) / (tr.size.x - 22.0), 0.0, 1.0)
	v = snappedf(v, 0.01)
	var old := _vol()
	game.progress["volume"] = v
	if absf(v - old) >= 0.05:
		_cue("tap", 0.55)
	_sync_music()
	game.save()

func _pointer_down(p: Vector2) -> void:
	if slider_drag: return
	var id := _hit_at(p)
	if id == "volume":
		slider_drag = true
		pressed = ""
		_set_volume_from_x(p.x)
		_update_cursor()
		return
	if id != "":
		pressed = id
		press_point = p
		if anim.has(id):
			anim[id].rel = 9.0
		_cue("tap", 0.4)
		if not id.begins_with("cell") and not id.begins_with("num"):
			spawn_ripple(p, ROYAL, 0.72)
		return
	if modal in ["settings", "help", "stats", "replace"] and not _modal_rect(modal).has_point(p):
		back()

func _pointer_up(p: Vector2) -> void:
	if slider_drag:
		slider_drag = false
		game.save()
		_update_hover(p)
		return
	if pressed != "":
		var id := pressed
		pressed = ""
		if anim.has(id):
			anim[id].rel = 0.0
		if _hit_at(p) == id:
			action(id)
		else:
			_update_hover(p)

func _gui_input(event: InputEvent) -> void:
	if Engine.is_editor_hint(): return
	if event is InputEventMouseMotion:
		var p := _frame_pos(event.position)
		_update_hover(p)
		if slider_drag:
			_set_volume_from_x(p.x)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p := _frame_pos(event.position)
		if event.pressed:
			_pointer_down(p)
		else:
			_pointer_up(p)

func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint(): return
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	var key: int = event.keycode
	if key == KEY_ESCAPE:
		back()
		get_viewport().set_input_as_handled()
		return
	if screen != "game" or modal != "" or not playing(): return
	var handled := true
	var m = game.match_data
	if key >= KEY_1 and key <= KEY_9:
		enter(key - KEY_0)
	elif key >= KEY_KP_1 and key <= KEY_KP_9:
		enter(key - KEY_KP_0)
	elif key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		var sel_i: int = clampi(int(m.selected), 0, 80)
		var rr := sel_i / 9
		var cc := sel_i % 9
		if key == KEY_LEFT: cc = maxi(0, cc - 1)
		elif key == KEY_RIGHT: cc = mini(8, cc + 1)
		elif key == KEY_UP: rr = maxi(0, rr - 1)
		else: rr = mini(8, rr + 1)
		var next_i := rr * 9 + cc
		if next_i != sel_i:
			action("cell" + str(next_i))
	elif key == KEY_BACKSPACE or key == KEY_DELETE:
		action("erase")
	elif key == KEY_Z:
		action("undo")
	elif key == KEY_Y:
		action("redo")
	elif key == KEY_P:
		action("pause")
	elif key == KEY_H:
		action("bulb")
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()

# === SECTION: STATE FLOW ===

func show_modal(name: String, parent := "") -> void:
	if name == "": return
	closing_modal = ""
	closing_time = 0.0
	modal = name
	modal_time = 0.0
	previous = parent
	hover = ""
	pressed = ""
	slider_drag = false
	if name == "won" and not game.match_data.is_empty():
		display_score = float(game.match_data.get("score", 0))
	_update_cursor()

func close_modal() -> void:
	if modal == "": return
	var old := modal
	modal = ""
	modal_time = 0.0
	closing_modal = old if game.prefs[4] else ""
	closing_time = 0.0
	previous = ""
	hover = ""
	pressed = ""
	slider_drag = false
	_update_cursor()

func back() -> void:
	if modal == "adload":
		if ads: ads.cancel()
		ad_type = ""
		var par := previous
		if par == "lost" and not game.match_data.is_empty() and game.match_data.get("state", "") == "lost":
			show_modal("lost")
		else:
			close_modal()
		return
	match modal:
		"":
			if screen == "game" and not game.match_data.is_empty():
				var st: String = str(game.match_data.get("state", ""))
				if st == "lost":
					show_modal("lost")
				elif st == "playing":
					show_modal("pause")
				elif st == "won":
					show_modal("won")
				else:
					go_home()
			return
		"settings", "help", "stats":
			if previous in ["pause", "help", "stats", "settings"]:
				var par := previous
				show_modal(par)
			else:
				close_modal()
		"ad":
			ad_type = ""
			var par := previous
			if par == "lost" and not game.match_data.is_empty() and game.match_data.get("state", "") == "lost":
				show_modal("lost")
			else:
				close_modal()
		"pause":
			close_modal()
		"replace":
			pending = -1
			close_modal()
		"lost", "won":
			go_home()
		_:
			close_modal()

func go_home() -> void:
	screen = "home"
	screen_time = 0.0
	modal = ""
	modal_time = 0.0
	closing_modal = ""
	closing_time = 0.0
	previous = ""
	pending = -1
	hover = ""
	pressed = ""
	slider_drag = false
	effect = {}
	effect_time = 99.0
	highlight_time = 99.0
	win_delay = -1.0
	share_time = 0.0
	fx_sparks.clear()
	ripples.clear()
	popups.clear()
	notice_time = 0.0
	if not game.match_data.is_empty():
		display_score = float(game.match_data.get("score", 0))
	game.save()
	if ads: ads.banner(false)
	_update_cursor()

func resume() -> void:
	if game.match_data.is_empty() or str(game.match_data.get("state", "")) == "won": return
	screen = "game"
	screen_time = 0.0
	modal = ""
	modal_time = 0.0
	closing_modal = ""
	closing_time = 0.0
	previous = ""
	pending = -1
	hover = ""
	pressed = ""
	slider_drag = false
	effect = {}
	effect_time = 99.0
	highlight_time = 99.0
	win_delay = -1.0
	fx_sparks.clear()
	ripples.clear()
	popups.clear()
	display_score = float(game.match_data.get("score", 0))
	score_bump = 0.0
	if str(game.match_data.get("state", "")) == "lost":
		show_modal("lost")
	_update_cursor()
	queue_redraw()

func _start_level(k: int, number := 1) -> void:
	k = clampi(k, 0, 3)
	game.start(k, number)
	screen = "game"
	screen_time = 0.0
	modal = ""
	modal_time = 0.0
	closing_modal = ""
	closing_time = 0.0
	previous = ""
	pending = -1
	hover = ""
	pressed = ""
	slider_drag = false
	effect = {}
	effect_time = 99.0
	highlight_time = 99.0
	highlight_cell = -1
	fx_sparks.clear()
	ripples.clear()
	popups.clear()
	display_score = 0.0
	score_bump = 0.0
	win_delay = -1.0
	share_time = 0.0
	notice_time = 0.0
	if ads: ads.banner(true)
	_cue("line", 0.55)
	_update_cursor()
	queue_redraw()

func request_reward(kind: String) -> void:
	if modal in ["ad", "adload"]: return
	var parent := modal if modal in ["lost", "pause"] else ""
	ad_type = kind
	if ads and ads.has_sdk():
		# На устройстве рекламу показывает только настоящий SDK; симулятор здесь недопустим.
		if not ads.request(kind, _on_ad_result):
			ads.cancel()
			if not ads.request(kind, _on_ad_result):
				ad_type = ""
				if parent == "lost" and not game.match_data.is_empty() and str(game.match_data.get("state", "")) == "lost":
					show_modal("lost")
				else:
					close_modal()
				_set_notice("Реклама пока недоступна. Попробуйте позже")
				return
		show_modal("adload", parent)
		return
	if ads and ads.request(kind, _on_ad_result):
		show_modal("adload", parent)
	else:
		show_modal("ad", parent)

func _on_ad_result(outcome: String) -> void:
	if ad_type == "": return
	var kind := ad_type
	var par := previous
	ad_type = ""
	if outcome == "complete":
		_grant_reward(kind)
		if modal in ["adload", "ad"]:
			close_modal()
	else:
		var from_lost: bool = par == "lost" and not game.match_data.is_empty() and str(game.match_data.get("state", "")) == "lost"
		if modal == "adload":
			if from_lost:
				show_modal("lost")
			else:
				close_modal()
			if outcome == "cancel":
				_set_notice("Реклама закрыта — награда не начислена")
			else:
				_set_notice("Реклама пока недоступна. Попробуйте позже")

func _complete_ad_reward() -> void:
	if ad_type == "": return
	var kind := ad_type
	ad_type = ""
	_grant_reward(kind)
	close_modal()

func _grant_reward(kind: String) -> void:
	game.reward(kind)
	var m = game.match_data
	if kind == "hint":
		_set_notice("Подсказка +1")
		_cue("coin", 0.85)
		_vib(15)
		spawn_sparks(Vector2(W * 0.5, 430.0), 18, [GOLD, GOLD_BRIGHT, WHITE, Color("#8FF5D6")], 80, 220, 3.4, 160, "star", 0.08, 0.75, -PI / 2.0, TAU)
	elif kind == "second_chance":
		effect = {}
		effect_time = 99.0
		highlight_time = 99.0
		win_delay = -1.0
		if not m.is_empty():
			_pulse_highlight(int(m.selected))
		_set_notice("Второй шанс активирован!")
		_cue("line", 0.8)
		_vib(25)
		spawn_ripple(Vector2(W * 0.5, 430.0), GOLD, 2.2)
		spawn_ripple(Vector2(W * 0.5, 430.0), GOLD_BRIGHT, 1.5)
		spawn_sparks(Vector2(W * 0.5, 430.0), 20, [GOLD, GOLD_BRIGHT, WHITE, EMERALD], 70, 210, 3.2, 150, "star", 0.06, 0.7, -PI / 2.0, TAU)

func _input_digit(d: int) -> void:
	var eff: Dictionary = game.move(d)
	if eff.is_empty():
		_cue("tap", 0.42)
	else:
		_apply_effect(eff)

func _share_result() -> void:
	var m = game.match_data
	if m.is_empty(): return
	var s := "Судоку · уровень «%s»\nВремя: %s · Ошибки: %d/3 · Очки: %s\nЗвание: %s" % [
		Game.LEVELS[int(m.level)], Game.clock(m.seconds), int(m.errors),
		UI.format_num(int(m.get("score", 0))), Game.RANKS[game.rank_index()]
	]
	DisplayServer.clipboard_set(s)
	share_time = 2.5
	_cue("coin", 0.8)
	var c := _hit_center("share", Vector2(W * 0.5, 650.0))
	spawn_ripple(c, GOLD, 0.9)
	spawn_sparks(c, 10, [GOLD, GOLD_BRIGHT, WHITE, EMERALD], 60, 160, 2.6, 140, "star", 0.0, 0.5, -PI / 2.0, PI * 1.2)

func enter(d: int) -> void:
	action("num" + str(d))

func action(id: String) -> void:
	if Engine.is_editor_hint(): return
	if anim.has(id):
		anim[id].rel = 0.0
	if id.begins_with("cell") and id.length() > 4:
		var ci := int(id.substr(4))
		if playing() and ci >= 0 and ci < 81:
			game.match_data.selected = ci
			game.save()
			_pulse_highlight(ci)
			spawn_ripple(_cell_center(ci), ROYAL, 0.9)
			_cue("tap", 0.62)
		return
	if id.begins_with("num") and id.length() == 4:
		if playing():
			var d := int(id.substr(3))
			if d >= 1 and d <= 9:
				_input_digit(d)
		return
	if id.begins_with("pref") and id.length() == 5:
		if modal == "settings":
			var k := int(id.substr(4))
			if k >= 0 and k < 5:
				game.prefs[k] = not bool(game.prefs[k])
				game.save()
				if k == 0:
					_sync_music()
				if k == 1 and game.prefs[k]:
					Input.vibrate_handheld(24)
				_cue("toggle", 0.82)
				if k == 4 and not game.prefs[4]:
					closing_modal = ""
					for key in toggle_anim.keys():
						toggle_anim[key] = 1.0 if game.prefs[int(key)] else 0.0
				spawn_ripple(_hit_center(id, Vector2(W * 0.5, H * 0.5)), ROYAL, 0.8)
		return
	if id.begins_with("level") and id.length() == 6:
		if modal == "" and screen == "home":
			var lk := int(id.substr(5))
			if lk >= 0 and lk < 4:
				spawn_ripple(_hit_center(id, Vector2(W * 0.5, 500.0)), ROYAL, 0.8)
				var m = game.match_data
				var active: bool = not m.is_empty() and str(m.get("state", "")) != "won"
				if active:
					pending = lk
					show_modal("replace")
				else:
					_start_level(lk, 1)
		return
	if hit_rects.has(id):
		var rr: Rect2 = hit_rects[id]
		var rc := GOLD if id in ["confirm", "chance", "claim", "next", "share", "help_ok"] else ROYAL
		spawn_ripple(rr.get_center(), rc, 0.8)
	match id:
		"pencil":
			if playing():
				var m = game.match_data
				m.pencil = not bool(m.pencil)
				game.save()
				_cue("toggle", 0.8)
		"erase":
			if playing():
				var eff: Dictionary = game.move(0)
				if eff.is_empty():
					_cue("tap", 0.45)
				else:
					_apply_effect(eff)
		"undo", "redo":
			if playing():
				game.history(id == "undo")
				effect = {}
				effect_time = 99.0
				_pulse_highlight(int(game.match_data.selected))
				_cue("tap", 0.68)
		"bulb":
			if playing():
				var m = game.match_data
				if int(m.hints) > 0:
					var eff: Dictionary = game.move(0, true)
					if eff.is_empty():
						_cue("tap", 0.45)
					else:
						_apply_effect(eff)
				else:
					request_reward("hint")
		"sound":
			if screen == "game" and modal == "" and not game.match_data.is_empty():
				game.prefs[0] = not bool(game.prefs[0])
				game.save()
				_sync_music()
				if game.prefs[0]:
					_cue("toggle", 0.85)
		"pause":
			if playing():
				show_modal("pause")
		"close":
			back()
		"resume":
			if modal == "pause":
				back()
			elif screen == "home" and modal == "":
				resume()
		"continue":
			if screen == "home" and modal == "":
				resume()
		"home":
			if modal in ["pause", "lost", "won", "replace", "settings", "stats", "help"]:
				go_home()
			elif screen == "game" and modal == "":
				go_home()
		"restart", "new":
			if not game.match_data.is_empty():
				if modal in ["pause", "lost", "won"]:
					var m = game.match_data
					_start_level(int(m.level), int(m.number) + 1)
				elif id == "new" and screen == "home" and modal == "":
					var m = game.match_data
					var active: bool = not m.is_empty() and str(m.get("state", "")) != "won"
					if active:
						pending = int(m.level)
						show_modal("replace")
					else:
						_start_level(0, 1)
		"next":
			if modal == "won" and not game.match_data.is_empty():
				var m = game.match_data
				_start_level(int(m.level), int(m.number) + 1)
		"confirm":
			if modal == "replace":
				var k := pending if pending >= 0 else 0
				_start_level(k, 1)
		"chance":
			if modal == "lost":
				request_reward("second_chance")
		"claim":
			if modal == "ad" and ad_type != "" and modal_time >= 3.0:
				_complete_ad_reward()
		"settings":
			if modal == "":
				show_modal("settings")
			elif modal in ["pause", "help", "stats", "replace"]:
				show_modal("settings", modal)
		"stats":
			if modal == "":
				show_modal("stats")
			elif modal in ["pause", "help", "settings", "replace"]:
				show_modal("stats", modal)
		"help":
			if modal == "":
				show_modal("help")
			elif modal in ["pause", "settings", "stats", "replace"]:
				show_modal("help", modal)
		"help_ok":
			back()
		"share":
			if modal == "won":
				_share_result()




