extends RefCounted
## Only the first ground operator opens for free. Posts use the facing chosen
## at deployment and the same grid mask as the placement preview.
## Distances here are in field coordinates, before the map zoom is applied.
const SP_DISTANCE := 140.0
const Program := preload("res://battle/operators/program.gd")
const Talents := preload("res://battle/skill_talents.gd")
const PostRange := preload("res://battle/post_range.gd")
const TEAM_CAPACITY := 3
const MAX_TEAMS := 4
const TIME_EPS := 0.000001
const ICE := Color("#afe8ff")
const ARC := Color("#b8b1ff")
const WATER := Color("#5ed6ff")
const ARTS := Color("#d4a6ff")
const HEAL := Color("#76ffac")
const AMBER := Color("#ffdb76")
const CAST_COLORS := {"silver_slash":ICE,"arc_burst":ARC,"water_push":WATER,
	"swift_arts":ARTS,"heal_boost":HEAL}


static func is_highland(member: Dictionary) -> bool:
	# Older saved records mark the five highland operators as dual-role.
	return member.get("deployment",member.get("role","ground")) in ["highland","both"]


static func cost(member: Dictionary) -> int:
	return maxi(0,int(member.get("cost",0)))


static func team_capacity(highland: bool) -> int:
	return 1 if highland else TEAM_CAPACITY


# Return original indices so identical operators in a test or saved roster
# have independent slots. Preserve order within each formation.
static func can_lead(op: Dictionary) -> bool:
	return not op.is_empty() and op.get("deployment",op.get("role","ground"))!="highland"


static func opening_teams(members: Array, preferred := "") -> Array[Array]:
	var result: Array[Array] = []
	var first_mobile := -1
	var first_ground := -1
	for i in members.size():
		var op: Dictionary = members[i]
		if not can_lead(op): continue
		if not preferred.is_empty() and op.get("id","")==preferred:
			result.append([i])
			return result
		if first_mobile<0: first_mobile=i
		if first_ground<0 and not is_highland(op): first_ground=i
	# Expeditions choose their leader. An encounter without an explicit order
	# (e.g. an operator drill) keeps its escort at the front when available.
	if first_ground>=0: result.append([first_ground])
	elif first_mobile>=0: result.append([first_mobile])
	return result


static func rejoin(member: Dictionary, delay: float, defeated := false) -> float:
	var kit: Dictionary = member.get("kit",{})
	if kit.has("rejoin"): delay = maxf(1.,delay-20.+float(kit.rejoin))
	if member.get("quicker",false):
		delay *= .8
		member["quicker"] = false
	if defeated and kit.has("firstReturn") and (not member.get("first_rejoin",false) or member.get("extra_retreat",false)):
		if member.get("first_rejoin",false): member.erase("extra_retreat")
		member["first_rejoin"] = true
		delay -= kit.firstReturn
	delay = maxf(1.,delay)
	if defeated and member.get("skill_kind","") == "assault_order" and not member.get("quick_return",false):
		member["quick_return"] = true
		return maxf(0.,delay-4.)
	return delay


static func damage(board, foe: Dictionary, amount: float, source: Dictionary, arts: bool) -> float:
	if arts:
		var resistance := float(foe.get("res",0.))
		for team: Dictionary in board.teams:
			if not team.highland or team.members.is_empty(): continue
			var caster: Dictionary = team.members[0]
			if caster.get("skill_kind","")=="scorched_earth" and _contains(board,caster,team.at,team.facing,foe):
				resistance *= .7
				break
		if foe.get("mist_until",0.)>board.clock: resistance *= .9
		if foe.get("burn_until",0.)>board.clock: resistance -= 10.
		if board.program.enabled: return board.program.mitigate(foe,source,amount,true,resistance)
		return maxf(1.,amount*(1.-resistance*.01))
	var protection := float(foe.armor)
	if foe.get("sunder_until",0.)>board.clock: protection *= .75
	if source.get("piercing",false): protection = 0.
	if board.program.enabled: return board.program.mitigate(foe,source,amount,false,protection)
	return maxf(1.,amount-protection)


# One grid is the visible lead sprite height. All followers use the same
# grid, independent of their smaller render scale and the ball collision radius.
static func cell(board) -> float:
	return 69.0 - 18.0*maxf(0.0,board.zoom-0.8)


static func sweep_reach(board, sword: bool) -> float:
	return cell(board) * (3.0 if sword else 2.0)


static func in_triangle(delta: Vector2, facing: Vector2, reach: float) -> bool:
	var forward := delta.dot(facing)
	return forward >= -0.001 and forward + absf(delta.cross(facing)) <= reach + 0.001


static func _effect(board, kind: String, at: Vector2, tip: Vector2, color: Color, duration: float, opening: bool) -> void:
	board._fx(kind,at,tip,color,cell(board),duration)
	board.effects.back().opening = opening
	if opening: board.skill_show.track(board.effects.back())


static func prepare(m: Dictionary) -> void:
	Talents.prepare(m)
	m.charge = float(m.initial_sp) / float(m.sp_cost) if m.sp_cost>0 else 0.
	m["active_until"] = 0.0
	m["casting"] = false
	m["pose_start"] = -1000.0
	m["pose_lead"] = 0.0
	m["swing_start"] = -1.0
	m["rest_until"] = 0.0
	m["action_until"] = 0.0
	m["hurt_until"] = 0.0
	m["aim"] = Vector2.UP
	m["next_sweep"] = 0.0
	m.next_basic = 0.0
	Program.prepare(m)


static func deploy(board, op: Dictionary) -> void:
	if not op.get("trial_operator",false): return
	if board.program.enabled:
		board.program.deploy(op)
		if op.has("kit"): return
	if op.get("entered",false):
		Talents.redeploy(board,op)
		return
	op["entered"] = true
	match op.skill_kind:
		"command": gain(op,1.,board.clock)
		"combat_drill":
			for team: Dictionary in board.teams:
				if not team.members.has(op): continue
				for ally: Dictionary in team.members:
					if ally.attack_module=="contact": ally["tactics_until"] = board.clock+4.
		"battle_chant": gain(op,15.,board.clock)
		"volcano": gain(op,board.rng.randi_range(1,3),board.clock)
		"barrier":
			gain(op,1.,board.clock)
			Talents.shield(board,op)
			_skill_pose(board,op)
			board.credit(op,"skills")
			if board.potential.active: board.potential.cast(op)
	if op.skill_kind == "heal_boost":
		var amount := _power(board,op)*0.6
		for team: Dictionary in board.teams:
			for i in team.members.size():
				_spray_heal(board,team.members[i],board._body(team,i),amount,op)


static func _spray_heal(board, ally: Dictionary, at: Vector2, amount: float, source := {}) -> void:
	if not board.program.can_receive(ally,ally if source.is_empty() else source): return
	amount=board.loadout.care(amount)
	board.loadout.overflow(board,ally,amount-maxf(0.,ally.hp_max-ally.hp))
	if ally.hp >= ally.hp_max:
		if ally.skill_kind=="soul_rend" and amount>0. and board.potential.active: board.potential.therapy(ally,ally,0.,amount,true)
		return
	var before: float = ally.hp
	ally.hp = minf(ally.hp_max,ally.hp+amount)
	board.credit(ally if source.is_empty() else source,"healing",ally.hp-before)
	if board.potential.active: board.potential.therapy(ally if source.is_empty() else source,ally,ally.hp-before,amount,true)
	board._fx("ring",at,at,HEAL,31.0,0.45)


static func gain(m: Dictionary, points: float, now: float) -> void:
	if m.casting or now < m.active_until or now < m.rest_until or m.sp_cost<=0: return
	if points>0.: points*=float(m.get("_drill_sp",1.))
	if m.has("kit"):
		if m.casts>=m.move.get("uses",999999) or m.deploy_casts>=m.move.get("deployUses",999999): return
		var total := minf(m.stock_limit,m.charge+m.carry+points/float(m.sp_cost))
		if absf(total-roundf(total))<.000001: total = roundf(total)
		m.charge = minf(1.,total)
		m.carry = maxf(0.,total-1.)
		return
	if m.skill_kind=="vault" and m.charges>=3: return
	var value: float = m.charge + points / float(m.sp_cost)
	if m.skill_kind=="vault":
		while value>=.999999 and m.charges<3:
			value = maxf(0.,value-1.)
			m.charges += 1
		m.charge = 1. if m.charges>=3 else value
	else:
		m.charge = 1.0 if value >= 0.999999 else value


static func _impact(m: Dictionary, now: float) -> void:
	if m.get("recovery","") in ["攻回","受击"]:
		gain(m,1.0,now)


# Only the ball crossing a contact boundary pays SP. Followers and projectiles
# may deal damage but cannot multiply the event.
static func contact_charge(board, team: Dictionary) -> void:
	if team.highland or team.members.is_empty() or team.recover>0.: return
	for op: Dictionary in team.members:
		_pay_contact(board,op)
	for post: Dictionary in board.teams:
		if not post.highland or post.members.is_empty(): continue
		var seated: Dictionary = post.members[0]
		if board._link_id(seated)==team.id: _pay_contact(board,seated)


static func _pay_contact(board, op: Dictionary) -> void:
	var before: float = op.charge
	_impact(op,board.clock)
	if board.potential.active and op.charge>before: board.potential.event("sp",op,{},{"val":(op.charge-before)*op.sp_cost,"kind":"contact"})


static func incoming(board, m: Dictionary, raw: float, arts := false) -> float:
	return board.program.incoming(m,raw,arts,{}) if board.program.enabled else Talents.incoming(board,m,raw,arts)


static func _power(board, m: Dictionary) -> float:
	var base_ := Talents.power(board,m)
	return base_*board.program.attack_bonus(m)+board.program.mod(m,"inspire") if board.program.enabled else base_


static func _skill_pose(board, m: Dictionary) -> void:
	m.pose_start = board.clock
	m.pose_lead = 0.0


static func _gesture(board, m: Dictionary, direction: Vector2) -> void:
	m.action_until = board.clock + 0.19
	m.aim = direction


# Keep the pose on the same side as the emitted wave even after a rebound.
static func _swing(board, m: Dictionary, facing: Vector2, skill: bool) -> void:
	m.swing_start = board.clock
	m["swing_facing"] = facing
	m["swing_skill"] = skill


static func contact(board, team: Dictionary, m: Dictionary, pos: Vector2, foe: Dictionary) -> void:
	if m.has("kit"):
		board.program.contact(m,pos,foe,team.get("contact_axis",team.facing))
		return
	if m.casting or m.attack_module!="contact" or foe.get("flying",false): return
	if board.clock<m.rest_until or foe.hp<=0.: return
	if board.program.enabled or not board.relics.is_empty(): board.program.meet_actor(m,foe)
	if board.clock<m.next_basic: return
	var active: bool = board.clock<m.active_until
	if active and m.skill_kind in ["silver_slash","arc_burst","wolf_spirit"]: return
	m.next_basic = board.clock + maxf(0.,m.interval/Talents.haste(board,m)-m.get("cut_seconds",0.))
	m.erase("cut_seconds")
	_apply_tuning(board,m)
	_gesture(board,m,pos.direction_to(foe.at))
	var tone: Color = board.TeamColors[team.id]
	if board.program.enabled and not active: board.program.ordinary(m)
	if m.skill_kind=="silver_slash": _swing(board,m,m.aim,false)
	else: board._fx("slash",pos,foe.at,tone,32.,.19)
	var batch: Dictionary = board.potential.push_round(m,foe,true,m.skill_kind=="vault" and m.get("charges",0)>0)
	var strong: bool=m.skill_kind=="vault" and m.charges>0
	if strong: board.credit(m,"skills")
	var power := _power(board,m)
	if m.tactics_until>board.clock:
		m.tactics_until = -1.
		power *= 1.1
	var tag := "直击"
	if strong:
		if m.charges==3: m.charge = 0.
		m.charges -= 1
		_skill_pose(board,m)
		_label(board,m,pos,AMBER)
		if board.potential.active: board.potential.cast(m)
		Talents.share_charge(board,team,m,1.)
		_blast(board,team,m,foe.at,1.5,power*1.6,"强力击")
		board.potential.pull_round(m,batch)
		return
	if active:
		match m.skill_kind:
			"combat_drill","heavy_blade": power *= 1.5
			"assault_order": power *= 1.4
			"reinforce": power *= 1.3
			"provoke": foe["taunt_serial"] = m._serial
			"twin_lance":
				power *= .8
				_queue(m,board.clock+.2,foe.at,"stab",power)
			"sharp_edge":
				power *= 1.7
				m["piercing"] = board.rng.randf()<.5
			"soul_rend":
				power *= 1.75
				tag = "术击"
	var before := float(foe.hp)
	board._damage(foe,power,m,team.id,tone,tag,pos)
	m["piercing"] = false
	if active and m.skill_kind=="soul_rend": _spray_heal(board,m,pos,(before-foe.hp)*.2)
	if foe.hp<=0. and m.cry_until>board.clock: board.gain_cost(1.)
	board.potential.pull_round(m,batch)


static func _reach(board, m: Dictionary) -> float:
	if m.has("post_id"): return PostRange.reach(board,m)
	match m.get("attack_module",""):
		"push_shot": return cell(board)
		"slow_cast","splash": return cell(board)*2.
		"mortar": return cell(board)*4.
		"flame": return cell(board)*5.
	return cell(board)*3.


static func jet_reach(board) -> float:
	return cell(board)*2.


static func _in_front(delta: Vector2, facing: Vector2, reach: float, half_width: float) -> bool:
	var distance := delta.dot(facing)
	return distance >= -0.001 and distance <= reach and absf(delta.cross(facing)) <= half_width


static func wants_cast(board, m: Dictionary, pos: Vector2, facing: Vector2) -> bool:
	if m.charge<1. or m.activation!="手动" or m.casting: return false
	if m.has("kit"): return board.program.legal(m,m.template,false)
	if m.attack_module=="heal": return not _patients(board,m,pos,facing,m.skill_kind=="enkephalin").is_empty()
	match m.skill_kind:
		"self_heal": return m.hp<m.hp_max
		"sword_rain": return not _within(board,pos,2.).is_empty()
		"water_push": return not _targets(board,m,pos,facing,true).is_empty()
		"volcano","gravity","destiny": return not _targets(board,m,pos,facing,true).is_empty()
	if m.attack_module!="contact": return not _target(board,m,pos,facing).is_empty()
	return not board.foes.is_empty()


static func _label(board, m: Dictionary, pos: Vector2, color: Color) -> void:
	board._fx("skill_name",pos,pos,color,0.0,0.8,str(m.skill).get_slice("·",0))


static func activate(board, team: Dictionary, m: Dictionary, pos: Vector2, facing: Vector2) -> void:
	if m.has("kit"):
		board.program.invoke(m)
		return
	if m.skill_kind=="self_heal" and m.hp>=m.hp_max:
		m.charge = 1.
		return
	m.charge = 0.0
	m.aim = facing
	m.last_pos = pos
	var trigger := _release.bind(board,team,m)
	m.casting = board.skill_show.stage(board,m,pos,_tone(m),trigger)
	if not m.casting: trigger.call()


static func _release(board, team: Dictionary, m: Dictionary) -> void:
	# A queued assist can finish its movement tick as the banner opens.
	var index: int = team.members.find(m)
	if index < 0: return
	var pos: Vector2 = board._body(team,index)
	var facing: Vector2 = team.facing
	if team.highland: facing = m.get("facing",facing)
	_skill_pose(board,m)
	board.credit(m,"skills")
	m.active_until = board.clock + m.duration
	if board.potential.active:
		var makes_ready: bool = m.skill_kind=="reinforce" and not board.recovering.is_empty() and board.recovering.back().ready_at<=board.clock+2.
		board.potential.event("cast",m,{},{"afford":makes_ready})
	if board.program.enabled: board.program.notify_skill(m)
	board.skill_show.accent(board,m.skill_kind,true)
	# Preserve the progress of any attack already in flight at activation.
	var rate := Talents.attack_speed(m,true)/Talents.attack_speed(m,false)
	m.next_basic = _ready(board.clock,maxf(0.,m.next_basic-board.clock),m.active_until,rate)
	_gesture(board,m,facing)
	match m.skill_kind:
		"silver_slash","arc_burst":
			m.next_sweep = board.clock
			if m.skill_kind == "arc_burst": m.rest_until = m.active_until + 1.5
			_sweep(board,team,m,pos,facing,true)
		"water_push":
			var span := PostRange.reach(board,m,true) if team.highland else jet_reach(board)
			_effect(board,"spray",pos,pos+facing*span,WATER,0.52,true)
			for foe: Dictionary in _targets(board,m,pos,facing,true):
				board._damage(foe,_power(board,m)*1.7,m,team.id,WATER,"高压水炮")
				if not foe.get("is_boss",false) and foe.kind != "boss" and foe.hp > 0.0:
					var force := 1.5 if Talents._on_field(board,"gravity",true) else 1.
					var old_at: Vector2 = foe.at
					board._push_foe(foe,pos,cell(board)*force)
					if board.potential.active: board.potential.displaced(m,foe,old_at,force)
		"swift_arts","heal_boost":
			_effect(board,m.skill_kind,pos,pos+facing*cell(board),CAST_COLORS[m.skill_kind],0.78,true)
		"self_heal":
			_spray_heal(board,m,pos,m.hp_max*.4)
		"barrier": Talents.shield(board,m)
		"red_eyes": Talents.weaken(board,m,true)
		"destiny": m.rest_until = m.active_until+3.
		"assault_order": Talents.share_charge(board,team,m,2.)
		"reinforce": _early_return(board,2.)
		"war_cry":
			for ally: Dictionary in team.members:
				if ally.get("class")=="先锋": ally["cry_until"] = m.active_until
			for tick in 3: _queue(m,board.clock+tick+1.,pos,"cost",1.)
		"sword_rain":
			_blast(board,team,m,pos,2.,_power(board,m)*1.35,"术击",true)
			_queue(m,board.clock+.15,pos,"rain",_power(board,m)*1.35)
			board.gain_cost(6.)
		"sunder":
			var foes := _targets(board,m,pos,facing)
			for foe: Dictionary in foes.slice(0,5):
				board._damage(foe,_power(board,m)*_air_bonus(m,foe)*1.5,m,team.id,AMBER,"速射",pos)
				foe["sunder_until"] = board.clock+4.
				board._fx("line",pos,foe.at,AMBER,6.,.19)
		"scorched_earth","volcano":
			m.left = 10 if m.skill_kind=="volcano" else 6
			m.next_pulse = board.clock
			_pulse(board,team,m,pos,facing)
		"gravity": m.next_basic = board.clock


static func _tone(m: Dictionary) -> Color:
	if CAST_COLORS.has(m.skill_kind): return CAST_COLORS[m.skill_kind]
	match m.attack_module:
		"heal": return HEAL
		"contact","ranged","mortar": return AMBER
	return ARTS


# A speed boost ends at the skill boundary even for a shot landing later.
static func _ready(now: float, work: float, until: float, rate: float) -> float:
	var accelerated := minf(work/rate,maxf(0.,until-now))
	return now+work-accelerated*(rate-1.)


static func _boss_radius(foe: Dictionary) -> float:
	return foe.radius if foe.get("is_boss",false) else 0.


# One attack clock per caster. Reacquire from the current position and heading
# on each ready swing. An empty arc does not spend the next attack.
static func _sweep(board, team: Dictionary, m: Dictionary, pos: Vector2, facing: Vector2, casting := false) -> void:
	m.aim = facing
	if board.clock + TIME_EPS < m.next_sweep: return
	var sword: bool = m.skill_kind == "silver_slash"
	var targets := []
	var reach := sweep_reach(board,sword)
	var limit := 6 if sword else 3
	for foe: Dictionary in board.foes:
		if foe.hp <= 0: continue
		var delta: Vector2 = foe.at-pos
		if sword:
			if not in_triangle(delta,facing,reach): continue
		elif not _in_front(delta,facing,reach,cell(board)*0.5): continue
		targets.append(foe)
	if targets.is_empty() and not casting: return
	var tone := ICE if sword else ARC
	if not casting: _skill_pose(board,m)
	_gesture(board,m,facing)
	if sword: _swing(board,m,facing,true)
	_effect(board,"fan" if sword else "electric",pos,pos+facing*reach,tone,0.52,casting)
	if not casting: board.skill_show.accent(board,m.skill_kind,false)
	if targets.is_empty(): return
	m.next_sweep = board.clock + (0.65 if sword else 0.70)
	if targets.size() > limit:
		targets.sort_custom(func(a,b): return pos.distance_squared_to(a.at) < pos.distance_squared_to(b.at))
		targets.resize(limit)
	var batch: Dictionary = board.potential.push_round(m,targets[0])
	for foe: Dictionary in targets:
		board._damage(foe,_power(board,m)*1.8,m,team.id,tone,m.skill)
		if not sword and board.rng.randf() < 0.2:
			foe["stun_until"] = board.clock + 0.5
			foe.locked = {}
	board.potential.pull_round(m,batch)


static func _command(board, m: Dictionary, pos: Vector2) -> void:
	if board.command_saved: return
	m.charge = 0.0
	if board.recovering.is_empty():
		board.command_saved = true
	else:
		_early_return(board,3.)
	_skill_pose(board,m)
	_label(board,m,pos,AMBER)
	board.credit(m,"skills")
	if board.potential.active: board.potential.cast(m)
	_effect(board,"command",pos,pos+Vector2.UP*cell(board),AMBER,0.50,true)
	board.skill_show.accent(board,m.skill_kind,false)


static func _early_return(board, seconds: float) -> void:
	if board.recovering.is_empty(): return
	var waiting: Dictionary = board.recovering.back()
	waiting.ready_at = maxf(board.clock,waiting.ready_at-seconds)
	board.recovering.sort_custom(func(a,b): return a.ready_at<b.ready_at)


static func _contains(board, m: Dictionary, pos: Vector2, facing: Vector2, foe: Dictionary, skill := false) -> bool:
	if foe.hp<=0. or board.program.status(foe,"sleep"): return false
	if foe.get("hidden",false) and not board.program.status(foe,"reveal") and not board.potential.scout(foe): return false
	if m.attack_module in ["push_shot","mortar"] and foe.get("flying",false): return false
	if skill and m.skill_kind=="scorched_earth" and foe.get("flying",false): return false
	if m.get("extended_throw",false) and not skill:
		var extra: float = cell(board)
		if _in_front(foe.at-pos,facing,_reach(board,m)+extra,extra*1.5): return true
	if m.has("post_id"):
		return PostRange.contains(board,m,pos,foe.at,_boss_radius(foe),skill)
	var line: bool = m.attack_module in ["push_shot","flame"]
	var reach := _reach(board,m)
	if skill:
		match m.skill_kind:
			"water_push": reach = jet_reach(board)
			"destiny": reach = cell(board)*3.
			"volcano","gravity": return pos.distance_to(foe.at)<=cell(board)*3.+_boss_radius(foe)
	return _in_front(foe.at-pos,facing,reach,cell(board)*(.5 if line else 1.5))


static func _score(board, m: Dictionary, foe: Dictionary) -> float:
	var score: float = board._threat_distance(foe)
	if m.attack_module=="ranged" and foe.get("flying",false): score -= 1000000.
	if m.skill_kind=="aimed_shot" and foe.ranged: score -= 2000000.
	return score


static func _targets(board, m: Dictionary, pos: Vector2, facing: Vector2, skill := false) -> Array:
	var targets := []
	for foe: Dictionary in board.foes:
		if _contains(board,m,pos,facing,foe,skill): targets.append(foe)
	targets.sort_custom(func(a,b): return _score(board,m,a)<_score(board,m,b))
	if board.potential.active: board.potential.choose(m,targets)
	return targets


static func _target(board, m: Dictionary, pos: Vector2, facing: Vector2) -> Dictionary:
	if board.potential.active and board.potential.hooks.has("aim"):
		var opts := _targets(board,m,pos,facing)
		return opts[0] if not opts.is_empty() else {}
	var result := {}
	var best := INF
	for foe: Dictionary in board.foes:
		if not _contains(board,m,pos,facing,foe): continue
		var score := _score(board,m,foe)
		if result.is_empty() or score<best:
			best = score
			result = foe
	return result


static func _patients(board, m: Dictionary, pos: Vector2, facing: Vector2, skill: bool) -> Array:
	var patients := []
	for team: Dictionary in board.teams:
		if team.recover>0.: continue
		for i in team.members.size():
			var ally: Dictionary = team.members[i]
			if ally.hp>=ally.hp_max or not board.program.can_receive(ally,m): continue
			var at: Vector2 = board._body(team,i)
			if m.has("post_id"):
				if not PostRange.contains(board,m,pos,at,0.,skill): continue
			elif not _in_front(at-pos,facing,cell(board)*3.,cell(board)*1.5): continue
			patients.append({"ally":ally,"at":at,"ratio":ally.hp/ally.hp_max})
	patients.sort_custom(func(a,b): return a.ratio<b.ratio)
	return patients


static func _within(board, center: Vector2, radius: float) -> Array:
	var targets := []
	var reach := cell(board)*radius
	for foe: Dictionary in board.foes:
		if foe.hp>0. and center.distance_to(foe.at)<=reach+_boss_radius(foe): targets.append(foe)
	return targets


static func _blast(board, team: Dictionary, m: Dictionary, center: Vector2, radius: float, power: float, tag: String, stun := false, ice := false) -> void:
	var tone := ARTS if tag=="术击" else AMBER
	if ice: tone = ICE
	var extent := minf(radius*cell(board),42.) if tag=="术击" else radius*cell(board)
	board._fx("arts_burst" if tag=="术击" else "ring",center,center,tone,extent,.28)
	for foe: Dictionary in _within(board,center,radius):
		if m.attack_module=="mortar" and foe.get("flying",false): continue
		board._damage(foe,power,m,team.id,tone,tag,center)
		if stun:
			foe["stun_until"] = board.clock+1.
			foe.locked = {}
		if ice: foe["ice_until"] = board.clock+.5


# Cell-locked follow-ups reacquire at the original impact point. Tracking
# arrows go through the board's projectile queue instead, and expire with
# their original target. Delays are all measured by the battle clock.
static func _queue(m: Dictionary, time: float, at: Vector2, kind: String, power: float) -> void:
	m.delayed.append({"time":time,"at":at,"kind":kind,"power":power})


static func _delayed(board, team: Dictionary, m: Dictionary) -> void:
	for i in range(m.delayed.size()-1,-1,-1):
		var job: Dictionary = m.delayed[i]
		if board.clock+TIME_EPS<job.time: continue
		m.delayed.remove_at(i)
		if job.has("batch"):
			job["member"] = m
			if not board.potential.resume(job): continue
		match job.kind:
			"cost": board.gain_cost(job.power)
			"rain":
				if board.potential.active: board.potential.event("pulse",m,{},{"kind":"rain","at":job.at,"val":job.power})
				_blast(board,team,m,job.at,2.,job.power,"术击",true)
			"ice": _blast(board,team,m,job.at,1.,job.power,"术击",false,true)
			"shuriken": _blast(board,team,m,job.at,1.,job.power,"速射")
			"stab":
				for foe: Dictionary in _within(board,job.at,.6):
					if foe.get("flying",false): continue
					board._damage(foe,job.power,m,team.id,AMBER,"强力击",job.at)
					break
		if job.has("batch"): board.potential.complete(job)


static func _pulse(board, team: Dictionary, m: Dictionary, pos: Vector2, facing: Vector2) -> void:
	if m.left<=0 or board.clock+TIME_EPS<m.next_pulse: return
	var volcano: bool = m.skill_kind=="volcano"
	m.left -= 1
	m.next_pulse += .5 if volcano else 1.
	var valid := _targets(board,m,pos,facing,true)
	if volcano:
		# Draw without replacement from the battle's own seeded RNG.
		for n in mini(3,valid.size()):
			var picked: Dictionary = valid.pop_at(board.rng.randi_range(0,valid.size()-1))
			_spell(board,team,m,pos,picked,_power(board,m)*1.2)
	else:
		for foe: Dictionary in valid:
			foe["burn_until"] = board.clock+1.
			_spell(board,team,m,pos,foe,_power(board,m)*1.1)
		if m.hp>0.: board._harm_member(team,m,m.hp_max*.02,false)


static func _spell(board, team: Dictionary, m: Dictionary, pos: Vector2, foe: Dictionary, power: float) -> void:
	board._fx("line",pos,foe.at,ARTS,6.,.22)
	board._fx("arts_burst",foe.at,foe.at,ARTS,21.,.31)
	board._damage(foe,power,m,team.id,ARTS,"术击",pos)


static func _auto_start(board, m: Dictionary, pos: Vector2) -> void:
	m.charge = 0.
	m.active_until = board.clock+m.duration
	if board.program.enabled: board.program.notify_skill(m)
	board.credit(m,"skills")
	if board.potential.active: board.potential.cast(m)
	_skill_pose(board,m)
	_label(board,m,pos,_tone(m))


static func _wolves(board, team: Dictionary, m: Dictionary, pos: Vector2, facing: Vector2) -> void:
	if board.clock<m.next_sweep: return
	var count := 0
	for foe: Dictionary in board.foes:
		if foe.hp<=0. or not _in_front(foe.at-pos,facing,cell(board)*2.,cell(board)*.5): continue
		_spell(board,team,m,pos,foe,_power(board,m)*1.5)
		count += 1
		if count==2: break
	if count>0:
		_gesture(board,m,facing)
		m.next_sweep = board.clock+.65


static func _air_bonus(m: Dictionary, foe: Dictionary) -> float:
	if foe.get("flying",false):
		if m.skill_kind=="twin_arrow": return 1.5
		if m.skill_kind=="sunder": return 1.2
	return 1.


static func _apply_tuning(board, m: Dictionary) -> void:
	if board.program.enabled and m.next_basic>board.clock and board.program.mod(m,"tune")>0. and board.program.stamp(m,"tuned",3.):
		m.next_basic=lerpf(board.clock,m.next_basic,.9)


static func _clock_attack(board, m: Dictionary, active: bool, foe: Dictionary = {}) -> void:
	var work := float(m.interval)+(.2 if m.skill_kind=="shuriken" else 0.)
	work /= Talents.attack_speed(m,false)*Talents.haste(board,m)
	if m.skill_kind=="overload":
		if m.last_enemy!=foe.id:
			m.last_enemy = foe.id
			m.same_hits = 0
		m.same_hits += 1
		if m.same_hits>=3:
			work *= .88
			m.same_hits = 0
	var rate := Talents.attack_speed(m,true)/Talents.attack_speed(m,false) if active else 1.
	m.next_basic = maxf(board.clock,_ready(board.clock,work,m.active_until,rate)-m.get("cut_seconds",0.))
	m.erase("cut_seconds")
	_apply_tuning(board,m)


static func _heal(board, m: Dictionary, pos: Vector2, facing: Vector2, active: bool) -> void:
	var multi: bool = m.skill_kind=="enkephalin"
	var patients := _patients(board,m,pos,facing,active and multi)
	if board.potential.active and m.skill_kind=="heal_boost":
		var box := {"kind":"spray","list":patients}
		board.potential.event("supply",m,{},box)
	if patients.is_empty(): return
	_clock_attack(board,m,active)
	_gesture(board,m,pos.direction_to(patients.front().at))
	var treated := []
	for patient: Dictionary in patients.slice(0,3 if multi else 1):
		var scale := 1.5 if active and not multi else 1.
		if m.skill_kind=="first_aid" and patient.ratio<.5: scale += .08
		var offered := _power(board,m)*scale
		if board.program.enabled: offered *= (1.+board.program.mod(patient.ally,"careIn")*.01)*(1.+board.program.mod(m,"care")*.01)
		if board.potential.active:
			var request := {"val":offered}
			board.potential.event("offer",m,{},request,patient.ally)
			offered = request.val
		var amount := minf(patient.ally.hp_max-patient.ally.hp,offered)
		if amount>0.: treated.append(patient.ally)
		patient.ally.hp += amount
		board.credit(m,"healing",amount)
		if board.potential.active: board.potential.therapy(m,patient.ally,amount,offered,true)
		if active: _effect(board,"heal_hit",pos,patient.at,HEAL,.40,false)
		else:
			board._fx("line",pos,patient.at,HEAL,5.,.32)
			board._fx("ring",patient.at,patient.at,HEAL,31.,.5)
		board._fx("hit",patient.at,patient.at,HEAL,0.,.6,"+"+str(snappedf(amount,.1)))
	if board.potential.active and not treated.is_empty(): board.potential.event("pulse",m,{},{"kind":"care","victims":treated,"n":treated.size()},treated[0])


static func _arrows(board, team: Dictionary, m: Dictionary, pos: Vector2, foe: Dictionary, power: float, active: bool, boosted: bool) -> void:
	power *= _air_bonus(m,foe)
	var count := 1
	if boosted:
		count = 2
		power *= 1.2 if m.skill_kind=="twin_arrow" else 1.4
	elif active and m.skill_kind=="overload":
		count = 5
		power *= .6
	elif active and m.skill_kind in ["aimed_shot","smoke"]:
		power *= 1.5
	if board.potential.volleys.get(m._serial,{}).get("twin",false): count = 2
	for n in count:
		board._queue_basic(team,m,pos,foe,"双发" if count==2 else "速射",power,AMBER,.12,n*(.07 if count==5 else .1))


static func _multicast(board, team: Dictionary, m: Dictionary, pos: Vector2, facing: Vector2, active: bool) -> void:
	var foes := _targets(board,m,pos,facing,active)
	if foes.is_empty(): return
	_clock_attack(board,m,active)
	_gesture(board,m,pos.direction_to(foes.front().at))
	var power := _power(board,m)
	match m.skill_kind:
		"destiny": power *= 1.7
		"gravity":
			power *= 1.4
			foes = foes.slice(0,5)
	var batch: Dictionary = board.potential.push_round(m,foes[0])
	for foe: Dictionary in foes:
		if m.skill_kind=="gravity": foe["halt_until"] = board.clock+.4
		_spell(board,team,m,pos,foe,power)
	board.potential.pull_round(m,batch)


static func advance(board, team: Dictionary, m: Dictionary, pos: Vector2, facing: Vector2, dt := 0.) -> void:
	if m.has("kit"):
		board.program.advance(m,team,pos,facing,dt)
		return
	m["last_pos"] = pos
	if m.casting: return
	var now: float = board.clock
	Talents.tick(board,m,dt)
	if not m.delayed.is_empty(): _delayed(board,team,m)
	if m.recovery=="自回":
		var step_sp: float = (team.travel/SP_DISTANCE)*(1.+board.program.mod(m,"charge")*.01 if board.program.enabled else 1.)
		if board.potential.active and board.potential.hooks.has("sp"): board.program.grant(m,step_sp)
		else: gain(m,step_sp,now)
	if m.skill_kind in ["wolf_spirit","overload"] and m.charge>=1.: _auto_start(board,m,pos)
	var active: bool = now+TIME_EPS<m.active_until
	if m.attack_module=="contact":
		if active and m.skill_kind in ["silver_slash","arc_burst"]: _sweep(board,team,m,pos,facing)
		elif active and m.skill_kind=="wolf_spirit": _wolves(board,team,m,pos,facing)
		elif m.skill_kind=="command" and m.charge>=1.: _command(board,m,pos)
		return
	if m.left>0:
		_pulse(board,team,m,pos,facing)
		return
	if active and m.skill_kind in ["volcano","scorched_earth"]: return
	if now+TIME_EPS<m.next_basic or (not active and now+TIME_EPS<m.rest_until): return
	if m.attack_module=="heal":
		_heal(board,m,pos,facing,active)
		return
	if m.skill_kind=="gravity" and not active: return
	if (active and m.skill_kind in ["gravity","destiny"]) or m.skill_kind=="scorched_earth":
		_multicast(board,team,m,pos,facing,active)
		return
	var foe := _target(board,m,pos,facing)
	if foe.is_empty(): return
	_clock_attack(board,m,active,foe)
	if board.program.enabled and not active: board.program.ordinary(m)
	_gesture(board,m,pos.direction_to(foe.at))
	var boosted: bool = m.activation=="自动" and m.recovery=="攻回" and m.charge>=1.
	if boosted: _auto_start(board,m,pos)
	var power := _power(board,m)
	var batch: Dictionary = board.potential.push_round(m,foe,false,boosted)
	match m.attack_module:
		"ranged": _arrows(board,team,m,pos,foe,power,active,boosted)
		"splash":
			board._fx("line",pos,foe.at,ARTS,6.,.22)
			_blast(board,team,m,foe.at,1.1 if m.skill_kind=="destiny" else 1.,power,"术击")
		"mortar":
			board._fx("bolt",pos,foe.at,ICE if active else AMBER,6.,.16)
			for i in (3 if active else 1):
				_queue(m,now+.16+.5*i,foe.at,"ice" if active else "shuriken",power*.45 if active else power)
				if board.potential.active: board.potential.attach(m.delayed.back(),m._serial)
		"arts","slow_cast":
			var quick: bool = active and m.skill_kind=="swift_arts"
			if m.attack_module=="slow_cast": foe["halt_until"] = now+.4
			if m.skill_kind=="red_eyes":
				foe["mist_until"] = now+1.
				if active: power *= 1.6
			if boosted or quick:
				_effect(board,"power_strike" if boosted else "swift_hit",pos,foe.at,ARTS,.50 if boosted else .40,boosted)
				board._damage(foe,power*(1.9 if boosted else 1.),m,team.id,ARTS,"强力法术" if boosted else "术击",pos)
			else: _spell(board,team,m,pos,foe,power)
		"push_shot":
			board._fx("spray",pos,foe.at,WATER,cell(board)*.45,.23)
			board._damage(foe,power,m,team.id,WATER,"水流")
			for other: Dictionary in board.foes:
				if other.id==foe.id or other.hp<=0. or other.get("flying",false): continue
				if other.at.distance_to(foe.at)<=cell(board)*.6:
					board._damage(other,power,m,team.id,WATER,"水流")
					break
	board.potential.pull_round(m,batch)
	if board.program.status(m,"misfire") and board.program.roll(m.misfire):
		m.rest_until=maxf(m.rest_until,now+.5)
