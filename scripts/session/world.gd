extends Node2D
## One area of the ruined Earth. Generated deterministically from a seed so every peer
## builds the identical map locally; only changes (cleared cells) travel over the network.

enum { DORMANT, DORMANT2, GRASS, FLOWERS, WATER, TREE, ROCK, TOXIC, BLIGHT, FROST, BARREN, GROVE, HEDGE, CLIFF, JUNK }
const T := 16
const W := 108
const H := 72
const GROVE_RADIUS := 3
const BLOCKING := [WATER, TREE, ROCK, HEDGE, CLIFF, JUNK]
const BLENDS := [WATER, TREE, CLIFF, JUNK]  # dual-grid regions, atlas rows 1.. (make_placeholder_art.py BLENDS)
const GROUND := [GRASS, TOXIC, BLIGHT, FROST, BARREN, GROVE]  # dual-grid ground, the atlas rows after BLENDS (FLOWERS blends as GRASS)
const FLOWER_DECO := Vector2i(15, 0)  # blossoms only, drawn over the blended grass

var cells := PackedByteArray()
var toxicity := PackedFloat32Array()  # remaining pollution per cell; only the host's copy matters
var site_of := PackedInt32Array()     # site index per cell, -1 if none
var sites := []                       # {type, center: Vector2, cells, remaining, goal, special, done, hold, beacons, lit, left}
var spawns := []                      # {site, type, pos, elite, kind?}
var keycards := []                    # Keycard Run: {site, card: Vector2, switch: Vector2}, one per flamethrower
var grove_center: Vector2
var layer := TileMapLayer.new()  # topmost: single-cell objects (rocks, hedges, lone trees, flowers)
var _ground := []                 # one dual-grid TileMapLayer per GROUND type; repainted as cells change
var astar := AStarGrid2D.new()  # used by test bots


func generate(seed_value: int, showcase := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var roll := RandomNumberGenerator.new()  # goals and elites: own stream, so they don't reshape the map
	roll.seed = seed_value + 3
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.08
	var n := W * H
	cells.resize(n)
	toxicity.resize(n)
	site_of.resize(n)
	site_of.fill(-1)
	var gc := Vector2i(W / 2, H / 2)
	var walls := FastNoiseLite.new()  # big impassable regions: cliffs, forest, junkyards
	walls.seed = seed_value + 1
	walls.frequency = Roster.WALL_FREQUENCY
	var kinds := FastNoiseLite.new()  # which of the three a region is
	kinds.seed = seed_value + 2
	kinds.frequency = 0.02
	grove_center = (Vector2(gc) + Vector2(0.5, 0.5)) * T
	var region := PackedByteArray()  # 1 = part of a big impassable region (or the map border)
	region.resize(n)
	for y in H:
		for x in W:
			var v := noise.get_noise_2d(x, y)
			var t := DORMANT if (x * 7 + y * 13) % 5 else DORMANT2
			if v > 0.42:
				t = WATER
			elif v < -0.35 and rng.randf() < 0.55:
				t = TREE
			elif rng.randf() < 0.025:
				t = ROCK
			var wall := _wall(x, y, gc, walls, kinds)
			if wall >= 0:
				t = wall
			if x == 0 or y == 0 or x == W - 1 or y == H - 1:
				t = TREE
				wall = TREE
			if wall >= 0:
				region[y * W + x] = 1
			if Vector2i(x, y).distance_to(gc) <= GROVE_RADIUS + 1:
				t = GROVE if Vector2i(x, y).distance_to(gc) <= GROVE_RADIUS else DORMANT
			cells[y * W + x] = t
	# Lone trees and rocks only where they hug a region, so open ground has no maze of single-tile snags.
	for i in n:
		if not region[i] and cells[i] in [TREE, ROCK] 				and not (region[i - 1] or region[i + 1] or region[i - W] or region[i + W]):
			cells[i] = DORMANT if (i % W * 7 + i / W * 13) % 5 else DORMANT2

	# sites: every pollution type at least once, spread apart, away from the grove
	var types: Array = Roster.POLLUTION.keys()
	var site_count := rng.randi_range(maxi(Roster.SITE_COUNT_MIN, types.size()), Roster.SITE_COUNT_MAX)
	if showcase:
		site_count = types.size() * Roster.SHOWCASE_SITES_PER_TYPE
	var centers: Array[Vector2i] = []
	var tries := 0
	while centers.size() < site_count and tries < 4000:
		tries += 1
		var c := Vector2i(rng.randi_range(8, W - 9), rng.randi_range(7, H - 8))
		if cells[c.y * W + c.x] in BLOCKING or c.distance_to(gc) < 12 or centers.any(func(o): return o.distance_to(c) < 15):
			continue
		centers.append(c)
	var bag := types.duplicate()  # sized to the sites actually placed, so every type is in
	while bag.size() < centers.size():  # extra sites are random types (showcase: every type again)
		bag.append(types[bag.size() % types.size()] if showcase else types[rng.randi_range(0, types.size() - 1)])
	for i in range(bag.size() - 1, 0, -1):  # seeded shuffle (Array.shuffle uses the global RNG)
		var j := rng.randi_range(0, i)
		var tmp = bag[i]; bag[i] = bag[j]; bag[j] = tmp
	var special := _pick_specials(bag, roll, showcase)
	for i in centers.size():
		var c := centers[i]
		var type: String = bag[i]
		var radius := rng.randf_range(4.5, 6.5)
		var count := 0
		for y in range(c.y - 8, c.y + 9):
			for x in range(c.x - 8, c.x + 9):
				if x < 1 or y < 1 or x >= W - 1 or y >= H - 1:
					continue
				var wobble := noise.get_noise_2d(x * 3.0, y * 3.0) * 2.0
				if Vector2(x, y).distance_to(c) <= radius + wobble:
					var idx := y * W + x
					cells[idx] = Roster.POLLUTION[type].tile
					toxicity[idx] = 1.0
					site_of[idx] = i
					count += 1
		sites.append({"type": type, "center": (Vector2(c) + Vector2(0.5, 0.5)) * T,
			"cells": count, "remaining": count, "special": special[i], "done": false, "hold": 0.0,
			"goal": Roster.GOALS[type]["special" if special[i] else "default"], "beacons": [], "lit": -1, "left": 0.0})
		var enemy_count := 3 + rng.randi_range(0, 2)
		var pack: int = Roster.MOVES.get(Roster.POLLUTION[type].enemy, {}).get("pack", 1)
		var lead := Vector2.ZERO
		for e in enemy_count:
			var off := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * radius * 0.7 * T
			if e % pack == 0:
				lead = off
			else:  # packs (Blight Moths) start bunched around their leader
				off = lead + Vector2.from_angle(TAU * e / pack) * 8.0
			spawns.append({"site": i, "type": type, "pos": sites[i].center + off, "elite": roll.randf() < Roster.ELITE_CHANCE})
		if sites[i].goal == "colossus":  # the boss rises at the heart of the spill
			spawns.append({"site": i, "type": type, "pos": sites[i].center + Vector2(0, T * 2), "elite": false, "kind": "spill_colossus"})
		if sites[i].goal == "great_bloater":
			spawns.append({"site": i, "type": type, "pos": sites[i].center + Vector2(0, T * 2), "elite": false, "kind": "great_bloater"})
		if sites[i].goal == "nests":  # a ring of nests halfway out, so the swarm comes from every side
			for k in Roster.NESTS:
				spawns.append({"site": i, "type": type, "pos": sites[i].center + Vector2.from_angle(TAU * k / Roster.NESTS + 0.4) * radius * 0.5 * T,
					"elite": false, "kind": "moth_nest"})
		if sites[i].goal == "shelter":  # beacons ringed halfway out, inside the site (its cells overwrite walls)
			for k in Roster.SHELTER.beacons:
				sites[i].beacons.append({"pos": sites[i].center + Vector2.from_angle(TAU * k / Roster.SHELTER.beacons) * radius * 0.5 * T, "done": false})
		if sites[i].goal == "keycard":  # flamethrowers on the site's long axis, each guarding the switch in front of it
			for k in Roster.KEYCARD.count:
				var a := Vector2.from_angle(PI / 2 + TAU * k / Roster.KEYCARD.count)
				var ft: Vector2 = sites[i].center + a * radius * 0.6 * T
				var sw: Vector2 = sites[i].center + a * radius * 0.3 * T
				var card: Vector2 = sites[i].center + a.rotated(PI / 4) * radius * 0.7 * T  # off the guns' axis
				for at in [ft, sw, card]:
					_pollute(cell_at(at), i)
				spawns.append({"site": i, "type": type, "pos": ft, "elite": false, "kind": "flamethrower"})
				keycards.append({"site": i, "card": card, "switch": sw})
		var slot := 0
		var mslot := 0
		for kind in Roster.POLLUTION[type].get("extras", {}):
			var kpack: int = Roster.MOVES.get(kind, {}).get("pack", 1)
			for j in Roster.POLLUTION[type].extras[kind]:
				var off: Vector2
				if Roster.MOVES.get(kind, {}).has("mark"):  # guns sit apart, on marked ground that's all polluted
					off = Vector2.from_angle(PI * mslot) * radius * 0.6 * T
					mslot += 1
					for mc in mark_cells(sites[i].center + off, kind, -1):
						_pollute(mc, i)
				elif kind in Roster.STILL:  # in a ring near the centre, which is always polluted, so machines don't sink at once
					off = Vector2.from_angle(TAU * slot / 6.0) * T * 1.5
					slot += 1
				elif j % kpack == 0:
					off = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * radius * 0.7 * T
					lead = off
				else:  # packs (Rad Ticks) start bunched around their leader
					off = lead + Vector2.from_angle(TAU * j / kpack) * 8.0
				spawns.append({"site": i, "type": type, "pos": sites[i].center + off,
					"elite": roll.randf() < Roster.ELITE_CHANCE, "kind": kind})
	_ensure_reachable(gc)
	_build_layer()
	astar.region = Rect2i(0, 0, W, H)
	astar.cell_size = Vector2(T, T)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for i in cells.size():
		astar.set_point_solid(Vector2i(i % W, i / W), cells[i] in BLOCKING)


## Which sites (by index into `bag`, their types) run their area's special mission instead of the default goal:
## each one with SPECIAL_CHANCE, and at least one per map. Showcase: the first site of each type with a special.
static func _pick_specials(bag: Array, roll: RandomNumberGenerator, showcase: bool) -> Array:
	var out := []
	var able := []  # sites whose type has a special mission
	var seen := {}
	for i in bag.size():
		var has: bool = Roster.GOALS[bag[i]].special != ""
		if has:
			able.append(i)
		out.append(has and (not seen.has(bag[i]) if showcase else roll.randf() < Roster.SPECIAL_CHANCE))
		seen[bag[i]] = true
	if not out.has(true) and not able.is_empty():
		out[able[roll.randi_range(0, able.size() - 1)]] = true
	return out


## Impassable region tile at (x, y), or -1. Thicker near the map edge so the map stops being a rectangle,
## never near the grove so the start stays open.
func _wall(x: int, y: int, gc: Vector2i, walls: FastNoiseLite, kinds: FastNoiseLite) -> int:
	if Vector2i(x, y).distance_to(gc) <= Roster.WALL_CLEAR_RADIUS:
		return -1
	var edge := mini(mini(x, y), mini(W - 1 - x, H - 1 - y))
	var bias := clampf(1.0 - edge / Roster.WALL_EDGE_BAND, 0.0, 1.0) * Roster.WALL_EDGE_BIAS
	if walls.get_noise_2d(x, y) + bias < Roster.WALL_THRESHOLD:
		return -1
	var k := kinds.get_noise_2d(x, y)
	return CLIFF if k < -0.12 else JUNK if k > 0.12 else TREE


func _build_layer() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://art/generated/tiles.png")
	src.texture_region_size = Vector2i(T, T)
	for i in JUNK + 1:
		src.create_tile(Vector2i(i, 0))
	src.create_tile(FLOWER_DECO)
	for row in range(1, BLENDS.size() + GROUND.size() + 1):
		for mask in range(1, 16):
			src.create_tile(Vector2i(mask, row))
	ts.add_source(src, 0)
	# Draw order: bare soil, ground blends, region blends, objects.
	var soil := TileMapLayer.new()
	soil.tile_set = ts
	add_child(soil)
	for i in cells.size():
		soil.set_cell(Vector2i(i % W, i / W), 0, Vector2i(DORMANT if (i % W * 7 + i / W * 13) % 5 else DORMANT2, 0))
	for row in GROUND.size():
		var g := TileMapLayer.new()
		g.tile_set = ts
		g.position = Vector2(-T, -T) / 2
		add_child(g)
		_ground.append(g)
	for y in H + 1:
		for x in W + 1:
			_paint_ground(x, y)
	# Dual grid: one layer per region type, offset half a cell, each tile picked by which of its four
	# corner cells (cell centres) are that type. Regions never change after generation, so this is built once.
	for row in BLENDS.size():
		var blend := TileMapLayer.new()
		blend.tile_set = ts
		blend.position = Vector2(-T, -T) / 2
		add_child(blend)
		for y in H + 1:
			for x in W + 1:
				var mask := 0
				for b in 4:
					if _blended(x - 1 + b % 2, y - 1 + b / 2) == row:
						mask |= 1 << b
				if mask:
					blend.set_cell(Vector2i(x, y), 0, Vector2i(mask, row + 1))
	layer.tile_set = ts
	add_child(layer)
	for i in cells.size():
		_paint_object(i)


## Repaint cell i after it changed: its object tile and the four ground blend tiles that touch it.
func _paint(i: int) -> void:
	_paint_object(i)
	for d in 4:
		_paint_ground(i % W + d % 2, i / W + d / 2)


func _paint_object(i: int) -> void:
	var t := cells[i]
	var at := Vector2i(i % W, i / W)
	if t == FLOWERS:
		layer.set_cell(at, 0, FLOWER_DECO)
	elif t == ROCK or t == HEDGE or (t == TREE and _blended(at.x, at.y) < 0):
		layer.set_cell(at, 0, Vector2i(t, 0))
	else:
		layer.erase_cell(at)


## Dual-grid tile (x, y) of every ground layer: its corners are cells (x-1..x, y-1..y).
func _paint_ground(x: int, y: int) -> void:
	var masks := []
	masks.resize(GROUND.size())
	masks.fill(0)
	for b in 4:
		var cx := x - 1 + b % 2
		var cy := y - 1 + b / 2
		if cx < 0 or cy < 0 or cx >= W or cy >= H:
			continue
		var t := cells[cy * W + cx]
		var row := GROUND.find(GRASS if t == FLOWERS else t)
		if row >= 0:
			masks[row] |= 1 << b
	for row in GROUND.size():
		if masks[row]:
			_ground[row].set_cell(Vector2i(x, y), 0, Vector2i(masks[row], BLENDS.size() + row + 1))
		else:
			_ground[row].erase_cell(Vector2i(x, y))


## Which BLENDS row cell (x, y) is drawn by, or -1. Off-map counts as forest (the border is trees);
## a tree with no tree beside it stays a single tree sprite.
func _blended(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return BLENDS.find(TREE)
	var t := cells[y * W + x]
	if t != TREE:
		return BLENDS.find(t)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = Vector2i(x, y) + d
		if n.x < 0 or n.y < 0 or n.x >= W or n.y >= H or cells[n.y * W + n.x] == TREE:
			return BLENDS.find(TREE)
	return -1


func cell_at(p: Vector2) -> int:
	var c := Vector2i(floori(p.x / T), floori(p.y / T))
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H:
		return -1
	return c.y * W + c.x


func is_walkable(p: Vector2) -> bool:
	var i := cell_at(p)
	return i >= 0 and not (cells[i] in BLOCKING)


func is_polluted(i: int) -> bool:
	return cells[i] >= TOXIC and cells[i] <= BARREN


## Generation: cell `c` joins site `i`, polluted (marked ground and keycard spots are always on the site).
func _pollute(c: int, i: int) -> void:
	if c < 0 or site_of[c] == i:
		return
	cells[c] = Roster.POLLUTION[sites[i].type].tile
	toxicity[c] = 1.0
	site_of[c] = i
	sites[i].cells += 1
	sites[i].remaining += 1


## Silence the Guns: the square of cells round a machine's base (Roster.MOVES[kind].mark tiles out), restricted to
## site `site` (-1: all). Every peer computes it from the machine's home, so nothing travels over the network.
func mark_cells(pos: Vector2, kind: String, site: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var r: int = Roster.MOVES.get(kind, {}).get("mark", -1)
	var c := Vector2i(pos / T)
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			if x >= 0 and y >= 0 and x < W and y < H and (site < 0 or site_of[y * W + x] == site):
				out.append(y * W + x)
	return out


func pollution_type(i: int) -> String:
	return sites[site_of[i]].type if site_of[i] >= 0 else ""


## Host only. Subtracts cleansing from polluted cells inside `shape` (Callable(Vector2)->bool,
## bounded by `bounds`). `power` is Callable(type: String)->float. Returns {cleared, hits}.
func cleanse(bounds: Rect2, shape: Callable, power: Callable) -> Dictionary:
	var cleared := PackedInt32Array()
	var hits := 0
	for y in range(maxi(0, floori(bounds.position.y / T)), mini(H, ceili(bounds.end.y / T))):
		for x in range(maxi(0, floori(bounds.position.x / T)), mini(W, ceili(bounds.end.x / T))):
			var i := y * W + x
			if not is_polluted(i) or toxicity[i] <= 0.0:
				continue
			if not shape.call((Vector2(x, y) + Vector2(0.5, 0.5)) * T):
				continue
			var p: float = power.call(pollution_type(i))
			toxicity[i] -= p
			hits += 1
			if toxicity[i] <= 0.0:
				cleared.append(i)
	return {"cleared": cleared, "hits": hits}


## All peers: flip cleared cells to new growth.
func apply_cleared(idx: PackedInt32Array) -> void:
	for i in idx:
		if not is_polluted(i):
			continue
		toxicity[i] = 0.0
		cells[i] = FLOWERS if (i * 2654435761) % 7 == 0 else GRASS
		_paint(i)
		if site_of[i] >= 0:
			sites[site_of[i]].remaining -= 1


## All peers: a creature re-polluted a cleansed tile of its site (the Sludgeling's trail).
## A Hedge Crawler's thorn wall grows (blocks movement) or withers back to grass.
func apply_hedge(i: int, on: bool) -> void:
	if not on and cells[i] != HEDGE:
		return
	cells[i] = HEDGE if on else GRASS
	_paint(i)
	astar.set_point_solid(Vector2i(i % W, i / W), on)


func apply_repolluted(i: int) -> void:
	if is_polluted(i) or site_of[i] < 0:
		return
	toxicity[i] = 1.0
	cells[i] = Roster.POLLUTION[sites[site_of[i]].type].tile
	_paint(i)
	sites[site_of[i]].remaining += 1


func remaining_cells(site: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in cells.size():
		if site_of[i] == site and is_polluted(i):
			out.append(i)
	return out


func nearest_polluted(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for i in cells.size():
		if is_polluted(i):
			var p := (Vector2(i % W, i / W) + Vector2(0.5, 0.5)) * T
			if from.distance_squared_to(p) < from.distance_squared_to(best):
				best = p
	return best


## Centre of the nearest cleansed, walkable cell of `site` within `reach`, or Vector2.INF (a Drum Slinger's next mess).
func nearest_clean_of_site(from: Vector2, site: int, reach: float) -> Vector2:
	var best := Vector2.INF
	for y in range(maxi(0, floori((from.y - reach) / T)), mini(H, ceili((from.y + reach) / T))):
		for x in range(maxi(0, floori((from.x - reach) / T)), mini(W, ceili((from.x + reach) / T))):
			var i := y * W + x
			if site_of[i] != site or is_polluted(i) or cells[i] in BLOCKING:
				continue
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * T
			if from.distance_squared_to(p) < from.distance_squared_to(best):
				best = p
	return best


## Centre of the nearest polluted cell within `reach` of `from`, not counting the cell `from` is in
## (attacks already hit that one). Vector2.INF if none. Works on every peer: cells are replicated.
func nearest_polluted_within(from: Vector2, reach: float) -> Vector2:
	var best := Vector2.INF
	var here := cell_at(from)
	for y in range(maxi(0, floori((from.y - reach) / T)), mini(H, ceili((from.y + reach) / T))):
		for x in range(maxi(0, floori((from.x - reach) / T)), mini(W, ceili((from.x + reach) / T))):
			var i := y * W + x
			if i == here or not is_polluted(i):
				continue
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * T
			if from.distance_to(p) <= reach and from.distance_squared_to(p) < from.distance_squared_to(best):
				best = p
	return best



const AIM_BINS := 64  # aim directions tried by best_ground_dir (5.6 degrees apart)


## Aim direction for a line, projectile or cone ability `ab` cast from `from` that covers the most polluted
## cells (cell counts, not toxicity, so every peer agrees). Each cell in reach marks the arc of aim angles that
## would hit it; arcs are summed into AIM_BINS directions and the fullest wins, `facing` on a tie.
## Vector2.ZERO when no direction hits anything.
func best_ground_dir(from: Vector2, ab: Dictionary, facing: Vector2) -> Vector2:
	var cone: bool = ab.shape == "cone"
	var reach: float = ab.radius if cone else ab.get("length", ab.get("range", 60.0))
	var half: float = ab.get("width", ab.get("radius", 6.0) * 2.0) / 2.0  # line half-width, as session._resolve
	var tol_cone := deg_to_rad(ab.get("angle", 0.0) / 2.0)
	var step := TAU / AIM_BINS
	var bins := PackedInt32Array()
	bins.resize(AIM_BINS)
	var lim := reach + (0.0 if cone else half)
	for y in range(maxi(0, floori((from.y - lim) / T)), mini(H, ceili((from.y + lim) / T))):
		for x in range(maxi(0, floori((from.x - lim) / T)), mini(W, ceili((from.x + lim) / T))):
			if not is_polluted(y * W + x):
				continue
			var d := (Vector2(x, y) + Vector2(0.5, 0.5)) * T - from
			var dist := d.length()
			if dist < T * 0.5 or dist > lim:  # own cell gives no direction
				continue
			var tol := tol_cone if cone else asin(minf(1.0, half / dist))
			var c := roundi(d.angle() / step)
			var k := floori(tol / step)
			for b in range(c - k, c + k + 1):
				bins[posmod(b, AIM_BINS)] += 1
	var best := posmod(roundi(facing.angle() / step), AIM_BINS)
	for b in AIM_BINS:
		if bins[b] > bins[best]:
			best = b
	return Vector2.from_angle(best * step) if bins[best] > 0 else Vector2.ZERO

## Next waypoint (world position) on a walkable path from `from` toward `to`.
func path_next(from: Vector2, to: Vector2) -> Vector2:
	var a := Vector2i(clampi(floori(from.x / T), 0, W - 1), clampi(floori(from.y / T), 0, H - 1))
	var b := Vector2i(clampi(floori(to.x / T), 0, W - 1), clampi(floori(to.y / T), 0, H - 1))
	var path := astar.get_id_path(a, b, true)
	if path.size() < 2:
		return to
	return (Vector2(path[1]) + Vector2(0.5, 0.5)) * T


## Carve a trail from the grove to every site, then drop pollution nobody can walk to,
## so every run is winnable. Trails follow the cheapest path, so they wind around walls and only cut through
## where there is no way round.
func _ensure_reachable(gc: Vector2i) -> void:
	var carve := AStarGrid2D.new()
	carve.region = Rect2i(0, 0, W, H)
	carve.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER  # players move axis by axis
	carve.update()
	for i in cells.size():
		var c := Vector2i(i % W, i / W)
		if c.x == 0 or c.y == 0 or c.x == W - 1 or c.y == H - 1:
			carve.set_point_solid(c)
		elif cells[i] in BLOCKING:
			carve.set_point_weight_scale(c, 30.0)
	for site in sites:
		for c in carve.get_id_path(gc, Vector2i(site.center / T)):
			for d in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN]:
				var i: int = (c.y + d.y) * W + c.x + d.x
				if cells[i] in BLOCKING and c.x + d.x < W - 1 and c.y + d.y < H - 1:
					cells[i] = DORMANT
					carve.set_point_weight_scale(c + d, 1.0)  # later trails reuse this one
	var seen := PackedByteArray()
	seen.resize(cells.size())
	var queue: Array[int] = [gc.y * W + gc.x]
	seen[queue[0]] = 1
	while not queue.is_empty():
		var i: int = queue.pop_back()
		for n in [i - 1, i + 1, i - W, i + W]:
			if n >= 0 and n < cells.size() and not seen[n] and not (cells[n] in BLOCKING):
				seen[n] = 1
				queue.append(n)
	for i in cells.size():
		if is_polluted(i) and not seen[i]:
			sites[site_of[i]].cells -= 1
			sites[site_of[i]].remaining -= 1
			cells[i] = DORMANT
			toxicity[i] = 0.0
			site_of[i] = -1
