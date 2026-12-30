extends RefCounted
## First-copy effects. Only live, deployed members grant field bonuses.
## Rejoin keeps per-battle flags but clears temporary changes to the body.

static func prepare(m: Dictionary) -> void:
	if not m.has("normal_hp"):
		m["normal_hp"] = float(m.hp_max)*(1.06 if m.skill_kind=="self_heal" else 1.)
	m.hp_max = m.normal_hp
	m.hp = m.normal_hp
	m["shield"] = 0.
	m["tactics_until"] = -1.
	m["cover_until"] = -1.
	m["cry_until"] = -1.
	m["last_enemy"] = -1
	m["same_hits"] = 0
	m["charges"] = 0
	m["next_pulse"] = 0.
	m["left"] = 0
	m["delayed"] = []


static func _on_field(board, kind: String, active := false) -> bool:
	for team: Dictionary in board.teams:
		for ally: Dictionary in team.members:
			if ally.get("skill_kind","")!=kind: continue
			if active and board.clock>=ally.active_until: continue
			return true
	return false


static func haste(board, m: Dictionary) -> float:
	var rate := 1.07 if m.skill_kind!="gravity" and _on_field(board,"gravity") else 1.
	if not board.relics.is_empty():
		rate += board.loadout.haste(m,int(board.encounter.get("ingots",0)),board.life,board.clock)
	if board.program.enabled:
		rate *= 1.+(board.program.mod(m,"haste")+(0. if m.has("kit") else board.program.power_of(m,"haste")))*.01
	return rate


static func _vanguard(board, m: Dictionary) -> float:
	if m.get("class","")!="先锋": return 1.
	var scale := 1.08 if _on_field(board,"vault") else 1.
	if m.cry_until>board.clock: scale *= 1.3
	return scale


static func power(board, m: Dictionary) -> float:
	var bonus := 1.
	match m.skill_kind:
		"reinforce","twin_lance","heavy_blade": bonus = 1.04
		"shuriken": bonus = 1.2
	if not board.relics.is_empty(): bonus*=board.loadout.power(board,m)
	if m.get("_drill_until",0.)>board.clock or m.get("active_until",0.)>board.clock:
		bonus*=float(m.get("_drill_output",1.))
	return m.atk*bonus*_vanguard(board,m)*board._promotion(m,1.09)


static func shield(board, m: Dictionary) -> void:
	m.shield = m.hp_max*.6
	m["shield_from"] = board.clock
	m.active_until = board.clock+4.


static func redeploy(board, m: Dictionary) -> void:
	if m.skill_kind!="barrier": return
	var origin: Vector2
	for squad: Dictionary in board.teams:
		var i: int = squad.members.find(m)
		if i>=0:
			origin = board._body(squad,i)
			break
	var nearest: Dictionary = {}
	var span: float = board.Operators.cell(board)
	for squad: Dictionary in board.teams:
		for j in squad.members.size():
			var other: Dictionary = squad.members[j]
			if other.hp_max>=m.hp_max: continue
			var at: Vector2 = board._body(squad,j)
			var d := origin.distance_to(at)
			if d>span: continue
			nearest = other
			span = d
	if not nearest.is_empty(): nearest["cover_until"] = board.clock+3.


static func incoming(board, m: Dictionary, raw: float, arts: bool, foe := {}, avoidable := true, receipt := {}) -> float:
	var active: bool = board.clock<m.active_until
	var chance := 0.
	match m.skill_kind:
		"power_strike": chance = .3 if arts else 0.
		"fast_chant": chance = 0. if arts else .3
		"smoke": chance = .75 if active else 0.
	if avoidable and chance>0. and board.rng.randf()<chance:
		receipt["avoided"]=true
		if board.potential.active: board.potential.event("dodge",m,foe,{"arts":arts})
		board._fx("ring",m.get("last_pos",Vector2.ZERO),Vector2.ZERO,board.Operators.ARTS,34.,.25)
		return 0.
	receipt["connected"]=true
	var amount: float
	if arts:
		var bonus: float = {"water_push":7., "arc_burst":10.}.get(m.skill_kind,0.)
		amount = maxf(1.,raw*(1.-minf(90.,board.loadout.defend(board,m,false,m.res+bonus))*.01))
	else:
		var defense: float = board.loadout.defend(board,m,true,m.def)*_vanguard(board,m)
		if m.cover_until>board.clock: defense *= 1.1
		match m.skill_kind:
			"armor_up":
				if not m.get("protected",false):
					m["protected"] = true
					defense *= 1.2
				if active: defense *= 1.5
			"provoke": defense *= 1.05*(1.5 if active else 1.)
			"sharp_edge":
				if active: defense = 0.
			"silver_slash":
				if active: defense *= .3
		amount = maxf(1.,raw-defense)
	if arts and m.get("arts_shield",0.)>0.:
		var stopped := minf(m.arts_shield,amount)
		m.arts_shield -= stopped
		amount -= stopped
	if m.shield>0.:
		var held: float = minf(m.shield,amount)
		m.shield -= held
		amount -= held
	if amount>0.:
		m.hurt_until = board.clock+.18
	return amount


static func share_charge(board, team: Dictionary, m: Dictionary, points: float) -> void:
	var best := {}
	var ratio := 1.
	for ally: Dictionary in team.members:
		if is_same(ally,m) or ally.charge>=ratio or ally.get("casting",false): continue
		if board.clock<ally.get("active_until",0.) or board.clock<ally.get("rest_until",0.): continue
		best = ally
		ratio = ally.charge
	if not best.is_empty(): board.Operators.gain(best,points,board.clock)


static func attack_speed(m: Dictionary, active: bool) -> float:
	match m.skill_kind:
		"aimed_shot": return 1.04
		"swift_arts": return 1.05*(1.35 if active else 1.)
		"fast_chant": return 1./.7 if active else 1.
		"battle_chant","red_eyes": return 1.5 if active else 1.
		"enkephalin": return m.interval/.9 if active else 1.
		"overload": return 1./.8 if active else 1.
	return 1.


static func weaken(board, m: Dictionary, on: bool) -> void:
	var ratio := float(m.hp)/float(m.hp_max)
	m.hp_max = m.normal_hp*(.5 if on else 1.)
	m.hp = m.hp_max*ratio
	if on: board._fx("ring",m.last_pos,m.last_pos,Color("#b45561"),32.,.23)


static func tick(board, m: Dictionary, dt: float) -> void:
	if m.skill_kind=="red_eyes" and board.clock>=m.active_until and m.hp_max!=m.normal_hp:
		weaken(board,m,false)
	if m.shield>0.:
		m.shield = maxf(0.,m.shield-dt*m.hp_max*.15)
		if board.clock>=m.active_until: m.shield = 0.

