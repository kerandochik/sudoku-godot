extends RefCounted

# Masks for the 9 rows, 9 columns and 9 boxes, in that order.
var masks := PackedInt32Array()
var cells := PackedInt32Array()
var groups := []
var sizes := PackedByteArray()

func _init():
	masks.resize(27)
	cells.resize(81)
	for i in 81:
		groups.append([i / 9, 9 + i % 9, 18 + i / 27 * 3 + i % 9 / 3])
	for i in 512:
		sizes.append(0 if i == 0 else sizes[i >> 1] + (i & 1))

func put(i: int, n: int):
	var bit := 1 << (maxi(n, cells[i]) - 1)
	for g in groups[i]:
		masks[g] ^= bit
	cells[i] = n

# Stop as soon as a second solution has been found. In fill mode keep
# the first solution on the board instead of unwinding it.
func search(limit: int, fill := false) -> int:
	var pos := -1
	var options := 0
	var best := 10
	for i in 81:
		if cells[i]: continue
		var g: Array = groups[i]
		var free := 511 ^ (masks[g[0]] | masks[g[1]] | masks[g[2]])
		if not free: return 0
		if sizes[free] < best:
			pos = i
			best = sizes[free]
			options = free
			if best == 1: break
	if pos < 0: return 1
	var count := 0
	var start := randi_range(0, 8) if fill else 0
	for k in 9:
		var d := (start + k) % 9
		if options & (1 << d):
			put(pos, d + 1)
			count += search(limit - count, fill)
			if fill and count: return count
			put(pos, 0)
			if count >= limit: break
	return count

func permutation() -> Array:
	var result := []
	var bands := [0, 1, 2]
	bands.shuffle()
	for b in bands:
		var triplet := [3*b, 3*b+1, 3*b+2]
		triplet.shuffle()
		result.append_array(triplet)
	return result

func generate(target: int) -> Dictionary:
	cells.fill(0)
	masks.fill(0)
	search(1, true)
	var rows := permutation()
	var cols := permutation()
	var solution := PackedInt32Array()
	for r in rows:
		for c in cols:
			solution.append(cells[9*r+c])
	var best := solution.duplicate()
	var order := range(81)
	for attempt in 4:
		cells = solution.duplicate()
		masks.fill(511)
		order.shuffle()
		var left := 81
		for i in order:
			var old := cells[i]
			put(i, 0)
			if search(2) == 1:
				left -= 1
				if left == target: break
			else:
				put(i, old)
		if cells.count(0) > best.count(0): best = cells.duplicate()
		if left == target: break
	return {"solution": solution, "givens": best}
