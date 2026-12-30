extends "res://battle/operators/resolution.gd"
## World-clock passives run even if no target is currently in the crosshair.

func hazard(m: Dictionary, value: float) -> void:
	if value>0. and present(m): b._harm_member(team(m),m,value,false,{"drain":true})


func earn_coin(m: Dictionary, capacity: int) -> void:
	if m.coins>=capacity: return
	m.coins += 1
	if b.potential.active: b.potential.event("resource",m,{},{"kind":"coin","val":1})


func payment(m: Dictionary, d: Dictionary) -> void:
	if d.has("coins"):
		for u in living():
			if is_same(u,m) or active(u) or u.sp_cost<=0 or u.charge*u.sp_cost+EPS<1.: continue
			u.charge = maxf(0.,u.charge-1./u.sp_cost)
			earn_coin(m,int(d.coins))
			break
		return
	if m.fee_sp>=1.: m.fee_sp -= 1.
	else: finish(m)


func tactics(m: Dictionary, d: Dictionary, p: Vector2, dt: float) -> void:
	if d.has("warrant"):
		for foe in b.foes:
			if not real_foe(foe) or not heavy(foe) or status(foe,"wanted"): continue
			for u in living():
				if u.name not in LATERANO or not in_field(u,foe.at,profile(u)): continue
				foe["wanted_time"] = foe.get("wanted_time",0.)+dt
				if foe.wanted_time>=d.warrant:
					apply(foe,"wanted",FAR)
					b._fx("ring",foe.at,foe.at,ink(m),unit_size*.5,.35)
				break
	if d.has("obsession") and m.get("obsessed",false):
		if b.clock+EPS>=m.last_incoming+d.obsession:
			m.obsessed = false
			heal(m,m,m.hp_max*.05,false)
			m.held_damage = 0.
		elif m.held_damage>=m.hp_max*2.: hazard(m,m.hp_max*3.)
	if d.has("dormant") and m.doll_until>b.clock: return
	if d.has("cage"):
		for id in m.nerve_ids.keys():
			var rival := enemy(id)
			if rival.is_empty() or status(rival,"nerve_burst"):
				m.nerve_ids.erase(id)
				continue
			var next := maxf(float(m.nerve_ids[id]),m.activated+1.)
			if b.clock+EPS<next: continue
			m.nerve_ids[id] = next+1.
			element(m,rival,"nerve",power(m)*d.cage*.01)
	if d.has("territory") and stamp(m,"land_at",1.):
		for rival in b.foes:
			if real_foe(rival) and not flying(rival) and on_land(m,rival.at):
				strike(m,rival,power(m)*d.territory*.01,"术击",p)
	if d.has("stove") and engaged(m)>0 and stamp(m,"stove_at",1.):
		for id in m.meet:
			var target := enemy(id)
			if target.is_empty() or m.meet[id]<=b.clock: continue
			strike(m,target,power(m)*d.stove*.01,"术击",p)
			element(m,target,"burn",power(m)*.1)
			break
	if d.has("elegy") and stamp(m,"elegy_at",1.):
		for target in targets(m,p,axis(m),{"radius":d.zone} if active(m) else {}):
			target.halt_until = b.clock+.2
			element(m,target,"necro",power(m)*d.elegy*.01)
	if d.has("dollWave") and m.doll_until>b.clock:
		for target in within(p,1.):
			apply(target,"snare",.13,40.)
			if stamp(target,"puppet_"+str(m._serial),1.): strike(m,target,power(m)*d.dollWave*.01,"术击",p)
	if d.has("dollRegen") and m.doll_until>b.clock: heal(m,m,m.hp_max*dt*d.dollRegen*.01,false)
	if d.has("dormant") and m.doll_until>0. and b.clock>=m.doll_until: m.doll_until = 0.
	if d.has("shield") or m.has("fade_rate"):
		m.shield = maxf(0.,m.shield-m.get("fade_rate",0.)*dt)
		if m.shield<=EPS: m.erase("fade_rate")
	if m.has("shield_until") and b.clock>=m.shield_until:
		m.erase("shield_until")
		m.shield = 0.
	if d.has("layers") and b.clock>=m.next_layer:
		m.next_layer += d.layers
		m.barriers = mini(m.barriers+1,3)
	if d.has("feedback") and b.clock>=m.feedback_at:
		m.feedback_at = FAR
		for u in living():
			if not is_same(m,u) and p.distance_to(position(u))<=unit_size and not profile(u).has("immune"):
				u.rest_until = maxf(u.rest_until,b.clock+1.)
				apply(u,"stun",1.)
				if b.potential.active: b.potential.event("pulse",m,{},{"kind":"feedback"},u)
		for foe in within(p,1.): freeze_action(foe,1.)
		b._fx("ring",p,p,ink(m),unit_size,.35)
	if d.has("bomb") and b.clock>=m.bomb_at:
		detonate_safety(m)
		return
	if d.has("contract") and d.has("pay") and active(m):
		m.next_bill += dt
	elif d.has("contract") and (b.clock>=m.next_bill or m.contracts<=0):
		m.next_bill += 3.
		m.contracts -= 1
		if m.contracts<=0:
			var t := team(m)
			var last: bool = t.members.size()==1 and b._deployed_count(true)==1
			if not last and b._withdraw_member(m._serial): return
			hazard(m,m.hp_max*5.)
			return
	if d.has("thunder") and not active(m) and stamp(m,"sky_ready",1.):
		var lanes := {}
		for foe in targets(m,p,axis(m),m.kit):
			var tile := Vector2i(((foe.at-p)/unit_size).round())
			if not lanes.has(tile): lanes[tile] = roll(d.thunder)
			if lanes[tile]:
				b._fx("line",foe.at-Vector2(0,unit_size),foe.at,ink(m),5.,.2)
				strike(m,foe,power(m)*.8,"术击",p)
	if d.has("overfire") and phase(m)>.5: hazard(m,m.hp_max*dt*.04)
	if d.has("misery"): m.hp = maxf(1.,m.hp-m.hp_max*d.misery*.01*dt)
	if d.has("regen") and not d.has("firstGuard") and not m.get("regen_replaced",false): heal(m,m,m.hp_max*d.regen*.01*dt,false)
	if d.has("drainNow") and b.clock>=m.next_loss:
		m.next_loss += 1.
		hazard(m,m.hp*d.drainNow*.01)
	if d.has("drain") and d.drain>0. and not m.get("prostrate",false):
		var loss: float = minf(20.,d.drain+floorf(b.clock-(m.activated if active(m) else m.since))*d.get("ramp",0.))
		if d.has("pact") and m.has("partner_id"):
			var u := actor(m.partner_id)
			if present(u): hazard(u,u.hp_max*dt*loss*.01)
		hazard(m,m.hp_max*dt*loss*.01)
	if not present(m): return
	if not active(m):
		if d.has("liberate") or d.has("extraMax"): m.blade_charge = minf(100.,m.blade_charge+dt*10.)
		return
	if d.has("fee") and b.clock>=m.next_fee:
		m.next_fee += d.fee
		payment(m,d)
	if b.clock+EPS>=m.next_second:
		m.next_second += 1.
		if d.has("linkShield"):
			var u := actor(m.get("shield_link",-1))
			if present(u): shield(u,minf(m.hp_max*d.linkShield*.01,m.hp_max*.20-u.shield),m.hp_max*.2/u.hp_max)
		if d.has("passMark"):
			var u := actor(m.get("bearer",-1))
			if present(u): grant(u,1.)
		if d.has("radar") and d.has("paralyze"):
			for target in within(p,3.): apply(target,"reveal",1.05)


func detonate_safety(m: Dictionary) -> void:
	if not present(m) or m.get("bomb_at",FAR)>=FAR: return
	m.bomb_at = FAR
	m["fusing"]=true
	var center := position(m)
	b._fx("ring",center,center,ink(m),unit_size*1.5,.31)
	for v: Dictionary in b.foes.duplicate():
		if not real_foe(v): continue
		var offset: Vector2 = (v.at-center).abs()
		if maxf(offset.x,offset.y)<=unit_size*1.5+EPS: strike(m,v,power(m)*2.,"速射",center)
	m.erase("fusing")
	b._harm_member(team(m),m,m.hp_max*5.,false,{"exit":true})


func field_tick(dt: float) -> void:
	if not enabled: return
	if b.potential.active: b.potential.advance(dt)
	field_step -= dt
	if field_step<=0.:
		field_step = 1./15.
		auras()
		for u in living():
			if u.get("on_loan",false) and b.fever.remaining<=0.:
				u["on_loan"] = false
				b._harm_member(team(u),u,u.hp,false,{"exit":true})
	periodic_damage()
	advance_shots()
	advance_devices(dt)
	health_flow(dt)
	for w in walls.duplicate():
		if b.clock>=w.until: walls.erase(w)
	for target in b.foes:
		if status(target,"corrosion_burst"):
			target.corrosion_burst_t = maxf(b.clock,target.corrosion_burst_t-dt*mod(target,"elementHaste")*.01)
		if real_foe(target) and status(target,"fear") and not boss(target): move_enemy(target,Vector2.ZERO,dt*.7)


func alter_bullet(shot, delta: float) -> bool:
	if not enabled or b.clock<shot.start: return false
	var t := clampf((b.clock-shot.start)/shot.duration,0.,1.)
	var p: Vector2 = shot.position(t)
	var slow := 100.
	for u in living():
		var d := profile(u)
		if d.has("projectiles") and position(u).distance_to(p)<=unit_size*3.: slow = minf(slow,d.projectiles)
	if slow<100.: shot.start += delta*(1.-slow*.01)
	if walls.is_empty(): return false
	var last: Vector2 = shot.position(clampf(t-delta/shot.duration,0.,1.))
	for w in walls:
		if shot.walls.has(w.stamp): continue
		if (p-Vector2(w.at)).dot(w.axis)*(last-Vector2(w.at)).dot(w.axis)>0.: continue
		shot.walls[w.stamp] = true
		if roll(w.clear):
			b._fx("ring",p,p,ink(actor(w.owner)),unit_size*.3,.24)
			return true
	return false


func untargetable(m: Dictionary) -> bool:
	var d := profile(m)
	return d.get("hidden",false) or status(m,"hidden") or mod(m,"hidden")>0.


func aggro(m: Dictionary) -> float:
	if profile(m).has("lowProfile") or mod(m,"quiet")>0. or status(m,"low") or mod(m,"low")>0.: return 10000.
	if mod(m,"tie")>0.: return .001
	if profile(m).has("taunt") or mod(m,"taunt")>0.: return -10000.
	return 0.
