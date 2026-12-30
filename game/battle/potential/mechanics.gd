extends "res://battle/potential/effects.gd"


## Repeatable tests and small shared actions. The target and duration always
## come from the actor's own rule. Empty lists have no fallback to off-map units.
func can_act() -> bool:
	return alive and m.hp>0. and not m.casting and m.rest_until<=now and not p.status(m,"stun") and not p.status(m,"sleep") and not p.status(m,"freeze")


func engaged() -> bool:
	return p.engaged(m)>0 or now-last_strike<.1 and m.get("attack_module","")=="contact"


func prepared() -> bool:
	return can_act() and m.next_basic<=now+.00001


func percent(v: Dictionary) -> float:
	return 100.*hp(v)


func spill() -> float:
	return x.get("spill",0.)


func before(v: Dictionary = {}) -> float:
	var subject := v if not v.is_empty() else (u if event in ["heal","cure"] else (a if event in ["incoming","hurt","lethal"] else f))
	if subject.is_empty(): return 0.
	return float(x.get("before",subject.hp))/maxf(1.,float(subject.hp_max))


func fresh(v: Dictionary) -> bool:
	return int(v.get("visits",1))==1


func choose_mark(label := "mark") -> Dictionary:
	for v: Dictionary in x.get("list",[]):
		if marked(v,label): return v
	return {}


func aim_mark(label := "mark", consume := false) -> void:
	var enemy := choose_mark(label)
	if enemy.is_empty(): return
	focus(enemy,2.)
	if consume: eat(enemy,label)


func aim_for(code: String, method := "first") -> Dictionary:
	var list: Array = x.get("list",[])
	return select(list.filter(func(v): return matches(v,code)),method)


func last() -> Dictionary:
	return p.enemy(last_enemy)


func recent() -> Dictionary:
	return p.actor(last_patient)


func close_ally(v: Dictionary, radius := 1., filter := "other", method := "low") -> Dictionary:
	return ally(filter,method,radius,v,v)


func seen(v: Dictionary) -> bool:
	return has_target(v) and view(v,skill)


func strike_again(kind := "ph", pct := 100., reason := "range", mode := "near") -> void:
	var other := target(reason,mode)
	if not has_target(other): return
	if kind=="ph": ph(other,pct)
	elif kind=="ar": ar(other,pct)
	elif kind=="pure": pure_hit(other,pct)
	elif kind=="splash": zone(other,1.,pct,"ar")


func refund(value := 1.) -> void:
	if m.get("field_active",false):
		m.refund = m.get("refund",0.)+value
	elif m.get("active_until",0.)>now:
		after(m.active_until-now+.05,"sp",m,value)
	else: trickle(value)


func add_time(v: Dictionary, seconds: float) -> void:
	if p.present(v) and v.active_until>now:
		v.active_until += seconds


func take_charge(v: Dictionary, amount := 1.) -> void:
	if p.present(v) and v.sp_cost>0: v.charge = maxf(0.,v.charge-amount/float(v.sp_cost))


func ticks(v: Dictionary, count: int, amount: float, dtick := 1., by_hp := false) -> void:
	after(dtick,"life" if by_hp else "heal",v,amount,"",dtick,count)


func leave_mark(v: Dictionary, seconds: float, label := "mark") -> void:
	if valid(v): unique(v,label,seconds)


func hold(k: String, limit := 1, count := 1) -> void:
	inc(k,limit,count)


func forget(k: String) -> void:
	local.erase(k)


func set_x(k: String, value: Variant = true) -> void:
	x[k] = value


func raw_shield(v: Dictionary, amount: float, seconds: float, percent: float, kind := "any") -> void:
	if p.present(v):
		b.potential.shield(m,v,amount,seconds,kind,9999,percent)


func once_every(v: Dictionary, seconds: float) -> bool:
	return not v.is_empty() and delay(seconds,v)


func guard_one(v: Dictionary, strength := 50., seconds := 99999.) -> void:
	guard(v,seconds,"ph",strength)


func owner_is(v: Dictionary) -> bool:
	return is_same(m,v)


func main_target() -> bool:
	return x.get("shot",{}).get("main",nfoe())==nfoe()


func noted(v: Dictionary, k := "mark") -> bool:
	return marked(v,k)


func ball() -> bool:
	return x.get("lead",false) and not p.team(a).get("highland",false)


func roll_sign() -> void:
	war["sign"] = p.pick(["atk","haste","hp"])


func lend_sign(v: Dictionary) -> void:
	if war.has("sign") and p.present(v): aura(v,war.sign,12. if war.sign=="hp" else 7.)


func serve(v: Dictionary) -> void:
	if not p.present(v) or not can_heal(v) or is_same(v,m): return
	if injured(v): after(2.,"heal",v,25.,"",0.,1,"visit")
	if rank>=3 and not marked(v,"meal") and use("meal"): mark(v,"meal")


func extra_care(v: Dictionary) -> void:
	if not p.present(v): return
	heal(v,100.)
	serve(v)
	eat(v,"walk")


func share_smoke() -> void:
	for v: Dictionary in party("@rx"):
		var visitor := close_ally(v,.5,"","near")
		if visitor.is_empty(): continue
		eat(v,"rx")
		mark(visitor,"smoke",2.)


func broadside() -> void:
	var victim := ahead(2.,1.,{},"flying") if rank==4 else {}
	if victim.is_empty(): victim = ahead(2.,1.,{},"ground")
	if victim.is_empty(): return
	m.next_basic = now+p.cycle(m,p.profile(m))
	b.Operators._gesture(b,m,origin.direction_to(pos(victim)))
	ph(victim,80.)
	mark(victim,"lance",2.)


func claim_order() -> void:
	b.command_saved = false
	war["order"] = true


func mist(v: Dictionary) -> void:
	if has_target(v): v["mist_until"] = now+1.


func fortune_blast() -> void:
	if skill: hit_all(foes(),170,"ar")
	else: strike_again("splash")


func stored(k: String, v: Dictionary = {}) -> float:
	return maxf(0.,float(local.get("."+k+(":"+key_of(v) if not v.is_empty() else ""),-1.))-now)


func through(v: Dictionary, length := 1., width := 1., filter := "") -> Dictionary:
	if v.is_empty(): return {}
	var old := face
	if origin.distance_to(pos(v))>.01: face = origin.direction_to(pos(v))
	var result := ahead(length,width,v,filter)
	face = old
	return result


func held() -> bool:
	return not high and team().get("cradled",-1.)>now


func rebound(k := "reset_next") -> void:
	m[k] = true
	m.next_basic = now


func debt(seconds: float) -> void:
	p.recall(seconds,m)


func new_sp(v: Dictionary, value := 1.) -> void:
	if p.present(v): sp(v,value)
	elif not v.is_empty(): war["pre"+key_of(v)] = value


func prepped(v: Dictionary) -> bool:
	return war.has("pre"+key_of(v))


func prepay(v: Dictionary) -> void:
	sp(v,float(war.get("pre"+key_of(v),1.)))
	war.erase("pre"+key_of(v))


func taunts(radius := 1., span := 1., filter := "") -> void:
	inflict(around(m,radius,filter),"taunt",span)


func mark_left(v: Dictionary, label := "mark", value := 1.) -> void:
	local["credit"+label] = stored(label,v)*value
	mark(v,"credit"+label,.1)
	eat(v,label)


func idle_fire(reach: float, seconds: float, value: float, kind := "ph", k := "", duration := 1., strength := 1., airborne := true) -> void:
	var v := ahead(reach,1.,{},"" if airborne else "ground")
	if v.is_empty(): return
	b.Operators._gesture(b,m,origin.direction_to(pos(v)))
	m.next_basic = now+seconds
	immediate(v,power()*value*.01,kind=="ar",kind=="pure")
	if k!="":
		status(v,k,duration,strength)
		mark(v,k,duration)


func time_left(v: Dictionary, k: String) -> float:
	var key := k+("_until" if k in ["stun","halt","mist","sunder","ice","guard"] else "_t")
	return maxf(0.,float(v.get(key,0.))-now)


func throw_next() -> void:
	if m.get("extended_throw",false): m.erase("extended_throw")
	elif every(3): m["extended_throw"] = true


func take_on(v: Dictionary) -> void:
	if not p.present(v) or is_same(v,a): return
	var value := raw
	x.val = 0.
	b._harm_member(p.team(v),v,value,false,{"share":true})


func pass_shell(share := 1.) -> void:
	var used := minf(raw*share,m.shield)
	m.shield -= used
	lower(used)
	b._fx("line",origin,pos(a),Color("#96e2ff"),4.,.21)


func recipe(k := "rx") -> void:
	var cancel := false
	for v in party("@"+k+" !range"):
		eat(v,k)
		if cancel: continue
		heal(v,25)
		cancel = true
	if cancel:
		for v in party("@"+k): eat(v,k)


func trio(label: String, strength := 50.) -> void:
	var next := patient(999.,{},u,"range")
	if inc(label,3)<3 or next.is_empty(): return
	put(label,0)
	heal(next,strength)


func meals(k: String, delta := 1., strength := 30.) -> void:
	for v in party("@"+k+" !range"):
		eat(v,k)
		if delay(4.,v): after(delta,"heal",v,strength)


func favor(v: Dictionary) -> void:
	var list: Array = x.get("list",[])
	if v.is_empty() or not list.has(v): return
	list.erase(v)
	list.push_front(v)


func share_guard(filter: String, radius: float, strength := 50., seconds := 99999., kind := "ph") -> void:
	for v in party(filter,radius): guard(v,seconds,kind,strength)


func slowed(v: Dictionary) -> bool:
	return condition(v,"freeze") or condition(v,"snare") or condition(v,"cold") or condition(v,"slow")


func shorten(v: Dictionary, k: String, factor := .5) -> void:
	var key := k+("_until" if k in ["stun","halt"] else "_t")
	if v.get(key,0.)>now: v[key] = now+time_left(v,k)*factor


func shake(v: Dictionary) -> void:
	if condition(v,"freeze"): shorten(v,"stun")
	for k in ["freeze","slow","snare","cold"]: shorten(v,k)


func area_mark(point: Vector2, radius: float, duration: float, effect: String, t: float, value := 1.) -> void:
	local.get_or_add("zones",[]).append([point,radius,now+duration,effect,t,value])
	b._fx("ring",point,point,p.ink(m),cell*radius,minf(duration,.6))


func fields() -> void:
	var zones: Array = local.get("zones",[])
	for area in zones.duplicate():
		if area[2]<now:
			zones.erase(area)
			continue
		inflict(around({"at":area[0]},area[1]),area[3],area[4],area[5])


func pet_restore(v: Dictionary, pct := 10.) -> void:
	if v.is_empty() or v.get("hp",0.)<=0.: return
	v.hp = minf(v.max_hp,v.hp+v.max_hp*pct*.01)


func new_pet(where: Vector2, strength := 100., cap := 6) -> Dictionary:
	var unit: Dictionary = p.place_pet(m,p.safe_position(where,origin),p.profile(m),cap)
	if not unit.is_empty(): unit.hp = unit.max_hp*strength*.01
	return unit


func nearest_pet(v: Dictionary, radius := 1., kind := "pet") -> Dictionary:
	var obj := select(pets(kind),"near",pos(v))
	if near(obj,radius,v): return obj
	return {}


func redirect_pet(v: Dictionary) -> void:
	var bait := nearest_pet(v)
	if not bait.is_empty() and not f.is_empty() and single(bait.id): f["lure_pet"] = bait.id


func shard(v: Dictionary) -> void:
	var reach := close_to(v,.8,"!reduceArmor !sunder")
	if reach.is_empty(): return
	if condition(v,"sunder"): reach["sunder_until"] = v.sunder_until
	if p.status(v,"reduceArmor"): p.apply(reach,"reduceArmor",time_left(v,"reduceArmor"),v.reduceArmor)


func shuriken(v: Dictionary) -> void:
	var job := {"time":now+.5,"at":pos(v),"kind":"ice","power":power()*.45}
	m.delayed.append(job)


func draw_foes(list: Array, seconds: float, distance_limit: float) -> void:
	if list.size()>1 and near(list[0],distance_limit,list[1]):
		halt(list[0],seconds)
		halt(list[1],seconds)


func credit(v: Dictionary, label: String) -> void:
	if v.is_empty(): return
	war[label] = v._serial


func spend(v: Dictionary, label: String) -> bool:
	if v.is_empty() or war.get(label,-999)!=v.get("_serial",-1): return false
	war.erase(label)
	return true


func all_shots() -> Array:
	return x.get("selected",line_hits())


func choose_pair(list: Array, status_key: String) -> Array:
	return list.filter(func(v): return condition(v,status_key))


func steps(v: Dictionary) -> float:
	return float(p.team(v).get("travel",0.))/cell


func walked(length: float, requirement := true, who := {}) -> bool:
	var v := m if who.is_empty() else who
	var key := name_key("walk")
	var amount := float(local.get(key,0.))
	if requirement:
		var squad := group(v)
		if squad>=0 and squad<b.teams.size():
			amount += float(b.teams[squad].get("measure_walk",0.))/cell
	else: amount = 0.
	local[key] = fmod(amount,length)
	return amount>=length


func remaining(v: Dictionary) -> float:
	return maxf(0.,float(v.get("next_basic",now))-now)


func accelerate(v: Dictionary, portion := .5) -> void:
	early(v,remaining(v)*portion)
	if is_same(v,m) and remaining(v)<=.0001: m["cut_cycle"] = portion


func challenge(v: Dictionary, distance_limit := 1., seconds := 1.) -> void:
	if not has_target(v): return
	var old := pos(v)
	push(v,distance_limit)
	if old.distance_to(pos(v))+.001<distance_limit*cell and not p.boss(v): halt(v,seconds)


func cycle_target(label: String, n: int) -> bool:
	var k := name_key(label)
	if int(local.get(k,-1))!=nfoe():
		local[k] = nfoe()
		local[k+"n"] = 0
	return inc(k+"n")%n==0


func snare_field(pos_: Vector2, radius: float, duration: float, kind: String, t: float, strength := 1., cap := 1, skip := true) -> void:
	var prior_ids := {}
	if skip:
		for v in around({"at":pos_},radius): prior_ids[v.id] = true
	local.get_or_add("traps",[]).append({"at":pos_,"r":radius,"until":now+duration,"seen":prior_ids,"limit":cap,"kind":kind,"t":t,"power":strength,"bonus":false})
	b._fx("ring",pos_,pos_,p.ink(m),radius*cell,minf(.5,duration))


func trap_tick() -> void:
	var traps: Array = local.get("traps",[])
	for trap in traps.duplicate():
		if trap.until<now or trap.limit<=0:
			traps.erase(trap)
			continue
		for v in around(trap,trap.r):
			if trap.seen.has(v.id): continue
			trap.seen[v.id] = true
			status(v,trap.kind,trap.t,trap.power)
			trap.limit -= 1
			if trap.limit<=0: break


func add_field_time(v: Dictionary, extra := 1.) -> void:
	for trap in local.get("traps",[]):
		if trap.until>now and not trap.bonus and near(v,trap.r,trap):
			trap.until += extra
			trap.bonus = true
			break


func midpoint(list: Array) -> Vector2:
	if list.is_empty(): return origin
	var total := Vector2.ZERO
	for v: Dictionary in list: total += pos(v)
	return total/list.size()


func follow_vanguard() -> void:
	for v: Dictionary in party("other team 先锋"):
		if near(v,1.): mark(v,"inside")
		elif eat(v,"inside"): after(1.,"heal",v,10.,"",1.,3,"flag"+key_of(v))


func flags() -> void:
	for v: Dictionary in party("@wing"):
		if near(v,1.): mark(v,"wing",2.)
		elif stored("wing",v)>2.: mark(v,"wing",2.)


func record_duo(k: String, duration := 2.) -> void:
	var old := prior("target"+k)
	if not old.is_empty() and not is_same(old,f):
		unique(select([old,f],"exit"),k,duration)
	unique(f,"target"+k)


func handoff(v: Dictionary, other: Dictionary, pct := 50.) -> void:
	restore(other,minf(spill(),(raw+spill())*pct*.01))


func refresh_melee() -> void:
	m.next_basic = now


func give_move(v: Dictionary, points: int) -> void:
	if not has_target(v): return
	m.last_enemy = v.id
	m.same_hits = points


func watch_stuns() -> void:
	for v in foes():
		if marked(v,"out") and (condition(v,"stun") or condition(v,"bind")) and single(v):
			ph(v,50.)
			eat(v,"out")


func zone_repeat() -> void:
	if not m.has("site"): return
	var point: Vector2 = m.site
	b.potential.later(m,tier,1.,"pulse",{"at":point},40,"spores",0.,1,"spore")


func site() -> Dictionary:
	return {"at":m.get("site",origin)}


func remedy() -> void:
	var group := around({"at":at},1.)
	for v: Dictionary in group:
		ar(v,40)
		status(v,"silence",1.)
		slow(v,30,1.)


func infected(v: Dictionary) -> bool:
	return v.get("infected",v.get("kind","") in ["slime","walker","runner","crawler"])


func front_line(v: Dictionary, n := 2., width := 1.) -> bool:
	return not v.is_empty() and p.line_of(m,origin,face,pos(v),{"line":n,"width":width})


func interrupt(v: Dictionary, shorten_by := 0.) -> void:
	if v.is_empty() or p.boss(v) or v.get("locked",{}).is_empty() or v.get("unstoppable",false): return
	if shorten_by>0. and v.locked.get("at",0.)>now+shorten_by: return
	v.locked = {}
	v.cool = maxf(v.get("cool",0.),.3)
	b._fx("ring",v.at,v.at,p.ink(m),cell*.6,.2)


func retarget_track() -> void:
	var next := target("base")
	if not next.is_empty():
		m.tracks.clear()
		m.tracks.append(next.id)
		early(m,100.)


func next_sniper(v: Dictionary) -> void:
	status(v,"reveal",2.)
	mark(v,"drone",2.)


func retaliate(list: Array, factor := .5) -> void:
	for v in list: immediate(v,m.def*factor)


func remake() -> void:
	var gear := pets("gear")
	for obj in gear:
		if obj.get("used",false) or obj.get("moved",false): continue
		var old: Dictionary = p.actor(obj.holder)
		var someone := ally("!post","near",1.,obj,old)
		if someone.is_empty() or not near(someone,.55,obj) or near(old,.55,obj): continue
		obj.holder = someone._serial
		obj["moved"] = true
		p.refresh_gear(old)
		p.refresh_gear(someone)
		p.apply(someone,"gadget",maxf(.1,obj.until-now),10.)


func refill() -> void:
	var obj := pet("gear")
	if obj.is_empty(): return
	obj.until = now+4.
	obj.used = false
	var v: Dictionary = p.actor(obj.holder)
	if p.present(v): p.refresh_gear(v)


func replenish(v: Dictionary, amount: float) -> void:
	if v.is_empty(): return
	v["strain"] = maxf(0.,v.get("strain",0.)-amount)


func strained(omit: Dictionary = {}) -> Dictionary:
	var top := 0.
	var choice := {}
	for v: Dictionary in party("range",999.,{},omit):
		if v.get("strain",0.)>top:
			top = v.strain
			choice = v
	return choice


func next_to_pet(enemy: Dictionary) -> Dictionary:
	var group := pets().filter(func(v): return not v.get("temporary",false))
	var resident := select(group,"near",pos(enemy))
	return resident if near(enemy,1.,resident) and not resident.is_empty() else {}


func dismantle() -> void:
	var adjacent := next_to_pet(o)
	if not adjacent.is_empty(): adjacent["shell"] = true


func blocked_hit() -> void:
	for rival in around(m,1.):
		if p.boss(rival) or rival.get("locked",{}).is_empty(): continue
		if rival.locked.get("at",0.)>now+.5: continue
		interrupt(rival,.5)
		break


func mark_zone(v: Dictionary, duration := 2.) -> void:
	flag("crosshair",duration)
	keep("scope",{"at":pos(v)})
	keep("ignored",v.id)
	b._fx("ring",pos(v),pos(v),p.ink(m),cell,.48)


func scoped() -> Dictionary:
	if not has("crosshair"): return {}
	var enemies := around(getv("scope"),1.,"range")
	for rival: Dictionary in enemies:
		if rival.id!=val("ignored"): return rival
	return {}


func start_chase(v: Dictionary, next: Dictionary, t := 2.) -> void:
	mark(v,"return",t)
	mark(next,"return",t)
	keep("bounce"+key_of(v),next.id)
	keep("bounce"+key_of(next),v.id)


func discharge() -> void:
	var next: Dictionary = p.enemy(int(getv("bounce"+key_of(f),-1)))
	if not next.is_empty():
		ar(next,30)
		eat(next,"return")


func line_end() -> Dictionary:
	var group := line_hits()
	return group.back() if not group.is_empty() else {}


func pay_sp(v: Dictionary, points := 1.) -> void:
	if v.is_empty(): return
	if v.active_until>now: after(v.active_until-now+.05,"sp",v,points)
	else: sp(v,points)


func charge_mark() -> void:
	if foes("range !bind").is_empty() and not foes("range bind").is_empty():
		unique(target("range bind"),"charged")


func trap_hit() -> void:
	var victims := around(getv("pool",{}),.5)
	for v: Dictionary in victims:
		if v.id==val("avoid"): continue
		ar(v,30)
		use("pool")
		break


func infantry() -> void:
	for v in foes():
		if front_line(v): mark(v,"front")


func same_patient(v: Dictionary, limit: int) -> bool:
	if val("patient")!=v._serial:
		put("streak",0)
		put("patient",v._serial)
	return inc("streak")%limit==0


func ready_away() -> void:
	if modval("charge")<1.: flag("empty")
	elif use("empty"): accelerate(ally("other !melee"))


func time_in_view(seconds: float, strength: float, k := "line") -> void:
	for v in foes(""):
		if over(seconds,view(v,skill),k+key_of(v)): ar(v,strength)


func beat() -> void:
	for v in party("other"):
		if over(2.,view(v),v) and delay(6.,v): mark(v,"beat")


func ally_in_path(distance_limit := 4.) -> Dictionary:
	var members := []
	for v in party("other"):
		if front_line(v,distance_limit): members.append(v)
	return select(members,"front")


func spirit() -> void:
	if not war.has("pair"): return
	for v in [m,p.actor(war.pair)]:
		if p.present(v):
			aura(v,"atk",6)
			aura(v,"hp",10)


func watcher() -> void:
	var candidates := []
	for vertex in b.level.get("posts",[]):
		var site_: Vector2 = vertex+Vector2(cell*.65,0.)
		if not p.safe_position(site_,origin).is_equal_approx(site_): continue
		candidates.append({"at":site_})
	if candidates.is_empty():
		for vertex in b.level.get("posts",[]): candidates.append({"at":vertex})
	if candidates.is_empty(): return
	var point := pos(select(candidates,"near"))
	p.patch(m,"decoy",point,.6,4.,{"icon":9})
	b._fx("ring",point,point,p.ink(m),cell*.55,.4)


func protect(list: Array, percent_: float, seconds: float, k := "any") -> void:
	for v: Dictionary in list: shield(v,power()*percent_*.01,seconds,k)


func tag_choice() -> void:
	if not has_target(f): return
	if int(local.get("chain_id",-1))!=f.id: set_x("retarget",true); set_x("rest",true)
	keep("chain_id",f.id)


func bodyguard() -> void:
	if not m.has("last_incoming"): return
	m.hurt_once = false


func drop_ignition(v: Dictionary) -> void:
	if rank>=4: status(v,"reduceRes",3.,20.)
	zone(v,1.5,75,"ar","",v)
	alter(150)


func triage(v: Dictionary, amount: float) -> void:
	var value := heal(v,amount)
	if rank>=4 and value>0. and delay(1.,"sp"+key_of(v)): pay_sp(v)


func medic_wave() -> void:
	var list := party("heal",2.)
	list.sort_custom(func(left,right): return hp(left)<hp(right))
	for member in list.slice(0,3): triage(member,40.)


func crouch() -> void:
	if not held() or skill:
		forget("brace_at")
		return
	if not local.has("brace_at"): keep("brace_at",now-dt+2.)
	if now+.00001>=local.brace_at:
		local.brace_at = now+1.
		self_life(3)


func pulse_cold() -> void:
	for v in foes("range"): aura(v,"slow",15)


func relay_drone() -> void:
	for drone in pets():
		for v in foes("ground"):
			var delta := (pos(v)-pos(drone))/cell
			var span := delta.dot(face)
			if over(3.,span>=0 and span<=1. and absf(delta.cross(face))<=.5,str(drone.id)+":"+key_of(v)):
				status(v,"bind",.6)


func arrest() -> void:
	var choice := select(foes("range stun"),"exit")
	if not choice.is_empty(): unique(choice,"time")


func bonus_drug() -> void:
	match b.rng.randi_range(0,3):
		0: self_life(8.)
		1: alter(150)
		2: halt(f,.5)
		3: stun(f,.4)


func target_guard(v: Dictionary, seconds := 1.) -> void:
	if condition(v,"stun") and delay(time_left(v,"stun")*.5,"stun"): shorten(v,"stun")
	if condition(v,"freeze") and delay(time_left(v,"freeze")*.5,"ice"): shorten(v,"freeze")


func at_interval(label: String, steps_: int) -> bool:
	var group := name_key(label)+":"+key_of(f)
	return inc(group)%steps_==0


func reserve_order() -> void:
	var before_ := float(a.charge)
	p.grant(a,2.)
	if a.charge>before_: b._fx("ring",pos(a),pos(a),Color("#82e4ff"),cell*.5,.28)


func set_scheme() -> void:
	if has("over") and not marked(f,"original"):
		m["break_plate"] = true
		use("over")


func collide(v: Dictionary, seconds: float) -> bool:
	return not v.is_empty() and near(v,seconds)


func shadow() -> void:
	if pets().is_empty(): new_pet(origin+face*cell*.5,100.,1)


func current_strain(v: Dictionary) -> float:
	return float(v.get("strain",0.))


func tag_each(list: Array, k: String, duration := 99999.) -> void:
	for v: Dictionary in list: mark(v,k,duration)


func choose_companion(filter := "other", radius := 1., mode := "near") -> Dictionary:
	return ally(filter,mode,radius)


func reset_warp() -> void:
	for v in foes("@warp !stun"):
		push(v,.5,3)
		eat(v,"warp")


func plant_near() -> void:
	var point: Vector2 = p.mine_site(m,origin+face*cell*.65)
	if point==Vector2.INF: return
	p.plant(m,point,{"r":1.,"dmg":80,"ground":true})


func heavy_list() -> Array:
	return foes().filter(func(v): return p.weight(v)>=3)


func spare_arrow() -> void:
	var list := heavy_list()
	list.erase(f)
	ph(select(list,"near"),50)


func own_dot(v: Dictionary) -> bool:
	var data: Dictionary = v.get("bleeds",{}).get(serial,{})
	return data.get("until",-1.)>=now


func pulse_dot(v: Dictionary) -> void:
	var data: Dictionary = v.get("bleeds",{}).get(serial,{})
	if data.is_empty(): return
	immediate(v,data.power*data.count,data.kind=="术击",data.kind=="真击")


func slice_front(length: float, width: float, pct: float, n := 99, k := "ph") -> void:
	var list := foes("").filter(func(v): return front_line(v,length,width))
	list.sort_custom(func(left,right): return range_to(left)<range_to(right))
	hit_all(list,pct,k,n)


func duel_charge() -> void:
	var amount: float = float(team().get("measure_walk",0.))+float(local.get("traveled",0.))
	local["traveled"] = fmod(amount,100.)
	if amount>=100.: trickle(floorf(amount/100.))


func low_rest(seconds: float) -> void:
	prevent()
	flag("dying",seconds+.01)
	after(seconds,"expire",m,0.)


func flash_at_post() -> void:
	for vertex: Vector2 in b.level.posts:
		if vertex.distance_to(at)>cell: continue
		for rival in around(f,1.):
			ph(rival,50.)
			p.move_enemy(rival,at,.5)
		break


func find_unstruck(center: Dictionary, radius: float, excluded: Array) -> Dictionary:
	if center.is_empty(): return {}
	return select(around(center,radius).filter(func(v): return not excluded.has(v)),"near",pos(center))


func twin_arrow() -> void:
	var list := around(f,1.,"",f)
	list.sort_custom(func(left,right): return pos(f).distance_to(pos(left))<pos(f).distance_to(pos(right)))
	var picked := list.slice(0,2)
	for i in picked.size():
		ph(picked[i],50.)
		if rank>=3 and i==0 and picked[i].hp<=0.:
			var other := find_unstruck(picked[i],1.5,[f]+picked)
			if not other.is_empty():
				ph(other,50.)
				flag("extra_split",.02)


func shared_heavy() -> void:
	for v in around(m,1.): after(1.,"state",v,.3,"stun")


func push_twin() -> void:
	var other := close_to(f,.8,"ground")
	if not other.is_empty(): push(other,.4)
	push(f,.4)


func summon_ink(v: Dictionary) -> void:
	if not v.is_empty() and p.safe_position(v.at,origin).distance_to(v.at)<.01:
		p.place_pet(m,v.at,{"petDmg":80.,"petLife":4.,"paint":true},1)


func rebound_link() -> void:
	var unseen := find_unstruck(line_end(),1.5,line_hits())
	if not unseen.is_empty(): ar(unseen,100.*pow(.85,count_hits()))


func drag(v: Dictionary, steps_: float) -> void:
	if v.is_empty() or p.weight(v)>3: return
	var old := pos(v)
	push(v,-steps_)
	if rank>=4 and pos(v).distance_to(old)>.01 and delay(1.,"drag"+key_of(v)): ph(v,40.)


func attack_ready() -> bool:
	return m.get("next_basic",0.)<=now and can_act()


func dual(target_: Dictionary, k: String, amount: float, n := 2, gap := .1) -> void:
	if target_.is_empty() or n<=0: return
	after(gap,k,target_,amount,"",gap,n)


func share_loss(value: float) -> void:
	var absorbed := minf(raw*value*.01,m.hp-1.)
	if absorbed>0.:
		m.hp -= absorbed
		lower(absorbed)


func tide_bonus() -> void:
	for v in party("other"):
		if not p.in_patch(m,pos(v),"tide"): continue
		if not view(v,skill): aura(v,"defFlat",m.def*.15)


func tide_song() -> void:
	for v in party("other"):
		if p.in_patch(m,pos(v),"tide"):
			if not marked(v,"sang"):
				buff(v,"inspire",m.atk*(.2 if matches(v,"abyss") else .1),3.)
				mark(v,"sang")
		else: eat(v,"sang")


func full_cast() -> bool:
	return m.get("overcharged",false) or m.get("stock_used",0)>=2


func reserve_walk() -> void:
	var old := float(local.get("walk",0.))
	var distance_ := float(x.get("walk",raw*140.))
	var needed := maxf(0.,(1.-m.charge)*m.sp_cost)
	if raw<=needed: return
	var travel := old+distance_*clampf(1.-needed/raw,0.,1.)
	x.val = needed+floorf(travel/100.)
	local["walk"] = fmod(travel,100.) if m.get("carry",0.)+maxf(0.,x.val-needed)/m.sp_cost<1. else 0.


func water() -> bool:
	var point: Vector2 = origin*b.zoom
	for tile: Dictionary in b.level.get("terrain",[]):
		if tile.id!=2: continue
		var half: Vector2 = tile.size*.5
		if point.distance_to(point.clamp(tile.at-half,tile.at+half))<=cell*b.zoom: return true
	return false


func field_line(length: float, width := 1.) -> Array:
	return party("other").filter(func(v): return front_line(v,length,width))


func spawn_chill(v: Dictionary, duration := 1.) -> void:
	if not has_target(v): return
	if condition(v,"cold"): status(v,"freeze",duration)
	status(v,"cold",duration)


func freeze_rescue() -> void:
	for v: Dictionary in party("other"):
		if not Factions.matches(v,"kjerag"): continue
		if condition(v,"freeze") and delay(5.,v):
			cleanse(v,"freeze stun")
			p.apply(v,"cold",1.)


func counter_control() -> void:
	if has("immune"):
		if not condition(m,"stun") and not condition(m,"freeze") and m.rest_until<=now: return
		cleanse(m,"stun freeze")
		var rival: Dictionary = p.enemy(val("attacker"))
		if not rival.is_empty(): stun(rival,.8)
		use("immune")
		return
	var v := partner("","full")
	if v.is_empty() or v.sp_cost<=0. or v.charge*v.sp_cost<1.: return
	take_charge(v)
	flag("immune")


func dragon_gone(v: Dictionary) -> void:
	if not once(v): return
	refund()
	inc("dragon",5)


func dragon_merge() -> void:
	for v: Dictionary in x.get("all",[]):
		var rival := select(around(v,1.,"ground !blocked"),"near",pos(v))
		if has_target(rival): status(rival,"bind",.8)


func voltage() -> void:
	x.val = 0.
	zone(f,1.1,150.,"ar")
	if m.has("tracks"): m.tracks.clear()
	m.same_hits = 0
	flag("arc",.01)


func closer() -> void:
	var v := prior("follow")
	if not has_target(v) or view(v): return
	ar(v,100.)
	eat(v,"follow")
	flag("revoke")


func hotpath() -> void:
	var next := origin+origin.direction_to(at)*cell*2.
	patch({"at":next},.6,1,50.,"ph",.5)


func at_tip(v: Dictionary) -> bool:
	if not view(v): return false
	return not view({"at":pos(v)+face*cell,"hp":1.})


func leftover() -> void:
	var where: Dictionary = getv("shell",{"at":origin+face*cell*3.})
	zone(where,1.,140)
	zone(where,1.,50,"ar")
	m.hp = maxf(1.,m.hp-m.hp_max*.03)


func half_life() -> void:
	prevent()
	m["half_life"] = true
	m.hp_max *= .5
	m.hp = m.hp_max
	x.val = 0.
	boon("def",15,99999.)


func spend_mark(k: String, n: int) -> bool:
	return take(k,n)


func paladin() -> void:
	heal(m,15.)
	heal(select(field_line(1.),"near"),15.)


func interest(v: Dictionary, k: String, duration: float, percent_: float, radius: float) -> void:
	var real := k+key_of(v)
	put(real,0)
	mark(v,k,duration)
	after(duration,"pulse",v,percent_,k)


func moving_blast(v: Dictionary, k: String, percent_: float, radius: float) -> void:
	var number := val(k+key_of(v))
	if number>0: zone(v,radius,number*percent_,"ar")
	put(k+key_of(v),0)


func scan_low() -> void:
	for v in around(m,1.,"ground"):
		if hp(v)<.5 and once(v): mark(v,"prefer",2.)


func heal_guard(v: Dictionary) -> void:
	heal(v,80)
	buff(v,"def",20.,2.)


func tag_sun() -> void:
	for v in foes("blocked"):
		if p.in_patch(m,pos(v),"sun"): mark(v,"sun",.4)


func chill_range(list: Array) -> void:
	for v in list: spawn_chill(v)
