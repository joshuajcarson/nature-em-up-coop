extends Node2D
## One run: cleanse polluted sites, chain combos, open the Rebirth Grove, win.
## Host-authoritative: the host resolves abilities, enemies, damage and score, then broadcasts.
## Every peer generates the same world from the seed, so only deltas cross the network.

signal exited

const Player := preload("res://scripts/session/player.gd")
const Enemy := preload("res://scripts/session/enemy.gd")
const Fx := preload("res://scripts/session/fx.gd")
const World := preload("res://scripts/session/world.gd")
const Hud := preload("res://scripts/session/hud.gd")

const COOLDOWN_SLACK := 0.1   # network jitter allowed on a client's cooldown
const POS_SLACK := 48.0       # how far a client's cast position may be from the host's copy

var run_seed := 0
var showcase := false  # --showcase on the host: two sites per area, one default goal and one special each
var party := {}    # peer -> loadout {class, basic, skill, special}
var world: World
var players := {}  # peer -> Player
var enemies := {}  # id -> Enemy
var score := 0
var charges := {}  # peer -> special charge, 0..Roster.CHARGE_MAX
var combos := {}   # peer -> int
var hps := {}      # peer -> float
var sites_done := 0
var sites_needed := 0  # to open the grove
var elapsed := 0.0
var ended := false
var hud: Hud
var camera := Camera2D.new()
var cleared_count := 0
var deaths := 0
var joints := 0
var specials := 0

# host-only state
var _combo_t := {}
var _ready_at := {}   # "peer:ability" -> elapsed time when usable again
var _respawn_t := {}
var _zones := []
var _snap_t := 0.0
var _grove_t := 0.0
var _site_check_t := 0.0
var _cleared_types := {}
var _bot_deadline := 0.0
var _pending := {}   # peer -> {at, dir}: special waiting for a charged partner
var _shells := []    # {pos, dir, left, kind, site, id}: area attacks warning on the ground (_telegraph, _land)
var _hedges := []    # {i, left}: Hedge Crawler thorn cells still standing
var _marked := {}    # peer -> seconds left on a Spotter Drone mark
var _portals: Array[Sprite2D] = []  # one per cleansed site once the grove is open
var _next_enemy := 0  # id for creatures spawned mid-run (King of the Hill waves)
var _wave_t := {}     # site -> seconds to its next King of the Hill wave
var _cards := []      # Keycard Run, parallel to world.keycards: {carrier: peer or 0, done, card: Sprite2D, switch: Sprite2D}


func setup(seed_value: int, loadouts: Dictionary, showcase_map := false) -> void:
	run_seed = seed_value
	showcase = showcase_map
	party = loadouts


func _ready() -> void:
	y_sort_enabled = true
	world = World.new()
	world.z_index = -10
	add_child(world)
	world.generate(run_seed, showcase)
	sites_needed = ceili(world.sites.size() * Roster.GROVE_SITE_FRACTION)

	var ids := party.keys()
	ids.sort()
	for n in ids.size():
		var id: int = ids[n]
		var p := Player.new()
		p.name = "P%d" % id
		p.peer_id = id
		p.choice = party[id]
		p.session = self
		p.is_local = id == multiplayer.get_unique_id()
		p.bot = Game.args.has("bot_seconds")
		p.position = world.grove_center + Vector2((n - (ids.size() - 1) / 2.0) * 18, 20)
		add_child(p)
		players[id] = p
		hps[id] = float(Roster.CLASSES[p.class_id].hp)
		combos[id] = 0
		charges[id] = 0.0
		if p.is_local:
			camera.limit_right = World.W * World.T
			camera.limit_bottom = World.H * World.T
			camera.limit_left = 0
			camera.limit_top = 0
			camera.position_smoothing_enabled = true
			camera.position_smoothing_speed = 8.0
			p.add_child(camera)
	for n in world.spawns.size():
		var e := Enemy.new()
		e.setup(n, world.spawns[n])
		e.name = "E%d" % n
		add_child(e)
		enemies[n] = e
	_next_enemy = world.spawns.size()
	for k in world.keycards:
		var sw := _ground_sprite("res://art/generated/switch.png", k.switch)
		sw.z_index = 0
		_cards.append({"carrier": 0, "done": false, "card": _ground_sprite("res://art/generated/keycard.png", k.card), "switch": sw})

	hud = Hud.new()
	hud.session = self
	add_child(hud)
	Game.peer_left.connect(_on_peer_left)
	if Game.args.has("bot_seconds"):
		_bot_deadline = float(Game.args.bot_seconds)


func local_player():
	return players.get(multiplayer.get_unique_id())


func grove_open() -> bool:
	return sites_done >= sites_needed


func charge_of(id: int) -> float:
	return charges.get(id, 0.0)


func partner_charged(id: int) -> bool:
	return players.values().any(func(q): return q.peer_id != id and not q.dead and charge_of(q.peer_id) >= Roster.CHARGE_MAX)


## Auto-aim for ability `ab`, in priority order: the nearest live creature within reach (every creature can hurt you),
## then the direction that cleanses the most polluted ground, then the nearest pollution just out of reach,
## else keep the given facing.
func aim(from: Vector2, facing: Vector2, ab: Dictionary) -> Vector2:
	var reach := Roster.reach(ab) + Roster.AUTO_AIM_SLACK
	var best = null
	for e in enemies.values():
		var d: float = e.position.distance_to(from)
		if e.hp > 0.0 and d <= reach and d > 1.0 and (best == null or d < best.position.distance_to(from)):
			best = e
	if best:
		return (best.position - from).normalized()
	var most := world.best_ground_dir(from, ab, facing)
	if most != Vector2.ZERO:
		return most
	var ground := world.nearest_polluted_within(from, reach)
	return (ground - from).normalized() if ground != Vector2.INF else facing


func combo_mult(id: int) -> float:
	return 1.0 + mini(combos.get(id, 0), Roster.COMBO_CAP) * Roster.COMBO_STEP


func _physics_process(delta: float) -> void:
	if ended:
		return
	elapsed += delta
	_portal_tick()
	_carry_tick()
	queue_redraw()
	if multiplayer.is_server():
		_host_tick(delta)
	if _bot_deadline > 0.0 and elapsed >= _bot_deadline:
		_bot_report(false)


# ---------------------------------------------------------------- client -> host requests

func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()


func _to_host(method: StringName, args: Array) -> void:
	if multiplayer.is_server():
		callv(method, args)
	else:
		rpc_id.callv([1, method] + args)


func send_pos(pos: Vector2, facing: Vector2, moving: bool) -> void:
	_pos.rpc(pos, facing, moving)


@rpc("any_peer", "unreliable_ordered")
func _pos(pos: Vector2, facing: Vector2, moving: bool) -> void:
	var p = players.get(multiplayer.get_remote_sender_id())
	if p:
		p.remote_update(pos, facing, moving)


func request_ability(ability: String, pos: Vector2, dir: Vector2) -> void:
	_to_host("_req_ability", [ability, pos, dir])


func request_special(dir: Vector2) -> void:
	_to_host("_req_special", [dir])


@rpc("any_peer", "reliable")
func _req_ability(ability: String, pos: Vector2, dir: Vector2) -> void:
	var id := _sender()
	var p = players.get(id)
	if not multiplayer.is_server() or p == null or p.dead or ended:
		return
	# trust boundary: only abilities in this player's loadout, at most once per cooldown
	if ability != p.choice.basic and ability != p.choice.skill:
		return
	var key := "%d:%s" % [id, ability]
	if _ready_at.get(key, 0.0) > elapsed + COOLDOWN_SLACK:
		return
	var ab: Dictionary = Roster.ABILITIES[ability]
	_ready_at[key] = elapsed + ab.cooldown
	_cast(p, ab, pos if pos.distance_to(p.position) <= POS_SLACK else p.position, dir)


@rpc("any_peer", "reliable")
func _req_special(dir: Vector2) -> void:
	var id := _sender()
	var p = players.get(id)
	# trust boundary: needs a full charge; position always comes from the host's copy of the player
	if not multiplayer.is_server() or p == null or p.dead or ended or _pending.has(id) or charge_of(id) < Roster.CHARGE_MAX:
		return
	for other in _pending:
		if players.has(other) and not players[other].dead:
			_pending.erase(other)
			_fire_joint(players[other], p)
			return
	if partner_charged(id):
		_pending[id] = {"at": elapsed + Roster.SPECIAL_SYNC_WINDOW, "dir": dir}
		_special_wait.rpc(id)
	else:
		_fire_special(p, dir)


func _fire_special(p, dir: Vector2) -> void:
	charges[p.peer_id] = 0.0
	var ab: Dictionary = Roster.ABILITIES[p.choice.special]
	_special_done.rpc(ab.name, false)
	_cast(p, ab, p.position, dir)


## Host: show an ability and apply it (now, or over time for zones).
func _cast(p, ab: Dictionary, pos: Vector2, dir: Vector2) -> void:
	dir = dir.normalized() if dir.length() > 0.01 else Vector2.DOWN
	_fx.rpc(ab, pos, dir, p.peer_id)
	if ab.shape == "zone":
		_zones.append({"owner": p.peer_id, "ab": ab, "pos": pos, "left": ab.duration, "tick": 0.0})
	else:
		_resolve([p.class_id], ab, pos, dir, [p.peer_id])


## Both partners pressed Special inside the sync window: the pair's joint attack erupts around each of them.
func _fire_joint(a, b) -> void:
	charges[a.peer_id] = 0.0
	charges[b.peer_id] = 0.0
	var j: Dictionary = Roster.joint_for(a.class_id, b.class_id).duplicate()
	var fx := j.duplicate()
	fx.shape = "joint"
	j.shape = "circle"
	score += Roster.SCORE.joint
	_special_done.rpc(j.name, true)
	for q in [a, b]:
		_fx.rpc(fx, q.position, Vector2.DOWN, q.peer_id)
		_resolve([a.class_id, b.class_id], j, q.position, Vector2.DOWN, [a.peer_id, b.peer_id])


# ---------------------------------------------------------------- host simulation

func _resolve(classes: Array, ab: Dictionary, pos: Vector2, dir: Vector2, scorers: Array) -> void:
	var shape: Callable
	var bounds: Rect2
	match ab.shape:
		"line", "projectile":
			var length: float = ab.get("length", ab.get("range", 60.0))
			var half: float = ab.get("width", ab.get("radius", 6.0) * 2.0) / 2.0
			var end := pos + dir * length
			bounds = Rect2(pos, Vector2.ZERO).expand(end).grow(half)
			shape = func(q: Vector2): return Geometry2D.get_closest_point_to_segment(q, pos, end).distance_to(q) <= half
		"cone":
			var r: float = ab.radius
			var half_angle := deg_to_rad(ab.angle / 2.0)
			bounds = Rect2(pos - Vector2(r, r), Vector2(r, r) * 2)
			shape = func(q: Vector2):
				var d := q - pos
				return d.length() <= r and (d.length() < 6.0 or absf(dir.angle_to(d)) <= half_angle)
		_:
			var r: float = ab.radius
			bounds = Rect2(pos - Vector2(r, r), Vector2(r, r) * 2)
			shape = func(q: Vector2): return q.distance_to(pos) <= r
	var best_mult := func(type: String) -> float:
		var m := 0.0
		for c in classes:
			m = maxf(m, Roster.multiplier(c, type))
		return m
	var cm := combo_mult(scorers[0])

	var res := world.cleanse(bounds, shape, func(type: String): return ab.cleanse * best_mult.call(type))
	if not res.cleared.is_empty():
		for i in res.cleared:
			score += int(Roster.SCORE.cell * best_mult.call(world.pollution_type(i)) * cm)
		_cleared.rpc(res.cleared)
	var enemy_hits := 0
	for e in enemies.values():
		if e.hp > 0.0 and shape.call(e.position) and not Roster.MOVES.get(e.kind, {}).get("immune", false):
			e.hp -= ab.damage * best_mult.call(e.type)
			enemy_hits += 1
			if e.hp <= 0.0:
				score += int(Roster.SCORE["elite_kill" if e.elite else "kill"] * cm)
				_enemy_dead.rpc(e.id)
				if Roster.MOVES.get(e.kind, {}).has("burst") and not _shells.any(func(sh): return sh.id == e.id):
					_telegraph(e, Roster.MOVES[e.kind], null, Roster.MOVES[e.kind].burst)  # a Spore Bloater pops even when killed
				if Roster.MOVES.get(e.kind, {}).has("splits"):
					_split(e)
	var gained := enemy_hits + (1 if res.hits > 0 else 0)
	if gained > 0:
		for id in scorers:
			combos[id] = combos.get(id, 0) + gained
			_combo_t[id] = Roster.COMBO_WINDOW
			charges[id] = minf(Roster.CHARGE_MAX, charge_of(id) + gained * Roster.CHARGE_PER_HIT)


func _host_tick(delta: float) -> void:
	for id in _combo_t:
		_combo_t[id] -= delta
		if _combo_t[id] <= 0.0:
			combos[id] = 0
	for id in _respawn_t.keys():
		_respawn_t[id] -= delta
		if _respawn_t[id] <= 0.0:
			_respawn_t.erase(id)
			if players.has(id):
				hps[id] = float(Roster.CLASSES[players[id].class_id].hp)
				_respawn.rpc(id)
	for z in _zones.duplicate():
		z.left -= delta
		z.tick -= delta
		if z.tick <= 0.0:
			z.tick = z.ab.tick
			if players.has(z.owner):
				_resolve([players[z.owner].class_id], z.ab, z.pos, Vector2.DOWN, [z.owner])
		if z.left <= 0.0:
			_zones.erase(z)
	for id in _pending.keys():
		if elapsed >= _pending[id].at:  # partner didn't press in time: fire the solo special
			var d: Vector2 = _pending[id].dir
			_pending.erase(id)
			if players.has(id) and not players[id].dead:
				_fire_special(players[id], d)
	_enemy_ai(delta)
	for i in world.sites.size():
		if world.sites[i].goal == "hold" and not world.sites[i].done:
			_hold_tick(i, delta)
		elif world.sites[i].goal == "shelter" and not world.sites[i].done:
			_shelter_tick(i, delta)
	_keycard_tick()

	_site_check_t -= delta
	if _site_check_t <= 0.0:
		_site_check_t = 0.25
		for i in world.sites.size():
			var s: Dictionary = world.sites[i]
			if s.done:
				continue
			if s.goal == "hold":
				_hold_sync.rpc(i, s.hold)
			if s.goal == "shelter":
				_shelter_sync.rpc(i, s.lit, s.left, PackedByteArray(s.beacons.map(func(b): return int(b.done))))
			if not _goal_met(i, s):
				continue
			score += Roster.SCORE["special_site" if s.special else "site"]
			_cleared_types[s.type] = true
			for e in enemies.values().filter(func(e): return e.site == i):  # life returns: the site's leftovers go
				_enemy_dead.rpc(e.id)
			_site_done.rpc(i, world.remaining_cells(i))

	if grove_open():
		var alive := players.values().filter(func(p): return not p.dead)
		if not alive.is_empty() and alive.all(func(p): return p.position.distance_to(world.grove_center) <= Roster.GROVE_GATHER_RADIUS):
			_grove_t += delta
			if _grove_t >= Roster.GROVE_GATHER_TIME:
				_end.rpc({"score": score, "time": elapsed, "sites": sites_done, "of": world.sites.size(),
					"types": _cleared_types.keys(), "event": world.sites.any(func(s): return s.special and s.done)})
				return
		else:
			_grove_t = 0.0

	_snap_t -= delta
	if _snap_t <= 0.0:
		_snap_t = 0.1
		var ids := PackedInt32Array()
		var pos := PackedVector2Array()
		var hp := PackedFloat32Array()
		for e in enemies.values():
			ids.append(e.id)
			pos.append(e.position)
			hp.append(e.hp)
		_snap.rpc(ids, pos, hp, score, charges, combos, hps, elapsed)


## Host: has site `i` met its goal (Roster.GOALS)?
func _goal_met(i: int, s: Dictionary) -> bool:
	var mine := enemies.values().filter(func(e): return e.site == i)
	match s.goal:
		"silence":  # every gun sunk and the tractor wrecked; husks and drones can stay
			return not mine.any(_is_gun)
		"keycard":
			return not mine.any(func(e): return e.kind == "flamethrower")
		"hold":
			return s.hold >= Roster.HOLD.time
		"colossus":  # the boss is down; the rest of the spill can wait
			return not mine.any(func(e): return e.kind == "spill_colossus")
		"nests":  # the nests are broken; the moths still flying go with the site
			return not mine.any(func(e): return e.kind == "moth_nest")
		"shelter":
			return s.beacons.all(func(b): return b.done)
		"great_bloater":  # it and every bloater it split into are gone
			return not mine.any(func(e): return e.kind in ["great_bloater", "spore_bloater"])
		"cap_leaks":  # the sources are gone and the ground is clean; stray Sludgelings don't matter
			return s.remaining <= s.cells * Roster.SITE_DONE_FRACTION 				and not mine.any(func(e): return Roster.MOVES.get(e.kind, {}).get("repollute", false))
	return s.remaining <= s.cells * Roster.SITE_DONE_FRACTION and mine.is_empty()


## Host: the Great Spore Bloater dies into Spore Bloaters ringed around it, each already fused to burst, one after another.
func _split(e) -> void:
	var m: Dictionary = Roster.MOVES[e.kind]
	for n in m.splits:
		var id := _next_enemy
		var pos: Vector2 = e.position + Vector2.from_angle(TAU * n / m.splits) * 14.0
		_spawn_enemy.rpc(id, {"site": e.site, "type": e.type, "pos": pos, "elite": false, "kind": "spore_bloater"})
		var b: Dictionary = Roster.MOVES.spore_bloater
		_telegraph(enemies[id], b, null, b.burst + m.split_fuse * (n + 1))


## Host: King of the Hill. Anyone standing in the beacon fills its timer, an empty beacon drains it,
## and while it's held the area's creatures pour in from the site's edge.
func _hold_tick(i: int, delta: float) -> void:
	var s: Dictionary = world.sites[i]
	var held := players.values().any(func(p): return not p.dead and p.position.distance_to(s.center) <= Roster.HOLD.radius)
	s.hold = clampf(s.hold + (delta if held else -delta * Roster.HOLD.drain), 0.0, Roster.HOLD.time)
	if not held:
		return
	_wave_t[i] = _wave_t.get(i, 0.0) - delta
	if _wave_t[i] > 0.0 or enemies.values().filter(func(e): return e.site == i).size() >= Roster.HOLD.max_alive:
		return
	_wave_t[i] = Roster.HOLD.wave
	for n in Roster.HOLD.wave_size:
		var pos: Vector2 = s.center + Vector2.from_angle(randf() * TAU) * Roster.HOLD.radius * 2.5
		_spawn_enemy.rpc(_next_enemy, {"site": i, "type": s.type, "pos": pos, "elite": randf() < Roster.ELITE_CHANCE})
		_next_enemy += 1


## Host: Shelter Run. Once someone is in the site, one beacon at a time lights and drops fallout on its patch;
## cleanse the patch before its timer runs out. Cleansed or dark, the next unfinished beacon lights (so a missed one comes back).
func _shelter_tick(i: int, delta: float) -> void:
	var s: Dictionary = world.sites[i]
	if s.lit >= 0:
		var b: Dictionary = s.beacons[s.lit]
		var patch := _patch(i, b.pos)
		if patch.filter(world.is_polluted).size() <= patch.size() * Roster.SHELTER.left:
			b.done = true
		else:
			s.left -= delta
			if s.left > 0.0:
				return
	elif not players.values().any(func(p): return not p.dead and world.site_of[maxi(world.cell_at(p.position), 0)] == i):
		return  # nobody here yet: the sequence waits
	var n: int = s.beacons.size()
	var start: int = s.lit + 1
	s.lit = -1
	for k in n:
		if not s.beacons[(start + k) % n].done:
			s.lit = (start + k) % n
			break
	if s.lit < 0:
		return
	s.left = Roster.SHELTER.time
	for c in _patch(i, s.beacons[s.lit].pos):  # fallout: the beacon's patch goes back under
		if not world.is_polluted(c) and world.cells[c] != World.HEDGE:
			_repolluted.rpc(c)


## Cells of site `i` within the Shelter Run beacon radius of `pos`.
func _patch(i: int, pos: Vector2) -> Array:
	var out := []
	var r := ceili(Roster.SHELTER.radius / World.T)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var p := pos + Vector2(dx, dy) * World.T
			var c := world.cell_at(p)
			if c >= 0 and world.site_of[c] == i and pos.distance_to(p) <= Roster.SHELTER.radius:
				out.append(c)
	return out


## Host: a Moth Nest hatches a pack of its site's moths while someone is near, up to the site's cap.
func _hatch(e, m: Dictionary) -> void:
	if e.hit_cd > 0.0 or _nearest(e.position, m.range) == null:
		return
	e.hit_cd = m.cooldown
	var moth: String = Roster.POLLUTION[e.type].enemy
	if enemies.values().filter(func(o): return o.site == e.site and o.kind == moth).size() >= m.max_alive:
		return
	var pack: int = Roster.MOVES.get(moth, {}).get("pack", 1)
	for n in pack:
		var pos: Vector2 = e.position + Vector2.from_angle(TAU * n / pack) * 8.0
		_spawn_enemy.rpc(_next_enemy, {"site": e.site, "type": e.type, "pos": pos, "elite": randf() < Roster.ELITE_CHANCE})
		_next_enemy += 1
## Silence the Guns targets: the marked guns and the flame tractor.
func _is_gun(e) -> bool:
	return Roster.MOVES.get(e.kind, {}).has("mark") or e.kind == "flame_tractor"


## Host: Keycard Run. A living player walking over a loose keycard picks it up (one each); a carrier reaching a
## switch shuts down the flamethrower guarding it; a carrier who goes down or leaves drops it where they were.
func _keycard_tick() -> void:
	for k in _cards.size():
		var c: Dictionary = _cards[k]
		if c.done:
			continue
		var at: Vector2 = c.card.position
		if c.carrier == 0:
			for p in players.values():
				if not p.dead and p.position.distance_to(at) <= Roster.KEYCARD.radius \
						and not _cards.any(func(o): return o.carrier == p.peer_id):
					_card.rpc(k, p.peer_id, at)
					break
			continue
		var p = players.get(c.carrier)
		if p == null or p.dead:
			_card.rpc(k, 0, at - Vector2(0, -22))  # back on the ground under where it rode
		elif p.position.distance_to(world.keycards[k].switch) <= Roster.KEYCARD.radius:
			_card_used.rpc(k)
			var sw: Vector2 = world.keycards[k].switch
			var guards := enemies.values().filter(func(e): return e.kind == "flamethrower" and e.site == world.keycards[k].site)
			guards.sort_custom(func(a, b): return a.position.distance_to(sw) < b.position.distance_to(sw))
			if not guards.is_empty():
				_enemy_dead.rpc(guards[0].id)


## Every peer: a carried keycard rides above its carrier's head.
func _carry_tick() -> void:
	for c in _cards:
		if c.carrier != 0 and not c.done and players.has(c.carrier):
			c.card.position = players[c.carrier].position + Vector2(0, -22)


@rpc("authority", "call_local", "reliable")
func _card(k: int, peer: int, at: Vector2) -> void:
	var c: Dictionary = _cards[k]
	c.carrier = peer
	c.card.position = at
	c.card.z_index = 10 if peer else -5
	if peer:
		hud.toast("Keycard! Carry it to a switch" if peer == multiplayer.get_unique_id() else "Partner has a keycard")


@rpc("authority", "call_local", "reliable")
func _card_used(k: int) -> void:
	var c: Dictionary = _cards[k]
	c.done = true
	c.carrier = 0
	c.card.queue_free()
	c.switch.frame = 1
	c.switch.modulate = Color(0.6, 0.6, 0.6)
	hud.toast("Flamethrower shut down!")


func _ground_sprite(path: String, at: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(path)
	sp.hframes = 2
	sp.offset = Vector2(0, -8)
	sp.position = at
	sp.z_index = -5
	add_child(sp)
	return sp


## HUD: how far site `i`'s goal has got, shown after its name (hud.gd _progress has the rest).
func goal_progress(i: int) -> String:
	var s: Dictionary = world.sites[i]
	var mine := enemies.values().filter(func(e): return e.site == i)
	match s.goal:
		"silence":
			return "  ·  %d left" % mine.filter(_is_gun).size()
		"keycard":
			return "  ·  %d left" % mine.filter(func(e): return e.kind == "flamethrower").size()
	return ""


@rpc("authority", "call_local", "reliable")
func _spawn_enemy(id: int, spawn: Dictionary) -> void:
	var e := Enemy.new()
	e.setup(id, spawn)
	e.name = "E%d" % id
	add_child(e)
	enemies[id] = e
	_next_enemy = maxi(_next_enemy, id + 1)


@rpc("authority", "call_local", "unreliable_ordered")
func _hold_sync(i: int, v: float) -> void:
	world.sites[i].hold = v


@rpc("authority", "call_local", "unreliable_ordered")
func _shelter_sync(i: int, lit: int, left: float, done: PackedByteArray) -> void:
	var s: Dictionary = world.sites[i]
	s.lit = lit
	s.left = left
	for j in mini(done.size(), s.beacons.size()):
		s.beacons[j].done = done[j] == 1


func _enemy_ai(delta: float) -> void:
	for sh in _shells.duplicate():
		sh.left -= delta
		if sh.left <= 0.0:
			_shells.erase(sh)
			_land(sh)
	for id in _marked:
		_marked[id] -= delta
	for h in _hedges.duplicate():
		h.left -= delta
		if h.left <= 0.0:
			_hedges.erase(h)
			_hedge.rpc(h.i, false)
	for e in enemies.values():
		e.hit_cd -= delta
		e.move_cd -= delta
		var m: Dictionary = Roster.MOVES.get(e.kind, {})
		if e.still():
			_still(e, m)
			continue
		if e.kind == "spotter_drone":
			_drone(e, delta)
			continue
		if e.latched:
			_latch(e, m, delta)
			continue
		if e.swoop_t > 0.0:  # Blight Moth / Rad Tick mid-dash: a straight line, hitting whoever is in it
			e.swoop_t -= delta
			e.position += e.swoop_dir * m.dash * delta
			for p in players.values():
				if e.hit_cd <= 0.0 and not p.dead and p.position.distance_to(e.position) < _reach(e):
					e.hit_cd = Roster.ENEMY_HIT_COOLDOWN
					if m.has("latch_time"):  # a Rad Tick latches on instead
						e.latched = p.peer_id
						e.latch_t = m.latch_time
						e.swoop_t = 0.0
						break
					_damage_player(p.peer_id, _damage(e))
			continue
		if e.windup > 0.0:  # stands still while the attack animation warns
			e.windup -= delta
			if e.windup <= 0.0:
				_strike(e)
			continue
		var target = null
		var reach: float = Roster.ELITE.aggro if e.elite else Roster.ENEMY_AGGRO
		for p in players.values():
			var d: float = p.position.distance_to(e.position)
			if not p.dead and d < reach:
				reach = d
				target = p
		var dir := Vector2.ZERO
		if m.has("flee"):  # Drum Slinger: backs off from you and heads for clean ground of its site to soil it again
			var mess := world.nearest_clean_of_site(e.position, e.site, Roster.ENEMY_AGGRO)
			if mess != Vector2.INF:
				dir = (mess - e.position).normalized()
			if target and target.position.distance_to(e.position) < m.flee:
				dir = (dir + (e.position - target.position).normalized() * 2.0).normalized()
			elif dir == Vector2.ZERO and target:
				dir = (target.position - e.position).normalized()
		elif target:
			dir = (target.position - e.position).normalized()
		else:
			e.wander_t -= delta
			if e.wander_t <= 0.0:
				e.wander_t = randf_range(1.0, 2.0)
				e.wander = Vector2.from_angle(randf() * TAU) if randf() < 0.7 else Vector2.ZERO
			if e.position.distance_to(e.home) > Roster.ENEMY_LEASH:
				e.wander = (e.home - e.position).normalized()
			dir = e.wander * 0.5
		var step: Vector2 = dir * e.speed() * delta
		if e.flies() or world.is_walkable(e.position + Vector2(step.x, 0)):
			e.position.x += step.x
		if e.flies() or world.is_walkable(e.position + Vector2(0, step.y)):
			e.position.y += step.y
		if m.has("trail"):
			_trail(e, delta, m.trail)
		if m.has("hedge"):
			_grow_hedge(e, delta, m, dir)
		if not target:
			continue
		var dist: float = e.position.distance_to(target.position)
		if m.has("dash"):  # swoopers: stop, pulse, then dash in a line
			if e.move_cd <= 0.0 and dist < m.range:
				e.windup = m.windup
				e.swoop_dir = dir
				_enemy_attack.rpc(e.id, dir, m.windup)
		elif m.has("blast"):  # area attackers: stand and wind up while the ground warns, then it lands (_land)
			if e.move_cd <= 0.0 and dist < m.range:
				e.move_cd = m.cooldown + m.windup
				e.windup = m.windup
				_telegraph(e, m, target, m.windup)
		elif e.hit_cd <= 0.0 and dist < _reach(e):
			e.windup = Roster.ATTACK_WINDUP
			e.strike_at = target.peer_id
			e.hit_cd = Roster.ENEMY_HIT_COOLDOWN + Roster.ATTACK_WINDUP
			_enemy_attack.rpc(e.id, dir, Roster.ATTACK_WINDUP)


func _reach(e) -> float:
	return Roster.ELITE.reach if e.elite else Roster.MOVES.get(e.kind, {}).get("reach", Roster.ENEMY_REACH)


func _damage(e) -> float:
	return Roster.CONTACT_DAMAGE * (Roster.ELITE.damage if e.elite else 1.0)


## The wind-up ended: swoopers dash; area attackers already queued their blast; the rest hit if the target stayed close.
func _strike(e) -> void:
	var m: Dictionary = Roster.MOVES.get(e.kind, {})
	if m.has("dash"):
		e.swoop_t = m.time
		e.move_cd = m.cooldown
		return
	if m.has("blast"):
		return
	var p = players.get(e.strike_at)
	if p == null or p.dead or p.position.distance_to(e.position) > _reach(e) * Roster.DODGE_SLACK:
		return  # dodged
	_damage_player(p.peer_id, _damage(e))
	if e.kind in ["frostwraith", "dusthusk"]:
		_struck.rpc(p.peer_id, e.kind, (p.position - e.position).normalized())


## Sludgeling: re-pollutes the cleansed ground of its own site that it crawls over (trail_width: tiles to each side).
func _trail(e, delta: float, every: float) -> void:
	e.trail_t -= delta
	if e.trail_t > 0.0:
		return
	e.trail_t = every
	var w: int = Roster.MOVES[e.kind].get("trail_width", 0)
	for dy in range(-w, w + 1):
		for dx in range(-w, w + 1):
			var i := world.cell_at(e.position + Vector2(dx, dy) * World.T)
			if i >= 0 and world.site_of[i] == e.site and not world.sites[e.site].done and not world.is_polluted(i) \
					and world.cells[i] != World.HEDGE:
				_repolluted.rpc(i)


## Hedge Crawler: grows a short-lived thorn hedge behind it, on cleansed ground of its own site.
func _grow_hedge(e, delta: float, m: Dictionary, dir: Vector2) -> void:
	e.trail_t -= delta
	if e.trail_t > 0.0 or dir == Vector2.ZERO:
		return
	e.trail_t = m.hedge
	var i := world.cell_at(e.position - dir.normalized() * World.T)
	if i < 0 or world.site_of[i] != e.site or world.is_polluted(i) or world.cells[i] in World.BLOCKING:
		return
	for p in players.values():
		if world.cell_at(p.position) == i:
			return
	_hedges.append({"i": i, "left": m.hedge_life})
	_hedge.rpc(i, true)


## Rad Tick riding a player: radiation every second until it falls off, or a dash outruns its grip.
func _latch(e, m: Dictionary, delta: float) -> void:
	var p = players.get(e.latched)
	e.latch_t -= delta
	if p == null or p.dead or e.latch_t <= 0.0 or p.position.distance_to(e.position) > m.shake:
		e.latched = 0
		e.move_cd = m.cooldown
		return
	e.position = e.position.move_toward(p.position + Vector2(0, -4), m.cling * delta)
	if e.hit_cd <= 0.0:
		e.hit_cd = 1.0
		_damage_player(p.peer_id, m.latch_damage)


## Vats and war machines never move. Mines sink once the tile under them is cleansed, guns once all their marked ground is.
func _still(e, m: Dictionary) -> void:
	if e.kind == "moth_nest":
		_hatch(e, m)
		return
	if (m.get("sinks", false) and not world.is_polluted(world.cell_at(e.position))) \
			or (m.has("mark") and not Array(world.mark_cells(e.home, e.kind, e.site)).any(world.is_polluted)):
		_enemy_dead.rpc(e.id)
		return
	if e.hit_cd > 0.0:
		return
	var target = _nearest(e.position, m.range)
	if target == null:
		return
	var k: float = Roster.MOVES.spotter_drone.charge if (m.get("sinks", false) or m.has("mark")) and _marked.get(target.peer_id, 0.0) > 0.0 else 1.0
	e.hit_cd = m.cooldown * k
	_telegraph(e, m, target, m.windup * k)


## An area attack: every peer sees its shape warn on the ground for `time`, then _land resolves it.
## `target` null: centred on the creature (a Spore Bloater's death burst).
func _telegraph(e, m: Dictionary, target, time: float) -> void:
	var dir: Vector2 = e.position.direction_to(target.position) if target else Vector2.DOWN
	if m.has("gap"):  # the ring's way out opens on a random side, so you have to move to it
		dir = Vector2.from_angle(randf() * TAU)
	var pos: Vector2 = target.position if target and m.get("aim", false) else e.position
	_shells.append({"pos": pos, "dir": dir, "left": time, "kind": e.kind, "site": e.site, "id": e.id})
	var fx := {"shape": "telegraph", "style": m.blast, "color": m.color, "duration": time,
		"radius": m.get("radius", 0.0), "length": m.get("length", 0.0), "width": m.get("width", 0.0), "angle": m.get("angle", 0.0), "gap": m.get("gap", 0.0)}
	_shell.rpc(e.id if enemies.has(e.id) else -1, fx, pos, dir)


func _land(sh: Dictionary) -> void:
	var m: Dictionary = Roster.MOVES[sh.kind]
	for p in players.values():
		if not p.dead and _in_blast(m, sh, p.position):
			_damage_player(p.peer_id, m.damage)
			if m.has("shove"):
				_struck.rpc(p.peer_id, sh.kind, sh.pos.direction_to(p.position))
	if m.get("repollute", false) and not world.sites[sh.site].done:  # the splash turns cleansed ground back to sludge
		var r := ceili(m.radius / World.T)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var i := world.cell_at(sh.pos + Vector2(dx, dy) * World.T)
				if i >= 0 and _in_blast(m, sh, sh.pos + Vector2(dx, dy) * World.T) and world.site_of[i] == sh.site \
						and not world.is_polluted(i) and world.cells[i] != World.HEDGE:
					_repolluted.rpc(i)
	if m.get("pops", false) and enemies.has(sh.id):  # spent: the Spore Bloater bursts, the Mine is gone
		_enemy_dead.rpc(sh.id)


func _in_blast(m: Dictionary, sh: Dictionary, p: Vector2) -> bool:
	match m.blast:
		"line":
			return Geometry2D.get_closest_point_to_segment(p, sh.pos, sh.pos + sh.dir * m.length).distance_to(p) <= m.width
		"cone":
			return sh.pos.distance_to(p) <= m.radius and absf(sh.dir.angle_to(p - sh.pos)) <= deg_to_rad(m.angle / 2)
	if m.has("gap") and p != sh.pos and absf(sh.dir.angle_to(p - sh.pos)) <= deg_to_rad(m.gap / 2):
		return false  # standing in the ring's gap
	return sh.pos.distance_to(p) <= m.radius


## Spotter Drone: hovers out of reach of the nearest player and marks them, so machines fire at them faster.
func _drone(e, delta: float) -> void:
	var m: Dictionary = Roster.MOVES[e.kind]
	e.mark_cd -= delta
	var target = _nearest(e.position, m.range)
	var dir := Vector2.ZERO
	if target:
		var gap: float = e.position.distance_to(target.position) - m.hover
		if absf(gap) > 6.0:  # dead band, so it holds still at hover range instead of jittering
			dir = e.position.direction_to(target.position) * signf(gap)
		if e.mark_cd <= 0.0:
			e.mark_cd = m.cooldown
			_marked[target.peer_id] = m.mark_time
			_mark.rpc(e.id, target.peer_id, m.mark_time)
	elif e.position.distance_to(e.home) > Roster.ENEMY_LEASH:
		dir = e.position.direction_to(e.home)
	e.position += dir * e.speed() * delta


func _nearest(pos: Vector2, reach: float):
	var best = null
	for p in players.values():
		var d: float = p.position.distance_to(pos)
		if not p.dead and d < reach:
			reach = d
			best = p
	return best


func _damage_player(id: int, dmg: float) -> void:
	hps[id] = maxf(0.0, hps[id] - dmg)
	if hps[id] <= 0.0 and not players[id].dead:
		combos[id] = 0
		_respawn_t[id] = Roster.RESPAWN_TIME
		_player_down.rpc(id)


# ---------------------------------------------------------------- host -> everyone

@rpc("authority", "call_local", "reliable")
func _fx(ab: Dictionary, pos: Vector2, dir: Vector2, caster: int) -> void:
	if players.has(caster):
		players[caster].cast(dir)  # the caster's power-use animation
	var f := Fx.new()
	f.setup(ab, pos, dir)
	add_child(f)


@rpc("authority", "call_local", "reliable")
func _enemy_attack(id: int, dir: Vector2, time: float) -> void:
	if enemies.has(id):
		enemies[id].attack(dir, time)


@rpc("authority", "call_local", "reliable")
func _shell(id: int, fx: Dictionary, pos: Vector2, dir: Vector2) -> void:
	if enemies.has(id):
		enemies[id].attack(dir, fx.duration)
	var f := Fx.new()
	f.setup(fx, pos, dir)
	add_child(f)
	f.z_index = -5  # on the ground: over the world, under everyone


@rpc("authority", "call_local", "reliable")
func _hedge(i: int, on: bool) -> void:
	world.apply_hedge(i, on)


@rpc("authority", "call_local", "reliable")
func _mark(id: int, peer: int, time: float) -> void:
	if enemies.has(id) and players.has(peer):
		enemies[id].mark(players[peer], time)


## A creature's hit with an effect: the owning peer moves its character (shove), everyone sees it (chill).
@rpc("authority", "call_local", "reliable")
func _struck(id: int, kind: String, push: Vector2) -> void:
	if players.has(id):
		players[id].struck(kind, push)


@rpc("authority", "call_local", "reliable")
func _repolluted(i: int) -> void:
	world.apply_repolluted(i)


@rpc("authority", "call_local", "reliable")
func _cleared(idx: PackedInt32Array) -> void:
	world.apply_cleared(idx)
	cleared_count += idx.size()
	hud.on_cleared(idx)


@rpc("authority", "call_local", "reliable")
func _enemy_dead(id: int) -> void:
	var e = enemies.get(id)
	if e == null:
		return
	enemies.erase(id)
	var sprout := Sprite2D.new()  # life returns where the creature fell
	sprout.texture = load("res://art/generated/sprout.png")
	sprout.hframes = 2
	sprout.offset = Vector2(0, -8)
	sprout.position = e.position
	add_child(sprout)
	e.queue_free()


@rpc("authority", "call_local", "reliable")
func _site_done(i: int, leftover: PackedInt32Array) -> void:
	world.apply_cleared(leftover)
	hud.on_cleared(leftover)
	world.sites[i].done = true
	sites_done += 1
	var s: Dictionary = world.sites[i]
	hud.toast("%s cleansed!%s" % [Roster.POLLUTION[s.type].name, "  Seed Vault recovered!" if s.special else ""])
	if grove_open() and sites_done == sites_needed:
		hud.toast("The Rebirth Grove has awakened. Gather there to finish, or keep cleansing for score. Portals at cleansed sites lead home.")
		for j in world.sites.size():
			if world.sites[j].done:
				_add_portal(j)
	elif grove_open():
		_add_portal(i)


## A portal on a cleansed site, once the grove is open: a quick way back to finish the map.
func _add_portal(i: int) -> void:
	var portal := Sprite2D.new()
	portal.texture = load("res://art/generated/portal.png")
	portal.hframes = 2
	portal.position = world.sites[i].center
	portal.z_index = -5  # on the ground, under players and creatures
	add_child(portal)
	_portals.append(portal)


## King of the Hill and Shelter Run beacons, on the ground under everyone, and Silence the Guns'
## marked cells, outlined and pulsing while still polluted.
func _draw() -> void:
	var pulse := 0.6 + 0.4 * sin(elapsed * 4.0)
	for e in enemies.values():
		if Roster.MOVES.get(e.kind, {}).has("mark"):
			for c in world.mark_cells(e.home, e.kind, e.site):
				if world.is_polluted(c):
					var r := Rect2(Vector2(c % World.W, c / World.W) * World.T + Vector2(1, 1), Vector2(World.T - 2, World.T - 2))
					draw_rect(r, Game.col(Roster.MARK_COLOR) * Color(1, 1, 1, pulse), false, 1.0)
	for s in world.sites:
		if s.goal == "shelter" and not s.done:  # lit: a pulsing ring whose teal arc drains; done: lit for good; waiting: dim
			for j in s.beacons.size():
				var b: Dictionary = s.beacons[j]
				if b.done:
					draw_circle(b.pos, 4.0, Game.col("rad_teal"))
				elif j == s.lit:
					draw_arc(b.pos, Roster.SHELTER.radius, 0.0, TAU, 40, Game.col("pale_sun") * Color(1, 1, 1, pulse), 1.5)
					draw_arc(b.pos, Roster.SHELTER.radius - 3.0, -PI / 2, -PI / 2 + TAU * s.left / Roster.SHELTER.time, 40, Game.col("rad_teal"), 3.0)
				else:
					draw_arc(b.pos, 5.0, 0.0, TAU, 16, Game.col("grey"), 1.5)
		if s.goal != "hold" or s.done:
			continue
		draw_arc(s.center, Roster.HOLD.radius, 0.0, TAU, 48, Game.col("pale_sun") * Color(1, 1, 1, pulse), 1.5)
		if s.hold > 0.0:
			draw_arc(s.center, Roster.HOLD.radius - 3.0, -PI / 2, -PI / 2 + TAU * s.hold / Roster.HOLD.time, 48, Game.col("rad_teal"), 3.0)


## Every peer animates the portals; each peer moves only its own player (positions are owner-driven, like respawn).
func _portal_tick() -> void:
	var p = local_player()
	for portal in _portals:
		portal.frame = int(elapsed * 4.0) % 2
		portal.scale = Vector2.ONE * (1.0 + 0.08 * sin(elapsed * 5.0))
		if p and not p.dead and p.moving and p.position.distance_to(portal.position) <= Roster.PORTAL_RADIUS:
			p.teleport(world.grove_center)


@rpc("authority", "call_local", "reliable")
func _player_down(id: int) -> void:
	deaths += 1
	if players.has(id):
		players[id].dead = true


@rpc("authority", "call_local", "reliable")
func _respawn(id: int) -> void:
	var p = players.get(id)
	if p:
		p.dead = false
		if p.is_local:
			p.teleport(world.grove_center)


@rpc("authority", "call_local", "reliable")
func _special_wait(id: int) -> void:
	hud.toast("Waiting for your partner's Special..." if id == multiplayer.get_unique_id() else "Partner is charging! Press Special (E / Y) now for a joint attack")


@rpc("authority", "call_local", "reliable")
func _special_done(ability_name: String, joint: bool) -> void:
	joints += int(joint)
	specials += int(not joint)
	hud.toast("%s!" % ability_name)


@rpc("authority", "unreliable_ordered")
func _snap(ids: PackedInt32Array, pos: PackedVector2Array, hp: PackedFloat32Array, s: int, ch: Dictionary, c: Dictionary, p_hp: Dictionary, t: float) -> void:
	for n in ids.size():
		var e = enemies.get(ids[n])
		if e:
			e.target_pos = pos[n]
			e.hp = hp[n]
	score = s
	charges = ch
	combos = c
	hps = p_hp
	elapsed = t


@rpc("authority", "call_local", "reliable")
func _end(results: Dictionary) -> void:
	ended = true
	score = results.score
	var me = local_player()
	var lines := Game.award(results.score, me.class_id if me else "mycelia", results.types)
	if _bot_deadline > 0.0:
		_bot_report(true)
		return
	hud.show_results(results, lines)


func _on_peer_left(id: int) -> void:
	if players.has(id):
		hud.toast("%s left the party" % Roster.CLASSES[players[id].class_id].name)
		players[id].queue_free()
		players.erase(id)
		for d in [hps, charges, combos, _pending, _respawn_t, _combo_t]:
			d.erase(id)


# ---------------------------------------------------------------- bot helpers (tests)

func enemy_near(pos: Vector2, r: float) -> bool:
	return enemies.values().any(func(e): return e.position.distance_to(pos) <= r)


func bot_goal(from: Vector2) -> Vector2:
	if grove_open():
		return world.grove_center
	var me = local_player()
	for k in _cards.size():  # carrying a keycard: straight to its switch
		if me and _cards[k].carrier == me.peer_id and not _cards[k].done:
			return world.keycards[k].switch
	for s in world.sites:  # holding a beacon: stay in it (attacks auto-aim at the waves)
		if s.goal == "hold" and not s.done and from.distance_to(s.center) <= Roster.HOLD.radius * 1.5:
			return s.center
		if s.goal == "shelter" and not s.done and s.lit >= 0 and from.distance_to(s.beacons[s.lit].pos) <= 120.0:
			var b: Vector2 = s.beacons[s.lit].pos  # Shelter Run: cleanse the lit beacon's patch first
			var c := world.nearest_polluted_within(b, Roster.SHELTER.radius)
			return b if c == Vector2.INF else c
	var best := Vector2.INF
	for e in enemies.values():  # nothing to gain from hitting what can't be hurt
		if not Roster.MOVES.get(e.kind, {}).get("immune", false) and e.position.distance_to(from) < 90.0 and from.distance_to(e.position) < from.distance_to(best):
			best = e.position
	if best != Vector2.INF:
		return best
	best = world.nearest_polluted(from)
	for s in world.sites:  # King of the Hill: stand in the beacon (cleansing doesn't finish it)
		if s.goal == "hold" and not s.done and from.distance_to(s.center) < from.distance_to(best):
			best = s.center
	for e in enemies.values():  # Spill Colossus, Great Spore Bloater, Moth Nests, the flame tractor: cleansing doesn't finish it; hunt it
		if e.kind in ["spill_colossus", "great_bloater", "moth_nest", "flame_tractor"] and from.distance_to(e.position) < from.distance_to(best):
			best = e.position
	for e in enemies.values():  # Silence the Guns: the nearest still-polluted marked cell
		if Roster.MOVES.get(e.kind, {}).has("mark"):
			for c in world.mark_cells(e.home, e.kind, e.site):
				var at := (Vector2(c % World.W, c / World.W) + Vector2(0.5, 0.5)) * World.T
				if world.is_polluted(c) and from.distance_to(at) < from.distance_to(best):
					best = at
	for c in _cards:  # Keycard Run: go get a loose card
		if c.carrier == 0 and not c.done and from.distance_to(c.card.position) < from.distance_to(best):
			best = c.card.position
	if best == Vector2.INF:
		for e in enemies.values():
			if from.distance_to(e.position) < from.distance_to(best):
				best = e.position
	return best


func _bot_report(won: bool) -> void:
	var r := {"won": won, "peer": multiplayer.get_unique_id(), "players": players.size(), "score": score,
		"sites_done": sites_done, "cleared_cells": cleared_count, "time": snappedf(elapsed, 0.1), "enemies_left": enemies.size(), "deaths": deaths, "joints": joints, "specials": specials}
	print("RESULT ", JSON.stringify(r))
	ended = true
	get_tree().quit(0 if cleared_count > 0 else 1)
