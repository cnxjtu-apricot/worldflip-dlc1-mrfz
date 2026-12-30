extends "res://battle/potential/crew.gd"


func owl_mileage() -> void:
	var team_id := group(m)
	if team_id<0: return
	var distance_ := float(getv("travel"))+float(b.teams[team_id].get("measure_walk",0.))
	var amount := floori(distance_/140.)
	keep("travel",fmod(distance_,140.))
	if amount<1: return
	for v in party("team other charge"):
		if v.recovery=="自回": sp(v,.2*amount)


func owl_track() -> void:
	for v in party("other"):
		if view(v,true): mark(v,"clinic")
		elif eat(v,"clinic") and injured(v) and single(v): after(1.,"heal",v,50.)


func first_march() -> void:
	for v in party("team 先锋"):
		if battle(v): sp(v)


func gift_next() -> void:
	var receiver := ally("team 先锋 charge","sp",999.,{},a)
	if receiver.is_empty(): return
	take_charge(a,raw)
	sp(receiver,raw)


func edge_rain() -> void:
	var list := []
	for rival in around({"at":at},2.5):
		if marked(rival,"rain") or rival.get("locked",{}).is_empty(): continue
		if pos(rival).distance_to(at)<=2.*cell: continue
		list.append(rival)
	var v := select(list,"exit")
	if v.is_empty(): return
	immediate(v,raw,true)
	stun(v,1.)
	v["locked"] = {}


func punch_ready() -> void:
	if hp()>=.5:
		flag("fresh")
	elif use("fresh"): flag("cut")


func venom_again() -> void:
	if not own_dot(f): return
	f.bleeds[serial].until = now+3.


func ready_archer() -> bool:
	return now-float(local.get("last_arrow",m.since))>=2.5-.0001


func white_arrow() -> void:
	var ratio_ := clampf((now-float(local.get("last_arrow",m.since)))/2.5,0.,1.)
	if ratio_>=.99999: x["full_draw"] = true
	keep("last_arrow",now)
	alter(100.+80.*ratio_)
	if use("finish"): bonus(60.)


func far_arrow() -> void:
	var out: Array = x.list.filter(func(v): return not view(v))
	var heavy: Array = out.filter(func(v): return p.heavy(v))
	if not out.is_empty(): focus(select(heavy if not heavy.is_empty() else out,"exit"),4.)


func flag_armour() -> void:
	for rival in line_hits(): mark(rival,"shred",4.)


func before_shot() -> void:
	if use("heal"): heal(ally("other range heal","low"),50.)


func fly_drone() -> void:
	var best := -1
	var range_ := cell
	for sq in b.teams:
		if sq.highland or sq.members.is_empty(): continue
		var span := pos(o).distance_to(sq.at)
		if span>range_: continue
		range_ = span
		best = sq.id
	if best>=0: o["follow"] = best


func move_drones() -> void:
	for v in pets("drone"):
		if not v.has("follow"): continue
		var squad: Dictionary = b.teams[v.follow]
		if squad.members.is_empty() or squad.highland: v.erase("follow")
		else: v.at = squad.at


func shock_stitch() -> void:
	var v: Dictionary = p.actor(m.get("partner_id",-1))
	if not p.present(v) or hp(v)>=.5 or not single(): return
	restore(v,v.hp_max*.1)


func first_aid_instead() -> void:
	var v := ally("other heal","low",1.)
	if hp(v)<.5 and not v.is_empty():
		heal(v,150.)
		x["skip"] = true


func pick_leap() -> void:
	var best := -1
	var landing := origin
	var squad: Dictionary = p.team(m)
	var root: Vector2 = squad.at
	for n in range(5):
		var point: Vector2 = root+face*cell*n*.5
		if not b._launch_room(point,Vector2.ZERO): continue
		var score := around({"at":point},1.5,"ground").size()
		if score>best:
			best = score
			landing = point
	m["landing_strike"] = landing
	b._fx("bolt",origin,landing,p.ink(m),cell*.32,.14)


func electric_reserve() -> void:
	if m.charge<1.:
		use("charged")
		return
	if has("charged"): return
	flag("charged")
	for item in b.potential.shields.duplicate():
		if item.owner==serial and item.kind=="lightning": b.potential.shields.erase(item)
	guard(m,4.,"lightning")


func crossed_lead() -> void:
	for team_ in b.teams:
		if team_.highland or team_.members.is_empty(): continue
		if Geometry2D.get_closest_point_to_segment(team_.at,x.before_at,at).distance_to(team_.at)<=cell*.5:
			mark(team_.members[0],"magnet",2.)


func strafe_target() -> void:
	for rival in x.get("pool",foes()):
		if p.shooter(rival) and not rival.get("locked",{}).is_empty():
			set_x("first",rival)
			break


func two_seize() -> void:
	var list := line_hits()
	if list.size()>=2: mark(list[1],"caught")


func echo_slow() -> void:
	var v := target("range","near",f)
	if not v.is_empty():
		ar(v,100.)
		status(v,"fatigue",2.,25.)


func theme_echo() -> void:
	for v in party("other team"):
		if near(v,2.): mark(v,"heard")
		elif eat(v,"heard") and single(v): buff(v,"inspire",m.atk*.6,1.)


func palm_collide() -> void:
	for v in foes("ground",f):
		if pos(v).distance_to(Geometry2D.get_closest_point_to_segment(pos(v),x.before_at,at))>cell*.55: continue
		if single(v): slow(v,21.,1.)
		if single(f): slow(f,21.,1.)


func post_count(reach: float) -> int:
	var count := 0
	for point in b.level.posts:
		if origin.distance_to(point)<=reach*cell: count += 1
	return count


func powder_line() -> void:
	for spot in b.level.posts:
		if origin.distance_to(spot)>cell: continue
		b._fx("line",spot,spot+face*cell,p.ink(m),5.,.2)
		for rival in foes("ground"):
			var delta := pos(rival)-Vector2(spot)
			if delta.dot(face)>=0. and delta.dot(face)<=cell and absf(delta.cross(face))<=cell*.5: ph(rival,50.)
		break


func external_travel() -> void:
	var data: Dictionary = f.get("pursuit",{})
	if data.get("owner",-1)!=serial or data.get("expires",0.)<now or raw<=0.: return
	immediate(f,float(data.hit)*minf(1.,raw),false,true)


func cavalry_evade() -> void:
	var v := ally("team other back !先锋","near",999.)
	if not v.is_empty(): buff(v,"dodge",20.,2.,1)


func coach_help() -> void:
	var v := ally("other melee","near",2. if has("coach") else 1.)
	if not v.is_empty(): p.strike(v,f,p.power(v)*.5,"速射",pos(v))


func follow_water() -> void:
	for v in party("@soaked"):
		if not view(v,true) and single(v): p.apply(v,"resilient",2.)


func store_water() -> void:
	if water():
		if not has("inside"): flag("ready_water")
		flag("inside")
	else: use("inside")


func second_star() -> void:
	var other := select(foes("ground",f).filter(func(v): return front_line(v,1.)),"near")
	if not other.is_empty():
		set_x("companion",other)


func hunger_cut() -> void:
	var overflow: float = m.hp_max*.07-(m.hp_max-m.hp)
	self_life(7.)
	keep("excess",overflow)


func second_bullet() -> void:
	var heading := origin.direction_to(at)
	var possible := []
	for rival in foes("ground"):
		if view(rival) or not view({"at":pos(rival)-heading*cell,"hp":1.}): continue
		if absf(heading.cross(pos(rival)-origin))<=.5*cell and heading.dot(pos(rival)-origin)>0.: possible.append(rival)
	var v := select(possible,"near")
	if not v.is_empty(): after(.1,"ph",v,70.)


func supports() -> Array:
	return party().filter(func(v): return role(v,"医疗") or role(v,"辅助"))


func splash_care() -> void:
	for v in line_hits():
		if not is_same(v,u) and (role(v,"医疗") or role(v,"辅助")): p.apply(v,"resilient",2.)


func back_ally() -> Dictionary:
	return select(party("back",1.).filter(func(v): return role(v,"先锋") or role(v,"近卫")),"near")


func blast_voucher() -> void:
	if has("voucher") and pos(f).distance_to(getv("location"))<=cell and use("voucher"): sp(a)


func discharge_vessel() -> void:
	if use("charged"):
		x.arts = true
		x.val = power()*1.4


func two_halt() -> void:
	var n := 0
	for rival in line_hits():
		if p.blocked(rival):
			n += 1
			if n==2:
				longer(rival,"halt",.5)
				return


func travel_counter(distance_: float, label: String, limit := 2) -> void:
	var id := group(m)
	if id<0: return
	var amount := float(getv("mileage"))+float(b.teams[id].get("measure_walk",0.))
	if amount>=distance_: inc(label,limit,floori(amount/distance_))
	keep("mileage",fmod(amount,distance_))


func barb() -> void:
	var infected_list := line_hits().filter(func(v): return infected(v))
	var others := line_hits().filter(func(v): return not infected(v))
	if infected_list.is_empty() or others.is_empty(): return
	status(select(others,"near",pos(infected_list[0])),"silence",1.)


func gate_heal() -> void:
	var v := patient(1.)
	if rank>=4:
		var keeper := ally("back post heal","low",1.)
		if not keeper.is_empty(): v = keeper
	if v.is_empty() or not use("counter"): return
	if marked(v,"door") and eat(v,"door"): heal(v,40.)
	heal(v,120.)
	set_x("skip")


func fallen_needle() -> void:
	var v := ahead(2.,1.,f)
	if v.is_empty(): v = f
	ar(v,100.)


func mine_order() -> void:
	var n := 0
	for rival in line_hits():
		if marked(rival,"found") or marked(rival,"weak"): n += 1
	if n>=2: flag("mortar")


func cat_view() -> void:
	for rival in foes(""):
		var near_ := view(rival) and hp(rival)<.4
		if not near_: eat(rival,"cat")
		if over(2.,near_ and not marked(rival,"cat"),rival): mark(rival,"cat")


func drone_signal() -> void:
	m.next_basic = maxf(now+1.,m.next_basic)
	war["broadcast"] = int(war.get("broadcast",0))+1
	sp(partner("charge","sp"),2.)


func partner_cover() -> void:
	for person in party("range"):
		if hp(person)<.4: aura(person,"guard",20.)


func escort_reveal() -> void:
	for person in party():
		if view(person) and hp(person)<.4:
			if not marked(person,"cover") and delay(4.,person): inflict(around(person,1.),"reveal",2.)
			mark(person,"cover")
		else: eat(person,"cover")


func sustain_ally() -> void:
	for person in party():
		if view(person,true): mark(person,"escorted")
		elif eat(person,"escorted") and hp(person)<.55 and single(person): buff(person,"guard",30.,1.)


func save_dose() -> void:
	if not party("range heal").is_empty():
		over(maxf(.1,float(m.interval)),false,"dose")
		return
	if not has("waiting"):
		if not over(maxf(.1,float(m.interval)),true,"dose"): return
		flag("waiting")
	if not attack_ready(): return
	for v in party("!range heal"):
		var test_pt := pos(v)-face*cell
		if not p.line_of(m,origin,face,test_pt,m.kit): continue
		heal(v,130.)
		m.next_basic = now+m.interval
		use("waiting")
		return


func healing_blast() -> void:
	for rider in party("range heal"):
		if hp(rider)>=.5 or around(rider,1.).is_empty(): continue
		var prev: Dictionary = x.get("substitute",{})
		if prev.is_empty() or hp(rider)<hp(prev): x["substitute"] = rider
	if x.has("substitute"): per_cast["swapped"] = true


func third_arts() -> void:
	var list := foes("").filter(func(v): return front_line(v,2.,1.5))
	if list.is_empty() or not use("triple"): return
	set_x("skip")
	for rival in list.slice(0,3):
		ar(rival,80.)
		halt(rival,.4)


func close_three() -> void:
	var crew := party("",1.,f)
	if crew.size()<3: return
	for serial_ in f.get("first_met",[f.get("contact_owner",-1)]):
		var partner_: Dictionary = p.actor(serial_)
		if is_same(partner_,m) or not crew.has(partner_) or not near(partner_,1.): continue
		if f.has("first_met") and partner_.get("meet",{}).get(f.id,0.)<=now: continue
		if single(): sp(partner_)
		return


func camera() -> void:
	for lens in pets():
		if not lens.has("last_active"): lens["last_active"] = now
		if now-lens.last_active>=2.: lens["hidden_t"] = now+.12


func hitch() -> void:
	var id := group(m)
	if id<0: return
	var t: Dictionary = b.teams[id]
	for lens in pets():
		if not lens.has("aboard") and near(lens,.7,t) and once(lens): lens["aboard"] = id
		if lens.get("aboard",-1)==id: lens.at = t.at


func unhitch() -> void:
	for lens in pets():
		if lens.get("aboard",-1)==group(a): lens.erase("aboard")


func blocked_count() -> int:
	var count := 0
	for rival in line_hits():
		if p.blocked(rival): count += 1
	return count


func fast_wait() -> void:
	if m.next_basic<=now+.0001: m["cut_seconds"] = .3
	else: early(m,.3)


func prefer_gate() -> void:
	var v := ally("back post heal","low",1.)
	if v.is_empty(): return
	x.list.erase(v)
	x.list.push_front(v)


func signal_marksmen() -> void:
	for v in party("狙击"): early(v,.4)


func stretch_arc() -> void:
	for rival in foes("!range"):
		var test_pt := pos(rival).move_toward(origin,cell*.8)
		if p.line_of(m,origin,face,test_pt,m.kit): ar(rival,80.)


func robot(v: Dictionary) -> bool:
	return v.get("name","") in ["Lancet-2","Castle-3","THRM-EX","正义骑士号","Friston-3","PhonoR-0","CONFESS-47","GALLUS²"]


func helper_charge() -> void:
	var options := party("team other charge")
	var bots := options.filter(func(v): return robot(v))
	sp(select(bots if not bots.is_empty() else options,"sp"),2.)


func mechanic_return() -> void:
	for supply in b.recovering:
		if robot(supply.member) and supply.ready_at>now:
			supply.ready_at = maxf(now,supply.ready_at-2.)
			b.recovering.sort_custom(func(i,j): return i.ready_at<j.ready_at)
			return


func hunters_follow() -> void:
	unique(f,"hunter",2.)
	for v in party("team other abyss"):
		if not p.in_field(v,at,p.profile(v)): continue
		early(v,.3)
		mark(v,"follow",2.)


func timi_priority() -> void:
	var patients := party("other heal").filter(func(v): return hp(v)<.5)
	for rival in x.list:
		if near(rival,1.) and patients.any(func(v): return near(rival,1.,v)):
			focus(rival,3.)
			break


func store_launch() -> void:
	for rival in foes("@contact"):
		if near(rival,.8): continue
		eat(rival,"contact")
		flag("reload")
		put("except",rival.id)


func summon_wind() -> void:
	if not can_act() or now<m.next_basic: return
	if not has("wind") and foes().is_empty():
		flag("wind")
		m.next_basic = now+p.cycle(m,m.live)
		return
	if not has("wind"): return
	for rival in foes("!base"):
		if p.line_of(m,origin,face,pos(rival).move_toward(origin,cell),m.kit):
			ar(rival,130.)
			use("wind")
			m.next_basic = now+p.cycle(m,m.live)
			break


func return_storm() -> void:
	for rival in around(m,1.):
		if val("tugs"+key_of(rival))>=2: halt(rival,.5)


func more_guards() -> void:
	for v in party("other !post"):
		if p.engaged(v)>=3 and delay(4.,v):
			guard_one(v,40.,2.)
			mark(v,"shielded",.06)


func echo_guards() -> void:
	for v in party("@shielded"):
		if not eat(v,"shielded"): continue
		var candidates := party("other !post",1.,v,v).filter(func(person): return p.engaged(person)<3)
		guard_one(select(candidates,"near",pos(v)),20.,2.)


func coach_path() -> void:
	var v := ally("other melee","near",1.)
	if not v.is_empty():
		buff(v,"atk",7.,2.)
		use("assist")


func resistance_care() -> void:
	for v in party("range"):
		if condition(v,"resilient") or p.mod(v,"resilience")>0.: heal(v,10.)


func extra_remedy() -> void:
	for v in party("range heal"):
		if not p.impaired(v): continue
		if not use("splash"): return
		heal(v,70.)
		p.apply(v,"resilient",2.)
		return


func carry_remedy() -> void:
	for v in party("@left"):
		if view(v,skill): continue
		heal(v,10.)
		eat(v,"left")


func spring_trap() -> void:
	if pets("mine").size()>=2: return
	var point: Vector2 = p.mine_site(m,p.landing(m))
	if point==Vector2.INF: return
	p.plant(m,point,{"dmg":150.,"bind":1.,"trap":true} if m.get("bind_trap",false) else {"dmg":100.,"trap":true})


func knock_trap() -> void:
	for obj in pets("mine"):
		if not obj.config.get("trap",false) or not near(obj,obj.radius,f): continue
		p.detonate(m,obj,f)
		break


func wake_cube() -> void:
	for rival in foes("@box"):
		if not condition(rival,"sleep"):
			eat(rival,"box")
			ar(rival,100.)


func dual_cut() -> void:
	for rival in line_hits():
		if inc("scissors"+key_of(rival))==2:
			status(rival,"sleep",.5)
			m.get_or_add("cut_ids",{})[rival.id] = true


func bottle_full() -> void:
	if now-float(getv("treated",m.since))<2.: return
	x.val = maxf(raw,power()*1.5)
	x["bottle"] = true
	flag("bottle",.025)


func add_casters() -> void:
	for v in party("术师 other"): sp(v)


func dagger() -> void:
	for rival in foes("!range",f):
		if not p.line_of(m,origin,face,pos(rival)-face*cell,m.kit): continue
		ar(rival,60.)
		break


func pass_flame() -> void:
	var candidates := party("team other",999.,{},a)
	var v := select(candidates,"near",pos(a))
	if not v.is_empty(): m["twin_id"] = v._serial


func bind_trap() -> void:
	for v in pets("mine"):
		if v.config.has("trap"):
			v.config["bind"] = 1.
			v.config["dmg"] = 150.


func respite() -> void:
	m["hold_fire"] = now+2.
	boon("quiet",1.,2.)
	after(1.,"life",m,8.,"",1.,2,"respite")


func site_charge() -> void:
	var location := {"at":at}
	var hot: Array = local.get_or_add("fire",[])
	hot.append([location,now+2.,now+1.])
	b._fx("ring",at,at,p.ink(m),cell*.8,2.)


func cook_ground() -> void:
	var hot: Array = local.get("fire",[])
	for data in hot.duplicate():
		if now+.0001>=data[2] and data[2]<=data[1]+.001:
			data[2] += 1.
			for v in around(data[0],.8,"ground"):
				if delay(1.,v): ar(v,35.)
		if now>=data[1]: hot.erase(data)


func extra_bullet() -> void:
	for data in local.get("fire",[]):
		if now>data[1] or pos(data[0]).distance_to(at)>.8*cell: continue
		var rival := select(around(data[0],.8,"ground",f))
		if not rival.is_empty() and delay(1.): ph(rival,60.)
		return


func stun_shield() -> void:
	for rival in around(m,1.5):
		if (pos(rival)-origin).dot(face)<0.: continue
		stun(rival,.5)
		status(rival,"silence",1.)


func rear_post() -> bool:
	for v: Vector2 in b.level.posts:
		if origin.distance_to(v)<=cell and face.dot(v-origin)>=0.: return true
	return false


func refill_mat() -> void:
	travel_counter(560.,"mat",2)
	if val("mat")<=0 or pets("mine").size()>=2: return
	var spot: Vector2 = p.mine_site(m,p.landing(m))
	if spot==Vector2.INF: return
	var n := pets("mine").size()
	p.plant(m,spot,m.template)
	if pets("mine").size()>n: take("mat")


func shoot_captive() -> void:
	for rival in foes("range @mat bind"):
		eat(rival,"mat")
		for i in 3: ph(rival,90.)


func hide_hurt() -> void:
	for v in party("other hurt",1.):
		if hp(v)>=.5: continue
		p.apply(v,"hidden",2.)
		after(1.,"heal",v,30.,"",1.,2)


func cloak_watch() -> void:
	for v in party("other"):
		if near(v,1.): mark(v,"in")
		elif eat(v,"in"): mark(v,"out",1.)
	if not engaged(): return
	var weak := ally("other @out hurt","low")
	if not weak.is_empty() and hp(weak)<.5 and single():
		p.apply(weak,"hidden",1.)


func signal_arrow() -> void:
	var candidates := foes()
	if has_target(f) and not candidates.has(f): candidates.append(f)
	var chosen := select(candidates.filter(func(v):return v.get("sarkaz",false)),"heavy")
	if chosen.is_empty(): chosen = select(candidates,"heavy")
	if chosen.is_empty(): return
	mark(chosen,"beacon",2.)
	status(chosen,"reduceArmor",2.,20.)


func last_bolt() -> void:
	for part in p.tasks:
		if part.serial!=serial or part.type!="blast" or part.foe!=nfoe(): continue
		part.point = at
		part.when = now


func cut_free() -> void:
	m.get("meet",{}).erase(nfoe())
	if f.get("contact_owner",-1)==serial: f["meet_t"]=0.
	set_x("twin")
	alter(70.)


func double_cut() -> void:
	m.hp = maxf(1.,m.hp*.9)
	alter(150.)
	set_x("tailor")


func stitch_scissors() -> void:
	var rival := target("ground","near")
	if near(rival,.72) and has_target(rival): ar(rival,100.)
	else: flag("piece",m.doll_until-now)


func other_copy() -> void:
	m["doll_hit"] = true
	flag("fabric",m.doll_until-now)


func stroke_flurry() -> void:
	var point := {"at":x.at}
	var nearby := around(point,1.,"ground")
	hit_all(nearby,60.)
	if not nearby.is_empty(): self_life(2.*mini(2,nearby.size()))
	b._fx("ring",x.at,x.at,p.ink(m),cell,.23)


func site_point() -> Dictionary:
	return {"at":x.get("at",origin)}


func walk_cell(point: Vector2) -> bool:
	if not p.safe_position(point,origin).is_equal_approx(point): return false
	for pad: Vector2 in b.level.posts:
		if point.distance_to(pad)<cell*.5: return false
	return true


func open_gun() -> bool:
	if post_count(1.)>0: return false
	for offset in [face,face.orthogonal(),-face,-face.orthogonal()]:
		if not walk_cell(origin+cell*offset): return false
	return true


func two_tiles() -> bool:
	var found := 0
	for col in [1.,2.,3.,0.]:
		for row in [0.,1.,-1.]:
			var spot: Vector2 = origin+cell*(face*col+face.orthogonal()*row)
			if walk_cell(spot) and p.in_field(m,spot,m.kit):
				found += 1
				if found>=2: return true
	return false


func cloud_exit() -> void:
	for v in party("hurt"):
		if view(v,true): mark(v,"haven")
		elif eat(v,"haven") and single():
			after(1.,"pulse",v,power()*.5,"cloud")


func honey_pair() -> void:
	var list := party("range").filter(func(v):return current_strain(v)>0.)
	list.sort_custom(func(v,w):return current_strain(v)>current_strain(w))
	for v in list.slice(0,2):
		after(1.,"pulse",v,power()*.4,"honey",1.,3)


func clear_fruit() -> void:
	if current_strain(u)<=0.: return
	replenish(u,raw)
	if current_strain(u)<=0.: mark(u,"cleared",.05)


func both_clean() -> void:
	if absf(getv("clean_at",-2.)-now)>.0001:
		keep("clean_at",now)
		keep("clean_one",u._serial)
		return
	if val("clean_one")==u._serial or not delay(.01): return
	var v := strained()
	if not v.is_empty() and near(v,1.5,u): after(.5,"pulse",v,power()*.2,"half")


func mark_scout() -> void:
	var list := foes("range ground")
	if list.is_empty(): return
	keep("moving_pre",{})
	for v in list: local.moving_pre[v.id] = pos(v)
	after(.5,"pulse",f,140.,"spot")


func spot_again() -> void:
	var moves := getv("moving_pre",{}) as Dictionary
	var pick := []
	for v in foes("range ground"):
		if not moves.has(v.id) or v.at.distance_to(moves[v.id])<cell*.06 or pos(v).distance_to(x.at)>cell*1.5: continue
		pick.append(v)
	var who := select(pick,"near",x.at)
	if not who.is_empty(): zone(who,1.,140.,"ph","ground")


func lance_help() -> void:
	for v in party("other 近卫",1.,f):
		if v.attack_module!="contact" or (at-pos(v)).dot(p.axis(v))<0.: continue
		if single():
			b.Operators._gesture(b,v,p.axis(v))
			p.strike(v,f,p.power(v),"直击",pos(v))
		return


func side_silence() -> void:
	var targets := []
	for v in around(f,1.):
		if v in line_hits(): continue
		var delta := pos(v)-pos(f)
		if absf(delta.dot(face))<absf(delta.cross(face)): targets.append(v)
	status(select(targets,"near",at),"silence",1.5)


func new_unit_aim() -> void:
	var alt := select(foes("range",f),"near",at)
	if not alt.is_empty(): m["second_unit"] = alt.id


func unit_repeat() -> void:
	var key := "lock"+str(x.index)
	if val(key)!=nfoe():
		put(key,nfoe())
		put(key+"n",0)
	if inc(key+"n")>=4:
		ar(f,40.)
		put(key+"n",0)


func drop_units() -> void:
	for key in ["lock0","lock1","bird0","bird1"]:
		if local.has(key) and not has_target(p.enemy(val(key))): local.erase(key)
	if not skill: m.erase("second_unit")


func freeze_rest() -> void:
	var on: bool = not skill and m.charge<=.5
	if on and not m.get("rest_attack",false): m["rest_attack"]=true
	if over(1.,on): self_life(2.)


func dispatch_rest() -> void:
	if not m.get("rest_attack",false) or (not skill and m.charge<=.5): return
	m["rest_attack"] = false
	flag("rested")


func issue_rest() -> void:
	var nearby := around(m,1.,"ground",f)
	if not nearby.is_empty():
		var enemy: Dictionary = nearby.front()
		m.meet[enemy.id] = now+.5
		enemy["meet_t"] = now+.5
	set_x("extra",1)
	boon("resilience",1.,2.)
	m["hold_fire"] = now+.5


func duel_markers() -> Array:
	return foes("ground").filter(func(v):return m.meet.get(v.id,0.)>now)


func ruins() -> bool:
	return b.encounter.get("boss",false) or b.encounter.get("variant","")=="urgent" or b.encounter.get("elite",false)


func streak_resist() -> bool:
	var resists := line_hits().filter(func(v):return v.get("res",0.)>0. or p.status(v,"reduceRes"))
	return resists.size()>=2


func save_shelter() -> void:
	for v in party():
		if view(v,skill) and hp(v)<.4:
			aura(v,"guard",20.)
			mark(v,"saving")
		elif eat(v,"saving"):
			if hp(v)>=.4: flag("saved")
			elif skill and not linked(v) and injured(v): mark(v,"shield_exit",.2)


func shield_travel() -> void:
	for v in party("other @shield_exit"):
		if eat(v,"shield_exit") and single(v): buff(v,"guard",20.,1.)


func relay_lance() -> void:
	if not war.get("rally",false): return
	sp(a,2.)
	war.erase("rally")


func new_cloud() -> void:
	var victim := strained()
	favor(victim)
	flag("soothe",.05)


func first_flake() -> void:
	var key := "bird"+str(x.index)
	if not local.has(key) or val(key)!=nfoe():
		put(key,nfoe())
		if two_tiles(): bonus(power()*.3)


func chill_unit() -> void:
	if x.index==0: mark(f,"snow",.1)
	elif x.get("iced",false) and eat(f,"snow") and round_once("ice"): new_unit_aim()


func place_beast() -> void:
	if pets().is_empty(): p.place_pet(m,x.at,m.kit,1)


func sleep_beast() -> void:
	for bear in pets():
		if not bear.has("still"): bear["still"] = m.since
		if now-bear.still<2.: continue
		if not bear.get("sleeping",false):
			bear["sleeping"] = true
			bear["waking"] = now+1.
		if now+.0001>=bear.waking:
			bear.hp = minf(bear.max_hp,bear.hp+bear.max_hp*.08)
			bear.waking += 1.


func good_dream() -> void:
	for dream in pets("beast"):
		if near(dream,.4,o): dream["linger"] = true


func shelter_high() -> void:
	for v in party("range"):
		if hp(v)>.7: aura(v,"guard",12.)


func switch_high() -> void:
	for v in party():
		if not view(v,skill):
			eat(v,"good")
			over(2.,false,v)
		elif hp(v)>.7:
			if over(2.,true,v): mark(v,"good")
		else:
			over(2.,false,v)
			if eat(v,"good") and delay(4.,v): heal(v,80.)


func high_leave() -> void:
	for v in party("@above !range"):
		if eat(v,"above"): buff(v,"guard",12.,1.)


func wall_tap() -> void:
	var before_at := at
	push(f,.8,99)
	for edge: Vector2 in b.level.posts:
		if Geometry2D.get_closest_point_to_segment(edge,before_at,pos(f)).distance_to(edge)<.65*cell:
			stun(f,.7)
			return


func wall_ripple() -> void:
	if not x.get("wall",false) and not b.level.posts.any(func(v):return v.distance_to(at)<cell*.8): return
	var near_ := around(f,1.,"ground",f)
	for v in near_:
		if v.id in x.get("swept",[]) or not single(v): continue
		stun(v,.5)
		break


func take_over() -> void:
	if m.get("origami",Vector2.INF)==Vector2.INF: return
	keep("paper_origin",m.origami)
	m.erase("origami")


func paper_double() -> void:
	var location := {"at":getv("paper_origin",origin)}
	zone(location,1.,120.,"ar","ground")
	local.erase("paper_origin")


func paper_cost() -> void:
	var value := maxf(1.,m.hp*.05)
	if value>=m.hp and not m.get("used_puppet",false): m["doll_due"] = now+.01
	elif value>=m.hp: m["exit_due"] = now+.01
	else: m.hp -= value


func trade_contact() -> void:
	for v in party("team other"):
		if p.engaged(v)==0: continue
		mark(v,"tell")
		for enemy in foes("ground"):
			if v.meet.has(enemy.id) and enemy.get("contact_owner",-1)==v._serial: enemy["meet_t"]=0.
		v.meet.clear()


func book_end() -> void:
	for v in party("other range"):
		if p.engaged(v)>0: mark(v,"engaged")


func keep_contact() -> void:
	for v in party("other @engaged"):
		if p.engaged(v)==0: eat(v,"engaged")
		else: aura(v,"extra",1.)


func cell_charge() -> void:
	zone(m,1.,100.,"ph","ground")
	for v in party("other cell"):
		if v.get("cell_source",-1)==serial: sp(v)


func rewire_cell() -> void:
	m["swap_cell"] = true


func sleepy_song() -> void:
	for v in foes("@echo !sleep"):
		if eat(v,"echo"): ph(v,50.)


func care_neighbour() -> void:
	var list: Array = x.get("list",[])
	if list.size()<2 or not skill: return
	if not round_once("choose"): favor(select(list.filter(func(v):return not marked(v,"firstPatient")),"low"))
	elif not list.is_empty(): mark(list[0],"firstPatient",.01)


func twin_coil() -> void:
	var two := select(foes("range",f),"near")
	if two.is_empty(): return
	set_x("skip")
	for root in [f,two]:
		var other := select(around(root,1.5,"",root),"near",pos(root))
		ar(root,60.)
		halt(root,.3)
		if not other.is_empty():
			ar(other,60.)
			halt(other,.3)


func arc_end() -> void:
	var visits: Dictionary = shots.get("seen",{})
	var hit_twice := []
	for id in visits:
		if visits[id]>=2: hit_twice.append(id)
	for id in hit_twice:
		var point: Dictionary = p.enemy(id)
		if point.is_empty(): continue
		var extra := select(around(point,1.).filter(func(v):return not visits.has(v.id)),"near",pos(point))
		if not extra.is_empty():
			halt(extra,.3)
			return


func arc_track() -> void:
	var records: Dictionary = shots.get_or_add("seen",{})
	records[nfoe()] = int(records.get(nfoe(),0))+1


func speed_bolt() -> void:
	if not m.get("field_active",false) or m.next_skill<=now+.0001 or m.next_skill>m.active_until+.0001: return
	for v in foes("ground @touched"):
		if not near(v,1.,site()) or not single(v): continue
		m["bonus_tick"] = now
		return


func friend_law() -> void:
	var v := ally("other horse","random")
	if v.is_empty(): return
	mark(v,"law")
	for signer in [v,m]:
		var reserve := maxf(0.,.3-maxf(0.,signer.next_basic-now))
		if reserve>0.: signer["cut_seconds"] = float(signer.get("cut_seconds",0.))+reserve
		early(signer,.3)


func p_status_shot(k: String) -> bool:
	return b.potential.volleys.get(serial,{}).get(k,false)


func reap_again() -> void:
	var area := around(site_point(),1.,"ground")
	hit_all(area,60.)
	replenish(m,power()*.15*mini(2,area.size()))


func chain_clinic() -> void:
	var visitor: Dictionary = x.get("victims",[{}]).front()
	if visitor.is_empty() or not marked(visitor,"injured_before"):
		put("follow",0)
		return
	if val("follow")==visitor._serial+1:
		m["cut_seconds"] = .5
		put("follow",0)
	else: put("follow",visitor._serial+1)


func visit_care() -> void:
	if val("follow")>0:
		var who: Dictionary = p.actor(val("follow")-1)
		if not has_target(who) or not injured(who) or not view(who,skill): put("follow",0)


func see_air() -> void:
	for rival in foes(""):
		if p.flying(rival) and view(rival,skill):
			if not marked(rival,"air") and delay(2.): ar(rival,50.)
			mark(rival,"air")
		else: eat(rival,"air")


func seek_dot() -> void:
	var valid_targets: Array = x.get("list",[])
	for v in valid_targets:
		if marked(v,"note") and own_dot(v): focus(v)


func choose_spin() -> void:
	var v := target("range ground")
	if not has_target(v) or last_hurt>now-dt:
		put("lock",-1)
		local.erase("aimed")
		use("steady")
	elif val("lock")!=v.id or not local.has("aimed"):
		keep("aimed",now)
		put("lock",v.id)
		use("steady")
	elif now>=getv("aimed")+2.:
		flag("steady")
		keep("aimed",now)


func spin_back() -> void:
	var place := pos(site())
	b._fx("bolt",place,origin,p.ink(m),6.,.37)
	for rival in foes("ground"):
		if Geometry2D.get_closest_point_to_segment(pos(rival),place,origin).distance_to(pos(rival))<=cell*.52: ph(rival,40.)


func on_blaze(v: Dictionary) -> bool:
	for fire in pets("blaze"):
		if near(v,1.,fire): return true
	return false


func launch_wildfire() -> void:
	after(1.,"ar",f,30.,"",1.,3,"wild"+key_of(f))


func hold_edge() -> void:
	if hp()<=.5:
		use("high")
		use("keen")
	elif not has("high"):
		flag("high")
		flag("keen")


func fearlessness() -> void:
	var levels := mini(3,floori((1.-hp()+.0001)*5.))
	if levels>0:
		aura(m,"haste",levels*6.)
		aura(m,"def",levels*5.)


func sheath() -> void:
	dodge()
	var enemy := select(around(m,1.,"ground"),"near")
	if enemy.is_empty(): return
	ph(enemy,35.)
	after(.07,"ph",enemy,35.,"",.07,3)


func next_sword() -> void:
	var v := ahead(2.,1.,f,"ground")
	if v.is_empty(): v = ahead(2.,1.,{},"ground")
	if not v.is_empty(): m.tracks.assign([v.id])


func street() -> void:
	if not use("wit"): m.hp = maxf(1.,m.hp*.94)


func correction() -> void:
	if not use("plate"): return
	alter(70.)


func finish_miner() -> void:
	var tracked := duel_markers()
	if not tracked.is_empty(): zone(select(tracked,"near"),1.,65.,"ph","ground")


func privilege() -> void:
	mark(m,"plus")
	var eligible := party("laterano other").filter(func(v):return v.get("move",{}).has("ammo"))
	mark(select(eligible,"near"),"plus")


func grant_one() -> void:
	var mates := party("laterano other").filter(func(v):return v.get("live",{}).has("ammo") and v.get("field_active",false) and v.ammo_left<v.live.ammo)
	var gunner := select(mates,"near")
	if not gunner.is_empty(): gunner.ammo_left+=1


func no_target() -> bool:
	var cfg: Dictionary = p.profile(m)
	for v in foes():
		if p.eligible(m,v,cfg): return false
	return true


func before_spot() -> Dictionary:
	return {"at":x.get("before_at",at)}


func experiment() -> void:
	if not roll(45.): return
	match b.rng.randi_range(0,2):
		0:
			alter(65.)
			set_x("twin")
		1: set_x("stun")
		2: set_x("pierce")


func first_frost_guard() -> void:
	if once("first_resistance"):
		for key in ["stun","freeze"]:
			var until: float = m.get(key+"_t",-1.)
			if until<=now or m.get(key+"_resisted_until",-1.)>=until-.00001: continue
			var start: float = m.since+6.
			m[key+"_t"] = maxf(now,start+(until-start)*.5)
	aura(m,"resilience",1.)


func reward_frost() -> void:
	if now-m.since<6. or now-float(getv("launch",m.since))<3. or has("cold"): return
	flag("cold")
	early(m,.4)


func keep_ice() -> void:
	var priority: float = b._threat_distance(f)
	if per_cast.has("icing") and (now!=per_cast.icing or not has("ice") or priority>=local["ice_priority"]): return
	per_cast["icing"]=now
	keep("ice",at)
	flag("ice")
	local["ice_priority"] = priority


func armor_swap() -> void:
	if rank>=4: pass_armour()
	var v := ally("other !post","near",1.)
	if p.engaged(m)>0:
		aura(m,"physical",15.)
		return
	if not v.is_empty():
		aura(v,"physical",15.)
		unique(v,"protector",.17)


func pass_armour() -> void:
	for v in party("other @protector"):
		if near(v,1.): continue
		eat(v,"protector")
		buff(ally("other melee","near",1.,{},v),"physical",15.,99999.,1)


func prop_up() -> void:
	if now-m.since<6. or war.get("propped",false): return
	var v := ally("team other charge","sp")
	if v.is_empty(): return
	sp(v,2.)
	war["propped"]=true


func chill_reserve() -> void:
	if m.clips<=0 and not local.has("empty_clip"): keep("empty_clip",now-dt)
	if local.has("empty_clip") and now-float(local.empty_clip)>=2.-.00001: flag("last")


func close_grapple() -> void:
	if not local.has("hook") or not skill or not p.enemy(val("hook")).is_empty(): return
	m.active_until = now
	local.erase("hook")
	if casts==1 and battle("finish"): refund(2.)


func chase_half() -> void:
	for rival in foes():
		if hp(rival)>=.5: mark(rival,"above")
		elif m.bank>0 and eat(rival,"above") and single(rival):
			m.bank -= 1
			ar(rival,100.)


func briar_best() -> Dictionary:
	var choice := {}
	for v in party("range other"):
		if choice.is_empty() or v.hp_max>choice.hp_max or (v.hp_max==choice.hp_max and hp(v)<hp(choice)): choice = v
	return choice


func after_briar() -> void:
	for v in party("other @thorn"):
		if is_same(v,briar_best()): continue
		eat(v,"thorn")
		if view(v,true): continue
		for foe in foes(""):
			var aim: Dictionary = foe.get("locked",{})
			if aim.is_empty(): continue
			if aim.get("serial",aim.get("target",-1))==v._serial or (aim.has("at") and aim.at is Vector2 and aim.at.distance_to(pos(v))<=cell):
				mark(v,"last_briar",1.)
				mark(foe,"thorn_"+key_of(v),1.)
	mark(briar_best(),"thorn")


func handle_burst(k: String, damage := false) -> void:
	var label := k+"_burst"
	for rival in foes("range "+label):
		var stamp_ := k+key_of(rival)
		var until: float = rival.get(label+"_t",0.)
		if getv(stamp_,-1.)==until: continue
		keep(stamp_,until)
		if damage:
			mark(rival,"fresh",.6)
			element_shot(rival,100.)
		else: mark(rival,"aimed",until-now)


func element_shot(v: Dictionary, amount: float) -> void:
	if p.real_foe(v): p.strike(m,v,power()*amount*.01,"元素",origin)


func laser() -> void:
	if condition(f,"necro_burst"): element_shot(f,40.)
	else: element(f,"necro",20.)


func reserve_target() -> void:
	var hit := line_hits()
	if hit.size()!=2: return
	var other := hit.filter(func(v):return not condition(v,"necro_burst"))
	if other.size()==1: unique(other[0],"beam")


func sea_first_aid() -> void:
	travel_counter(420.,"first",2)
	for v in party("other"):
		if not near(v,1.): eat(v,"in")
		elif not marked(v,"in") and hp(v)<.5 and can_heal(v) and take("first"):
			heal(v,100.)
			mark(v,"in")


func move_foam() -> void:
	for v in party("other"):
		if v.get("arts_shield",0.)<=0.: continue
		if near(v,1.5):
			mark(v,"shielded")
			continue
		if not eat(v,"shielded"): continue
		var candidates := party("other",1.5).filter(func(r):return r.get("arts_shield",0.)<=0.)
		var who := select(candidates,"low")
		if who.is_empty() or not single(): continue
		who["arts_shield"] = v.arts_shield
		v.arts_shield = 0.
		b._fx("line",pos(v),pos(who),p.ink(m),3.,.3)


func consecutive_cleansing() -> void:
	if x.before<=u.hp_max*.5:
		local.erase("seen")
		return
	if getv("seen",-1)==u._serial:
		heal(u,50.)
		local.erase("seen")
	else: put("seen",u._serial)


func call_students() -> void:
	for v in party("school"): early(v,.4)


func direction_hp() -> void:
	for v in party("other",1.):
		aura(v,"hp",10. if face.dot(p.axis(v))>=.7071 else 5.)


func flag_help() -> void:
	if not held():
		use("salute")
		over(1.,false)
	elif war.get("calls",0)<3 and not has("salute") and over(1.,true):
		var v := ally("team other charge","sp")
		if not v.is_empty():
			sp(v,2.)
			m["hold_fire"]=now+1.
			flag("salute")
			war["calls"]=war.get("calls",0)+1


func wind_leave() -> void:
	for v in party("other"):
		var k := "wind"+key_of(v)
		if skill and near(v,1.5) and face.dot(p.axis(v))>=.7071: mark(v,"near")
		elif eat(v,"near"):
			flag(k,1.)
			keep(k,p.axis(v))
		if has(k):
			if p.axis(v).dot(getv(k,face))<.999: use(k)
			else: aura(v,"haste",20.)


func find_drowsy() -> void:
	for rival in foes("@drowsy sleep"): mark(rival,"awake")


func heavy_cry() -> void:
	if war.get("cries",0)%3==0:
		var v := ward("send")
		if not has_target(v): v = ally("team other charge","sp")
		sp(v,2.)
		eat(v,"send")
	war["cries"] = int(war.get("cries",0))+1


func cry_beam() -> void:
	var options := party("other charge").filter(func(v):return Geometry2D.get_closest_point_to_segment(pos(v),origin,at).distance_to(pos(v))<=cell*.55)
	unique(select(options,"near",at),"send")


func first_entry() -> void:
	if not has("site"): return
	for part in p.tasks:
		if part.serial!=serial or part.type!="blast" or not part.data.has("charges"): continue
		for v in around(getv("spot"),1.,"ground"):
			if not marked(v,"last_in"):
				part.point = pos(v)
				use("site")
				return


func wire_ghost() -> void:
	var obj := pet("decoy")
	if obj.is_empty() or obj.until<=now: return
	keep("mine",{"at":obj.at})
	flag("mine",2.)
	tag_each(around(obj,1.,"ground"),"used")
	b._fx("ring",obj.at,obj.at,p.ink(m),cell,.32)


func await_ghost() -> void:
	var pt: Dictionary = getv("mine",{})
	for v in foes("ground"):
		if not near(v,1.,pt): eat(v,"used")
		elif not marked(v,"used"):
			zone(pt,1.,140.,"ph","ground")
			use("mine")
			return


func injection() -> void:
	if not p.present(u) or u.hp_max<=0.: return
	shield(u,minf(u.hp_max*.2,spill()),3.)
	var ward_: Dictionary = b.potential.shields.back()
	ward_["decay"] = ward_.amount/3.
	ward_["decay_start"] = now


func beast_hit() -> void:
	var weight: float = p.weight(f)
	if weight>3. or p.flying(f) or p.boss(f): return
	status(f,"lift",.7)
	ar(f,110.)
	mark(f,"lifted",.85)


func aerial_hit() -> void:
	if has_target(f) and not p.flying(f) and near(f,1.,site_point()):
		if not (skill and view(f,true)): ar(f,80.)


func store_relay() -> void:
	var id := group(m)
	if id<0: id = m.group
	if id<0 or id>=b.teams.size(): return
	b.potential.tally["relay:"+str(id)] = serial


func additional_care() -> void:
	var list: Array = x.get("list",[])
	if list.size()<2: return
	if round_once("first"): unique(list[0],"patient",.2)
	elif round_once("other"): favor(select(list.filter(func(v):return not marked(v,"patient")),"low"))


func fin_spike() -> void:
	var key := "strain"+key_of(f)
	var expiry := now+3.
	if not has("blade"+key):
		var amount := 30. if f.get("sea",false) else 15.
		dot(f,3,amount,"ar",1.,key)
	else:
		for job in b.potential.jobs:
			if job.owner==serial and job.replace==key:
				job.ticks = floori(expiry-job.at+.001)+1
				break
	flag("blade"+key,3.)


func fast_fin() -> void:
	for job in b.potential.jobs:
		if job.owner!=serial or job.replace!="strain"+key_of(f): continue
		if job.ticks<=0: return
		ar(f,job.value)
		job.ticks -= 1
		job.at += 1.
		if job.ticks<=0: b.potential.jobs.erase(job)
		return


func color_wave() -> void:
	for rival in foes("range !elite !boss"):
		aura(rival,"weak",12.*(1.+mini(4,m.get("color_kills",0))*.5) if skill else 12.)


func base_trail() -> void:
	for rival in foes("!elite !boss"):
		if view(rival,skill):
			eat(rival,"dye")
			mark(rival,"paint")
			keep("coat:"+key_of(rival),12.*(1.+mini(4,m.get("color_kills",0))*.5) if skill else 12.)
		elif eat(rival,"paint"): mark(rival,"dye",1.)


func fresh_tank() -> void:
	var pt: Vector2 = o.get("at",origin)
	p.patch(m,"debris",pt,.5,8.2,{"icon":6})
	m["cherry_at"] = pt
	m["cherry_time"] = now+8.


func trigger_armour() -> void:
	var tank := nearest_pet(f,.5)
	if tank.is_empty() or not once(tank): return
	zone(tank,1.,150.,"ph","ground")
	tank.hp = 0.
	tank["fallen"]=true


func rebuild_old() -> void:
	var last_ := select(pets("debris"),"near")
	if last_.is_empty(): return
	m["cherry_at"] = last_.at
	p.devices.erase(last_)


func join_others() -> void:
	for v in party("other team"): sp(v)


func slow_zone() -> void:
	var place := {"at":at}
	keep("panel",place)
	flag("unit",3.05)
	after(1.,"pulse",place,30.,"tick",1.,3,"debts")
	b._fx("ring",at,at,p.ink(m),cell*1.02,.4)


func stronger_unit() -> void:
	for rival in around(site_point(),1.,"ground"):
		if has("together") and skill and near(rival,1.5,site()): continue
		ar(rival,30.)


func strongest_shield() -> void:
	if not p.present(u) or power()<=0.: return
	var value := power()*(.4 if has("double") else .2)
	var all: Array = b.potential.shields
	for shell in all.duplicate():
		if shell.owner!=serial or shell.recipient!=u._serial or not shell.has("recipe"): continue
		if shell.amount>value: return
		all.erase(shell)
	shield(u,value,3.)
	all.back()["recipe"]=true


func keep_tail() -> void:
	var v: Dictionary = line_hits().back()
	if linked(v): return
	for shell in b.potential.shields:
		if shell.owner==serial and shell.recipient==v._serial and shell.has("recipe"):
			shell.until = now+8.
			shell.n = 1


func clockwork() -> void:
	if not marked(f,"master"): return
	for bird in pets():
		if event=="pet" and not is_same(o,bird): continue
		if near(bird,1.,f) and marked(f,"watch"+key_of(bird)) and delay(2.,bird):
			bird.beat = maxf(now,bird.beat-.4)


func prep_dinner() -> void:
	var v := ally("other heal","low",1.5)
	if not has_target(v) or hp(v)>=.5: return
	take("meal")
	m["hold_fire"] = now+1.
	after(1.,"pulse",v,120.,"dinner")


func dinner_bonus(v: Dictionary) -> void:
	var key: String = ["atk","haste","hp"][b.rng.randi_range(0,2)]
	buff(v,key,10.,3.)


func turn_bird() -> void:
	for bird in pets():
		if not is_same(bird,o) and near(f,1.,bird):
			bird["pet_target"] = nfoe()
			return
