extends Node
## A colônia do Cerrado: GameState.GOAL formigas ao todo (cada rainha conta
## como QUEEN_VALUE). Cada formigueiro reparte as suas em três partes:
## - forrageiras, que vão e voltam pelas trilhas sem parar;
## - passeadoras, que saem das câmaras do campo, dão uma volta e entram de novo;
## - moradoras, que vivem nas câmaras e só aparecem quando você cava. Numa
##   câmara aberta ficam até CHAMBER_VISIBLE à vista; as outras saem do túnel
##   conforme você come.
## Cada formiga é uma só (sem grupos). Só as que você come somem de vez.

signal chamber_opened(nest, chamber_index: int)
signal chamber_cleaned(nest, chamber_index: int)
signal nest_cleaned(nest)
signal queen_eaten(nest)
## Comeu tudo da área menos o buraco da rainha (marco 4).
signal only_queen_left

const Nest := preload("res://scripts/world/nest.gd")
const AntField := preload("res://scripts/ants/ant_field.gd")
const QUEEN_VALUE := Nest.QUEEN_VALUE
const CHAMBER_VISIBLE := 40
## Parte das formigas de cada formigueiro nas trilhas e passeando pelo campo
## (o resto mora nas câmaras).
const TRAIL_SHARE := 0.2
const ROAM_SHARE := 0.35
## Tanajuras em cada trilha (contam como formigas da trilha).
const TANAJURAS_PER_TRAIL := 2
## Formigas na trilha do tronco da lagoa.
const SMALL_TRAIL_ANTS := 90
const ROYAL_WEIGHT := 1.7
## Câmaras no meio do campo guardam menos moradoras.
const SATELLITE_WEIGHT := 0.6
## Até onde as passeadoras vão (m), longe da câmara delas.
const ROAM_REACH := 8.0
const ROAM_REACH_MIN := 2.2
## Câmaras fechadas do monte: com o tamanduá a menos de PEEK_DIST m, até
## PEEK_MAX moradoras ficam fora, a até PEEK_RADIUS m da tampa.
const PEEK_MAX := 3
const PEEK_DIST := 14.0
const PEEK_RADIUS := 1.3

var swarm
var world
var active := false
## Formigas de cada trilha que ainda não foram comidas (as de campo) e as
## tanajuras de cada trilha.
var trail_left := PackedInt32Array()
var tanajuras_left := PackedInt32Array()
var _trail_total := PackedInt32Array()
var _queen_left_sent := false
var _clean_announced := {}
var _refill_timer := 0.0


func setup(w, sw) -> void:
	world = w
	swarm = sw
	_distribute()
	var trail_counts: Array = []
	for ti in trail_left.size():
		trail_counts.append(trail_left[ti])
	var roams: Array = []
	for nest in world.nests:
		for ci in nest.chambers.size():
			var c = nest.chambers[ci]
			if c.roamers > 0:
				roams.append({"code": nest.index * 16 + ci, "home": c.pos2, "reach": c.roam_reach, "count": c.roamers,
					"shape": nest.roam_shape(ci)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	swarm.field.build(world, trail_counts, roams, rng)
	_spawn_tanajuras()


## Reparte as formigas da colônia entre os formigueiros, as trilhas, os
## passeios e as câmaras.
func _distribute() -> void:
	var nests: Array = world.nests
	var trails: Array = world.trails.trails
	trail_left.resize(trails.size())
	trail_left.fill(0)
	tanajuras_left.resize(trails.size())
	tanajuras_left.fill(0)
	var queens := 0
	var total_w := 0.0
	for n in nests:
		if n.big:
			queens += 1
		total_w += n.share_weight()
	var workers: int = GameState.GOAL - queens * QUEEN_VALUE
	var assigned := 0
	for k in nests.size():
		var n = nests[k]
		var share := int(round(workers * n.share_weight() / total_w))
		if k == nests.size() - 1:
			share = workers - assigned
		assigned += share
		n.queen_alive = n.big
		n.cleaned = false
		n.start_total = share + (QUEEN_VALUE if n.big else 0)
		# Trilhas.
		var on_trails := int(round(share * TRAIL_SHARE)) if not n.trail_ids.is_empty() else 0
		# Trilhas curtas (a do tronco da lagoa): poucas formigas, sem tanajura.
		var big_ids: Array[int] = []
		var rest := on_trails
		for ti in n.trail_ids:
			if trails[ti].small:
				trail_left[ti] = mini(SMALL_TRAIL_ANTS, on_trails / 4)
				rest -= trail_left[ti]
			else:
				big_ids.append(ti)
		var given := 0
		for j in big_ids.size():
			var ti: int = big_ids[j]
			var m: int = rest / big_ids.size()
			if j == big_ids.size() - 1:
				m = rest - given
			given += m
			tanajuras_left[ti] = mini(TANAJURAS_PER_TRAIL, m)
			trail_left[ti] = m - tanajuras_left[ti]
		n.pool = on_trails
		# Passeios em volta das câmaras do campo.
		var sats: Array = []
		for c in n.chambers:
			c.roamers = 0
			if c.satellite:
				sats.append(c)
		var roaming := int(round(share * ROAM_SHARE)) if not sats.is_empty() else 0
		given = 0
		for j in sats.size():
			var m: int = roaming / sats.size()
			if j == sats.size() - 1:
				m = roaming - given
			given += m
			sats[j].roamers = m
			sats[j].roam_reach = _roam_reach(sats[j].pos2)
		# Moradoras.
		var residents: int = share - on_trails - roaming
		var weights := 0.0
		for c in n.chambers:
			weights += _chamber_weight(c)
		given = 0
		for ci in n.chambers.size():
			var c = n.chambers[ci]
			var r := int(floor(residents * _chamber_weight(c) / weights))
			if ci == n.chambers.size() - 1:
				r = residents - given
			c.residents = r
			c.start_residents = r
			c.shown = 0
			c.opened = false
			given += r
	_trail_total = trail_left.duplicate()


## Até onde as passeadoras de uma câmara do campo andam: sem entrar nas
## lagoas nem passar dos penhascos.
func _roam_reach(p: Vector2) -> float:
	var reach := ROAM_REACH
	for w in world.ponds:
		reach = minf(reach, p.distance_to(Vector2(w.x, w.y)) - w.z - 0.4)
	for k in 16:
		var d := Vector2.RIGHT.rotated(TAU * k / 16.0)
		var q := p + d * reach
		var limit: float = world.walk_limit(q) - 0.6
		if q.length() > limit:
			reach = minf(reach, maxf(limit - p.length(), ROAM_REACH_MIN))
	return maxf(reach, ROAM_REACH_MIN)


## Peso de cada câmara na hora de repartir as moradoras.
func _chamber_weight(c) -> float:
	if c.royal:
		return ROYAL_WEIGHT
	if c.satellite:
		return SATELLITE_WEIGHT
	return 1.0


func _spawn_tanajuras() -> void:
	var trails: Array = world.trails.trails
	for ti in tanajuras_left.size():
		var t = trails[ti]
		for _k in tanajuras_left[ti]:
			swarm.spawn(swarm.TANAJURA, ti, randf_range(0.6, t.length), 1.0 if randf() < 0.5 else -1.0,
				randf_range(-0.2, 0.2))


func total_remaining() -> int:
	var n := 0
	for nest in world.nests:
		n += nest.remaining()
	return n


func remaining() -> int:
	return total_remaining()


## Formigas fora das câmaras fechadas (trilhas e passeios) que ainda não foram comidas.
func loose_total() -> int:
	var n := 0
	for nest in world.nests:
		n += nest.pool + nest.roamers_left()
	return n


func nests_cleaned() -> int:
	var n := 0
	for nest in world.nests:
		if nest.cleaned:
			n += 1
	return n


func closed_chambers_total() -> int:
	var n := 0
	for nest in world.nests:
		n += nest.closed_chambers()
	return n


## Chamado logo antes de uma formiga ser engolida. Retorna quanto ela vale.
func ant_eaten(i: int) -> int:
	var code: int = swarm.home[i]
	if code >= 0:
		return _resident_eaten(i, code)
	var ci: int = swarm.origin_chunk[i]
	var nest
	if ci >= 0:
		var ch = swarm.field.chunks[ci]
		if ch.kind == AntField.TRAIL:
			trail_left[ch.index] -= 1
			nest = world.nests[world.trails.trails[ch.index].nest]
			nest.pool -= 1
		else:
			nest = world.nests[ch.index / 16]
			nest.chambers[ch.index % 16].roamers -= 1
	else:
		# Tanajura.
		var ti: int = swarm.trail_id[i]
		tanajuras_left[ti] = maxi(tanajuras_left[ti] - 1, 0)
		nest = world.nests[world.trails.trails[ti].nest]
		nest.pool -= 1
	_check_cleaned(nest)
	return 1


func _resident_eaten(i: int, code: int) -> int:
	var nest = world.nests[code / 16]
	var ci := code % 16
	var value := 1
	if swarm.kind[i] == swarm.QUEEN:
		nest.queen_alive = false
		value = QUEEN_VALUE
		queen_eaten.emit(nest)
	else:
		var c = nest.chambers[ci]
		c.residents -= 1
		c.shown = maxi(c.shown - 1, 0)
		_refill(nest, ci, true)
	_check_chamber(nest, ci)
	_check_cleaned(nest)
	return value


## Parte das moradoras de uma câmara fechada que só sai cavando (o Olheiro
## ajuda, mas não esvazia a câmara).
const OLHEIRO_KEEP := 0.5


## Quantas o Olheiro ainda pode puxar de uma câmara fechada.
func _pullable(c) -> int:
	var keep := int(ceil(c.start_residents * OLHEIRO_KEEP))
	return maxi(c.residents - c.shown - keep, 0)


## Olheiro: quantas formigas dá para puxar por este buraco. ci = -1 é um
## olheiro do monte (dá nas câmaras fechadas do monte, que guardam metade das
## moradoras); senão, o túnel de uma câmara aberta (as que ainda não saíram).
func hidden_behind(nest, ci: int) -> int:
	if ci >= 0:
		var c = nest.chambers[ci]
		return maxi(c.residents - c.shown, 0) if c.opened else 0
	var n := 0
	for c in nest.chambers:
		if not c.opened and not c.satellite:
			n += _pullable(c)
	return n


## Olheiro: puxa até `count` formigas de dentro do buraco (já presas na
## língua, em `at`). Elas contam como moradoras da câmara de onde saíram.
func pull_from_hole(nest, ci: int, at: Vector3, count: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var at2 := Vector2(at.x, at.z)
	for _k in count:
		var best := ci
		if ci < 0:
			# Do monte: da câmara fechada que ainda tem mais gente escondida.
			var most := 0
			for j in nest.chambers.size():
				var c = nest.chambers[j]
				if c.opened or c.satellite:
					continue
				var h := _pullable(c)
				if h > most:
					most = h
					best = j
			if best < 0:
				break
		var ch = nest.chambers[best]
		if (_pullable(ch) if ci < 0 else ch.residents - ch.shown) <= 0:
			break
		var i: int = swarm.spawn_resident(swarm.WORKER, nest.index * 16 + best, at2, 0.05, true)
		if i < 0:
			break
		swarm.mode[i] = swarm.Mode.STUCK
		swarm.pos[i] = at
		ch.shown += 1
		out.append(i)
	return out


func is_queen_protected(code: int) -> bool:
	if code < 0:
		return false
	var nest = world.nests[code / 16]
	return nest.chambers[code % 16].residents > 0


func _check_chamber(nest, ci: int) -> void:
	var key: int = nest.index * 16 + ci
	if _clean_announced.has(key):
		return
	var c = nest.chambers[ci]
	if c.opened and c.residents == 0 and not (c.royal and nest.queen_alive):
		_clean_announced[key] = true
		chamber_cleaned.emit(nest, ci)


func _check_cleaned(nest) -> void:
	if not nest.cleaned and nest.remaining() == 0:
		nest.set_cleaned()
		nest_cleaned.emit(nest)
	if not _queen_left_sent and rest_left() == 0:
		_queen_left_sent = true
		only_queen_left.emit()


## Quanto falta comer no buraco da rainha (as moradoras dele e a rainha).
func queen_pit_left() -> int:
	var n := 0
	for nest in world.nests:
		var royal = nest.royal_chamber()
		if royal != null:
			n += royal.residents
		if nest.queen_alive:
			n += QUEEN_VALUE
	return n


## Quanto havia no buraco da rainha no começo do jogo.
func queen_pit_start() -> int:
	var n := 0
	for nest in world.nests:
		var royal = nest.royal_chamber()
		if royal != null:
			n += royal.start_residents + QUEEN_VALUE
	return n


## Quanto falta comer fora do buraco da rainha.
func rest_left() -> int:
	var n := 0
	for nest in world.nests:
		n += nest.remaining()
	return n - queen_pit_left()


## Abre uma câmara: as moradoras (e a rainha) aparecem dentro do buraco.
## `stun` > 0 deixa as moradoras tontas (Garras Fortes). Retorna quantas
## moram lá (à vista ou ainda no túnel).
func open_chamber(nest, ci: int, instant: bool = false, stun: float = 0.0) -> int:
	var c = nest.chambers[ci]
	if c.opened and not instant:
		return 0
	nest.open_chamber(ci, instant)
	var code: int = nest.index * 16 + ci
	# O monte (ou a tampa do campo) mudou de forma: as formigas passam a
	# subir no formato novo.
	swarm.field.refit_nest(nest)
	if c.royal:
		_merge_into_pit(nest, ci)
		if not instant:
			refresh_ground()
		# As que espiavam fora da tampa da rainha ficam no buraco com ela.
		swarm.rehome(code, code, c.pos2, c.area_radius())
	if c.satellite:
		# As que passeiam em volta passam a entrar pelo túnel do meio.
		swarm.field.set_roam_shape(code, nest.roam_shape(ci))
	# As que já estavam fora (espiando pela tampa) continuam à vista.
	c.shown = swarm.count_home(code)
	_refill(nest, ci, false)
	if c.royal and nest.queen_alive:
		swarm.spawn_resident(swarm.QUEEN, code, c.pos2, c.area_radius())
	if stun > 0.0:
		swarm.stun_home(code, stun)
	elif not instant:
		# Sem Garras Fortes, as moradoras saem correndo para longe.
		swarm.scatter_home(code)
	# Câmara aberta: as moradoras não voltam para dentro, passeiam em volta dela
	# (no buraco da rainha, a corte fica com ela).
	if not c.royal:
		swarm.disperse_home(code, c.pos2, instant)
	if not instant:
		chamber_opened.emit(nest, ci)
		_check_chamber(nest, ci)
		_check_cleaned(nest)
	return c.residents


## O monte foi desmanchado: as moradoras das outras câmaras dele caem no
## buraco da rainha.
func _merge_into_pit(nest, royal_ci: int) -> void:
	var royal = nest.chambers[royal_ci]
	var code: int = nest.index * 16 + royal_ci
	for ci in nest.chambers.size():
		var c = nest.chambers[ci]
		if ci == royal_ci or c.satellite:
			continue
		royal.residents += c.residents
		royal.shown += swarm.rehome(nest.index * 16 + ci, code, royal.pos2, royal.area_radius())
		c.residents = 0
		c.shown = 0
		_clean_announced[nest.index * 16 + ci] = true


## O chão mudou (um monte virou buraco): as trilhas e as formigas de campo
## passam a seguir o chão novo.
func refresh_ground() -> void:
	for t in world.trails.trails:
		t.bake_heights(world)
	swarm.field.refresh_ground()


## Põe moradoras à vista até CHAMBER_VISIBLE (as novas saem do túnel, no centro).
func _refill(nest, ci: int, from_tunnel: bool) -> void:
	var c = nest.chambers[ci]
	if not c.opened:
		return
	var want: int = mini(c.residents, _visible_cap(c))
	var code: int = nest.index * 16 + ci
	# As que vêm do túnel sobem por uma das bocas dele.
	var holes: Array[Vector4] = []
	if from_tunnel:
		holes = nest.chamber_holes(ci)
	while c.shown < want:
		var hole := holes[randi() % holes.size()] if not holes.is_empty() else Vector4.ZERO
		var i: int = swarm.spawn_resident(swarm.WORKER, code, c.pos2, c.area_radius(), from_tunnel, c.axis, c.half_len,
			hole)
		if i < 0:
			break
		# As que saem do túnel depois vão direto para um canto da região.
		if from_tunnel and not c.royal:
			swarm.disperse(i, c.pos2)
		c.shown += 1


## Quantas ficam à vista numa câmara (o buraco da rainha é bem maior).
func _visible_cap(c) -> int:
	return CHAMBER_VISIBLE * 3 if c.royal else CHAMBER_VISIBLE


func _process(delta: float) -> void:
	if not active:
		return
	# Câmaras abertas que ainda têm moradoras no túnel (ex.: o enxame estava cheio).
	_refill_timer -= delta
	if _refill_timer <= 0.0:
		_refill_timer = 1.0
		var player := Vector2(swarm.threat_pos.x, swarm.threat_pos.z)
		for nest in world.nests:
			for ci in nest.chambers.size():
				var c = nest.chambers[ci]
				if c.opened and c.shown < mini(c.residents, _visible_cap(c)):
					_refill(nest, ci, true)
				elif not c.opened:
					_peek(nest, ci, player)


## Câmara fechada do monte com o tamanduá por perto: umas poucas moradoras
## saem pelo buraco da tampa, andam em volta e entram de novo (uma por vez).
## Elas contam como moradoras (comer uma tira da câmara).
func _peek(nest, ci: int, player: Vector2) -> void:
	var c = nest.chambers[ci]
	if c.satellite or nest.dug_out or c.shown >= PEEK_MAX or c.residents - c.shown <= 0:
		return
	if c.pos2.distance_squared_to(player) > PEEK_DIST * PEEK_DIST:
		return
	var holes: Array[Vector4] = nest.chamber_holes(ci)
	if holes.is_empty():
		return
	var code: int = nest.index * 16 + ci
	var i: int = swarm.spawn_resident(swarm.WORKER, code, c.pos2, PEEK_RADIUS, true, 0.0, 0.0, holes[0])
	if i < 0:
		return
	swarm.disperse(i, c.pos2, false, PEEK_RADIUS)
	c.shown += 1


## Uma moradora entrou num buraco da câmara dela: volta a ficar escondida.
func resident_went_in(i: int) -> void:
	var code: int = swarm.home[i]
	if code < 0:
		return
	var c = world.nests[code / 16].chambers[code % 16]
	c.shown = maxi(c.shown - 1, 0)


# ------------------------------------------------------------------ Salvar

func to_save() -> Dictionary:
	var nests := []
	for n in world.nests:
		var ch := []
		for c in n.chambers:
			ch.append({"residents": c.residents, "roamers": c.roamers, "opened": c.opened})
		nests.append({"queen": n.queen_alive, "chambers": ch})
	return {"nests": nests, "trails": Array(trail_left), "tanajuras": Array(tanajuras_left)}


func from_save(d: Dictionary) -> void:
	swarm.clear_all()
	_clean_announced.clear()
	_queen_left_sent = false
	var field = swarm.field
	# Trilhas: some com as formigas já comidas.
	var saved_trails: Array = d.get("trails", [])
	for ti in mini(saved_trails.size(), trail_left.size()):
		var left := clampi(int(saved_trails[ti]), 0, _trail_total[ti])
		var gone := trail_left[ti] - left
		if gone > 0 and field.trail_chunk.has(ti):
			field.remove_count(field.trail_chunk[ti], gone)
		trail_left[ti] = left
	var saved_taj: Array = d.get("tanajuras", [])
	for ti in mini(saved_taj.size(), tanajuras_left.size()):
		tanajuras_left[ti] = clampi(int(saved_taj[ti]), 0, tanajuras_left[ti])
	var saved: Array = d.get("nests", [])
	for k in mini(saved.size(), world.nests.size()):
		var n = world.nests[k]
		var sd: Dictionary = saved[k]
		n.queen_alive = bool(sd.get("queen", false)) and n.big
		n.pool = 0
		for ti in n.trail_ids:
			n.pool += trail_left[ti] + tanajuras_left[ti]
		for c in n.chambers:
			c.shown = 0
			c.opened = false
		var ch: Array = sd.get("chambers", [])
		# Primeiro as contas de todas as câmaras, depois abre as abertas (o
		# buraco da rainha junta as moradoras das outras câmaras do monte).
		for ci in mini(ch.size(), n.chambers.size()):
			n.chambers[ci].residents = int(ch[ci].get("residents", 0))
		for ci in mini(ch.size(), n.chambers.size()):
			var c = n.chambers[ci]
			var roam_left := clampi(int(ch[ci].get("roamers", c.roamers)), 0, c.roamers)
			var code: int = k * 16 + ci
			if roam_left < c.roamers and field.roam_chunk.has(code):
				field.remove_count(field.roam_chunk[code], c.roamers - roam_left)
			c.roamers = roam_left
			if bool(ch[ci].get("opened", false)):
				open_chamber(n, ci, true)
				if c.residents == 0 and not (c.royal and n.queen_alive):
					_clean_announced[code] = true
		if n.remaining() == 0:
			n.set_cleaned(true)
	refresh_ground()
	_spawn_tanajuras()
