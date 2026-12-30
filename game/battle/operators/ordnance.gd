extends "res://battle/operators/support.gd"
## Timed damage, control, elemental thresholds and auxiliary attacks. All damage
## returns through the board so bosses, the fever meter and kill log see it.
const ELEMENTS := ["necro","burn","nerve","corrosion","mad","paralysis"]


func move_enemy(f: Dictionary, p: Vector2, steps: float, pull := false) -> void:
	if not real_foe(f) or boss(f) or flying(f) or not f.has("motion"): return
	var start: Vector2 = f.at
	if pull:
		b._push_foe(f,start+(start-p),minf(start.distance_to(p),unit_size*steps))
	elif f.get("motion","roam")!="roam" and f.has("target_goal"):
		b._push_foe(f,f.target_goal,unit_size*steps)
	else:
		b._push_foe(f,p,unit_size*steps)
	# Only voluntary movement contributes to pursuit. Forced steps use the push event.


func movement(f: Dictionary) -> float:
	var reduction := maxf(power_of(f,"snare"),mod(f,"slow"))
	if status(f,"cold"): reduction = maxf(reduction,30.)
	if status(f,"freeze") or status(f,"bind") or status(f,"sleep") or status(f,"lift") or status(f,"mercy") or status(f,"held") or status(f,"retreat"): return 0.
	return clampf(1.-reduction*.01,.05,1.)


func silence(f: Dictionary) -> bool:
	return (status(f,"silence") or status(f,"sleep") or status(f,"freeze") or status(f,"lift")) and not boss(f)


func attack_rate(f: Dictionary) -> float:
	var amount := maxf(power_of(f,"fatigue"),mod(f,"fatigue"))
	if f.has("contract_caster"):
		var owner := actor(f.contract_caster)
		if present(owner) and active(owner) and owner.activated==f.contract_stamp: amount = maxf(amount,30.)
	return maxf(.1,1.-amount*.01)


func fit_personal_tool(m: Dictionary) -> void:
	if m.get("tool_parts",0)<=0 or b.clock+EPS<m.tool_end: return
	m.tool_parts -= 1
	m.tool_end = b.clock+8.
	b._fx("ring",position(m),position(m),ink(m),unit_size*.38,.21)


func mitigate(foe: Dictionary, source: Dictionary, raw: float, arts: bool, armor: float) -> float:
	var d := profile(source)
	var vulnerability := maxf(mod(foe,"weak"),power_of(foe,"fragile"))
	if d.has("obelisk") and d.has("vulnerable") and status(foe,"held") and foe.get("tower_owner",-1)==source.get("_serial",-2):
		vulnerability = maxf(vulnerability,d.vulnerable)
	var multiplier := 1.+vulnerability*.01
	if arts:
		armor *= maxf(0.,1.-maxf(mod(foe,"res"),power_of(foe,"reduceRes"))*.01)
		if d.has("ignoreRes"): armor = maxf(0.,armor-d.ignoreRes)
		armor = maxf(0.,armor-power_of(foe,"flatRes")-float(source.get("ignore_magic",0.)))*(1.-mod(source,"musicMagic")*.01)
		multiplier *= 1.+maxf(mod(foe,"arts"),power_of(foe,"vulnArts"))*.01
		multiplier *= 1.+power_of(source,"boostMagic")*.01
		return maxf(1.,raw*multiplier*(1.-armor*.01))
	armor = maxf(0.,armor-power_of(foe,"shred")-power_of(foe,"stolen"))
	armor *= maxf(0.,1.-maxf(mod(foe,"armor"),power_of(foe,"reduceArmor"))*.01)
	var bypass: float = source.get("ignore_armor",0.)+mod(source,"musicPhys")
	if weight(foe)>=3: bypass += d.get("heavyPen",0.)
	if d.has("pierceAtk"): armor -= source.atk*d.pierceAtk*.01
	if d.has("repair") and not source.get("loaned_tool",false) and b.clock<source.get("tool_end",source.since+8.): armor -= d.repair
	armor = maxf(0.,armor*(1.-minf(100.,bypass)*.01))
	var floor_value := float(d.get("floor",0.))
	if floor_value>0. and line_of(source,position(source),axis(source),foe.at,{"line":2}): floor_value = 30.
	return maxf(maxf(1.,raw*floor_value*.01),(raw-armor)*multiplier)


func strike(m: Dictionary, f: Dictionary, raw: float, kind: String, p: Vector2, passed := {}) -> float:
	if not real_foe(f) or raw<=0. or m.is_empty(): return 0.
	var slot: int = m.get("group",-1)
	if slot<0 or slot>=b.teams.size(): return 0.
	var before: float = f.hp
	b._damage(f,raw,m,slot,ink(m),kind,p,true,passed)
	note(kind,m,before-f.hp)
	return maxf(0.,before-f.hp)


func burst(m: Dictionary, p: Vector2, r: float, raw: float, tag: String, stun := 0., ground := false, ignore := -1) -> void:
	b._fx("ring",p,p,ink(m),unit_size*r,.31)
	for f: Dictionary in within(p,r,ground):
		if f.id==ignore: continue
		strike(m,f,raw,tag,p)
		if stun>0.: freeze_action(f,stun)


func freeze_action(f: Dictionary, seconds: float, key := "stun") -> void:
	if boss(f) or seconds<=0. or f.get("unstoppable",false): return
	if key=="sleep" and not status(f,"sleep"):
		f["asleep_since"] = b.clock
		f["dream_due"] = b.clock+1.
		f.erase("relayed_t")
	apply(f,key,seconds)
	if key in ["lift","freeze","sleep","stun"]:
		f["stun_until"] = maxf(f.get("stun_until",0.),b.clock+seconds)
		f["locked"] = {}


func element(m: Dictionary, f: Dictionary, key: String, value: float) -> void:
	if value<=0. or not real_foe(f): return
	if b.potential.active:
		var charge := {"kind":key,"val":value}
		b.potential.event("element",m,f,charge)
		value = charge.val
	var slot := key+"_burst"
	if status(f,slot): return
	if key=="nerve" and m.get("kit",{}).has("splashNerve"): m.nerve_ids.get_or_add(f.id,b.clock+1.)
	var meter: Dictionary = f.get_or_add("elements",{})
	meter[key] = float(meter.get(key,0.))+value
	var need := clampf(float(f.hp_max)*.075,4.,26.) if f.has("hp_max") else 8.
	var link: Dictionary = {}
	if key=="paralysis":
		need = 3.
		for actor_ in living():
			if profile(actor_).has("paralyze") and position(actor_).distance_to(f.at)<=unit_size*3.+EPS:
				need = 2.
				link = actor_
				break
	if meter[key]+EPS<need: return
	var excess := floori(float(meter[key])-need+EPS)
	if excess>0 and not link.is_empty():
		var nearby: Array = within(f.at,1.5)
		nearby.erase(f)
		nearby.sort_custom(func(a,c): return f.at.distance_squared_to(a.at)<f.at.distance_squared_to(c.at))
		if not nearby.is_empty():
			for i in excess:
				var other: Dictionary = nearby.front() if i%2==0 else f
				if not real_foe(other): break
				b._fx("line",f.at,nearby[0].at,ink(link),4.,.21)
				strike(link,other,power(link),"元素",f.at)
	meter[key] = 0.
	apply(f,slot,3.)
	note("burst",m,value,key)
	var detonation := {"val":value,"kind":key,"result":power(m)*1.2}
	if b.potential.active: b.potential.event("burst",m,f,detonation)
	strike(m,f,detonation.result,"元素",position(m))
	if key=="burn": apply(f,"reduceRes",3.,20.)
	if key=="nerve" or key=="paralysis": freeze_action(f,.6)
	if key=="corrosion": apply(f,"reduceArmor",4.,25.)
	if key=="necro": apply(f,"weaken",3.,20.)
	if key=="mad": apply(f,"fragile",3.,20.)
	for u in living():
		var d := profile(u)
		if key=="burn" and d.has("flare"):
			strike(u,f,power(u)*d.flare*.01,"元素",position(u))
			heal(u,u,u.hp_max*.06,false)
			if active(u): u.ammo_left = mini(d.ammo,u.ammo_left+2)
		if key=="corrosion" and d.has("eruption") and u.ammo_left>0:
			b.program.consume(u,d,1)
			for j in 3: burst(u,f.at,1.,power(u)*d.eruption*.01,"速射")
			strike(u,f,power(u),"元素",position(u))
		if key=="nerve" and d.has("splashNerve"):
			u.nerve_ids.erase(f.id)
			if d.has("cage"):
				var found := false
				for lattice in devices:
					if lattice.owner==u._serial and lattice.kind=="cage" and lattice.at.distance_to(f.at)<unit_size*.4:
						lattice.until = u.active_until
						found = true
						break
				if not found: patch(u,"cage",f.at,1.,u.active_until-b.clock,{"icon":15})
		if key=="paralysis" and d.has("shake"):
			strike(u,f,power(u)*d.shake*.01,"元素",position(u))
			if roll(10.): meter[key] = 1.


func patch(m: Dictionary, kind: String, p: Vector2, r: float, seconds: float, details := {}) -> void:
	var obj := {"id":uid(),"owner":m._serial,"at":p,"kind":kind,"radius":r,"until":b.clock+seconds,"beat":b.clock}
	obj.merge(details,true)
	devices.append(obj)
	note(kind,m,r)
	if b.potential.active: b.potential.event("device",m,{},{"kind":kind,"val":seconds},{},obj)


func poison(m: Dictionary, f: Dictionary, d: Dictionary, actual: float) -> void:
	if not real_foe(f): return
	var pct := float(d.get("dot",0.))
	if d.has("bleeding") and not blocked(f): pct = d.bleeding
	if d.has("duelDot"): pct = d.duelDot
	if d.has("lost") and status(f,"necro_burst"): pct = d.lost
	if pct<=0.: return
	var dots: Dictionary = f.get_or_add("bleeds",{})
	var owner: int = m._serial
	var tag := "真击" if d.has("duelDot") else ("元素" if d.has("lost") else "术击")
	var until: float = m.active_until if d.has("cleanEnd") or d.has("duelDot") else b.clock+d.get("time",3.)
	if d.has("lost"): until = f.get("necro_burst_t",b.clock)
	var damage: float = power(m)*pct*.01
	if d.has("toxic") and shooter(f): damage *= 2.
	if not dots.has(owner) or dots[owner].until+EPS<b.clock:
		dots[owner] = {"power":damage,"next":b.clock+1.,"until":until,"count":1,"kind":tag}
	else:
		var dot: Dictionary = dots[owner]
		dot.until = until
		dot.power = damage
		dot.kind = tag
		dot.count = mini(int(d.get("stack",1)),dot.count+1)
	if d.has("stack") and d.has("slow"): apply(f,"snare",d.time,d.slow*dots[owner].count)
	if actual>0.: note("dot",m,pct)


func reaction(m: Dictionary, f: Dictionary, d: Dictionary, p: Vector2, amount: float, crit: bool, secondary: bool) -> void:
	if not real_foe(f): return
	var t := float(d.get("time",1.))
	var ok := roll(d.get("chance",100.))
	if d.has("stun") and ok: freeze_action(f,d.stun*(.5 if secondary and d.has("quakeGrow") else 1.))
	if d.has("bind") and ok:
		freeze_action(f,d.bind,"stun" if d.has("antiAir") and flying(f) else "bind")
	if d.has("sleep") and not status(f,"sleep") and not d.has("delay"): freeze_action(f,d.sleep,"sleep")
	if d.has("lift") and not flying(f): freeze_action(f,d.lift,"lift")
	if d.has("liftOther") and secondary and weight(f)<=3: freeze_action(f,d.liftOther,"lift")
	if d.has("silence") and not boss(f): apply(f,"silence",d.silence)
	if d.has("reveal"): apply(f,"reveal",t)
	if d.has("halt") and (not d.has("stock") or ok):
		f["halt_until"] = maxf(f.get("halt_until",0.),b.clock+d.halt)
		if d.has("analyse"): m.analysed = mini(18,m.analysed+1)
	if d.has("slow") and (not d.has("chance") or not d.has("field") or ok):
		var speed_loss := float(d.slow)
		if d.has("unlock"): speed_loss = minf(50.,speed_loss+power_of(f,"snare"))
		apply(f,"snare",t,speed_loss)
	if d.has("cold") and ok and not d.has("unit"):
		if status(f,"cold"): freeze_action(f,d.cold,"freeze")
		apply(f,"cold",d.cold)
	if d.has("vulnerable") and not d.has("obelisk"): apply(f,"fragile",t,d.vulnerable)
	if d.has("reduceArmor") and (not d.has("outpost") or not b.program.owned(m,"outpost").is_empty()): apply(f,"reduceArmor",t,d.reduceArmor)
	if d.has("reduceRes"): apply(f,"reduceRes",t,d.reduceRes)
	if d.has("weaken"): apply(f,"weaken",t,d.weaken)
	if d.has("fatigue"): apply(f,"fatigue",t,d.fatigue)
	if d.has("diceSlow"):
		f["contract_caster"] = m._serial
		f["contract_stamp"] = m.activated
	if d.has("shred"): apply(f,"shred",t,d.shred)
	if d.has("steal"):
		var steal := float(d.steal)*(2. if within(p,1.5).size()<=1 else 1.)
		apply(f,"fatigue",1.,steal)
		apply(m,"haste",1.,steal)
	if d.has("stealAtk") and not m.struck.has(f.id):
		freeze_action(f,1.,"bind")
		m.stolen_atk = minf(30.,m.stolen_atk+d.stealAtk)
		apply(f,"weaken",FAR,d.stealAtk)
	if d.has("stealDef"):
		m.stolen_def = minf(5.,m.stolen_def+1.)
		if d.has("feedHits"):
			var journey := int(team(m).get("flight_serial",0))
			var seen: Dictionary = m.get_or_add("fed_trip",{})
			if seen.get(f.id,-1)!=journey:
				seen[f.id]=journey
				grant(recipient(m,true),1.)
		apply(f,"stolen",m.active_until-b.clock,minf(5.,power_of(f,"stolen")+1.))
	if d.has("swipe"):
		m.stolen_speed = minf(60.,m.stolen_speed+d.swipe)
		apply(f,"fatigue",m.active_until-b.clock,minf(60.,power_of(f,"fatigue")+d.swipe))
	if d.has("sky") and flying(f): apply(f,"silence",1.)
	if d.has("outsideStun") and not in_field(m,f.at,m.kit) and roll(d.outsideStun): freeze_action(f,2.)
	if d.has("push") or d.has("pull"):
		var old_at: Vector2 = f.at
		var step: float = d.get("push",d.get("pull",0.))
		move_enemy(f,p,step,d.has("pull"))
		var swept := []
		if d.has("collide") and old_at.distance_to(f.at)>.01:
			for other in within(f.at,step+.5,true):
				if other.id==f.id: continue
				var closest := Geometry2D.get_closest_point_to_segment(other.at,old_at,f.at)
				if closest.distance_to(other.at)>unit_size*.5: continue
				freeze_action(other,.5)
				swept.append(other.id)
			for post: Vector2 in b.level.get("posts",[]):
				if post.distance_to(f.at)<unit_size*.8: freeze_action(f,1.5)
		if b.potential.active: b.potential.displaced(m,f,old_at,step,d.has("pull"),swept)
	if d.has("moving"): f["pursuit"] = {"expires":b.clock+t,"owner":m._serial,"hit":power(m)*d.moving*.01,"travel":f.get("travel",0.)}
	if d.has("rotate") and amount>0.:
		m["rotated"] = true
		match int(m.get("rotation",0))%3:
			0: f.halt_until = b.clock+1.
			1: freeze_action(f,1.,"bind")
			2: freeze_action(f,1.)
	if d.has("lot"):
		freeze_action(f,d.lot,["bind","stun","held"][b.rng.randi_range(0,2)])
	if d.has("markTarget"): apply(f,"focus",d.markTarget)
	if d.has("brand") and ratio(f)>.8: apply(f,"brand",2.,d.brand)
	if d.has("hunt") and not m.struck.has(f.id): apply(f,"hunt",3.)
	if d.has("breakArmor"): apply(f,"reduceArmor",3.,minf(25.,power_of(f,"reduceArmor")+d.breakArmor))
	if d.has("procSP") and roll(d.procSP): grant(m,1.)
	if d.has("crack") and roll(d.crack): apply(f,"crack",2.)
	if d.has("scorch") and roll(d.scorch):
		apply(f,"weaken",3.,15.)
		apply(f,"vulnArts",3.,20.)
		if d.has("spread"): f["burn_owner"] = m._serial
	if d.has("markHit") and m.window_hits.size()<4: m.window_hits[f.id] = true
	if d.has("drainHP") and not boss(f):
		var steal := minf(f.hp_max*.01,m.normal_hp*.25-m.stolen_hp)
		if steal>0.:
			m.stolen_hp += steal
			f.hp_max = maxf(1.,f.hp_max-steal)
			f.hp = minf(f.hp,f.hp_max)
	if d.has("trauma") and not secondary and d.has("traumaCount"): freeze_action(f,1.)
	if d.has("buildup"): m.pierce_stacks = mini(5,m.pierce_stacks+1)
	if crit and d.has("critWeak"): apply(f,"weaken",3.,d.critWeak)
	if crit and d.has("critStun"): freeze_action(f,d.critStun)
	if d.has("mire"): patch(m,"mire",f.at,1.,d.mire)
	if d.has("blaze"): patch(m,"blaze",f.at,1.,3.)
	if d.has("paint"): b.program.place_pet(m,f.at,{"petDmg":d.paint,"petLife":4.,"paint":true},1)
	if d.has("snowfield"): b.program.snow(m,f.at)
	if d.has("bombMark") and not m.get("posted",false) and not status(f,"remote") and real_foe(f):
		m["posted"] = true
		f["bomb_owner"] = m._serial
		apply(f,"remote",10.,d.bombMark)
	if d.has("quake"):
		if d.quake>=100: detonate_quake(m,f)
		else:
			apply(f,"aftershock",3.)
			f["quake_source"] = m._serial
			f["quake_generation"] = m.generation
			f["quake_chance"] = d.quake
	if d.has("marker") and not status(f,"nerve_burst"): add_note(m,f,d.marker)
	for key in ELEMENTS:
		if d.has(key):
			var value: float = (amount if key=="corrosion" or (key=="burn" and d.has("ember")) else power(m))*float(d[key])*.01
			element(m,f,key,value)
	if d.has("splashNerve"):
		for other in within(f.at,1.):
			if other.id!=f.id: element(m,other,"nerve",power(m)*d.splashNerve*.01)
	poison(m,f,d,amount)


func add_note(m: Dictionary, f: Dictionary, limit := 3) -> void:
	if not real_foe(f) or status(f,"nerve_burst"): return
	var count := int(f.get("marker",0))+1
	if count>=int(limit):
		element(m,f,"nerve",100.)
		count=0
	f["marker"]=count


func amount_for(m: Dictionary, f: Dictionary, d: Dictionary, p: Vector2, center: Vector2, secondary: bool, strength: float) -> float:
	var pct := float(d.get("dmg",100.))
	var dist := p.distance_to(f.at)/unit_size
	var held: bool = status(f,"bind") or f.get("stun_until",0.)>b.clock
	if d.has("stunned") and held: pct = d.stunned
	if d.has("alone") and m.get("selected_count",0)==1: pct = d.alone
	if d.has("still") and (movement(f)<EPS or not f.get("locked",{}).is_empty()): pct = d.still
	if d.has("aligned") and line_of(m,p,axis(m),f.at,{"line":3}): pct = d.aligned
	if d.has("center") and center.distance_to(f.at)<=.5*unit_size: pct = d.center
	if d.has("overfire") and phase(m)>.5: pct = d.overfire
	if d.has("execute") and ratio(f)<.5: pct = d.execute
	if d.has("frozenDmg") and status(f,"freeze"): pct = d.frozenDmg
	if d.has("close") and (dist<=1.5 or b.potential.volleys.get(m._serial,{}).get("close_range",false)): pct *= d.close*.01
	if d.has("antiAir") and flying(f): pct *= d.antiAir*.01
	if d.has("sky") and flying(f): pct *= d.sky*.01
	if d.has("growth"): pct += clampi(m.casts-1,0,3)*d.growth
	if d.has("ammoGrow"): pct += (d.ammo-m.ammo_left)*d.ammoGrow
	if d.has("build"): pct = lerpf(pct,d.build,phase(m))
	if d.has("step"): pct += d.step*m.beats
	if d.has("quakeGrow"): pct += d.quakeGrow*mini(m.swing_count,4)
	if d.has("drop"): pct = maxf(140.,pct-floorf(dist)*d.drop)
	if d.has("grow"): pct += minf(4.,dist)*d.grow
	if d.has("healthy") and ratio(m)>.5: pct = d.prime if ratio(m)>.8 else d.healthy
	if d.has("outside") and not in_field(m,f.at,m.kit): pct *= d.outside*.01
	if d.has("split") and ratio(m)>.5: pct *= 1.+d.split*.01
	if d.has("coach") and not b.potential.volleys.get(m._serial,{}).get("lock_power",false) and not (m.name=="苍苔" and (d.has("_skill") or b.potential.volleys.get(m._serial,{}).get("hammer",false))) and (m.get("unmet",-1)==f.id or m.meet.get(f.id,0.)<=b.clock): pct *= d.coach*.01
	if d.has("increment") and not d.get("paired",false): pct += mini(4,m.same_hits)*d.increment
	if d.has("focus"): pct *= 1.+mini(5,m.same_hits)*d.focus*.01
	if d.has("ember") and b.clock-m.last_hit>=3.: pct *= 1.+d.ember*.01
	if d.has("killLow") and ratio(f)<=.2: pct *= d.killLow*.01
	if d.has("crack") and status(f,"crack"): pct *= 1.4
	if d.has("sand") and near_device(m,f.at,1.): pct *= 1.+d.sand*.01
	if d.has("infected") and f.get("infected",f.get("kind","") in ["slime","walker","runner","crawler"]): pct *= d.infected*.01
	if d.has("brand") and status(f,"brand"): pct *= 1.+f.brand*.01
	if d.has("arrows") and m.get("arrow_left",0)>0: pct *= 1.15
	if d.has("rival") and ratio(f)>=ratio(m): pct += d.rival
	if d.has("secondary") and secondary: pct *= d.secondary*.01
	if blocked(f): pct *= 1.+mod(m,"engaged")*.01
	if status(f,"wanted") and m.name in LATERANO: pct *= 1.1
	if strength>=0.: pct = strength
	return pct


func hit(m: Dictionary, f: Dictionary, p: Vector2, d: Dictionary, center: Vector2, secondary := false, strength := -1., passed := {}) -> float:
	if not real_foe(f): return 0.
	if f.id!=m.last_enemy:
		m.last_enemy = f.id
		m.same_hits = 0
	if d.has("buildup") and b.clock-m.last_hit>=3.: m.pierce_stacks = 0
	var pct := amount_for(m,f,d,p,center,secondary,strength)
	var chance := float(d.get("crit",0.))
	if d.has("brokenCrit") and status(f,"reduceArmor"): chance = d.brokenCrit
	var crit: bool = d.critical_roll if d.has("critical_roll") else roll(chance)
	if crit: pct *= float(d.get("critPower",150.))*.01
	if d.has("armorShot") and (m.get("break_plate",false) or roll(d.armorShot)):
		m.erase("break_plate")
		apply(f,"reduceArmor",3.,15.)
		pct *= 1.5
	if d.has("drugs"):
		match b.rng.randi_range(0,3):
			0: heal(m,m,m.hp_max*.08,false,d)
			1: pct *= 1.5
			2: f["halt_until"] = b.clock+.5
			3: freeze_action(f,.4)
	if d.has("lotHit") and roll(d.lotHit):
		match b.rng.randi_range(0,2):
			0: freeze_action(f,.6)
			1: pct *= 1.9
			2: burst(m,f.at,1.,power(m),"速射",0.,true,f.id)
	var arts: bool = d.get("arts",false) and not d.get("physical",false)
	if m.name=="蚀清" and not active(m) and b.potential.volleys.get(m._serial,{}).get("val",0.)>=159.: arts = false
	if m.get("doll_hit",false) and m.doll_until>b.clock: arts = true
	var base := power(m)
	var raw := base*pct*.01
	var doubled := d.has("dualProc") and not d.has("cast") and roll(d.dualProc)
	if doubled: raw*=.65
	if m.name in ["夜半","渡桥"] and status(f,"pet_contact") and f.get("pet_serial",-1)==m._serial: raw *= 1.5
	if d.has("adaptive") and d.adaptive:
		arts = raw*(1.-float(f.get("res",0.))*.01)>raw-float(f.armor)
	var tag := "术击" if arts else ("直击" if m.attack_module=="contact" and not d.has("fire") and not d.has("pulse") else "速射")
	if d.has("pure"): tag = "真击"
	if d.has("convertElement"):
		var effect := "burn_burst" if d.has("ember") else ("necro_burst" if d.has("lost") else "nerve_burst")
		if status(f,effect): tag = "元素"
	if d.has("peel"): raw += minf(base,f.armor)*d.peel*.01
	if d.has("extraMax") and m.get("blade_charge",0.)>=100.: raw += base*.25
	var pen := float(d.get("pen",0.))
	if d.has("pierce") and (flying(f) or roll(50.)): pen += d.pierce
	if d.has("buildup"): pen += m.pierce_stacks*d.buildup
	if d.has("openingDmg") and m.last_hit<0. and (m.attack_module=="contact" or m.first_life): raw += base*d.openingDmg*.01
	if d.has("arrow") and flying(f): raw *= 1.05
	m["ignore_armor"] = pen
	if d.has("steal") and d.has("expel"): m["tracked"] = f.id
	var amount := 0.
	var prior_res: float = m.get("ignore_magic",0.)
	if d.has("chess_pen"): m["ignore_magic"] = prior_res+d.chess_pen
	if not d.get("unitOnly",false): amount = strike(m,f,raw,tag,p,passed)
	if d.has("chess_pen"): m["ignore_magic"] = prior_res
	m["ignore_armor"] = 0.
	var extra := float(d.get("mixed",0.))
	if d.has("sky") and flying(f): apply(f,"silence",1.)
	if d.has("hunt") and status(f,"hunt"): extra += d.hunt
	if d.has("gapArts") and (status(f,"bind") or f.get("halt_until",0.)>b.clock): extra += d.gapArts
	if d.has("weightHit"): extra += 35. if weight(f)<=3 else d.weightHit
	if d.has("heavy") and weight(f)>=3:
		extra += d.heavy
		apply(f,"snare",1.,50.)
	if d.has("pack") and near_device(m,f.at,1.): extra += d.pack
	if d.has("dream") and movement(f)==0. and not m.struck.has(f.id): extra += 15.
	if extra>0.: amount += strike(m,f,base*extra*.01,"术击",p)
	if d.has("extraPhys"): amount += strike(m,f,base*d.extraPhys*.01,"速射",p)
	if d.has("finish") and ratio(f)<.5: amount += strike(m,f,base*d.finish*.01,"速射",p)
	if d.has("freshHit") and (f.id in d.get("fresh_list",[])) and not d.get("followup",false): amount += strike(m,f,base*d.freshHit*.01,"速射",p)
	if d.has("onBurn") and status(f,"burn_burst"): amount += strike(m,f,base*d.onBurn*.01,"元素",p)
	if d.has("onNecro") and status(f,"necro_burst"): amount += strike(m,f,base*d.onNecro*.01,"元素",p)
	if d.has("onNerve") and status(f,"nerve_burst"): amount += strike(m,f,base*d.onNerve*.01,"元素",p)
	if d.has("boostBurn") and m.get("overcharged",false) and status(f,"burn_burst"): amount += strike(m,f,base*d.boostBurn*.01,"元素",p)
	if d.has("extraAir") and flying(f):
		if d.has("interdict"): apply(f,"snare",1.,40.)
		else: f["halt_until"] = b.clock+.5
	if d.has("unit"):
		var count := int(d.unit)
		if d.has("surge"): count = 1
		if d.has("wolfLead") and b.clock-m.since>=18.: count += 1
		var cap := 110.
		if d.has("overdrive") and phase(m)>.5: cap += d.overdrive
		if d.has("wolfLead") and b.clock-m.since>=6.: cap += 10.
		for i in count:
			var recipient := f
			if i==1 and m.has("second_unit"):
				var alternate := enemy(m.second_unit)
				if real_foe(alternate) and in_field(m,alternate.at,d): recipient = alternate
				else: m.erase("second_unit")
			var chain_hits: int = m.same_hits
			if m.name in ["耶拉","时隙"]:
				var tracks: Dictionary = m.get_or_add("unit_tracks",{})
				var slot: int = i if not d.has("surge") else maxi(0,m.tracks.find(recipient.id))
				chain_hits = tracks[slot][1]+1 if tracks.has(slot) and tracks[slot][0]==recipient.id else 0
				tracks[slot] = [recipient.id,chain_hits]
			var voltage := minf(cap,20.+chain_hits*15.)
			var origin := p+axis(m).orthogonal()*(i-1)*unit_size*.38
			b._fx("bolt",origin,recipient.at,ink(m),4.,.17)
			if b.potential.active and b.potential.hooks.has("pulse") and real_foe(recipient):
				var unit := {"kind":"unit","index":i,"val":raw*voltage*.01}
				b.potential.event("pulse",m,recipient,unit)
				if m.get("relay_cut",false) and active(m) and d.has("overdrive"):
					b.program.pending_hit(m,origin,recipient,{},.17,"current",unit.val)
				else: amount += strike(m,recipient,unit.val,"术击",origin)
			else: amount += strike(m,recipient,raw*voltage*.01,"术击",origin)
			if d.has("stun") and roll(d.get("chance",100)): freeze_action(recipient,d.stun)
			if d.has("cold") and real_foe(recipient) and roll(d.get("chance",100)):
				if status(recipient,"cold"): freeze_action(recipient,d.cold,"freeze")
				apply(recipient,"cold",d.cold)
				if b.potential.active: b.potential.event("pulse",m,recipient,{"kind":"flake","index":i,"iced":status(recipient,"freeze")})
			if d.has("wolfLead") and b.clock-m.since>=12.: apply(recipient,"silence",1.)
	if d.has("leech") and amount>0.:
		var opts := triage(m,p,axis(m),{"radius":1.} if m.attack_module=="contact" else d)
		if not opts.is_empty(): heal(m,opts[0],amount*d.leech*.01,true,d)
	if d.has("hitDP") and amount>0.: b.gain_cost(d.hitDP)
	if d.has("recoil") and amount>0. and m.doll_until<=b.clock:
		m["recoiling"]=true
		b._harm_member(team(m),m,m.hp_max*d.recoil*.01,false,{"recoil":true},true)
		m.erase("recoiling")
	if d.has("sacrifice") and m.get("doll_until",0.)<=b.clock:
		var was_hp: float = m.hp
		m.hp = maxf(1.,m.hp*(1.-d.sacrifice*.01))
		if was_hp>m.hp and b.potential.active: b.potential.event("resource",m,{},{"kind":"sacrifice","val":was_hp-m.hp})
	if d.has("rotate") or amount>0. or d.has("push") or d.has("pull") or d.has("halt") or d.has("reveal") or d.has("moving"):
		reaction(m,f,d,p,amount,crit,secondary)
	if crit and b.potential.active: b.potential.event("critical",m,f,{"val":amount,"kind":tag,"secondary":secondary})
	if d.has("critCleave") and crit and not secondary:
		for u in within(f.at,1.,true):
			if u.id==f.id: continue
			strike(m,u,base*d.critCleave*.01,"直击",p)
			break
	if d.has("echoGun") and not secondary and roll(d.echoGun+(d.ammo-m.ammo_left)*3 if d.has("ammo") else d.echoGun): strike(m,f,raw,tag,p)
	if d.has("repeat") and roll(d.repeat):
		var repeated := strike(m,f,raw,tag,p)
		if repeated>0. and b.potential.active: b.potential.event("next",m,f,{"kind":"repeat","val":repeated})
	if d.has("dualProc") and not d.has("cast") and raw>0. and amount>0. and doubled:
		var second := strike(m,f,raw,tag,p)
		if second>0. and b.potential.active: b.potential.event("next",m,f,{"kind":"double","val":second})
	if d.has("overload") and m.get("overcharged",false):
		var depth: int = m.stacks.get(f.id,0)
		if depth>0: strike(m,f,raw*depth*.1,"术击",p)
		m.stacks[f.id] = mini(5,depth+1)
	if d.has("accumulate") and not secondary: m["strain_count"] = mini(m.get("strain_count",0)+1,5)
	if d.has("firstSP") and amount>0. and not m.get("confessed",false):
		m["confessed"]=true
		grant(m,d.firstSP)
	if d.has("forge") and amount>0. and not m.struck.has(f.id): m.eq = mini(5,m.eq+1)
	if d.has("meet") and amount>0. and not m.struck.has(f.id):
		var n: int = m.struck.size()+1
		if (d.meet==2 and n==2) or (d.meet==3 and n<=3):
			f.halt_until = maxf(f.get("halt_until",0.),b.clock+(.4 if d.meet==2 else .3))
			if b.potential.active: b.potential.event("pulse",m,f,{"kind":"rookie","n":n})
	if b.potential.active: b.potential.event("status",m,f,{"val":amount,"kind":tag,"critical":crit,"secondary":secondary})
	if not d.get("paired",false) or not d.get("followup",false): m.same_hits += 1
	m.last_hit = b.clock
	if amount>0. or not d.has("meet"): m.struck[f.id] = b.clock
	if active(m):
		m.valid_hits += 1
		if d.has("finalHit"): m.window_hits[f.id] = true
	note("hit",m,amount,str(f.id))
	return amount


func periodic_damage() -> void:
	for f: Dictionary in b.foes:
		if not real_foe(f): continue
		var dots: Dictionary = f.get("bleeds",{})
		for id in dots.keys():
			var dot: Dictionary = dots[id]
			if dot.next<=b.clock+EPS and dot.next<=dot.until+EPS:
				dot.next += 1.
				strike(actor(id),f,dot.power*dot.count,dot.kind,f.at)
				if f.hp<=0. and b.potential.active: b.potential.event("exec",actor(id),f,{"kind":"dot","after":dot})
			if b.clock>=dot.until-EPS: dots.erase(id)
		var chase: Dictionary = f.get("pursuit",{})
		if not chase.is_empty() and b.clock<=chase.expires:
			var steps := floori((float(f.get("travel",0.))-chase.travel)/unit_size)
			if steps>0:
				chase.travel += steps*unit_size
				strike(actor(chase.owner),f,chase.hit*steps,"真击",f.at)
		if f.has("mercy_id") and not status(f,"mercy"):
			var old := int(f.mercy_id)
			f.erase("mercy_id")
			strike(actor(old),f,2.,"真击",f.at)
			if b.potential.active and f.hp<=0.: b.potential.event("exec",actor(old),f,{"kind":"mercy"})
		if f.has("asleep_since"):
			var due: float = f.get("dream_due",f.asleep_since+1.)
			if due<=b.clock+EPS and due<=f.get("sleep_t",b.clock)+EPS:
				f["dream_due"] = due+1.
				for doctor in living():
					if doctor.get("kit",{}).has("dream"): strike(doctor,f,power(doctor)*doctor.kit.dream*.01,"术击",position(doctor))
			if f.has("asleep_since") and not status(f,"sleep"): wake_dream(f)
		if f.has("landing") and not status(f,"lift"):
			var owner := actor(f.landing)
			f.erase("landing")
			if not owner.is_empty(): burst(owner,f.at,1.,power(owner)*2.,"术击")
		if f.has("lift_t") and not status(f,"lift"):
			f.erase("lift_t")
			for m in living():
				if profile(m).has("fall") and in_field(m,f.at,profile(m)): strike(m,f,power(m)*.8,"术击",position(m))


# Retain the per-shot dictionary for returning projectiles. Instant shots
# receive their own dictionary even if several cels land on the same frame.
func flame_crossing(f: Dictionary, p: Vector2, dest: Vector2, passed: Dictionary) -> void:
	if walls.is_empty() or p==dest or not real_foe(f): return
	for w in walls:
		if passed.has(w.stamp) or w.until<=b.clock: continue
		var near := (p-Vector2(w.at)).dot(w.axis)
		var far := (dest-Vector2(w.at)).dot(w.axis)
		if near*far>0. or is_equal_approx(near,far): continue
		var u := actor(w.owner)
		if not present(u): continue
		passed[w.stamp] = true
		var crossing := p.lerp(dest,near/(near-far))
		b._fx("ring",crossing,crossing,Color("#ffae3f"),unit_size*.29,.21)
		note("through_wall",u,power(u)*.07)
		element(u,f,"burn",power(u)*.07)


func suffer_element(m: Dictionary, key: String, amount: float, foe: Dictionary = {}, element_kind := "", terrain := false) -> float:
	if not present(m) or amount<=0.: return 0.
	var d := profile(m)
	var factor := maxf(0.,1.-float(d.get("elementGuard",0.))*.01)
	var applied := amount*factor*maxf(0.,1.-mod(m,"element")*.01)
	applied*=maxf(0.,1.-float(b.loadout.squad.get("element_guard",0.))*.01)
	if b.potential.active:
		var box := {"val":applied,"kind":"ailment","key":key,"element":element_kind if element_kind!="" else key,"terrain":terrain}
		b.potential.event("resource",m,foe,box)
		applied = maxf(0.,box.val)
	if applied>0. and b.loadout.squad.has("hurt_sp"): grant(m,b.loadout.squad.hurt_sp)
	m[key] = float(m.get(key,0.))+applied
	if key=="strain" and element_kind!="" and m[key]>=m.hp_max-EPS:
		m[key]=0.
		apply(m,element_kind+"_burst",3.)
		apply(m,"burst_active",3.)
		if b.potential.active: b.potential.event("resource",m,foe,{"kind":"burst","element":element_kind,"val":applied})
	note("ailment",m,applied,key)
	return applied


func detonate_quake(m: Dictionary, f: Dictionary) -> void:
	if quake_running: return
	f["aftershock_t"] = 0.
	quake_running = true
	burst(m,f.at,1.,power(m),"速射",.5)
	quake_running = false


func wake_dream(f: Dictionary) -> void:
	if not f.has("asleep_since"): return
	var elapsed := maxf(0.,minf(b.clock,f.get("sleep_t",b.clock))-float(f.asleep_since))
	f.erase("asleep_since")
	f.erase("dream_due")
	f["awaking_t"] = b.clock+.55
	for u in living():
		if not profile(u).has("wake"): continue
		if real_foe(f): strike(u,f,power(u)*minf(2.5,elapsed),"术击",position(u))
		if status(f,"relayed"): continue
		for other in within(f.at,1.):
			if f.id==other.id or status(other,"sleep") or boss(other) or other.get("unstoppable",false): continue
			freeze_action(other,1.,"sleep")
			apply(other,"relayed",2.)
			break
