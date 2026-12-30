extends "res://battle/operators/front.gd"
## Opening blows do not consume normal rounds. They use the release point:
## an enemy moving during a sustained effect never drags a placed field.

func opening(m: Dictionary, d: Dictionary) -> void:
	var p := position(m)
	var f := axis(m)
	var value := float(d.get("initial",d.get("opening",0.)))
	if d.has("field") or d.has("anchor") or d.has("flag"):
		burst(m,m.site,d.get("r",1.),power(m)*value*.01,"术击" if d.has("arts") else "速射",d.get("flash",0.),d.has("ground"))
		return
	if not d.has("opening") and not d.has("initial") and not d.has("initialSleep"):
		if d.has("flash"): flash(m,p,f,d.flash)
		return
	var list := targets(m,p,f,d)
	if m.name=="闪击": list.assign(within(p,1.,true).filter(func(v):return m.meet.get(v.id,0.)>b.clock))
	if d.has("barrage"): list = within(p,d.radius,true)
	if not d.has("all") and not d.has("barrage"): list = list.slice(0,int(d.get("n",1)))
	var count := 0
	var magic: bool = d.has("arts") or d.has("opening")
	for target in list:
		if not real_foe(target): continue
		count += 1
		if d.has("initialSleep"): freeze_action(target,d.initialSleep,"sleep")
		if d.has("initialHalt"): target.halt_until = b.clock+d.initialHalt
		if d.has("initialMute"): apply(target,"silence",d.initialMute)
		if d.has("flash") and m.name!="闪击": freeze_action(target,d.flash)
		if d.has("initialSlow"):
			apply(target,"snare",2.,d.initialSlow)
			apply(target,"fatigue",2.,d.initialSlow)
		if d.has("lift"): freeze_action(target,d.lift,"lift")
		if value>0.:
			b._fx("line",p,target.at,ink(m),6.,.25)
			for i in int(d.get("initialHits",1)):
				strike(m,target,power(m)*value*.01,"术击" if magic else "速射",p)
				if i==0 and b.potential.active: b.potential.event("pulse",m,target,{"kind":"initial","val":value})
		if d.has("flash") and m.name=="闪击" and real_foe(target): freeze_action(target,d.flash)
	if d.has("scaleHit"): m.boost_hits = mini(count,5)*d.scaleHit
	if b.potential.active and d.has("oneBlast"): b.potential.event("pulse",m,{},{"kind":"opening","n":count,"victims":list})


func strike_instant(m: Dictionary, d: Dictionary, p: Vector2, f: Vector2) -> void:
	if d.has("backfire") and roll(d.backfire):
		if b.potential.active: b.potential.event("switch",m,{},{"kind":"backfire"})
		for u in allies(m,p,f,d):
			if not profile(u).has("immune"): u.rest_until = maxf(u.rest_until,b.clock+1.)
		b._fx("ring",p,p,Color.ORANGE_RED,unit_size*2.,.42)
		return
	if d.has("duelStrike"):
		for i in int(d.duelStrike):
			var list := targets(m,p,f,d)
			if list.is_empty(): break
			if i==0: hit(m,list[0],p,{"arts":true,"dmg":80},list[0].at)
			else: pending_hit(m,p,list[0],{"arts":true,"pure":true,"line":2,"pick":"low","retarget":true} if i==d.duelStrike-1 else {"arts":true,"line":2,"pick":"low","retarget":true},i*.085,"direct",160. if i==d.duelStrike-1 else 80.)
		return
	if d.has("charges"):
		b._fx("line",p,m.site,ink(m),5.,.25)
		for i in int(d.charges):
			pending_hit(m,p,{"at":m.site},d,.18*i,"blast")
		return
	if d.has("syringe"):
		var all := allies(m,p,f,d,false)
		all.sort_custom(func(x,y): return p.distance_to(position(x))<p.distance_to(position(y)))
		var dist := p.distance_to(position(all[0])) if not all.is_empty() else FAR
		for x in targets(m,p,f,d):
			if p.distance_to(x.at)<dist:
				b._fx("bolt",p,x.at,ink(m),6.,.24)
				return
		if not all.is_empty():
			b._fx("bolt",p,position(all[0]),ink(m),6.,.24)
			heal(m,all[0],power(m)*d.syringe*.01)
		return
	if d.has("instantHeal"):
		care(m,p,f,d)
		return
	if d.has("cast"):
		if m.has("landing_strike"):
			p = m.landing_strike
			m.erase("landing_strike")
		var v := d
		if d.has("doublePet"): v = d.merged({"splash":true},true)
		if volley(m,p,f,v):
			note("instant",m)
			if d.has("clip"): m.clips = maxi(0,m.clips-1)
			if d.has("doublePet"):
				for e in owned(m):
					if p.distance_to(e.at)<=unit_size:
						volley(m,e.at,f,v)
						break
			if d.has("mirror"):
				for e in owned(m): volley(m,e.at,f,v)


func team_boon(m: Dictionary, d: Dictionary, p: Vector2, f: Vector2, span: float) -> void:
	if d.has("dp"): b.gain_cost(float(d.dp))
	if d.has("return"): recall(d["return"],m)
	if d.has("sp"):
		var target := recipient(m,true)
		if d.has("petSlow"):
			var linked: int = b._link_id(m)
			var squad: Dictionary = b.teams[linked] if linked>=0 else {}
			var allies_: Array = squad.get("members",[]).filter(func(v):return not is_same(v,m) and ready_for_sp(v))
			allies_.sort_custom(func(x,y): return p.distance_squared_to(position(x))<p.distance_squared_to(position(y)))
			target = allies_.front() if not allies_.is_empty() else {}
		if d.has("needAlly") and b.potential.active and not target.is_empty(): b.potential.event("supply",m,{},{"kind":"dispatch","val":d.sp},target)
		grant(target,d.sp)
	if d.has("cellBoost"): attach_cell(m,d.cellBoost,span)
	if d.has("passMark"): partner_mark(m)
	if d.has("commission"):
		for ally in b.pending:
			if ally.get("class","") in ["重装","辅助"]: ally["commission"] = minf(20.,ally.get("commission",0.)+d.commission)
	if d.has("command"):
		for u in living():
			if is_same(m,u) or u.name not in STUDENTS or u.charge<1. or u.casting: continue
			if u.has("kit"): b.program.invoke(u,false)
			elif b.Operators.wants_cast(b,u,position(u),axis(u)): b.Operators.activate(b,team(u),u,position(u),axis(u))
	if d.has("resupplyTeam"):
		for u in living():
			if is_same(u,m) or not u.name in LATERANO or not u.has("kit"): continue
			if active(u) and u.move.has("ammo"): u.ammo_left = mini(u.ammo_left+d.resupplyTeam,u.move.ammo)
			elif u.kit.has("clip"): u.clips = mini(u.clips+d.resupplyTeam,u.kit.clip)
	if d.has("swap") and b.recovering.size()>=2 and m.casts==1:
		var first: Dictionary = b.recovering[0]
		var last: Dictionary = b.recovering.back()
		if last.member.get("cost",0)>=first.member.get("cost",0):
			var earlier: float = first.ready_at
			first.ready_at = last.ready_at
			last.ready_at = earlier
			b.recovering.sort_custom(func(x,y): return x.ready_at<y.ready_at)
	if d.has("airdrop") and m.has("point"):
		burst(m,m.site,1.,power(m)*d.airdrop*.01,"速射")
		if b._deployed_count()<b.deploy_limit and b._live_teams()<b.MaxTeams:
			var queue: Array = b.recovering.duplicate()
			queue.reverse()
			for item in queue:
				if item.member.attack_module!="contact": continue
				var u: Dictionary = item.member
				if not b._room_to_open(u): continue
				b.recovering.erase(item)
				b.Operators.prepare(u)
				b._new_team(u,m.site)
				grant(u,2.)
				if b.potential.active: b.potential.event("rejoin",m,{},{"kind":"airdrop"},u)
				break
	if d.has("pact"):
		var u := pact_target(m,d)
		if not u.is_empty():
			var screens := {"kind":"dose","val":0.}
			if d.has("doses") and b.potential.active: b.potential.event("supply",m,{},screens,u)
			for i in int(d.get("doses",0)):
				if not present(u): break
				var amount := maxf(1.,m.atk*.08-u.def)
				var stop := minf(amount,screens.val)
				screens.val -= stop
				if amount>stop: b._harm_member(team(u),u,amount-stop,false,{"ally":true})
			if present(u):
				m["partner_id"] = u._serial
				for v: Dictionary in [m,u]:
					apply(v,"buff",span,d.pact)
					if d.has("partySpeed"): apply(v,"haste",span,d.partySpeed)
					if d.has("misfire"): apply(v,"misfire",span,d.misfire)
				b._fx("line",p,position(u),ink(m),6.,.35)
		elif not d.has("partner") and not d.has("doses"): apply(m,"buff",span,d.pact)
	if d.has("twins") or d.has("chorus"):
		var list := allies(m,p,f,m.kit,false)
		list.sort_custom(func(x,y): return x.atk>y.atk if d.has("chorus") else x.hp>y.hp)
		if not list.is_empty(): m["chorus_id" if d.has("chorus") else "twin_id"] = list[0]._serial
	if d.has("hot"):
		var list := allies(m,p,f,d)
		if d.has("careRes"): list.sort_custom(func(x,y): return ratio(x)-float(int(impaired(x)))<ratio(y)-float(int(impaired(y))))
		m.hot_left = floori(span/d.tick)
		for u in list.slice(0,int(m.move.get("n",99))):
			if profile(u).has("private") and not is_same(u,m): continue
			m.hot_list.append(u._serial)
			if d.has("careRes"): apply(u,"resilient",d.careRes)
	if d.has("rescueMark") or d.has("magicMark"):
		var list := allies(m,p,f,d)
		if d.has("magicMark"):
			list.sort_custom(func(x,y): return int(x.name=="结城理")*2+int(x["class"]=="术师")>int(y.name=="结城理")*2+int(y["class"]=="术师"))
		else:
			list=list.filter(func(v):return not v.has("rescue_mark"))
			list.sort_custom(func(x,y): return ratio(x)<ratio(y))
			if not list.is_empty() and b.potential.active: b.potential.event("supply",m,{},{"kind":"rescue_list","list":list})
		for u in list.slice(0,int(d.n)):
			if d.has("magicMark"):
				u["marked_magic"] = d.magicMark
				u["magic_source"]=m._serial
			else: u["rescue_mark"] = m._serial
			b._fx("line",p,position(u),ink(m),5.,.22)


func enact(m: Dictionary, d: Dictionary, span: float) -> void:
	var p := position(m)
	var f := axis(m)
	if d.has("cleanseSelf") and m.rest_until>b.clock:
		m.rest_until = b.clock
		b._harm_member(team(m),m,m.atk*d.cleanseSelf*.01*(1.-m.res*.01),false,{"ally":true})
		if not present(m): return
	if d.has("bleed"): m.hp = maxf(1.,m.hp*(1.-d.bleed*.01))
	if d.has("full"): m.hp = m.hp_max
	if d.has("hideTime"): apply(m,"hidden",d.hideTime)
	if d.has("shield"):
		if m.name=="响石": m["bell_start"]=m.shield
		shield(m,m.hp_max*d.shield*.01)
		if d.has("decay"): m["fade_rate"] = m.shield/maxf(.1,d.get("shieldSpan",span))
	if d.has("recover"): heal(m,m,m.hp_max*d.recover*.01,false)
	if d.has("fullClip"): m["loading"] = true
	if d.has("candles"):
		var choices := within(p,3.,true)
		choices.sort_custom(func(a,c): return a.hp>c.hp)
		for v in choices.slice(0,int(d.candles)):
			var point := safe_position(p.move_toward(v.at,unit_size*.72),p)
			patch(m,"candle",point,.6,span,{"hp":v.hp*.6,"max_hp":v.hp*.6,"link":v.id,"icon":11})
			b._fx("line",point,v.at,ink(m),4.,.38)
	if d.has("radar"):
		if m.has("decoy_t"):
			m.decoy_t = 0.
			for double_ in owned(m,"decoy"): devices.erase(double_)
		for target in within(p,3. if d.has("paralyze") else 2.): apply(target,"reveal",d.radar)
	if d.has("flash") or d.has("opening") or d.has("initial") or d.has("initialSleep"): opening(m,d)
	if d.has("tremble"):
		for target in within(m.site if d.has("obelisk") else p,1. if d.has("obelisk") else 1.5,true): apply(target,"tremble",d.tremble)
	if d.has("vortex"):
		var foes := within(m.site,.25)
		if not foes.is_empty(): freeze_action(foes.front(),span,"bind")
	if d.has("anchor"):
		m["stand"] = m.site
		b._fx("line",p,m.stand,ink(m),8.,.37)
	if d.has("dash"):
		m["stand"] = p
		m["range_left"] = float(d.dash)
		m["dash_hits"] = {}
		m["hops"] = 0
		m["next_skill"] = b.clock+.06
	if d.has("airSword") and d.has("fire"): m.next_basic = b.clock
	if d.has("cannonStart"):
		for e in owned(m,"mobile"):
			var point: Vector2 = e.at+f*unit_size*3.
			var list := targets(m,e.at,f,d)
			if not list.is_empty(): point = list[0].at
			b._fx("bolt",e.at,point,ink(m),9.,.3)
			burst(m,point,1.5,power(m)*d.cannonStart*.01,"速射",1.)
			break
	if d.has("wall"):
		walls.append({"owner":m._serial,"axis":f,"at":p,"until":b.clock+span,"clear":d.wall,"stamp":uid()})
	if d.has("wave"):
		m["wave_at"] = p
		m["wave_facing"] = f
		m["wave_hits"] = {}
		m["wave_time"] = b.clock+1.2
	if d.has("play"):
		m["pieces"] = mini(7,int(m.get("pieces",d.get("chess",0)))+8)
	if d.has("shape"):
		volley(m,p,f,{"line":2,"n":3,"dmg":135})
	if d.has("field") or d.has("flag") or d.has("obelisk") or d.has("triangle") or d.has("anchor"): b._fx("bolt",p,m.site,ink(m),6.,.22)
	if d.has("triangle"): choose_vials(m)
	if d.has("wolves"):
		for i in int(d.wolves): patch(m,"wolf",p,1.,span,{"icon":6,"track":-1})
	if d.has("triangle") or d.has("wolves") or d.has("water"): m.next_skill = b.clock
	if d.has("belt"): m["fixed_origin"] = p
	if d.has("drone") and not m.has("point"):
		var patients := triage(m,p,f,d)
		if not patients.is_empty(): m.site = position(patients[0])
	if m.move.has("prism") or not m.kit.has("prism"): summon(m,d)
	team_boon(m,d,p,f,span)
	strike_instant(m,d,p,f)
