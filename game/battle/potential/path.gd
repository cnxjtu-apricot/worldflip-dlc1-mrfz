extends "res://battle/potential/squad.gd"
## Per-operator tactical effects. Only event-local references are used when
## consuming marks, so a redeployment cannot inherit a previous activation.


func unlock_cache() -> void:
	m["hold_fire"] = now+1.
	after(1.,"pulse",m,0.,"cache")


func retain_plate() -> void:
	if hp()<=.5:
		use("plate")
		keep("plate_at",now+2.)
	elif not has("plate") and now>=getv("plate_at",m.since+2.):
		flag("plate")
	if not foes("boss").is_empty() and battle("panic"):
		m["hold_fire"] = now+2.
		use("plate")
		keep("plate_at",now+4.)


func field_notes() -> void:
	var ally_ := ally("other melee")
	if ally_.is_empty(): return
	unique(ally_,"borrow")
	keep("borrow_kind",f.kind)


func read_note() -> void:
	if f.kind==getv("borrow_kind",""): set_x("pen",30.)


func magnet() -> Dictionary:
	var partner_: Dictionary = p.actor(m.get("shield_link",-1))
	return partner_ if p.present(partner_) and not is_same(m,partner_) else {}


func refill_magnet() -> void:
	var v := magnet()
	if v.is_empty():
		v = ally("other team")
		if not v.is_empty():
			m["shield_link"]=v._serial
			p.shield(v,m.hp_max*.10)
		return
	if now-v.get("last_incoming",v.since)<2. or now<getv("magnet_beat",m.since+2.): return
	keep("magnet_beat",now+1.)
	if v.shield>=m.hp_max*.10: return
	var next := v
	if v.shield>0. and has("share_beacon"):
		var other := select(party("other",1.,v,v),"low")
		if has_target(other) and other.shield<m.hp_max*.10:
			next = other
			use("share_beacon")
	var old: float = next.shield
	p.shield(next,minf(m.hp_max*.01,m.hp_max*.1-old))


func twin_gift() -> void:
	mark(m,"charge")
	mark(a,"charge")


func gift_charge() -> void:
	var hit_power: float = p.power(a) if a.has("kit") else a.get("atk",power())
	p.strike(a,f,hit_power*.3,"术击" if arts else "速射",pos(a))


func heat_trail() -> void:
	# A stored mark pays its last tick when the target leaves the fire,
	# even if the same move also takes it across the attack perimeter.
	for enemy in foes(""):
		if not marked(enemy,"magnetic"): continue
		if near(enemy,1.5,site()): mark(enemy,"seen_fire")
		elif eat(enemy,"seen_fire") and eat(enemy,"magnetic"):
			element(enemy,"burn",15.)


func lose_elements() -> void:
	var part: String = x.get("key","strain")
	var left: float = getv("curse",0.) if has("guard_curse") else 0.
	if left>0.:
		lower(left)
		keep("curse",maxf(0.,left-raw))
	if m.get(part,0.)+x.val>m.hp_max*.5 and battle("clean"):
		m[part] = 0.
		x.val = 0.
		set_curse(.10)


func set_curse(pct: float) -> void:
	flag("guard_curse",3.)
	keep("curse",maxf(getv("curse",0.) if getv("curse_expire",0.)>now else 0.,m.hp_max*pct))
	keep("curse_expire",now+3.)
	b._fx("ring",origin,origin,Color("#88ccff"),cell*.64,.3)


func use_ruler() -> void:
	if skill or engaged():
		use("size")
		keep("ruler",now+2.)
		return
	if not has("size") and now>=getv("ruler",m.since+2.): flag("size")
	if not prepared() or m.get("hold_fire",0.)>now: return
	var farthest := prior("tailor")
	var v := {}
	if not farthest.is_empty() and p.line_of(m,origin,face,pos(farthest),{"line":2,"ground":true}): v = farthest
	if v.is_empty() and has("size"):
		var options := foes("ground").filter(func(rival): return p.line_of(m,origin,face,pos(rival),{"line":2,"ground":true}))
		v = select(options,"near")
	if v.is_empty(): return
	var value := 140. if use("size") else 100.
	eat(v,"tailor")
	m.next_basic = now+p.cycle(m,m.kit)
	keep("ruler",now+2.)
	ph(v,value)
	if p.real_foe(v): mark(v,"thread",2.)
	b.Operators._gesture(b,m,face)


func bind_tail() -> void:
	var v := select(foes("ground @hem"),"far")
	if v.is_empty(): return
	unique(v,"tailor",1.)
	for item in foes("@hem"): eat(item,"hem")


func settle_later() -> void:
	for v in party("other"):
		if view(v,skill): mark(v,"clinic")
		elif eat(v,"clinic") and not v.get("debts",[]).is_empty():
			unique(v,"due",1.01)
			after(1.,"pulse",v,50.,"due",0.,1,"clinic")


func pay_share() -> void:
	var recipient := ward("due")
	if recipient.is_empty() or is_same(u,recipient) or not injured(recipient): return
	eat(recipient,"due")
	alter(50.)
	restore(recipient,raw*.5)


func painted_ally() -> void:
	if pets().size()>=2: return
	p.place_pet(m,at,{"petDmg":35,"petLife":4.,"petHP":30,"petArts":true,"turret":skill},2)


func gift_puppet() -> void:
	o["doll_guard"] = m.hp_max*.1
	var rival := select(around(o,1.,"ground",f),"near",o.at)
	if not has_target(rival): return
	rival["meet_t"] = now+1.
	rival["pet_serial"] = serial
	status(rival,"pet_contact",1.)


func order_puppet() -> void:
	var best := nearest_pet(m,99.)
	if best.has("remembered"): best["pet_target"]=best.remembered


func best_pair() -> Array:
	var pair_ := party("other range")
	pair_.sort_custom(func(left,right):return range_to(left)<range_to(right))
	return pair_.slice(0,2)


func reserve_meal() -> void:
	flag("waiting",1.)
	for v in best_pair(): mark(v,"early",1.)
	for v in line_hits(): mark(v,"early",1.)


func deliver_meal() -> void:
	if not has("waiting"): return
	for v: Dictionary in best_pair():
		if not marked(v,"early") and injured(v) and can_heal(v):
			use("waiting")
			heal(v,75.)
			return


func cast_interval(span: float) -> bool:
	var next: float = per_cast.get("pulse",m.activated+span)
	if now+.00001<next: return false
	per_cast["pulse"]=next+span
	return true


func protect_front() -> void:
	m.stolen_def -= 1.
	b._harm_member(team(),m,maxf(0.,raw-1.),false,{"share":true})
	x.val=0.


func urgent_call() -> void:
	for v in party("range"):
		if not p.impaired(v):
			eat(v,"hurt")
			continue
		if marked(v,"hurt"): continue
		mark(v,"hurt")
		if not skill and last_patient>=0 and v._serial!=last_patient and injured(v) and can_heal(v) and delay(2.):
			unique(v,"urgent")
			early(m,.4)


func reassign_call() -> void:
	if not ward("urgent").is_empty():
		var next := ward("urgent")
		if p.impaired(next): favor(next)
		eat(next,"urgent")


func alternate_pulse() -> void:
	if p.impaired(u):
		mark(u,"ail")
	elif marked(u,"ail"):
		for v in party("heal",1.,u,u):
			if p.impaired(v) and single(u):
				x.target=v
				return


func wheel_stop() -> void:
	var v := select(around({"at":at},1.),"near",at)
	if has_target(v): o["foe"]=v.id


func ore_signal() -> void:
	for stone in pets("mine"):
		if stone.ready>now: stone["await_order"]=x.sequence


func ore_enter() -> void:
	for stone in pets("mine"):
		if stone.ready>now or not stone.has("await_order"): continue
		for rival in around(stone,1.,"ground"):
			if rival.get("ore_code",-1)!=stone.await_order or not condition(rival,"reduceArmor"): continue
			stone.erase("await_order")
			stone["force"]=now
			break


func carrier() -> Dictionary:
	var uid := int(getv("carrier",-1))
	if uid<0 or not has("tool"): return {}
	var candidate: Dictionary=p.actor(uid)
	return candidate if marked(candidate,"fitted") else {}


func equip_tool(v: Dictionary, span: float) -> void:
	if v.is_empty() or not p.present(v): return
	m["loaned_tool"]=true
	keep("carrier",v._serial)
	unique(v,"fitted",span)
	flag("tool",span)
	b._fx("line",origin,pos(v),p.ink(m),3.,.18)


func choose_fitting() -> void:
	var candidates := party("other team")
	if candidates.is_empty(): return
	var unit := select(candidates,"atk")
	m["loaned_tool"]=true
	equip_tool(unit,8.)


func adjust_tool() -> void:
	equip_tool(a,local[".tool"]-now+2.)


func send_tool() -> void:
	var v := ally("","near",2.,a,a)
	if has_target(v): equip_tool(v,float(local[".tool"])-now)


func hunt_slash() -> void:
	var k := "seen:"+key_of(f)
	if val(k)>0: return
	put(k)
	x["twin"]=true
	alter(60.)
	x["nerves"]=true


func reset_route() -> void:
	for k in local.keys():
		if str(k).begins_with("seen:"): local.erase(k)


func nerve_link() -> void:
	for pending in p.tasks:
		if pending.serial!=serial or pending.foe!=nfoe() or not pending.data.has("convertElement"): continue
		if pending.get("pulse_no",0)!=2 or not single("nerves"): continue
		pending["ally_bonus"]=a._serial
		return


func fired_spirit() -> void:
	var v := select(around(f,1.,"",f),"near",at)
	if has_target(v): unique(v,"spirit",2.)


func manual_fitting() -> void:
	if not linked(u) or is_same(m,u): return
	var span := maxf(0.,m.since+8.-now) if not m.get("loaned_tool",false) else 0.
	if has("tool"): span = local[".tool"]-now
	if span<=0.:
		if not take("parts"): return
		span = 8.
		use("lengthened")
	equip_tool(u,span)
	x["ok"]=true


func reload_fitting() -> void:
	inc("parts",3)
	if not has("tool") and not party("other team").is_empty() and take("parts"):
		use("lengthened")
		choose_fitting()


func record_hunt() -> void:
	for task in p.tasks:
		if task.serial==serial and task.data.has("convertElement") and task.foe==f.id:
			nerve_link()
			return


func nerve_fire() -> void:
	p.strike(m,f,power()*.8,"元素",origin)


func use_cream() -> void:
	if not ward("priority").is_empty() and p.impaired(ward("priority")): favor(ward("priority"))



func return_ore() -> void:
	p.devices.erase(o)
	m["ore_stock"]=m.get("ore_stock",0)+1
	x["ok"]=true
	b._fx("line",o.at,origin,p.ink(m),3.,.23)


func paint_tip() -> void:
	var options := foes("ground").filter(func(v):
		var n: float = (pos(v)-origin).dot(face)/cell
		return n>=2. and n<=3. and p.line_of(m,origin,face,pos(v),m.live))
	unique(select(options,"far"),"tail")


func reserve_pilot() -> void:
	if m.charge>=1. and not skill:
		flag("saved")
		x.go=true


func lend_charm() -> void:
	var v := patient(1.,a,a)
	if v.is_empty(): return
	var life_ := minf(1.,a.charm_t-now)
	a.charm_t -= life_
	p.apply(v,"charm",life_,a.charm)
	v["charm_caster"] = serial


func record_order() -> void:
	if not b.pending.is_empty(): inc("loan:"+key_of(b.pending.back()))
	for op in b.pending:
		if op.get("class","") in ["重装","辅助"]: mark(op,"invite")


func deliver_order() -> void:
	# The member's generation changes between reservation and deployment.
	if a.get("commission",0.)>0. and single(a) and m.feed_count<m.live.get("feedCap",3):
		keep("rider",a._serial)


func record_roll() -> void:
	var k := "draw:"+str(f.kind)
	if war.has(k): return
	war[k]=true
	war["tickets"]=mini(3,war.get("tickets",0)+1)


func begin_roll() -> void:
	if war.get("tickets",0)>0:
		m.rotation=war.get("roll",0)
		war.tickets -= 1


func give_luck() -> void:
	var k := "roll:"+key_of(f)
	var mask := int(per_cast.get(k,0)) | (1<<int(m.get("rotation",0)))
	per_cast[k]=mask
	if mask!=7 or not single(f): return
	var v: Dictionary = p.actor(int(getv("other:"+key_of(f),-1)))
	if p.present(v): sp(v)


func eighth() -> void:
	var batch: Dictionary=x.get("shot",{})
	var step_: int = batch.get("pulse_no",-1)
	if step_==0: batch["first_beat"]=true
	if step_==4 and batch.get("first_beat",false) and single("fusion"): fever()


func chord_hit() -> void:
	if not skill: slow(f,80.,.6)
	else: halt(f,.6)


func five_notes() -> void:
	for rival in around(m,1.):
		for i in 5: after(.04+.09*i,"ar",rival,20.)


func fright() -> void:
	for v in around(m,2.):
		if not p.boss(v) and not v.get("unstoppable",false) and not v.get("fear_immune",false):
			mark(v,"fear",m.duration+.1)


func take_aim() -> void:
	var victim := select(foes("!boss"),"near")
	if not has_target(victim): return
	status(victim,"taunt",minf(4.,m.doll_until-now))
	victim["locked"]={}


func save_song() -> void:
	var singer := select(x.get("list",[]).filter(func(v):return v.name=="丰川祥子"))
	if not singer.is_empty(): m["preferred_patient"]=singer._serial


func early_recovery() -> void:
	flag("split")
	keep("restore_at",now+raw)


func pay_recovery() -> void:
	if not has("paid"):
		self_life(12.5)
		flag("paid")


func spring_shield() -> void:
	if m.eq<1: return
	m.eq -= 1
	armor(m,15.,m.active_until-now)
	inflict(around(m,1.,"!boss !elite"),"stun",.5)


func wolf_mark() -> void:
	ph(f,55.)
	if condition(f,"cold"):
		status(f,"freeze",1.)
		if condition(f,"freeze"): x["wolf"]=true
	status(f,"cold",1.)


func wolf_flank() -> void:
	var list := around(f,1.,"range cold",f)
	var v := select(list,"near",at)
	if not v.is_empty(): x.shot["shift"]=v.id


func big_bomb() -> void:
	for task in p.tasks:
		if task.serial!=serial or task.generation!=m.generation or not task.data.has("dump"): continue
		var enemy: Dictionary=p.enemy(task.foe)
		if not marked(enemy,"muted") or not condition(enemy,"silence"): continue
		task.data=task.data.merged({"ground":true,"r":1.2,"dmg":125.},true)
		task.type="blast"
		return


func pulse_stone() -> void:
	for foe in foes("@stone"):
		if not near(foe,1.): eat(foe,"stone")
		elif now>=getv("stone:"+key_of(foe),now+1.):
			element(foe,"nerve",25.)
			keep("stone:"+key_of(foe),now+1.)


func nerve_bell() -> void:
	for v in around(m,1.5,"ground"):
		ar(v,45.)
		element(v,"nerve",25.)


func minos_swing() -> void:
	var k := "ride:"+key_of(a)
	if has(k): return
	flag(k)
	halt(f,.4)
	if same and x.basic: x.shot["hometown"]=true


func minos_gift() -> void:
	if x.get("landed",0)<3 or m.shield<=x.get("original_shield",0.): return
	var v := ally("other minos","low")
	if not has_target(v): return
	var amount: float=(m.shield-x.original_shield)*.5
	m.shield-=amount
	p.shield(v,amount)


func scent() -> void:
	for v in party("other range"):
		if hp(v)<=hp(): aura(v,"guard",10.)
		elif condition(v,"infusion"): mark(v,"crossed")


func mercy() -> void:
	if condition(f,"mercy"): return
	f["mercy_id"]=serial
	status(f,"mercy",1.)
	f["locked"]={}
	x.val=maxf(0.,f.hp-1.)


func match_halves() -> void:
	var all: Array=p.targets(m,origin,face,m.kit)
	all=all.filter(func(v):return hp(v)<=.5)
	if all.size()>=2:
		x["focus_targets"]=all.slice(0,2)
		alter(75.)


func finish_mark() -> void:
	var rival := select(around(f,1.,"!mercy",f).filter(func(v):return hp(v)<.5),"near",at)
	unique(rival,"marked")


func next_commission() -> void:
	var v: Dictionary=p.actor(int(getv("rider",-1)))
	keep("rider",-1)
	if p.ready_for_sp(v) and p.present(v): x.target=v


func clock_beat() -> void:
	var k:= "beat:"+key_of(f)
	if x.shot.get(k,false): return
	x.shot[k]=true
	if roll(10.): status(f,"fragile",2.,10.)


func tick_stone() -> void:
	if not marked(f,"stone"): keep("stone:"+key_of(f),now+1.)
	mark(f,"stone")


func pilot_step() -> void:
	if not has("stored") and now>=float(getv("avoid",m.since+9.)):
		flag("stored")
		keep("avoid",now+9.)


func take_flight() -> void:
	if skill and has("saved"): return
	if use("stored"):
		use("saved")
		dodge()
	keep("avoid",now+9.)


func scent_heal() -> void:
	for v in party("other range"):
		if hp(v)<=hp() and condition(v,"infusion") and eat(v,"crossed") and once(v): heal(v,25.)


func keep_paint() -> void:
	if m.active_until-now>maxf(.08,p.cycle(m,m.live,true)+.05): return
	focus(prior("tail"),3.)


func carry_ticket() -> void:
	var id := "loan:"+key_of(a)
	if val(id)>0: sp(a,val(id))
	put(id,0)


func pop_note() -> void:
	if x.get("n",0)==0: put("pattern",0)
	elif inc("pattern")==2: flag("scatter")
	elif val("pattern")==3: put("pattern",0)


func recoil_pair() -> void:
	after(.10,"ph",f,20.)
	after(.20,"ph",f,20.)


func strength_first() -> void:
	if not has("paid"): self_life(25.)
	else: self_life(12.5)
	use("paid")
	use("split")


func wind_guard() -> void:
	for rider in party("other range"):
		if not p.airborne(rider): continue
		aura(rider,"guard",10.)
		var bird := select(around(rider,.5,"flying"),"near",pos(rider))
		if has_target(bird) and delay(2.,rider):
			halt(bird,.4)
			unique(rider,"rider")


func transfer_notes() -> void:
	var source: Dictionary = x.after
	if source.get("inherited",false) or source.next>source.until+.0001: return
	var foe := close_to(f)
	if not has_target(foe): return
	var dots: Dictionary = foe.get_or_add("bleeds",{})
	if dots.has(serial) and dots[serial].until>=now: return
	dots[serial]=source.duplicate()
	dots[serial]["inherited"]=true


func rust_echo() -> void:
	var origin_: Dictionary = line_hits().front()
	if skill and has("relay_rust") and line_hits().size()>1:
		var ready_ := line_hits().filter(func(v):return not condition(v,"corrosion_burst"))
		if ready_.size()==1:
			take("sounds")
			element(ready_[0],"corrosion",25.)
			return
	var option := close_to(origin_)
	if has_target(option) and take("sounds"): element(option,"corrosion",25.)


func rust_round() -> void:
	for rival in foes(""):
		if condition(rival,"corrosion_burst"): eat(rival,"tarnish")


func next_song() -> void:
	if is_same(x.list.front(),m):
		alter(120.)
		x.more+=1


func mark_jump() -> void:
	for v in x.list:
		if eat(v,"camouflage"):
			favor(v)
			return


func arm_shield() -> void:
	if eat(f,"insulated"):
		lower(power()*.25)
	elif delay(2.,f): mark(f,"insulated")


func shelter_aim() -> void:
	if party("other range").size()<2: return
	for v in x.list:
		if is_same(m,v): continue
		for rival in foes(""):
			if rival.get("locked",{}).get("serial",-1)==v._serial:
				favor(v)
				return


func attach_fuses() -> void:
	mark(f,"fuse")
	var other := target("range","near",f)
	mark(other,"fuse")


func extra_drones() -> void:
	var targets_: Array = m.tracks.map(func(key):return p.enemy(key))
	if targets_.size()<2 or not targets_.all(func(v):return has_target(v)): return
	for foe in targets_.slice(0,2): ar(foe,35.)


func hand_reserve() -> void:
	if p.ready_for_sp(a):
		sp(a)
		use("owed")
	else: unique(a,"paid")


func assist_air() -> void:
	var v := ward("paid")
	if not v.is_empty() and p.ready_for_sp(v):
		sp(v)
		use("owed")
		eat(v,"paid")


func umbrella() -> void:
	for v in party("other"):
		if not marked(v,"hit_air"): continue
		if not near(v,2.): mark(v,"outside")
		elif eat(v,"outside") and injured(v) and single(v): unique(v,"under")


func air_last() -> void:
	heal(m,70.)
	var list := party("other range heal")
	list.sort_custom(func(i,j):return hp(i)<hp(j))
	heal_all(list.slice(0,3),70.)


func arrow_ring() -> void:
	var pt: Dictionary = getv("arrows")
	for v in around(pt,.8):
		ar(v,60.)
		if p.weight(v)<=3.: status(v,"lift",.5)


func suppress_target() -> void:
	if has_target(f): unique(f,"suppress",1.)


func start_kick() -> void:
	if not per_cast.has("locked"):
		var options: Array=x.list.filter(func(v):return not p.blocked(v))
		var v := select(options,"random")
		if has_target(v): per_cast["locked"] = v.id
	focus(p.enemy(int(per_cast.get("locked",-1))),3.)


func bones() -> void:
	if rank>=4:
		for v in foes(""):
			if not near(v,1.2,site()) or p.flying(v): per_cast.erase("stand:"+key_of(v))
	for v in around(site(),1.2,"ground"):
		aura(v,"blind",15. if p.weight(v)>=3 else 10.)


func heavy_station() -> void:
	for foe in foes(""):
		var k: String = "stand:"+key_of(foe)
		if not line_hits().has(foe) or p.weight(foe)<3:
			per_cast.erase(k)
		else:
			per_cast[k]=int(per_cast.get(k,0))+1
			if per_cast[k]==3 and single(foe): halt(foe,.5)


func pillar_holds() -> void:
	for target_ in foes("range blocked"): aura(target_,"weak",10.)


func weaker() -> void:
	for target_ in foes("range blocked"):
		if delay(3.,target_): status(target_,"weaken",2.,12.)


func leave_column() -> void:
	for obj in ([o] if event=="broken" else pets("tower")):
		var rival: Dictionary=p.enemy(obj.get("caught",-1))
		if not has_target(rival) or obj.get("released",false): continue
		if not condition(rival,"held") and obj.get("release",-1.)<=now: continue
		obj["released"]=true
		status(rival,"weaken",maxf(1.,rival.get("weaken_t",now)+1.-now),12.)


func first_glory() -> void:
	var key := "gift:"+key_of(a)
	if has(key): return
	flag(key)
	alter(110.)


func best_elite() -> void:
	var v := select(foes("range").filter(func(r):return p.heavy(r) or p.boss(r) or r.get("elite",false)),"atk")
	if not has_target(v) or not delay(1.,v): return
	unique(v,"sign",1.)
	status(v,"focus",1.)


func look_in() -> void:
	for v in foes(""):
		var k := "observe:"+key_of(v)
		if view(v,skill):
			if not local.has(k): keep(k,now-dt)
			if now>=getv(k)+4.: mark(v,"seen")
		else:
			local.erase(k)
			if eat(v,"seen") and skill and m.entered_ids.has(v.id): mark(v,"left")


func remember_in() -> void:
	for v in foes("range @left"):
		if eat(v,"left") and single(v): mark(v,"seen")


func assist_station() -> void:
	var drone := pet("outpost")
	if drone.is_empty(): return
	mark(f,"allocated")
	ph(f,55.)
	b._fx("bolt",drone.at,at,p.ink(m),4.,.15)


func station_reset() -> void:
	if use("change") and count_hits()>1: ph(line_hits()[1],30.)


func corrode_circle() -> void:
	for v in around(m,1.,"ground"): element(v,"corrosion",25.)


func see_spray() -> void:
	var cases := party("").filter(func(v):return can_heal(v))
	var patient_ := select(cases,"low")
	if not patient_.is_empty(): unique(patient_,"spray")


func follow_spray() -> void:
	var v := ward("spray")
	if v.is_empty(): return
	if not injured(v) or not can_heal(v):
		if not x.list.is_empty(): eat(v,"spray")
		return
	eat(v,"spray")
	for i in range(x.list.size()-1,-1,-1):
		if is_same(v,x.list[i].ally): x.list.remove_at(i)
	x.list.push_front({"ally":v,"at":pos(v),"ratio":hp(v)})


func issue_drill(all_teams := false) -> void:
	for v in party("melee"):
		if not all_teams and not linked(v): continue
		if all_teams: v["tactics_until"]=now+4.
		mark(v,"plates",4.)


func drill_line() -> void:
	if is_same(m,a) or not linked(a) and not has("global"): return
	var t := "signal:"+key_of(a)
	if a.get("tactics_until",-1.)<=now or not contact: return
	mark(f,t,1.)


func answer_drill() -> void:
	for v in party("other melee"):
		if eat(f,"signal:"+key_of(v)): ph(f,50.)


func step_forward() -> void:
	var squad: Dictionary = p.team(m)
	if squad.is_empty() or not is_same(squad.members.front(),a) or not battle("successor"): return
	x["successor"]=serial
	flag("lead")


func order_team() -> void:
	for v in party("team charge"): sp(v)


func share_impact() -> void:
	if arts or x.get("terrain",false) or raw<=0.: return
	if not skill and not marked(a,"keep_guard"): return
	if skill and (has("redirected") or not is_same(ally("team other","near"),a)): return
	if skill: flag("redirected")
	else: eat(a,"keep_guard")
	var part := raw*.3
	x.val -= part
	b._harm_member(p.team(m),m,part,true,{"foe":f},false)


func faded_guard() -> void:
	if not has("redirected"): unique(ally("team other"),"keep_guard",3.)


func shot_after_dodge() -> void:
	if not has_target(f) or not view(f) or now<float(getv("blast_at",0.)): return
	keep("blast_at",now+2.)
	var linked_ := around(f,1.)
	zone(f,1.,60.,"ar")
	if linked_.size()>=2: keep("blast",{"at":at,"time":now})


func aftershock() -> void:
	var record: Dictionary = local.get("blast",{})
	if record.is_empty() or record.time!=now or not once(): return
	b.potential.later(m,tier,.5,"zone",record,40.,"ar",0.,1,"",.5)


func robot_wound() -> void:
	if not has_target(f): return
	status(f,"fragile",3.,15.)
	f["safety_owner"]=serial
	f["safety_team"]=group(m)
	f["safety_end"]=now+3.


func residual_heat() -> void:
	if f.get("safety_owner",-1)!=serial or f.safety_end<=now or group(a)!=f.safety_team: return
	f.erase("safety_owner")
	status(close_to(f),"fragile",f.safety_end-now,15.)


func smoke_cover() -> void:
	var client := ally("other range !melee","low")
	if not client.is_empty(): unique(client,"fog",3.)


func stun_prize() -> void:
	status(f,"stun",.2)
	if condition(f,"stun"): mark(f,"lotto",.2)


func firework() -> void:
	for v in line_hits():
		if marked(v,"lotto") and condition(v,"stun") and single():
			ph(v,50.)
			return


func save_guard() -> void:
	for v in party("other"):
		if v.get("first_guard_owner",-1)!=serial or not condition(v,"first_guard"): continue
		if p.is_guarded(origin,pos(v)):
			if now<m.since+3.: mark(v,"next",.16)
			elif eat(v,"away"): v.first_guard_t=maxf(v.first_guard_t,now+2.)
		elif eat(v,"next"):
			v.first_guard_t=now+2.
			mark(v,"away",2.)


func amplify_chant() -> void:
	for foe in foes("range"):
		if foe.get("elements",{}).get("necro",0.)>0.: aura(foe,"arts",10.)


func new_choir() -> void:
	var previous: Dictionary = p.actor(m.get("chorus_id",-1))
	if m.get("chorus_id",-1)<0 or (p.present(previous) and view(previous,true)): return
	var other := ally("other range","atk",999.,{},previous)
	if other.is_empty() or not single(): return
	m.chorus_id=other._serial
	other.get_or_add("mod",{})["chorus_id"]=serial
	previous.get("mod",{}).erase("chorus_id")
	b._fx("line",origin,pos(other),p.ink(m),4.,.24)


func confess(v: Dictionary, duration: float) -> void:
	if not has_target(v): return
	status(v,"sleep",duration)
	if condition(v,"sleep"): mark(v,"bench",duration)


func retarget_sleepers() -> void:
	if not condition(f,"sleep"): return
	for archer in party("other team !melee"):
		var active_: Dictionary = p.profile(archer)
		var opts := []
		for target_: Dictionary in b.foes:
			if not p.eligible(archer,target_,active_) or not view(target_,p.active(archer),archer): continue
			opts.append(target_)
		var replacement := select(opts,"exit")
		if replacement.is_empty(): continue
		for pending in b.strikes:
			if is_same(pending.get("member",{}),archer) and pending.get("focus",-1)==f.id:
				pending.focus=replacement.id
				pending.target=replacement.at
		for pending in p.tasks:
			if pending.get("serial",-1)==archer._serial and pending.get("foe",-1)==f.id and pending.type=="direct":
				pending.foe=replacement.id
				pending.point=replacement.at
		for i in archer.get("tracks",[]).size():
			if archer.tracks[i]==f.id: archer.tracks[i]=replacement.id
		if archer.get("focus_foe",-1)==f.id: archer.focus_foe=replacement.id
		mark(archer,"turn",.25)


func pass_confession() -> void:
	confess(f,1.)
	sp(a)
	retarget_sleepers()


func paint_low() -> void:
	var best := {}
	var expiry := INF
	for v in x.list:
		if not marked(v,"spray"): return
		var end: float = local[".spray:"+key_of(v)]
		if end<expiry:
			expiry=end
			best=v
	focus(best,2.)


func last_slash() -> void:
	if p.boss(f) or p.heavy(f) or f.get("elite",false) or f.get("fear_immune",false) or f.get("unstoppable",false): return
	status(f,"retreat",.5)
	status(f,"fear",.5)
	mark(f,"flee",.5)


func chase_slash() -> void:
	for v in x.get("pool",[]):
		if marked(v,"flee") and condition(v,"fear"):
			x["first"]=v
			return


func burst_life() -> void:
	var last: float = maxf(m.get("burst_active_t",0.),m.get("mad_burst_t",0.))
	var prev: float = local.get("next_life",now-dt+1.)
	if now>last+maxf(.055,dt) or last<=0.:
		local.erase("next_life")
		return
	while prev<=minf(last,now)+.00001:
		self_life(3. if m.get("mad_burst_t",0.)>=prev-.00001 else 1.)
		prev+=1.
	local["next_life"]=prev
