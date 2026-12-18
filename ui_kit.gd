extends RefCounted
## Небольшая библиотека чистых визуальных помощников для интерфейса Судоку.

const ROYAL := Color("#2364E0")
const ROYAL_DARK := Color("#173F9E")
const ROYAL_SOFT := Color("#E8F1FF")
const NAVY := Color("#10264D")
const INK := Color("#14213A")
const SLATE := Color("#5A6C86")
const MUTED := Color("#7B8CA5")
const BORDER := Color("#DCE6F3")
const BORDER_SOFT := Color("#E9F0F8")
const BG_TOP := Color("#FAFCFF")
const BG_BOTTOM := Color("#EDF3FC")
const PALE := Color("#F1F6FD")
const WHITE := Color.WHITE
const GOLD := Color("#FFC83D")
const GOLD_BRIGHT := Color("#FFD95A")
const GOLD_DEEP := Color("#E59400")
const GOLD_SOFT := Color("#FFF5D8")
const GOLD_BORDER := Color("#FFE2A0")
const AMBER := Color("#F59E0B")
const EMERALD := Color("#0FAE7A")
const EMERALD_DARK := Color("#07845D")
const EMERALD_SOFT := Color("#E1F7EF")
const CORAL := Color("#EF476F")
const CORAL_DARK := Color("#C92A52")
const CORAL_SOFT := Color("#FFE8ED")
const VIOLET := Color("#7C5CE6")
const CYAN := Color("#22B8E6")

static func alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(c.a * a, 0.0, 1.0))

static func tint(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

static func ease_out_cubic(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)

static func ease_in_cubic(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t

static func ease_out_back(t: float, s := 1.70158) -> float:
	t = clampf(t, 0.0, 1.25)
	var u := t - 1.0
	return 1.0 + (s + 1.0) * u * u * u + s * u * u

static func ease_in_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func pulse01(t: float, speed := 1.0) -> float:
	return 0.5 + 0.5 * sin(t * speed)

static func format_num(n: int) -> String:
	var s := str(maxi(0, n))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = " " + out
		out = s[i] + out
		count += 1
	return out

static func star_points(cx: float, cy: float, outer: float, inner: float, n := 5, rot := -PI / 2.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var r := outer if i % 2 == 0 else inner
		var a := rot + float(i) * PI / float(n)
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return pts

static func sparkle_points(cx: float, cy: float, r: float, pinch := 0.24, rot := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 8:
		var a := rot + float(i) * PI * 0.25
		var rr := r if i % 2 == 0 else r * pinch
		pts.append(Vector2(cx + cos(a) * rr, cy + sin(a) * rr))
	return pts

static func pine(ci, base: Vector2, height: float, width: float, color: Color, sway: float):
	var trunk_h := height * 0.16
	ci.draw_line(base + Vector2(0, -trunk_h), base + Vector2(0, 1), color.darkened(0.32), maxf(1.5, width * 0.11), true)
	# Три яруса хвои; верхушка качается сильнее основания.
	for j in [2, 1, 0]:
		var top_y := base.y - height + float(2 - j) * height * 0.205
		var bottom_y := base.y - float(j) * height * 0.20 - height * 0.09
		var half := width * (0.35 + 0.18 * float(2 - j))
		var shift := sway * (0.45 + 0.33 * float(2 - j))
		var c: Color = color.darkened(0.08 * float(j)).lightened(0.05 * float(1 - j))
		var pts := PackedVector2Array([
			Vector2(base.x + shift, top_y),
			Vector2(base.x + shift * 0.72 - half * 0.48, lerpf(top_y, bottom_y, 0.58)),
			Vector2(base.x - half, bottom_y),
			Vector2(base.x - half * 0.25, bottom_y - 1.2),
			Vector2(base.x, bottom_y + 0.8),
			Vector2(base.x + half * 0.25, bottom_y - 1.2),
			Vector2(base.x + half, bottom_y),
			Vector2(base.x + shift * 0.72 + half * 0.48, lerpf(top_y, bottom_y, 0.58)),
		])
		ci.draw_colored_polygon(pts, c)

static func cloud(ci, center: Vector2, s: float, color: Color):
	ci.draw_circle(center + Vector2(-18 * s, 3 * s), 11 * s, color)
	ci.draw_circle(center + Vector2(-4 * s, -5 * s), 15 * s, color)
	ci.draw_circle(center + Vector2(13 * s, -1 * s), 12 * s, color)
	ci.draw_circle(center + Vector2(26 * s, 5 * s), 9 * s, color)
	ci.draw_rect(Rect2(center.x - 24 * s, center.y + 2 * s, 55 * s, 10 * s), color)

static func play_icon(ci, center: Vector2, s: float, color: Color):
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-s * 0.42, -s * 0.62),
		center + Vector2(s * 0.66, 0),
		center + Vector2(-s * 0.42, s * 0.62),
	]), color)

static func chevron(ci, center: Vector2, s: float, color: Color, width := 2.4, flipped := false):
	var dir := -1.0 if flipped else 1.0
	var pts := PackedVector2Array([
		center + Vector2(-s * 0.38 * dir, -s * 0.55),
		center + Vector2(s * 0.30 * dir, 0),
		center + Vector2(-s * 0.38 * dir, s * 0.55),
	])
	ci.draw_polyline(pts, color, width, true)

static func check(ci, center: Vector2, s: float, color: Color, width := 2.6):
	ci.draw_polyline(PackedVector2Array([
		center + Vector2(-s * 0.55, 0.02 * s),
		center + Vector2(-s * 0.12, s * 0.42),
		center + Vector2(s * 0.62, -s * 0.42),
	]), color, width, true)

static func rounded_rect(ci, rect: Rect2, color: Color, radius: float):
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(round(radius)))
	ci.draw_style_box(sb, rect)

static func blank_polygon(ci, pts: PackedVector2Array, color: Color):
	ci.draw_colored_polygon(pts, color)
