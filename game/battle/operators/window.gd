extends "res://battle/operators/opener.gd"
## Clocked attacks and spatial fields. Expiry is exclusive for a train that
## starts on frame zero, inclusive for an effect that starts one beat later.

func field_wave(m: Dictionary, d: Dictionary, p: Vector2) -> void:
	var center: Vector2 = m.site
	var r := float(d.r)
	var options := within(center,r,d.get("ground",false))
	if m.has("cut_ids"): options = options.filter(func(v): return not m.cut_ids.has(v.id))
	if d.has("random") and not options.is_empty(): options = [pick(options)]
	if d.has("n") and d.has("offset"): options = options.slice(0,int(d.n))
	for foe in options:
		if d.has("chain"): chain(m,center,foe,d)
		elif d.get("dmg",0.)>0.: hit(m,foe,center,d,center)
		else:
			apply(foe,"reduceArmor",d.tick+.02,d.get("reduceArmor",0))
			apply(foe,"weaken",d.tick+.02,d.get("weaken",0))
		if d.has("vortex"):
			var was: Vector2 = foe.at
			move_enemy(foe,center,d.vortex,true)
			if b.potential.active: b.potential.displaced(m,foe,was,d.vortex,true)
	if d.has("fieldHeal"):
		for u in living():
			if position(u).distance_to(center)<=unit_size*r: heal(m,u,power(m)*d.fieldHeal*.01)
	if d.tick>=.4 or m.beats%3==0: b._fx("ring",center,center,ink(m),r*unit_size,.34)
	note("field",m,float(options.size()))
	if b.potential.active: b.potential.event("pulse",m,{},{"kind":"field","at":center,"victims":options,"n":options.size()})


func pulse(m: Dictionary, d: Dictionary, p: Vector2, f: Vector2) -> void:
	if d.has("fixed"): p = m.fixed_origin
	if d.has("twins"):
		for u in [m,actor(m.get("twin_id",-1))]:
			if present(u): burst(m,position(u),1.,power(m)*d.dmg*.01,"术击")
		return
	if d.has("tidePulse"):
		for e in owned(m,"tide"): burst(m,e.at,d.radius,power(m)*d.dmg*.01,"真击")
	if d.has("randomCare"):
		var party := triage(m,p,f,d)
		if not party.is_empty():
			var patient := actor(m.get("preferred_patient",-1))
			m.erase("preferred_patient")
			heal(m,patient if party.has(patient) else pick(party),power(m)*d.randomCare*.01)
	if d.has("storm"):
		var rows := 13 if phase(m)+EPS>=.5 else 5
		var visited := {}
		var fired := {}
		var foes := targets(m,p,f,{"line":5,"width":rows})
		foes.sort_custom(func(x,y): return p.distance_to(x.at)<p.distance_to(y.at))
		for first in foes:
			if not real_foe(first): continue
			var row := roundi((first.at-p).dot(f.orthogonal())/unit_size)
			if fired.has(row): continue
			fired[row] = true
			b._fx("bolt",p+f.orthogonal()*row*unit_size,first.at,ink(m),7.,.18)
			for u in within(first.at,d.r):
				hit(m,u,p,d,first.at,false,15. if visited.has(u.id) else 100.)
				visited[u.id] = true
		return
	if d.has("anchor"):
		volley(m,m.site,f,{"n":2,"radius":1.,"ground":true,"dmg":100,"contact":true})
		return
	if d.has("barrage"):
		if m.beats>=d.barrage: return
		var options := within(p,d.radius)
		if not options.is_empty():
			var u: Dictionary = pick(options)
			var v := d.duplicate()
			v.erase("lift")
			b._fx("bolt",p,u.at,ink(m),4.,.18)
			area_hit(m,p,u.at,v,u.id)
		else: m.next_skill = FAR
		return
	if d.has("duelist"):
		var rival := {} if m.tracks.is_empty() else enemy(m.tracks.front())
		if rival.is_empty():
			if b.clock+EPS<float(m.get("duel_retry",0.)): return
			rival = choose_duel(m,d)
		if not rival.is_empty():
			freeze_action(rival,d.tick+.05,"bind")
			volley(m,position(m),f,d,rival)
			if not real_foe(rival):
				m.tracks.clear()
				if heavy(rival): choose_duel(m,d)
				else: m["duel_retry"] = b.clock+1.
		return
	if d.has("dash"):
		if m.range_left<=EPS: return
		var next: Vector2 = m.stand+Vector2(m.bearing)*unit_size*.5
		if not safe_position(next,m.stand).is_equal_approx(next):
			m.range_left = 0.
			return
		b._fx("slash",m.stand,next,ink(m),unit_size*.75,.1)
		m.stand = next
		m.hops += 1
		m.range_left -= .5
		for u in within(next,d.r):
			if not m.dash_hits.has(u.id) and m.hops+m.range_left*2.<10:
				m.range_left += .5
				m.dash_hits[u.id] = true
			hit(m,u,next,d,next)
		return
	if d.has("chant"):
		if m.mana_left>=d.chant:
			m.mana_left -= d.chant
			var stun := 0.
			for post: Vector2 in b.level.posts:
				if post.distance_to(m.site)<=unit_size*d.r: stun = 1.
			burst(m,m.site,d.r,power(m)*d.dmg*.01,"术击",stun)
		else: b.program.finish(m)
		return
	if d.has("triangle"):
		var vertices: Array = m.get("vials",[])
		for i in vertices.size():
			var point: Vector2 = vertices[i]
			b._fx("ring",point,point,ink(m),unit_size if vertices.size()<3 else unit_size*.36,.48)
			if vertices.size()>=2: b._fx("line",point,vertices[(i+1)%vertices.size()],ink(m),4.,.58)
		for rival in b.foes:
			if not real_foe(rival) or not in_vials(m,rival.at): continue
			var charged: bool = b.clock-float(m.exposure.get(rival.id,b.clock))+EPS>=3.
			strike(m,rival,power(m)*(1.5 if charged else 1.),"术击",p)
		return
	if d.has("water"):
		for u in targets(m,p,f,{"ground":true,"_skill":true}):
			apply(u,"snare",1.05,d.slow)
			strike(m,u,power(m)*d.water*.01,"术击",p)
		return
	if d.has("mark"):
		var list := targets(m,p,f,m.kit)
		if not list.is_empty():
			var selected: Dictionary = list[m.marks.size()%list.size()]
			m.marks.append({"target":selected.id,"point":selected.at})
			b._fx("ring",selected.at,selected.at,ink(m),unit_size*.52,.43)
			b.program.consume(m,d)
		return
	if d.has("play"):
		if not b.assist and not b.demo_playback: return
		var options := targets(m,p,f,d)
		if not options.is_empty(): b.program.place_stones(m,options[0].at)
		return
	if d.has("lead") and m.beats>0: return
	if d.has("qi") and not m.tracks.is_empty() and enemy(m.tracks.front()).is_empty():
		b.program.finish(m)
		return
	if volley(m,p,f,d):
		if d.has("arrows") and m.arrow_left>0: m.arrow_left -= 1
		m.swing_count += 1
		note("pulse",m)


func wolf_wave(m: Dictionary, d: Dictionary, dt: float) -> void:
	var used := {}
	var affected := {}
	for e in owned(m,"wolf"):
		var list := targets(m,e.at,axis(m),{"global":true,"pick":"near"})
		if list.is_empty(): break
		if b.potential.active: b.potential.event("focus",m,list[0],{"kind":"wolf","list":list},{},e)
		var u: Dictionary = list[0]
		for option in list:
			if not used.has(option.id):
				u = option
				break
		used[u.id] = true
		e.at = e.at.move_toward(u.at,dt*unit_size*6.)
		if e.at.distance_to(u.at)>.5*unit_size: continue
		if e.track!=u.id:
			e.track = u.id
			if not boss(u): apply(u,"fear",1.)
			if b.potential.active: b.potential.event("pulse",m,u,{"kind":"wolf"},{},e)
		for target in within(e.at,1.):
			apply(target,"snare",.25,d.slow)
			if not affected.has(target.id) and stamp(target,"wolf_"+str(m._serial),1.):
				affected[target.id] = true
				strike(m,target,power(m)*d.dmg*.01,"术击",e.at)


func step_fields(m: Dictionary, d: Dictionary, p: Vector2, f: Vector2, dt: float) -> void:
	if d.has("wolves"): wolf_wave(m,d,dt)
	if d.has("triangle"):
		place_vials(m)
		for rival in b.foes:
			if not real_foe(rival) or not in_vials(m,rival.at):
				m.exposure.erase(rival.id)
				continue
			var start: float = m.exposure.get_or_add(rival.id,b.clock)
			var amount := 20. if b.clock-start+EPS>=3. else 10.
			for stat in ["weaken","reduceArmor","reduceRes"]: apply(rival,stat,.08,amount)
	if d.has("belt"):
		var origin: Vector2 = m.fixed_origin
		for u in targets(m,origin,m.bearing,{"line":d.belt,"ground":true}):
			if weight(u)<=4 and not blocked(u): move_enemy(u,origin,d.pull*dt,true)
			if status(u,"corrosion_burst"): apply(u,"reduceArmor",.2,20.)
			if stamp(u,"belt_"+str(m._serial),1.): strike(m,u,power(m)*.33,"速射",origin)
	if d.has("wave") and b.clock<m.wave_time:
		var old: Vector2 = m.wave_at
		var next := old+Vector2(m.wave_facing)*unit_size*10.*dt
		if not safe_position(next,old).is_equal_approx(next): m.wave_time = 0.
		else:
			m.wave_at = next
			if stamp(m,"wave_fx",.07): b._fx("slash",old,next,ink(m),unit_size*.94,.18)
			for u in within(next,.92):
				if m.wave_hits.has(u.id): continue
				m.wave_hits[u.id] = true
				strike(m,u,maxf(u.hp*.06,power(m)*d.wave*.01),"术击",next)
				if b.potential.active and u.hp<=0.: b.potential.event("exec",m,u,{"kind":"wave","at":next})
	if d.has("snare") and stamp(m,"snare_at",.5):
		for u in targets(m,p,f,{}):
			if status(u,"bind"): strike(m,u,power(m)*d.snare*.01,"术击",p)
	if d.has("mark"):
		for mark in m.marks:
			var target := enemy(mark.target)
			if not target.is_empty(): mark.point = target.at
	if d.has("ambush") or d.has("entrant"):
		for u in targets(m,p,f,d):
			if m.entered_ids.has(u.id) or (d.has("entrant") and m.entered_ids.size()>=d.entrant): continue
			m.entered_ids[u.id] = 1
			if d.has("ambush") and ratio(u)<.5:
				var option := {"kind":"ambush","target":u}
				if b.potential.active: b.potential.event("focus",m,u,option)
				pending_hit(m,p,option.target,d,.2,"direct",d.ambush)
			if d.has("entrant") and m.entered_ids.size()<=d.entrant: freeze_action(u,1.2,"bind")
	if d.has("conduit"):
		for id in m.tracks.duplicate():
			var u := enemy(id)
			if u.is_empty() or not in_field(m,u.at,d): m.tracks.erase(id)
		if m.tracks.size()<2:
			for target in targets(m,p,f,d):
				if not m.tracks.has(target.id): m.tracks.append(target.id)
				if m.tracks.size()>=2: break
	if d.has("markHit"):
		while m.next_skill+1.<=minf(b.clock,m.active_until)+EPS:
			m.next_skill+=1.
			var hits := []
			for id in m.window_hits:
				var marked := enemy(id)
				if marked.is_empty() or p.distance_to(marked.at)>unit_size: continue
				if strike(m,marked,power(m)*d.markHit*.01,"术击",p)>0.: hits.append(marked)
			if b.potential.active: b.potential.event("pulse",m,{},{"kind":"inversion","n":hits.size(),"victims":hits})
	if d.has("firstGuard") and d.has("regen"):
		while m.next_skill+1.<=minf(b.clock,m.active_until)+EPS:
			m.next_skill+=1.
			var amount: float = m.hp_max*d.regen*.01
			heal(m,m,amount,false)
			if b.potential.active: b.potential.event("pulse",m,{},{"kind":"carapace","val":amount})
	if d.has("surge"):
		var roaming := false
		var escaped: Dictionary = d.get_or_add("escaped",{})
		for id in m.tracks:
			var u := enemy(id)
			if not real_foe(u): continue
			if not in_field(m,u.at,m.kit): escaped[id]=true
			if escaped.has(id): roaming=true
		d["unitOnly"] = roaming
		d["speed"] = 100+(d.surge if roaming else 0)
	if d.has("field") and m.erase("bonus_tick") and m.next_skill>b.clock+EPS and m.next_skill<=m.active_until+EPS:
		m.next_skill += d.tick
		field_wave(m,d,p)
		m.beats += 1
	if d.has("pulse") or d.has("field") or d.has("water") or d.has("mark") or d.has("anchor") or d.has("chant") or d.has("dash") or d.has("triangle") or d.has("barrage") or d.has("play"):
		while m.field_active and m.next_skill<=b.clock+EPS and m.next_skill<m.active_until-( -EPS if d.has("initial") or d.has("anchor") or d.has("lead") or d.has("chant") or m.name in ["响石","八幡海铃"] else EPS):
			var gap: float = .06 if d.has("dash") else float(d.get("tick",1.))
			if d.has("storm") and phase(m)+EPS>=.5: gap = 1.5
			m.next_skill += maxf(gap,.05)
			if d.has("pay"): m.contracts = maxi(0,m.contracts-1)
			if d.has("field"): field_wave(m,d,p)
			else: pulse(m,d,p,f)
			m.beats += 1


func choose_duel(m: Dictionary, d: Dictionary) -> Dictionary:
	m.tracks.clear()
	var start := position(m)
	var choices := targets(m,start,axis(m),d)
	choices.sort_custom(func(left,right): return start.distance_squared_to(left.at)<start.distance_squared_to(right.at))
	for foe in choices:
		if flying(foe): continue
		var landing_: Vector2 = foe.at
		var free := false
		for i in 17:
			var point: Vector2 = foe.at if i==0 else foe.at+Vector2.from_angle(i*TAU/8.)*unit_size*(.3 if i<=8 else .6)
			if not b._launch_room(point,Vector2.ZERO): continue
			landing_ = point
			free = true
			break
		if not free: continue
		m.tracks.append(foe.id)
		m["stand"] = landing_
		b._fx("bolt",start,landing_,ink(m),unit_size*.48,.19)
		return foe
	m["duel_retry"] = b.clock+1.
	return {}
