extends "res://battle/operators/devices.gd"
## A volley is a single attack for charge, ammunition, talents and animation.
## The underlying impacts can have different arrival times, positions and types.

func pending_hit(m: Dictionary, at: Vector2, f: Dictionary, d: Dictionary, wait: float, mode := "direct", strength := -1.) -> void:
	tasks.append({"type":mode,"when":b.clock+wait,"serial":m._serial,"generation":m.generation,"from":at,
		"foe":f.get("id",-1),"point":f.get("at",at),"data":d,"strength":strength})
	if b.potential.active and mode in ["direct","blast"]: b.potential.attach(tasks.back(),m._serial)


func advance_shots() -> void:
	if tasks.is_empty(): return
	for e in tasks.duplicate():
		var m := actor(e.serial)
		if not present(m) or m.get("generation",-1)!=e.generation:
			tasks.erase(e)
			continue
		var f := enemy(e.foe)
		if e.type=="wheel":
			advance_blade(m,e,f)
			continue
		var d: Dictionary = e.data
		if e.type=="kick" and not f.is_empty(): e.point=f.at
		if d.has("follow") and not f.is_empty(): e.point = f.at
		if e.when>b.clock+EPS:
			if e.type!="blast" or not e.get("batch",{}).get("proximity",false): continue
			if not within(e.point,.5,true).any(func(v): return blocked(v)): continue
		tasks.erase(e)
		if e.type=="direct" and d.has("beats"):
			var options := within(position(m),2.)
			if not options.has(f): f={} if options.is_empty() else pick(options)
		if e.type=="direct" and e.get("batch",{}).has("ground_shift") and e.get("pulse_no",0)==1:
			var new_target := enemy(e.batch.ground_shift)
			if real_foe(new_target) and not flying(new_target) and in_field(m,new_target.at,d): f=new_target
		if e.type=="direct" and m.name=="郁金香" and d.has("retarget"):
			var nearby_live := targets(m,position(m),axis(m),d)
			f=nearby_live[0] if not nearby_live.is_empty() else {}
		elif e.type=="direct" and f.is_empty() and (d.has("retarget") or e.get("batch",{}).get("retarget",false) or e.get("batch",{}).get("extra_aim",{}).has(e.foe)):
			var list := targets(m,position(m),axis(m),d)
			if e.get("batch",{}).get("air_only",false): list=list.filter(func(v):return flying(v))
			if e.get("batch",{}).has("nearby"):
				list = list.filter(func(v): return e.point.distance_to(v.at)<=unit_size*e.batch.nearby)
			if not list.is_empty(): f = list[0]
		if e.has("batch"):
			e["member"] = m
			if not b.potential.resume(e): continue
			if e.has("pulse_no"): e.batch["pulse_no"] = e.pulse_no
			if e.type=="direct" and e.batch.has("shift") and e.get("pulse_no",0)==1:
				var pick_ := enemy(e.batch.shift)
				if real_foe(pick_) and pick_.at.distance_to(e.point)<=unit_size: f = pick_
		match str(e.type):
			"draw":
				if m.lucky_count>=d.lucky or not real_foe(f): continue
				var urn := {"kind":"draw","n":2}
				if b.potential.active: b.potential.event("pulse",m,f,urn)
				var prize: int = b.rng.randi_range(0,urn.n-1)
				if prize==1:
					m.lucky_count += 1
					m["lucky_total"]=m.lucky_count
					strike(m,f,power(m),"速射",e.point)
				elif prize>=2 and b.potential.active: b.potential.event("pulse",m,f,{"kind":"prize","n":prize})
				b._fx("ring",e.point,e.point,ink(m),unit_size*.45,.21)
			"current":
				if not f.is_empty(): strike(m,f,e.strength,"术击",e.from)
			"direct":
				if not f.is_empty():
					b._fx("bolt",e.from,f.at,ink(m),4.,.16)
					hit(m,f,e.from,d,f.at,false,e.strength)
					if e.has("ally_bonus") and present(actor(e.ally_bonus)): grant(actor(e.ally_bonus),1.)
			"blast":
				var v: Dictionary = d.duplicate()
				v.erase("delay")
				if d.has("sleep"): v.erase("sleep")
				area_hit(m,e.from,position(m) if d.get("follow_actor",false) else e.point,v,e.foe,e.strength)
			"return":
				var point := position(m)
				b._fx("bolt",e.point,point,ink(m),4.,.15)
				var arr := within(point,1.5)
				for u: Dictionary in arr.slice(0,3):
					strike(m,u,power(m)*.9,"速射",point)
					apply(u,"snare",1.,80.)
			"back":
				if b.potential.active: b.potential.event("return",m,f,{"kind":"back","val":e.strength,"token":e.get("token",0)})
				b._fx("bolt",e.point,position(m),ink(m),4.,.17)
				if not f.is_empty(): strike(m,f,power(m)*e.strength*.01,"速射",e.point)
			"note":
				if not f.is_empty():
					music_aura(living(),1)
					strike(m,f,power(m)*e.strength*.01,"术击" if d.arts else "速射",e.from)
					if b.potential.active: b.potential.event("pulse",m,f,{"kind":"note","arts":d.arts,"token":d.get("token",0)})
				music_aura(living())
			"phantom":
				if not f.is_empty(): strike(m,f,power(m)*e.strength*.01,"术击",e.from)
			"kick":
				var hits := within(e.point,1.)
				b._fx("slash",position(m),e.point,ink(m),unit_size,.15)
				burst(m,e.point,1.,power(m)*e.strength*.01,"速射")
				if b.potential.active: b.potential.event("pulse",m,f,{"kind":"kick","at":e.point,"n":hits.size(),"victims":hits,"lost":f.is_empty()})
			"fall":
				for u: Dictionary in within(e.point,1.5,true):
					apply(u,"weaken",2.,35.)
				burst(m,e.point,1.5,power(m)*e.strength*.01,"速射")
			"detonation": burst(m,e.point,1.,power(m)*e.strength*.01,"速射",1.)
		if e.has("batch"): b.potential.complete(e)


func area_hit(m: Dictionary, p: Vector2, point: Vector2, d: Dictionary, first: int = -1, strength: float = -1.) -> void:
	var r := float(d.get("r",0.))
	if d.has("quakeGrow"): r += mini(m.swing_count,4)*.25
	var hit_list := []
	if b.potential.active: r = maxf(r,b.potential.volleys.get(m._serial,{}).get("radius",0.))
	b._fx("ring",point,point,ink(m),r*unit_size,.27)
	var projectile := {}
	var victims := within(point,r,d.get("ground",false))
	if m.name=="复奏" and b.potential.active:
		var awake := victims.filter(func(v):return not status(v,"sleep"))
		var area := {"kind":"chorus","val":1.,"n":awake.size(),"victims":awake}
		b.potential.event("pulse",m,{},area)
		if area.val!=1.: strength = float(d.get("dmg",100.))*area.val
	for f in victims:
		if status(f,"sleep") and d.get("pick")!="sleep": continue
		if d.has("oneBlast") and m.blasted.has(f.id): continue
		m.blasted[f.id] = true
		hit(m,f,p,d,point,first!=-1 and first!=f.id,strength,projectile)
		if b.potential.active: hit_list.append(f)
	if b.potential.active and (not hit_list.is_empty() or d.has("oneBlast")): b.potential.event("blast",m,hit_list[0] if not hit_list.is_empty() else {},{"at":point,"n":hit_list.size(),"victims":hit_list,"val":r,"kind":"burst"})
	if d.has("resonance"):
		var queue := [point]
		var done := []
		var limit: int = m.beats+1 if d.has("propagate") else 1
		while not queue.is_empty() and done.size()<limit:
			var center: Vector2 = queue.pop_front()
			var radius_: float = r if done.is_empty() else 3.
			for post: Vector2 in b.level.posts:
				if post in done or post.distance_to(center)>radius_*unit_size: continue
				done.append(post)
				queue.append(post)
				if b.potential.active: b.potential.event("pulse",m,{},{"kind":"resonance","at":post,"post":b.level.posts.find(post),"victims":within(post,1.,true)})
				burst(m,post,1.,power(m)*d.resonance*.01,"速射",0.,true)
				for foe in within(post,1.,true):
					if d.has("propagate"): freeze_action(foe,.5,"bind")
					else: foe.halt_until = b.clock+.3
				if done.size()>=limit: break


func chain(m: Dictionary, p: Vector2, first: Dictionary, d: Dictionary) -> void:
	var f := first
	var projectile := {}
	var visited := []
	var pct := float(d.get("dmg",100))
	var start := p
	for i in int(d.chain):
		if not real_foe(f): break
		b._fx("line",start,f.at,ink(m),5.,.26)
		hit(m,f,start,d,f.at,false,pct,projectile)
		if b.potential.active and visited.has(f.id): b.potential.event("next",m,f,{"kind":"bounce","prev":visited.back()})
		visited.append(f.id)
		start = f.at
		var choices := within(start,1.5+(float(b.potential.volleys.get(m._serial,{}).get("jump",0.)) if i==0 else 0.))
		var nearest := FAR
		var next := {}
		for candidate in choices:
			if candidate.id==f.id or (not d.has("back") and candidate.id in visited): continue
			var gap := start.distance_to(candidate.at)
			if gap<nearest:
				next = candidate
				nearest = gap
		f = next
		pct *= float(d.get("fade",85))*.01


func fling(m: Dictionary, p: Vector2, f: Dictionary, d: Dictionary, ordinal := 0) -> void:
	if not real_foe(f): return
	var point: Vector2 = f.at
	var splash: bool = d.get("r",0.)>0. and (m.attack_module!="contact" or d.has("fire") or d.has("resonance") or d.has("quakeGrow") or d.has("splash") or d.has("current") or d.has("awaken") or (d.has("line") and not d.has("land")))
	var strength := -1.
	if d.has("lastHit") and phase(m)>=.8:
		strength = float(d.lastHit)
		freeze_action(f,1.)
	if d.has("sleep") and d.has("delay"): freeze_action(f,d.sleep,"sleep")
	if d.has("delay"):
		b._fx("ring",point,point,ink(m),unit_size*float(d.get("r",.5)),d.delay)
		pending_hit(m,p,f,d,d.delay,"blast" if splash else "direct",strength)
		return
	if d.has("aimTime") and not in_field(m,f.at,m.kit):
		pending_hit(m,p,f,d,d.aimTime)
		m["aiming"] = true
		return
	if d.has("chain"):
		chain(m,p,f,d)
		return
	if d.has("beats"):
		var pack := within(p,2.)
		for i in 8:
			if pack.is_empty(): break
			pending_hit(m,p,pick(pack),d,.1*i,"direct",115. if i%4==0 else 10.)
			tasks.back()["pulse_no"]=i
		return
	if d.has("rain"):
		for i in int(d.rain):
			var pack := within(f.at,d.rainR)
			if pack.is_empty(): break
			pending_hit(m,p,pick(pack),d,i*.095)
		return
	if m.name=="水灯心":
		spin_out(m,p,f,d)
		return
	if d.has("after"):
		pending_hit(m,p,f,{"r":1.,"dmg":d.after,"follow":true},float(d.afterTime),"blast")
	if d.has("ret") and d.ret>0.:
		var travel := clampf(p.distance_to(f.at)/(unit_size*6.),.18,.85)
		if d.has("lucky") or m.name=="承曦格雷伊": pending_hit(m,p,f,{"ground":true,"r":d.r,"dmg":d.ret},.25,"blast",d.ret)
		else: pending_hit(m,p,f,d,travel,"back",d.ret)
		if b.potential.active: tasks.back()["token"] = b.potential.volleys.get(m._serial,{}).get("id",0)
		if d.has("lucky") and m.lucky_count<d.lucky: pending_hit(m,p,f,d,.5,"draw",100.)
	if d.has("kick"): pending_hit(m,p,f,d,.65,"kick",d.kick)
	if d.has("secret"): strength = float(d.secret)
	if d.has("returnHit"): pending_hit(m,p,f,d,.53,"return",d.returnHit)
	if d.has("land") and m.beats==0: f["landing"] = m._serial
	if d.has("lift") and m.beats>0 and d.has("land"):
		d = d.duplicate()
		d.erase("lift")
	var count := int(d.get("hits",1))
	if d.has("threshold") and m.valid_hits>=d.threshold: count = 4
	if d.has("awaken") and m.casts>d.awaken: count = 2
	var tag := "slash" if m.attack_module=="contact" and not d.has("fire") else ("line" if d.get("arts",false) else "bolt")
	b._fx(tag,p,point,ink(m),unit_size*.48 if tag=="slash" else 6.,.2)
	if d.has("bank") and m.bank>0 and ordinal==0 and not d.has("cast"):
		var charge := int(m.bank)
		if d.has("eliteBank") and not heavy(f): charge = mini(3,charge)
		if d.has("jumpStore"):
			var rounds := mini(m.ammo_left,3 if charge>=3 else 1)
			charge = mini(rounds,charge)
			if b.potential.active: b.potential.event("pulse",m,f,{"kind":"transpose","index":0,"val":charge})
			chain(m,p,f,{"chain":charge+1,"arts":true,"fade":100.,"dmg":100.})
			b.program.consume(m,d,charge)
		else:
			for i in charge:
				if not real_foe(f): break
				var energy := {"kind":"bank","index":i,"val":power(m)*float(d.get("storePower",100))*.01}
				if b.potential.active: b.potential.event("pulse",m,f,energy)
				strike(m,f,energy.val,"术击",p)
		m.bank -= charge
	for j in count:
		if j>0 and splash:
			pending_hit(m,p,f,d,float(d.get("gap",.1))*j,"blast",strength)
		elif j>0:
			var gap := float(d.get("gap",.1))
			var follow := d
			if d.has("paired"): follow=d.merged({"followup":true},true)
			if m.name=="Stormeye(卫戍协议)": follow=d.merged({"critical_roll":false,"followup":true},true)
			pending_hit(m,p,f,follow,gap*j,"direct",strength)
			tasks.back()["pulse_no"] = j
		elif splash: area_hit(m,p,point,d,f.id,strength)
		else: hit(m,f,p,d,point,false,strength)
	if d.has("chase") and d.has("mine"): m["chase_at"] = b.clock
	if d.has("note"):
		var pack := within(p,3.)
		if b.potential.active and m.get("joined_music",false):
			for extra in b.foes:
				if not pack.has(extra) and eligible(m,extra,d) and b.potential.music_link(m,extra): pack.append(extra)
		for i in int(d.note):
			if pack.is_empty(): break
			pack.sort_custom(func(x,y): return x.armor>y.armor if i%2==0 else x.res>y.res)
			pending_hit(m,p,pack.front(),{"arts":i%2==0,"token":m.attacks},.12+i*.1,"note",80. if d.note>1 else 35.)
		music_aura(living())
	if d.has("fork") and roll(d.fork):
		for other in targets(m,p,axis(m),m.kit):
			if other.id!=f.id:
				strike(m,other,power(m)*.6,"术击",p)
				other.halt_until = b.clock+.4
				break
	if d.has("current"):
		patch(m,"electric",point,3.,1.8,{"axis":axis(m),"dmg":d.current})


func available(m: Dictionary, p: Vector2, facing: Vector2, d: Dictionary, primary: Dictionary) -> Array[Dictionary]:
	var ids: Array[Dictionary] = []
	if not primary.is_empty():
		if not real_foe(primary): return ids
		if d.has("friendly") or d.has("chief") or (m.name=="领主·Sharp" and d.has("line")):
			for rival in targets(m,p,facing,d):
				if not flying(rival): ids.append(rival)
			if d.has("chief") and not d.has("friendly") and ids.has(primary):
				ids.erase(primary)
				ids.push_front(primary)
			return ids
		ids.append(primary)
		var more := within(p if m.name in ["狮蝎","绮良","暮落(集成战略)"] else primary.at,float(d.get("r",1. if m.name=="镜匠" else .8)),true)
		if d.has("line") or d.has("fan") or d.has("cross") or d.has("radius"):
			more = targets(m,primary.at if d.has("cross") else p,facing,d)
		for f in more:
			if f.id!=primary.id and not flying(f) and eligible(m,f,d) and (not d.has("oath") or blocked(f)): ids.append(f)
	elif d.has("track") and not m.tracks.is_empty():
		for id in m.tracks:
			var f := enemy(id)
			if real_foe(f): ids.append(f)
		if ids.is_empty() and not d.has("land") and not d.has("qi"): m.tracks.clear()
		else: return ids
	else:
		ids = targets(m,p,facing,d)
	if d.has("track") and m.tracks.is_empty():
		for f in ids.slice(0,int(d.get("n",1))): m.tracks.append(f.id)
	return ids


func volley(m: Dictionary, p: Vector2, facing: Vector2, d: Dictionary, primary: Dictionary = {}) -> bool:
	if d.has("field") and primary.is_empty(): d = m.kit
	if d.has("prism"): return prism_shot(m,p,facing,d)
	var ids := available(m,p,facing,d,primary)
	if d.has("offset") and not d.has("field"):
		var point := safe_position(p+facing*unit_size*d.offset,p)
		if primary.is_empty() and within(point,d.get("r",1.)).is_empty() and not d.has("pulse"): return false
		var at_round: Dictionary = b.potential.push_round(m,primary,false,d.has("next"))
		area_hit(m,p,point,d)
		b.potential.pull_round(m,at_round)
		b._fx("bolt",p,point,ink(m),7.,.22)
		return true
	if ids.is_empty(): return false
	var batch: Dictionary = b.potential.push_round(m,ids[0] if primary.is_empty() else primary,not primary.is_empty(),d.has("next"))
	if m.attack_module != "contact" and not d.has("heal"):
		b.cue("arts" if d.get("arts", false) or m.attack_module == "arts_cast" else "arrow", p)
	if not primary.is_empty() and m.get("tactics_until",-1.)>b.clock:
		m.tactics_until = -1.
		d = d.merged({"dmg":float(d.get("dmg",100.))*1.1},true)
	if m.name.begins_with("Stormeye"):
		d = d.merged({"critical_roll":roll(d.crit)},true)
		if d.has("freshHit"): d["fresh_list"] = ids.filter(func(v):return ratio(v)>.9).map(func(v):return v.id)
	if batch.get("twin",false): d = d.merged({"hits":2,"gap":.09},true)
	if batch.get("paired",false): d = d.merged({"hits":2,"gap":.09,"dmg":65,"paired":true},true)
	if batch.has("flurry"): d = d.merged({"hits":batch.flurry,"gap":.08,"dmg":batch.flurry_hit,"arts":batch.get("spell",false)},true)
	if batch.get("triple",false):
		d = d.merged({"hits":3,"gap":.085},true)
		if m.name=="医生": d.erase("coach")
	if batch.has("widen"): d = d.merged({"r":d.get("r",0.)+batch.widen},true)
	if batch.has("bomb"): d = d.merged({"r":batch.bomb},true)
	if m.name in ["奥达","祐天寺若麦"] and not primary.is_empty() and not d.has("beats"):
		if m.name=="祐天寺若麦": d = d.merged({"ground":true},true)
		area_hit(m,p,primary.at,d,primary.id)
		b.Operators._gesture(b,m,facing)
		b.potential.pull_round(m,batch)
		return true
	if batch.has("substitute"):
		var source: Dictionary = batch.substitute
		area_hit(m,p,position(source),d)
		for u in living():
			if position(u).distance_to(position(source))<=unit_size: heal(m,u,power(m)*float(d.get("dualCare",120.))*.01,true,d)
		b.potential.pull_round(m,batch)
		return true
	if batch.has("use_hit"): d = d.merged({"dmg":batch.use_hit},true)
	if batch.get("skip",false):
		b.potential.pull_round(m,batch)
		return true
	m.blasted = {}
	var total := int(d.get("n",1))+int(batch.get("extra",0))
	if not primary.is_empty():
		if batch.get("solo_triple",false): total=1
		total += int(mod(m,"extra"))
		if m.get("riposte",false):
			m.riposte = false
			d = d.duplicate()
			d.merge({"dmg":65,"hits":2},true)
			total = 99
	if d.has("unlock"): total += mini(6,floori(float(m.valid_hits)/d.unlock))
	if d.has("extraAir") or batch.has("bonus_air"):
		var air := ids.filter(func(x): return flying(x))
		if not air.is_empty():
			for f in air:
				if not ids.slice(0,total).has(f):
					ids.insert(total,f)
					total += 1
					break
	m.selected_count = mini(ids.size(),total)
	if batch.has("next_aim") and ids.has(batch.next_aim) and ids.front().id!=batch.next_aim.id:
		ids.erase(batch.next_aim)
		ids.insert(1,batch.next_aim)
	var shots := ids.slice(0,total)
	if batch.get("air_first",false) and ids.any(func(v):return flying(v)):
		var flyer: Dictionary=ids.filter(func(v):return flying(v)).front()
		shots.erase(flyer)
		shots.push_front(flyer)
		shots=shots.slice(0,total)
	if batch.has("focus_targets"): shots.assign(batch.focus_targets)
	if batch.has("add_one"):
		for candidate in ids:
			if not shots.has(candidate):
				shots.append(candidate)
				break
	if batch.get("slice",false):
		shots.assign(ids.slice(0,3))
		d = d.merged({"dmg":130.,"mad":25.},true)
	if d.has("random"):
		shots.clear()
		var random_pool := ids.duplicate()
		var option := {"kind":"random","pool":random_pool}
		if b.potential.active: b.potential.event("focus",m,ids[0],option)
		if option.has("site"):
			area_hit(m,p,option.site,d)
			b._fx("ring",option.site,option.site,ink(m),unit_size,.28)
			b.potential.pull_round(m,batch)
			return true
		if m.name=="虎狼丸":
			for j in int(d.random):
				random_pool = random_pool.filter(func(v):return real_foe(v))
				if random_pool.is_empty(): break
				var chosen: Dictionary = option.first if j<2 and option.has("first") and random_pool.has(option.first) else pick(random_pool)
				shots.append(chosen)
				fling(m,p,chosen,d,j)
			b.Operators._gesture(b,m,facing)
			b.potential.pull_round(m,batch)
			return true
		for j in int(d.random):
			var f: Dictionary = option.first if j==0 and option.has("first") else pick(random_pool)
			shots.append(f)
			if d.has("cast") and random_pool.size()>1: random_pool.erase(f)
	if d.has("lane"):
		shots.clear()
		ids.sort_custom(func(a,c): return p.distance_squared_to(a.at)<p.distance_squared_to(c.at))
		var lanes := []
		for f in ids:
			var lane := clampi(roundi(facing.cross(f.at-p)/unit_size),-1,1)
			if not lane in lanes:
				shots.append(f)
				lanes.append(lane)
	if batch.has("companion") and shots.size()==1 and not shots.has(batch.companion): shots.append(batch.companion)
	if not batch.is_empty(): batch["selected"] = shots
	if (batch.has("fixed_blast") or m.name=="狮蝎") and d.has("delay"):
		var spot: Vector2 = batch.get("fixed_blast",p)
		b._fx("ring",spot,spot,ink(m),unit_size,d.delay)
		var stamp_ := d.merged({"ground":true,"follow_actor":not batch.has("fixed_blast")},true)
		pending_hit(m,p,{"at":spot},stamp_,float(d.delay),"blast")
		b.potential.pull_round(m,batch)
		return true
	var start: Vector2 = shots[0].at if not shots.is_empty() else p+facing
	b.Operators._gesture(b,m,p.direction_to(start) if start!=p else facing)
	var momentum_log: int = m.get("damage_seen",0)
	var harmed := false
	var touched := {}
	var hp_before := float(m.hp)
	for i in shots.size():
		if d.has("dormant") and m.doll_until>b.clock: break
		var f: Dictionary = shots[i]
		touched[f.id] = true
		if d.has("rival") and ratio(f)<ratio(m): harmed = true
		if batch.get("air_first",false) and shots.size()==2 and flying(shots[0])!=flying(shots[1]) and d.get("hits",1)==2:
			# Fire two arrows at the airborne target before the ground pair.
			for arrow in 2:
				if i==0 and arrow==0:
					b._fx("bolt",p,f.at,ink(m),6.,.2)
					hit(m,f,p,d,f.at)
				else:
					pending_hit(m,p,f,d,(2*i+arrow)*.045)
					tasks.back()["pulse_no"]=arrow
			continue
		fling(m,p,f,d.merged({"unitOnly":true},true) if i>0 and d.has("surge") else d,i)
	if d.has("sacrifice") and m.hp<hp_before: note("blood",m,hp_before-m.hp)
	if harmed: m.hp = maxf(1.,m.hp-m.hp_max*.03)
	if d.has("momentum") and m.get("damage_seen",0)>momentum_log: apply(m,"moment",3.,minf(3.,power_of(m,"moment")+1.))
	if d.has("selfHeal"):
		var restore: float = m.hp_max*d.selfHeal*.01
		if d.has("convert"): shield(m,restore*d.convert,2.)
		else: heal(m,m,restore,false,d)
	if d.has("harvest"): heal(m,m,m.hp_max*d.harvest*.01*mini(2,touched.size()),false,d)
	if d.has("restoreHit"): heal(m,m,power(m)*d.restoreHit*.01,false,d)
	if d.has("trauma"):
		shots.sort_custom(func(x,y): return x.hp<y.hp)
		if b.potential.active: b.potential.event("focus",m,{},{"kind":"trauma","list":shots})
		for f: Dictionary in shots.slice(0,int(d.get("traumaCount",1))):
			strike(m,f,power(m)*d.trauma*.01,"术击",p)
			if b.potential.active: b.potential.event("pulse",m,f,{"kind":"trauma"})
			if d.has("traumaCount"): freeze_action(f,1.)
		if d.has("lessLoss") and shots.size()<3: m.hp = maxf(1.,m.hp-m.hp_max*d.lessLoss*.01)
	if d.has("cleave") and not primary.is_empty():
		for u in targets(m,p,facing,{"line":1,"ground":true}):
			if u.id==primary.id: continue
			strike(m,u,power(m)*d.cleave*.01,"直击",p)
			break
	if d.has("assistHit"):
		var extra_ids := {}
		for ally in living():
			if is_same(ally,m) or p.distance_to(position(ally))>unit_size+.001: continue
			for key in ally.get("meet",{}):
				if ally.meet[key]<=b.clock or extra_ids.has(key): continue
				var rival := enemy(key)
				if not real_foe(rival): continue
				extra_ids[key] = true
				strike(m,rival,power(m)*d.assistHit*.01,"术击",p)
	if d.has("sonic"):
		var linked := {}
		for u in allies(m,p,facing,d,false):
			for f in within(position(u),.8):
				if not linked.has(f.id):
					strike(m,f,power(m)*d.sonic*.01,"术击",p)
					linked[f.id] = true
	if d.has("friendly"):
		m["swing_anchor"]=p
		m["swing_aim"]=facing
		for u in allies(m,p,facing,d,false): b._harm_member(team(u),u,maxf(0.,power(m)*1.6-u.def),false,{"ally":true})
	if d.has("impactHeal"):
		var group := triage(m,p,facing,{"radius":3. if d.has("seed") else 2.})
		for u in group:
			if is_same(m,u) and not d.has("seed"): continue
			heal(m,u,power(m)*d.impactHeal*.01,true,d)
			break
	if d.has("dualCare"):
		for u in living():
			if position(u).distance_to(start)<=unit_size: heal(m,u,power(m)*d.dualCare*.01,true,d)
	if d.has("splitPet"):
		for foe in shots:
			for obj in owned(m):
				if obj.at.distance_to(foe.at)>unit_size: continue
				obj.hp -= power(m)*float(d.get("secondary",50))*.01*float(d.get("dmg",100))*.01
				if obj.hp<=0.:
					if b.potential.active: b.potential.event("exec",m,{},{"kind":"sacrifice"},{},obj)
					if obj.tier>0:
						obj.tier -= 1
						obj.hp = obj.max_hp
					else: obj["fallen"] = true
	if d.has("candles"):
		for e in owned(m,"candle"):
			if e.at.distance_to(p)>unit_size: continue
			var foe := enemy(e.link)
			if foe.is_empty():
				e.until = b.clock
				continue
			var cut := minf(e.hp,power(m))
			e.hp -= cut
			b._fx("line",e.at,foe.at,ink(m),3.,.2)
			strike(m,foe,cut,"真击",e.at)
	b.potential.pull_round(m,batch)
	return true


# One targeting pass. A beam can turn at a live relay, never at a
# previously visited one. A foe crossed twice only takes one base hit.
func prism_shot(m: Dictionary, start: Vector2, forward: Vector2, d: Dictionary) -> bool:
	var relays := owned(m,"prism")
	var course := []
	var source := start
	var direction := forward.normalized()
	var reach := 5.*unit_size
	var extra := 0
	var via_ally: bool = m.get("redirect_beam",false)
	while true:
		var nearest := {}
		var limit := reach
		for relay in relays:
			var delta: Vector2 = relay.at-source
			var ahead := delta.dot(direction)
			if ahead<-.001 or ahead>limit+.001 or absf(direction.cross(delta))>unit_size*.5: continue
			limit = maxf(0.,ahead)
			nearest = relay
		var guide := {}
		if via_ally:
			for unit in living():
				if is_same(unit,m): continue
				var gap := position(unit)-source
				var dist := gap.dot(direction)
				if dist<0. or dist>=limit or absf(direction.cross(gap))>unit_size*.5: continue
				guide = unit
				limit = dist
		if not guide.is_empty():
			var hinge := position(guide)
			var angle := axis(guide).normalized()
			course.append({"start":source,"end":hinge,"axis":direction,"length":limit,"add":extra})
			via_ally = false
			reach = maxf(2.*unit_size,reach-limit) if angle.dot(direction)>.999 else 2.*unit_size
			direction = angle
			source = hinge
			continue
		var stop: Vector2 = source+direction*limit if nearest.is_empty() else nearest.at
		course.append({"start":source,"end":stop,"axis":direction,"length":limit,"add":extra})
		if nearest.is_empty(): break
		relays.erase(nearest)
		source = stop
		var next: Vector2 = nearest.get("axis",nearest.get("facing",direction))
		if not next.is_zero_approx(): direction = next.normalized()
		reach = reach-limit+2.*unit_size
		extra += 1
	var impacts := []
	var touched := {}
	for part in course:
		for foe in b.foes:
			if touched.has(foe.id) or not eligible(m,foe,d): continue
			var delta: Vector2 = foe.at-part.start
			var axis_: Vector2 = part.axis
			var row := delta.dot(axis_)
			var radius: float = foe.radius if boss(foe) else 0.
			if row<-.001-radius or row>part.length+.001+radius or absf(axis_.cross(delta))>unit_size*.5+radius: continue
			impacts.append([foe,part.add,part.start])
			touched[foe.id] = true
	if impacts.is_empty(): return false
	var batch: Dictionary = b.potential.push_round(m,impacts.front()[0])
	b.Operators._gesture(b,m,forward)
	for part in course:
		b._fx("line",part.start,part.end,ink(m),5.,.24)
	var passage := {}
	for contact_ in impacts:
		var rival: Dictionary = contact_[0]
		if not real_foe(rival): continue
		hit(m,rival,contact_[2],d,rival.at,false,100.,passage)
		if d.has("halt"):
			for i in int(contact_[1]):
				if not real_foe(rival): break
				strike(m,rival,power(m)*.30,"术击",contact_[2])
				rival.halt_until = maxf(rival.get("halt_until",0.),b.clock)+.4
	b.potential.pull_round(m,batch)
	return true


# A thrown blade has to catch its moving owner. The three phases share a
# shot, even when it remains attached after the timed skill ends.
func spin_out(m: Dictionary, start: Vector2, target: Dictionary, config: Dictionary) -> void:
	var item := {"type":"wheel","from":start,"point":start,"serial":m._serial,"generation":m.generation,
		"when":b.clock,"seen":b.clock,"foe":target.id,"phase":0,"data":config,"slices":0}
	m["disc_out"]=true
	tasks.append(item)
	if b.potential.active: b.potential.attach(item,m._serial)
	b._fx("bolt",start,target.at,ink(m),4.,.14)


func spin_hit(m: Dictionary, item: Dictionary, target: Dictionary, cling: bool) -> void:
	if item.has("batch"):
		item["member"]=m
		if not b.potential.resume(item): return
	hit(m,target,item.point,item.data if not cling else {"dmg":item.data.cling},target.at)
	if item.has("batch"): b.potential.volleys.erase(m._serial)


func advance_blade(m: Dictionary, item: Dictionary, rival: Dictionary) -> void:
	var elapsed := maxf(0.,b.clock-item.seen)
	item.seen = b.clock
	if item.phase==0:
		if rival.is_empty(): item.phase=2
		else:
			item.point = item.point.move_toward(rival.at,elapsed*unit_size*8.)
			if item.point.distance_to(rival.at)<EPS:
				spin_hit(m,item,rival,false)
				item.phase = 1 if item.data.has("cling") else 2
				item.when = b.clock+.2
				elapsed = 0.
	if item.phase==1:
		if not real_foe(rival):
			if not item.get("tried",false) and b.potential.active:
				item["tried"]=true
				b.potential.event("retarget",m,{},{"kind":"blade","at":item.point},{},item)
				rival=enemy(item.foe)
			if rival.is_empty() or not real_foe(rival): item.phase=2
		if item.phase==1:
			item.point = rival.at
			if item.when<=b.clock+EPS:
				item.when += .2
				spin_hit(m,item,rival,true)
				item.slices += 1
				if item.slices>=4: item.phase=2
				elapsed = 0.
	if item.phase==2:
		var dest := position(m)
		item.point = item.point.move_toward(dest,elapsed*unit_size*8.)
		if item.point.distance_to(dest)<EPS:
			m.erase("disc_out")
			tasks.erase(item)
			if item.has("batch"):
				item["member"]=m
				b.potential.complete(item)
			return
	if stamp(m,"blade_fx",.055): b._fx("slash",item.point,item.point+axis(m)*unit_size*.16,ink(m),unit_size*.34,.09)
