extends RefCounted
## One ledger per board. Entries store serial + deployment generation.
const Library := preload("res://battle/potential/library.gd")
const PLUS := 0.00001
var b
var p
var actors := {}
var hooks := {}
var methods := {}
var shields: Array[Dictionary] = []
var bonuses: Array[Dictionary] = []
var jobs: Array[Dictionary] = []
var volleys := {}
var echoes: Array[Dictionary] = []
var tally := {}
var successors := {}
var vanguards := {}
var active := false
var inside := false
var report := false
var inspect_changes := false
var elapsed := 0.
var last_glow := -100.
var sequence := 0


func reset(board) -> void:
	b = board
	p = board.program
	actors.clear()
	hooks.clear()
	methods.clear()
	shields.clear()
	bonuses.clear()
	jobs.clear()
	volleys.clear()
	tally.clear()
	successors.clear()
	vanguards.clear()
	echoes.clear()
	active = false
	inside = false
	elapsed = 0.
	last_glow = -100.
	sequence = 0
	for member in b.roster:
		if not member.get("trial_operator",false) or int(member.get("rank",1))<2: continue
		var spec: Array = Library.ACTORS.get(member.id,[])
		if spec.is_empty(): continue
		var rule = Library.GROUPS[int(spec[0])].new()
		rule.init(b,member,int(spec[1]))
		rule.recording = report
		rule.evidence = inspect_changes
		actors[member._serial] = rule
		for event in spec[2]:
			hooks.get_or_add(event,[]).append(rule)
		active = true


func feedback(owner: Dictionary, tier: int, center: Vector2) -> void:
	var key := str(owner.id)+"/"+str(tier)
	tally[key] = int(tally.get(key,0))+1
	p.note("talent",owner,tier)
	if b.clock-last_glow<.45: return
	last_glow = b.clock
	var tint: Color = [Color("#73D8C1"),Color("#86C2FF"),Color("#FFCE62")][tier-2]
	b._fx("ring",center,center,tint,p.unit_size*.53,.2)
	owner["potential_glow"] = b.clock+.42
	owner["potential_color"] = tint


func event(key: String, who: Dictionary, enemy: Dictionary = {}, box: Dictionary = {}, patient: Dictionary = {}, item: Dictionary = {}) -> void:
	if not active or inside: return
	var id := int(who.get("_serial",-1))
	var owner = actors.get(id)
	if key=="touch" and who.get("attack_module","")=="contact" and not enemy.is_empty():
		var branch_slot := int(who.get("group",-1))
		var statement: Dictionary = vanguards.get(branch_slot,{})
		if not statement.is_empty() and statement.id!=id:
			vanguards.erase(branch_slot)
			if statement.until>b.clock: enemy.halt_until=maxf(enemy.get("halt_until",0.),b.clock+.4)
	if key=="death":
		var relief := "return:"+str(who.get("group",-1))
		if successors.has(relief) and successors[relief]!=id:
			successors.erase(relief)
			box["rejoin"] = box.get("rejoin",0.)+4.
	if key=="deploy":
		event("reserve",who)
		who["visits"] = int(who.get("visits",0))+1
		if owner!=null: owner.entering()
		var slot := "relay:"+str(who.get("group",-1))
		if tally.has(slot) and tally[slot]!=id and who.get("sp_cost",0)>0:
			tally.erase(slot)
			p.grant(who,1.)
	if key=="cast":
		who["ability_stamp"] = int(who.get("ability_stamp",0))+1
		if owner!=null:
			owner.active_end = maxf(b.clock,who.get("active_until",b.clock))
			if not hooks.get(key,[]).has(owner):
				owner.per_cast.clear()
				owner.casts += 1
	if key=="finish" and owner!=null: owner.active_end = -1.
	if key=="shot" and owner!=null and not hooks.get(key,[]).has(owner):
		owner.shots.clear()
		owner.shot_count += 1
	if hooks.has(key):
		inside = true
		for watcher in hooks[key]:
			var follow_up: bool = key=="touch" and enemy.get("safety_owner",-1)==watcher.serial
			if not watcher.alive and key!="reserve" and not follow_up: continue
			if key in ["tick","aura"] and watcher.serial!=id: continue
			if watcher.serial!=id and watcher.m.hp<=0. and key!="reserve" and not follow_up: continue
			watcher.enter_event(key,who,enemy,patient,item,box)
		inside = false
	if owner!=null and not hooks.get(key,[]).has(owner):
		if key=="hit":
			owner.hit_count += 1
			owner.last_enemy = int(enemy.get("id",-1))
			owner.last_strike = b.clock
		if key=="hurt":
			owner.last_hurt = b.clock
			if not box.get("arts",false): owner.last_physical = b.clock
		if key=="heal": owner.last_patient = int(patient.get("_serial",-1))


func leave(who: Dictionary, manual := false) -> void:
	if not active: return
	var id: int = who._serial
	if actors.has(id) and actors[id].active_end>=0.: event("finish",who,{},{"early":true})
	event("leave",who,{},{"manual":manual})
	if actors.has(id): actors[id].alive = false
	for bucket in [bonuses,shields,jobs]:
		for i in range(bucket.size()-1,-1,-1):
			var entry: Dictionary = bucket[i]
			if entry.owner==id or entry.get("recipient",-1)==id: bucket.remove_at(i)
	volleys.erase(id)
	who.erase("doll_due")
	who.erase("joined_music")
	who.erase("potential_glow")
	who.erase("potential_color")


func shield(owner: Dictionary, v: Dictionary, amount: float, seconds: float, kind: String, count: int, percent := 100.) -> void:
	shields.append({"owner":owner._serial,"recipient":v._serial,"amount":amount,"until":b.clock+seconds,"kind":kind,
		"n":count,"percent":percent})
	p.note("guard",owner,amount)


func buff(owner: Dictionary, v: Dictionary, k: String, value: float, seconds: float, uses: int) -> void:
	for entry in bonuses:
		if entry.owner==owner._serial and entry.recipient==v._serial and entry.k==k:
			entry.value = maxf(value,entry.value) if entry.until>b.clock else value
			entry.until = b.clock+seconds
			entry.uses = uses
			p.field_step = 0.
			return
	bonuses.append({"owner":owner._serial,"recipient":v._serial,"k":k,"value":value,"until":b.clock+seconds,"uses":uses})
	p.field_step = 0.


func consume(v: Dictionary, keys: Array) -> void:
	for i in range(bonuses.size()-1,-1,-1):
		var c := bonuses[i]
		if c.recipient!=v._serial or c.uses<=0 or c.k not in keys: continue
		c.uses -= 1
		if c.uses<=0:
			bonuses.remove_at(i)
			p.field_step = 0.


func apply_auras() -> void:
	if not active or inside: return
	for i in range(bonuses.size()-1,-1,-1):
		var c := bonuses[i]
		if c.until<=b.clock+PLUS:
			bonuses.remove_at(i)
			continue
		if c.uses>0: continue
		var recipient: Dictionary = p.actor(c.recipient)
		if not recipient.is_empty(): p.add(recipient,c.k,c.value)
	for watcher in hooks.get("aura",[]):
		if not watcher.alive or watcher.m.hp<=0.: continue
		inside = true
		watcher.enter_event("aura",watcher.m,{},{},{},{})
		inside = false


func cast(who: Dictionary, amount := 0.) -> void:
	if not active: return
	var afford := false
	if amount>0.:
		for candidate: Dictionary in b.pending:
			var cost: int = b._price(candidate)
			if b.dp+.000001<cost and b.dp+amount+.000001>=cost:
				afford = true
				break
	event("cast",who,{},{"afford":afford,"val":amount})


func therapy(m: Dictionary, u: Dictionary, actual: float, offered: float, direct: bool) -> void:
	if not active or inside: return
	if actual<=0. and not direct and not m.get("kit",{}).has("surplus"): return
	event("heal" if direct else "cure",m,{},{"val":actual,"spill":maxf(0.,offered-actual),"before":u.hp-actual,"direct":direct},u)


func incoming(v: Dictionary, foe: Dictionary, amount: float, arts: bool, receipt := {}) -> float:
	if not active or inside or amount<=0.: return amount
	var box := {"val":amount,"arts":arts,"before":v.hp}
	event("incoming",v,foe,box)
	amount = maxf(0.,box.val)
	if box.get("dodge",false):
		receipt["avoided"]=true
		event("dodge",v,foe,box)
	for guard in shields.duplicate():
		if guard.until<=b.clock: shields.erase(guard); continue
		if guard.has("decay"):
			guard.amount = maxf(0.,guard.amount-(b.clock-guard.decay_start)*guard.decay)
			guard.decay_start = b.clock
		if amount<=0. or guard.recipient!=v._serial or guard.kind==("ph" if arts else "ar"): continue
		var absorbed := minf(amount*float(guard.percent)*.01,guard.amount)
		if guard.kind=="shell" and absorbed>=guard.amount-PLUS: absorbed = amount
		if absorbed<=0.: continue
		amount -= absorbed
		guard.amount -= absorbed
		guard.n -= 1
		var broke: bool = guard.n<=0 or guard.amount<=PLUS
		if broke: shields.erase(guard)
		var source: Dictionary = p.actor(guard.owner)
		event("block",source,foe,{"val":absorbed,"arts":arts,"broke":broke},v)
		b._fx("ring",p.position(v),p.position(v),Color("#a2eaff"),p.unit_size*.45,.17)
	consume(v,["guard","res"] if arts else ["guard","def","physical"])
	return maxf(0.,amount)


func lethal(v: Dictionary, foe: Dictionary, amount: float, arts: bool, hostile: bool) -> float:
	if not active or inside or v.hp<=0. or amount+PLUS<v.hp: return amount
	var box := {"val":amount,"arts":arts,"hostile":hostile,"before":v.hp}
	event("lethal",v,foe,box)
	return maxf(0.,box.val)


func choose(who: Dictionary, list: Array) -> void:
	if not active or inside or list.is_empty() or not hooks.has("aim"): return
	var box := {"list":list}
	event("aim",who,list[0],box)
	var target: Dictionary = box.get("target",{})
	if target.is_empty() or not list.has(target): return
	list.erase(target)
	list.push_front(target)


func push_round(who: Dictionary, foe: Dictionary, direct := false, boosted := false) -> Dictionary:
	if not active or inside: return {}
	var index: int = who.get("_serial",-1)
	sequence += 1
	var box := {"id":sequence,"direct":direct,"contact":direct,"boosted":boosted,"victims":[],"val":100.,"n":0,"kills":0,"start":b.clock,"generation":who.get("generation",-1),"outstanding":0,"main":foe.get("id",-1)}
	volleys[index] = box
	event("shot",who,foe,box)
	return box


func pull_round(who: Dictionary, box: Dictionary) -> void:
	if not active or inside or box.is_empty(): return
	var id: int = who.get("_serial",-1)
	if volleys.has(id) and is_same(volleys[id],box): volleys.erase(id)
	if box.outstanding>0: return
	var list: Array = box.victims
	box.n = list.size()
	event("volley",who,list.front() if not list.is_empty() else {},box)


func attach(job: Dictionary, index: int) -> void:
	if not active or inside or not volleys.has(index): return
	var batch: Dictionary = volleys[index]
	job["batch"] = batch
	job["arrow_id"] = batch.outstanding
	batch.outstanding += 1


func resume(job: Dictionary) -> bool:
	if not active or inside or not job.has("batch"): return false
	if job.batch.generation!=job.member.get("generation",-1) or not p.present(job.member): return false
	volleys[job.member._serial] = job.batch
	return true


func complete(job: Dictionary) -> void:
	if not active or inside or not job.has("batch"): return
	job.batch.outstanding -= 1
	if job.batch.generation!=job.member.get("generation",-1) or not p.present(job.member): return
	pull_round(job.member,job.batch)


func outgoing(who: Dictionary, foe: Dictionary, amount: float, kind: String, arts: bool) -> Dictionary:
	if inside or not active or who.is_empty() or not who.has("_serial"): return {}
	var shot: Dictionary = volleys.get(who._serial,{})
	var boost := 1.
	if not shot.is_empty():
		boost = float(shot.val)*.01
	var box := {"val":amount*boost,"kind":kind,"arts":arts,"before":foe.hp,
		"contact":shot.get("contact",kind in ["直击","强力击"]),"basic":not shot.is_empty(),"boosted":shot.get("boosted",false),"shot":shot}
	event("deal",who,foe,box)
	return box


func landed(who: Dictionary, foe: Dictionary, actual: float, box: Dictionary) -> void:
	if not active or inside or box.is_empty() or actual<=0.: return
	box.val = actual
	box["killed"] = foe.hp<=0.
	var shot: Dictionary = box.shot
	if not shot.is_empty():
		if not shot.victims.has(foe): shot.victims.append(foe)
		if box.killed: shot.kills += 1
	event("hit",who,foe,box)
	if box.get("contact",false) and (shot.is_empty() or shot.get("main",-1)==foe.id and not shot.has("touched")):
		shot["touched"] = true
		event("touch",who,foe,box)
	if box.killed: event("kill",who,foe,box)
	consume(who,["atk","haste","pierce","extra","amp"])


func later(owner: Dictionary, tier: int, t: float, action: String, v: Dictionary, value: float, detail: String, interval: float, ticks: int, replace: String, radius := 0.) -> void:
	if replace!="":
		for i in range(jobs.size()-1,-1,-1):
			var other := jobs[i]
			if other.owner==owner._serial and other.replace==replace: jobs.remove_at(i)
	jobs.append({"owner":owner._serial,"tier":tier,"at":b.clock+t,"action":action,"recipient":v.get("_serial",-1),
		"enemy":v.get("id",-1) if not v.has("_serial") else -1,"pos":p.position(v) if v.has("_serial") else v.get("at",p.position(owner)),
		"value":value,"detail":detail,"step":interval,"ticks":ticks,"replace":replace,"r":radius})


func _deliver() -> void:
	for job in jobs.duplicate():
		if job.at>b.clock+PLUS or not jobs.has(job): continue
		job.ticks -= 1
		if job.ticks<=0: jobs.erase(job)
		else: job.at += job.step
		var owner: Dictionary = p.actor(job.owner)
		if not p.present(owner) or not actors.has(job.owner): continue
		var handler = actors[job.owner]
		var recipient: Dictionary = p.actor(int(job.recipient))
		var victim: Dictionary = p.enemy(int(job.enemy))
		handler.tier = job.tier
		handler.now = b.clock
		handler.origin = p.position(owner)
		inside = true
		match job.action:
			"heal": handler.heal(recipient,job.value)
			"life": handler.life(recipient,job.value)
			"sp": handler.sp(recipient,job.value)
			"raw": handler.restore(recipient,job.value)
			"ph": handler.ph(victim,job.value)
			"ar": handler.ar(victim,job.value)
			"pure": handler.pure_hit(victim,job.value)
			"zone": handler.zone({"at":job.pos},job.r,job.value,job.detail)
			"state": handler.status(victim,job.detail,job.value)
			"expire": owner["exit_due"] = b.clock
			"pulse": handler.enter_event("timer",owner,victim,recipient,{},{"kind":job.detail,"val":job.value,"at":job.pos})
		inside = false


func retarget(job: Dictionary) -> Dictionary:
	if not active or inside or not job.has("batch") or job.get("arrow_id",0)<1: return {}
	var batch: Dictionary = job.batch
	if batch.kills<1 or not batch.get("retarget",false): return {}
	if job.member.get("generation",-1)!=batch.generation or not p.present(job.member): return {}
	var squad: Dictionary = p.team(job.member)
	var opts: Array = b.Operators._targets(b,job.member,p.position(job.member),job.member.get("facing",squad.facing))
	if batch.get("air_only",false): opts = opts.filter(func(v):return p.flying(v))
	if opts.is_empty(): return {}
	batch.retarget = false
	if batch.get("rest",false):
		var source: Vector2 = p.position(job.member)
		opts.sort_custom(func(left,right): return source.distance_squared_to(left.at)<source.distance_squared_to(right.at))
		for remaining: Dictionary in b.strikes:
			if is_same(remaining.get("batch",{}),batch):
				remaining.focus = opts[0].id
				remaining.target = opts[0].at
	event("retarget",job.member,opts[0],batch)
	job.focus = opts[0].id
	job.target = opts[0].at
	return opts[0]


func advance(dt: float) -> void:
	if not active: return
	if not jobs.is_empty(): _deliver()
	if b.assist and not b.paused and not b.ended:
		for unit in b.roster:
			if not unit.erase("auto_once") or not p.present(unit) or unit.charge<1.: continue
			if unit.has("kit"):
				if p.legal(unit,unit.template,true): p.invoke(unit,false)
			elif not b._auto_skill(unit):
				unit.charge = 0.
				b._skill_action(unit,p.position(unit),unit.group)
	else:
		for unit in b.roster: unit.erase("auto_once")
	if not echoes.is_empty():
		for echo in echoes.duplicate():
			if echo.until<=b.clock: echoes.erase(echo)
			else: reveal_echo(echo)
	for t: Dictionary in b.teams:
		if not t.highland: t["measure_walk"] = float(t.get("measure_walk",0.))+float(t.get("travel",0.))
	elapsed += dt
	if elapsed<.04999: return
	var step := elapsed
	elapsed = 0.
	for handler in actors.values():
		if not handler.alive: continue
		var owner: Dictionary = handler.m
		if owner.hp<=0.: continue
		if owner.get("doll_due",INF)<=b.clock:
			owner.erase("doll_due")
			p.lethal(owner,owner.hp+1.,true)
		if owner.get("exit_due",INF)<=b.clock:
			owner.erase("exit_due")
			b._harm_member(p.team(owner),owner,owner.hp+1.,false,{"exit":true})
			continue
		if handler.active_end>=0. and not owner.has("kit") and owner.active_until<=b.clock+PLUS: event("finish",owner)
		if not hooks.get("tick",[]).has(handler): continue
		inside = true
		handler.enter_event("tick",owner,{},{},{},{"dt":step})
		inside = false
	for t: Dictionary in b.teams: t["measure_walk"] = 0.


func displaced(who: Dictionary, enemy: Dictionary, old: Vector2, steps: float, pull := false, swept := []) -> void:
	if not active or inside or p.boss(enemy) or p.flying(enemy): return
	var distance: float = old.distance_to(enemy.at)/p.unit_size
	event("push",who,enemy,{"val":distance,"pull":pull,"wall":distance+.01<steps,"before_at":old,"swept":swept})


func scout(v: Dictionary) -> bool:
	if not active or not v.get("hidden",false): return false
	for rule in actors.values():
		var m_: Dictionary = rule.m
		if not rule.alive or not p.present(m_): continue
		var d: Vector2 = v.at-p.position(m_)
		if m_.get("detector_front",false):
			var heading: Vector2 = p.axis(m_)
			if d.dot(heading)>=0. and d.dot(heading)<=2.*p.unit_size+.001 and absf(d.cross(heading))<=p.unit_size*.5+.001: return true
		if not m_.get("eagle",false): continue
		if d.length()<=p.unit_size*2.+.001: return true
		if m_.active_until>b.clock and b.Operators.in_triangle(d,p.axis(m_),p.unit_size*3.): return true
	return false


func reveal_echo(e: Dictionary) -> void:
	for v in b.foes:
		if not p.real_foe(v): continue
		var off: Vector2 = (v.at-e.at)/p.unit_size
		var ahead := off.dot(e.face)
		var inside_line: bool = e.wide and ahead>=0. and ahead<=2. and absf(off.cross(e.face))<=.5
		if inside_line:
			p.apply(v,"snare",.09,25.)
		if inside_line or e.disc>b.clock and off.length()<=1.:
			p.apply(v,"reveal",.09)


func place_echo(m: Dictionary, at: Vector2, face: Vector2, wide: bool, disc: bool) -> void:
	for old in echoes.duplicate():
		if old.owner==m._serial: echoes.erase(old)
	var shadow := {"at":at,"face":face,"owner":m._serial,"wide":wide,
		"disc":b.clock+(3. if disc else 0.),"until":b.clock+(4. if wide else 3.)}
	echoes.append(shadow)
	reveal_echo(shadow)
	b._fx("ring",at,at,p.ink(m),p.unit_size,.35)


func music_link(who: Dictionary, target: Dictionary) -> bool:
	var member = actors.get(who.get("_serial",-1))
	if member==null or not member.alive or not who.get("joined_music",false): return false
	var point: Vector2 = p.position(who)
	for person: Dictionary in p.living():
		if is_same(who,person) or person.name not in p.MUJICA: continue
		var location: Vector2 = p.position(person)
		var cfg: Dictionary = p.profile(person)
		if not p.line_of(person,location,p.axis(person),target.at,cfg): continue
		if point.distance_to(location)<=p.unit_size*3.: return true
		for x in range(-3,4):
			for y in range(-3,4):
				var sample := point+Vector2(x,y)*float(p.unit_size)
				if sample.distance_to(point)<=p.unit_size*3. and p.line_of(person,location,p.axis(person),sample,cfg): return true
	return false


func loan_ready(member: Dictionary) -> bool:
	if not active or not hooks.has("castReady"): return false
	for rule in hooks.castReady:
		if rule.alive and rule.rank>=4 and rule.can_lend(member): return true
	return false


func attempt(v: Dictionary, stat: String) -> float:
	var amount := 0.
	for entry in bonuses:
		if entry.recipient==v._serial and entry.k==stat and entry.uses>0 and entry.until>b.clock:
			amount = maxf(amount,entry.value)
	if amount>0.: consume(v,[stat])
	return amount
