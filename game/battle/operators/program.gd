extends "res://battle/operators/targeting.gd"
## Entry points for the field. Impact, clock and deployment billing remain
## with the board. A skill can only debit SP once its own legal release exists.

func activate_pose(m: Dictionary, d: Dictionary) -> void:
	b.Operators._skill_pose(b,m)
	m.aim = axis(m)
	var cue := "silver_slash" if m.attack_module=="contact" else ("swift_arts" if d.has("arts") else "command")
	if d.has("heal") or d.has("song"): cue = "heal_boost"
	elif d.has("wall") or d.has("reveal") or d.has("stun"): cue = "arc_burst"
	elif d.has("pull") or d.has("push"): cue = "water_push"
	if not d.has("next") and not d.has("mine"): b.skill_show.accent(b,cue,true)
	if not d.has("next"): b._fx("ring",position(m),position(m),ink(m),unit_size*.85,.29)


func invoke(m: Dictionary, cinematic := true, free := false) -> bool:
	if m.get("field_active",false) or m.casting or not present(m): return false
	if not free and (m.charge<1. or not legal(m,m.template,true)): return false
	if cinematic and not free and not m.template.has("next") and m.activation=="手动":
		var action := release.bind(m,m.generation,free)
		m.casting = b.skill_show.stage(b,m,position(m),ink(m),action)
		if m.casting: return true
	release(m,m.generation,free)
	return true


func release(m: Dictionary, generation: int, free: bool) -> void:
	if m.generation!=generation or not present(m): return
	m.casting = false
	if not free and not legal(m,m.template,true): return
	var remain := maxf(0.,m.next_basic-b.clock)
	var old_cycle := cycle(m,m.kit)
	var seconds := init_live(m)
	var d: Dictionary = m.live
	var left: float = m.charge+m.carry if free else maxf(0.,m.charge+m.carry-m.stock_used)
	m.charge = minf(1.,left)
	m.carry = maxf(0.,left-1.)
	m["field_active"] = true
	m["active_until"] = b.clock+maxf(seconds,.001)
	if d.has("cook"): m.next_basic = b.clock+d.cook
	elif d.has("fire") and m.attack_module=="contact": m.next_basic = b.clock
	elif old_cycle>EPS: m.next_basic = b.clock+remain*cycle(m,d)/old_cycle
	if d.has("fear"):
		for u in within(position(m),d.radius):
			if not boss(u) and not u.get("unstoppable",false) and not u.get("fear_immune",false): apply(u,"fear",d.fear)
	if d.has("persona"):
		for u in within(position(m),1.5): u.halt_until = b.clock+1.
	activate_pose(m,d)
	note("skill",m,seconds,m.skill)
	notify_skill(m)
	if b.potential.active: b.potential.cast(m,d.get("dp",0.))
	auras()
	enact(m,d,seconds)
	if d.has("play") and m.has("point"): place_stones(m,m.point)
	m.erase("point")
	if not present(m): return
	if d.has("next"): return
	if seconds<=EPS: finish(m)
	elif active(m): step_fields(m,d,position(m),axis(m),0.)


func can_attack(m: Dictionary, d: Dictionary) -> bool:
	if m.get("disc_out",false) or m.get("prostrate",false) or m.get("hold_fire",0.)>b.clock or m.get("rest_attack",false) and not active(m): return false
	if m.casting or m.rest_until>b.clock or m.get("asleep",false) or status(m,"decoy"): return false
	if (d.has("dormant") or d.has("dollWave")) and m.doll_until>b.clock: return false
	if (d.has("closed") or d.has("thunder")) and not active(m): return false
	if d.has("cook") and b.clock+EPS<m.activated+d.cook: return false
	if d.has("stop") or d.has("song") or d.has("pulse") or d.has("dash") or d.has("anchor") or d.has("barrage") or d.has("play") or d.has("mark") or d.has("wolves") or d.has("chant"): return false
	if d.has("field") and not d.has("stock") and not d.has("weaken") and m.name not in ["旅骨","波登可"]: return false
	if d.has("hot") or d.has("triangle"): return false
	return true


func ordinary(m: Dictionary) -> void:
	if mod(m,"knight")<=0. or m.recovery!="受击" or m.active_until>b.clock: return
	m["knight_count"] = m.get("knight_count",0)+1
	if m.knight_count>=3:
		m.knight_count = 0
		grant(m,1.)


func attack_done(m: Dictionary, d: Dictionary, remote: bool) -> void:
	m.attacks += 1
	if not active(m): ordinary(m)
	m.swing_count += 1
	m.strikes += 1
	if d.has("accelerate"): m.acceleration = minf(d.accelerate*6.,d.accelerate*m.swing_count)
	if d.has("rotate") and m.erase("rotated"): m["rotation"]=(int(m.get("rotation",0))+1)%3
	if d.has("calm"): m["focus_spent"] = b.clock
	if d.has("arrows") and m.get("arrow_left",0)>0: m.arrow_left -= 1
	if d.has("qi") and not active(m) and not remote:
		m["chain_hits"] = m.get("chain_hits",0)+1
		if m.chain_hits%5==0: m.ki = mini(int(d.qi),int(m.ki)+1)
	if d.has("charge"): m["lost_focus"] = false
	if d.has("clip"): m.clips = maxi(0,m.clips-1)
	if status(m,"misfire") and roll(m.misfire) and not d.has("immune"): m.rest_until = b.clock+.5
	m.next_basic = b.clock+maxf(0.,cycle(m,d,remote)-float(m.get("cut_seconds",0.)))
	m.erase("cut_seconds")
	if m.attacks==1:
		if d.has("firstSpeed"): m.next_basic=lerpf(b.clock,m.next_basic,d.firstSpeed*.01)
		if d.has("archive") and b.encounter.get("archive",false): m.next_basic=lerpf(b.clock,m.next_basic,.8)
	if mod(m,"tune")>0. and stamp(m,"tuned",3.): m.next_basic=lerpf(b.clock,m.next_basic,.9)
	if m.erase("add_wait"): m.next_basic += .3
	if m.has("cut_cycle"):
		m.next_basic = lerpf(m.next_basic,b.clock,m.cut_cycle)
		m.erase("cut_cycle")
	if m.get("reset_next",false):
		m.next_basic = b.clock
		m.erase("reset_next")
	if d.has("aimTime") and m.get("aiming",false):
		m.next_basic += d.aimTime
		m.aiming = false
	if d.has("ammo"): consume(m,d)
	if d.has("aid") and m.aid_left<=0: finish(m)
	if d.has("next"): finish(m)
	note("attack",m,m.attacks,"remote" if remote else "contact")


func contact(m: Dictionary, p: Vector2, foe: Dictionary, facing: Vector2) -> void:
	if m.attack_module!="contact" or flying(foe) or not real_foe(foe) or m.has("stand") or (m.kit.has("weightHit") and status(m,"lift")): return
	var d := profile(m)
	if m.get("rest_attack",false) and d.has("duel"):
		meet_actor(m,foe)
		return
	if not can_attack(m,d) or d.has("heal") or d.has("fire") or d.has("fly") or not eligible(m,foe,d): return
	if d.has("coach"): m["unmet"] = foe.id if m.meet.get(foe.id,0.)<=b.clock else -1
	if m.doll_until<=b.clock and not m.get("no_meet",false):
		if d.has("chief"):
			for id in m.meet.keys():
				if m.meet[id]<=b.clock: m.meet.erase(id)
		if not d.has("chief") or m.meet.size()<int(d.chief) or m.meet.has(foe.id):
			meet_actor(m,foe)
			if status(foe,"tremble") and not boss(foe): foe.locked = {}
	if b.clock+EPS<m.next_basic: return
	if m.move.has("awaken") and m.casts>=m.move.awaken and not active(m):
		if m.charge>=1. and invoke(m,false): return
		d = d.merged({"hits":2},true)
	if m.charge>=1. and not active(m) and m.move.has("next"):
		if invoke(m,false): d = m.live
	var dir := facing if not facing.is_zero_approx() else p.direction_to(foe.at)
	if d.has("random") and d.has("radius"):
		if volley(m,p,dir,d): attack_done(m,d,false)
		return
	if volley(m,p,dir,d,foe):
		b.Operators._gesture(b,m,dir)
		attack_done(m,d,false)
		if foe.hp<=0. and m.cry_until>b.clock: b.gain_cost(1.)


func shoot(m: Dictionary, d: Dictionary, p: Vector2, f: Vector2) -> void:
	# A placed field keeps its own profile and pulse clock.
	if d.has("field"): d = m.kit
	if m.attack_module=="contact" and not d.has("fire") and not d.has("heal"):
		if not d.has("airSword"): return
		var opts := targets(m,p,f,{"line":2,"aerial":true})
		if opts.is_empty(): return
		fling(m,p,opts[0],{"dmg":d.airSword,"fire":true})
		attack_done(m,d,true)
		return
	if d.has("heal"):
		if m.move.has("monster") and not owned(m).is_empty():
			var pet: Dictionary = owned(m).front()
			if pet.hp<pet.max_hp and pet.hp/pet.max_hp<=ratio(m) and in_field(m,pet.at,d):
				var previous: float = pet.hp
				pet.hp = minf(pet.max_hp,pet.hp+power(m))
				if b.potential.active: b.potential.event("supply",m,{},{"kind":"pet","val":pet.hp-previous},{},pet)
				b._fx("line",p,pet.at,ink(m),4.,.22)
				attack_done(m,d,true)
				return
		if care(m,p,f,d)>0: attack_done(m,d,true)
		else: m.next_basic = b.clock+.08
		return
	if d.has("clip") and (m.clips<=0 or (m.get("loading",false) and m.clips<d.clip)):
		m.clips = mini(m.clips+1,d.clip)
		m.next_basic = b.clock+cycle(m,d)*float(d.get("load",100))*.01
		m["loading"] = m.clips<d.clip and d.has("fullClip")
		note("reload",m,m.clips)
		return
	if m.charge>=1. and not active(m) and m.move.has("next"):
		if not targets(m,p,f,m.template).is_empty() and invoke(m,false): d = m.live
	if d.has("mana") and m.mana_left>0.: d = d.merged({"r":d.get("r",1.)+.25},true)
	if d.has("calm") and b.clock-maxf(m.get("focus_spent",-FAR),m.last_incoming)>=5.:
		d = d.merged({"dmg":d.get("dmg",100)*(1.+d.calm*.01)},true)
	if d.has("outpost") and m.has("station"): p=m.station
	if d.has("aerial") and active(m): d = d.merged({"ground":true,"r":1.},true)
	if volley(m,p,f,d): attack_done(m,d,true)
	elif d.has("clip") and m.clips<d.clip:
		m.clips += 1
		m.next_basic = b.clock+cycle(m,d)*float(d.get("load",100))*.01
	elif d.has("bank") and m.bank<d.bank:
		m.bank += 1
		m.next_basic = b.clock+cycle(m,d)
	else: m.next_basic = b.clock+.085


func advance(m: Dictionary, group: Dictionary, p: Vector2, f: Vector2, dt: float) -> void:
	var now: float = b.clock
	m.last_pos = p
	m.group = group.id
	if m.get("tool_parts",0)>0: fit_personal_tool(m)
	if m.casting: return
	if m.field_active and now+EPS>=m.active_until:
		var used := clampf(m.active_until-now+dt,0.,dt)
		if m.live.has("pact") and used>0.:
			var fraction: float = m.live.get("drain",0.)*.01*used
			var buddy := actor(m.get("partner_id",-1))
			if present(buddy): hazard(buddy,buddy.hp_max*fraction)
			hazard(m,m.hp_max*fraction)
			if not present(m): return
		support_beat(m,m.live,position(m),axis(m),used)
		if m.live.has("hot"): m.next_basic = maxf(m.next_basic,now+cycle(m,m.kit))
		step_fields(m,m.live,position(m),axis(m),used)
		if m.field_active: finish(m)
		if not present(m): return
	travel(m,group,dt)
	if not m.field_active and m.charge>=1. and m.activation=="自动" and not aiming(m) and m.get("auto_after",0.)<=now and legal(m,m.template,false):
		invoke(m,false)
		if not present(m): return
	var d := profile(m)
	if d.has("weightHit"):
		adjust_flight(m,d)
	if m.has("stand"): p = m.stand
	if active(m) and m.has("fixed_axis"): f = m.fixed_axis
	tactics(m,d,p,dt)
	if not present(m): return
	if (d.has("pets") or d.has("tide") or d.has("snow") or d.has("mobile")) and stamp(m,"spawn_at",.25): place_spawn(m,d)
	support_tick(m,d,p,f,dt)
	if active(m): step_fields(m,d,p,f,dt)
	if not present(m): return
	d = profile(m)
	if d.has("weightHit") and status(m,"lift") and not d.has("fire"): d = d.merged({"fire":true,"fly":true,"radius":3.})
	if not can_attack(m,d): return
	if d.has("firstAid") and m.aid_left>0 and emergency_triage(m,p,f,d):
		attack_done(m,d,true)
		return
	if now+EPS<m.next_basic: return
	shoot(m,d,p,f)


func adjust_flight(m: Dictionary, d: Dictionary) -> void:
	if m.has("glide_target"):
		if not status(m,"lift") or d.has("interdict"):
			m.erase("stand")
			m.erase("glide_target")
		else:
			m.stand = Vector2(m.glide_origin).lerp(m.glide_target,clampf((b.clock-m.since)/.23,0.,1.))
	if not d.has("interdict"): return
	var follow := enemy(m.get("air_target",-1))
	if not follow.is_empty() and flying(follow) and eligible(m,follow,d):
		m["stand"] = follow.at
		return
	m.erase("stand")
	m.erase("air_target")
	var at := position(m)
	for rival in targets(m,at,axis(m),m.kit):
		if flying(rival) and rival.get("interceptable",true):
			m["stand"] = rival.at
			m["air_target"] = rival.id
			b._fx("bolt",at,rival.at,ink(m),unit_size*.22,.15)
			break
