extends "res://battle/potential/mechanics.gd"


func other_ill(v: Dictionary) -> Dictionary:
	for w in party("range heal",999.,{},v):
		if p.impaired(w): return w
	return {}


func respond_condition() -> void:
	for w in party("range"):
		if not p.impaired(w):
			eat(w,"ail")
			continue
		if marked(w,"ail"): continue
		mark(w,"ail")
		if injured(w) and can_heal(w) and delay(4.): heal(w,80.)


func sea_survey() -> void:
	for v in foes(""):
		if not v.get("sea",b.level.world=="sea_ship" and v.kind in ["heavy","boss","walker"]): continue
		if battle(v): flag("judgement")


func exchange_hp() -> void:
	var other := ally("other","low",1.)
	if other.is_empty() or hp(other)>=hp(m) or not battle(): return
	var ratio := hp(m)
	m.hp = maxf(1.,m.hp_max*hp(other))
	other.hp = maxf(1.,other.hp_max*ratio)


func after_image() -> void:
	if m.bank>=m.kit.bank:
		if not local.has("stored_at"): keep("stored_at",origin)
		elif origin.distance_to(local.stored_at)>.3*cell:
			if not local.has("shade"):
				keep("shade",{"at":local.stored_at})
				b._fx("ring",local.stored_at,local.stored_at,p.ink(m),cell,.4)
			keep("stored_at",origin)
	else: local.erase("stored_at")
	if local.has("shade"):
		var next := close_to(local.shade,1.)
		if has_target(next):
			ar(next,50.)
			local.erase("shade")


func detonate_near() -> void:
	var mine := nearest_pet(f,1.,"mine")
	if mine.is_empty(): return
	# Let the device system execute it after this shot. It gets its own
	# trap event and can contribute the first stack of the next sequence.
	mine["force"] = now+.01
	put("mines",0)


func carry_hit(k: String, amount: float) -> void:
	if not local.has(k): return
	var old := float(local[k])
	local[k] = 0.
	restore(m,minf(old*amount*.01,m.hp_max*.06))


func drag_to(v: Dictionary, to: Dictionary, cells := .5) -> void:
	if not has_target(v) or p.weight(v)>3: return
	p.move_enemy(v,pos(to),minf(cells,range_to(v,to)),true)


func erase_barrier() -> void:
	var bucket: Array = b.potential.shields
	for guard_ in bucket.duplicate():
		if guard_.owner==serial and guard_.recipient==serial: bucket.erase(guard_)


func spend_package() -> void:
	if not pets().is_empty() or not take("supply"): return
	p.place_pet(m,p.landing(m),{"petDmg":180,"turret":true},1)


func fill_pack() -> void:
	if pets().size()>=2: return
	new_pet(origin+face.orthogonal()*cell*.7,100.,2)


func kindle(v: Dictionary) -> void:
	if not p.present(v): return
	local.get_or_add("sparks",[]).append({"at":pos(v),"id":v._serial,"until":now+15.})
	b._fx("ring",pos(v),pos(v),p.ink(m),cell*.35,.45)


func ignite() -> void:
	for ember in local.sparks.duplicate():
		var v: Dictionary = p.actor(ember.id)
		if ember.until<=now or not p.present(v):
			local.sparks.erase(ember)
			continue
		ember.at = pos(v)
		var enemy := close_to(ember)
		if enemy.is_empty(): continue
		ar(enemy,60.)
		heal(v,30.)
		local.sparks.erase(ember)


func guard_glass(v: Dictionary) -> void:
	if not v.is_empty(): unique(v,"glass",3.)


func streak_punch() -> void:
	if int(war.get("rival",-1))!=nfoe():
		war["rival"] = nfoe()
		war["times"] = 0
	war.times += 1
	if war.times>=4:
		war.times = 0
		ph(f,60.)


func in_column() -> Dictionary:
	for rival in around(f,1.,"",f):
		if absf((pos(rival)-at).cross(face))<=cell*.5: return rival
	return {}


func on_line(start: Vector2, end: Vector2, wide := .5, filter := "") -> Dictionary:
	var line := []
	for v in foes(filter):
		if Geometry2D.get_closest_point_to_segment(pos(v),start,end).distance_to(pos(v))<=cell*wide: line.append(v)
	return select(line,"near",start)


func shelter_exit() -> void:
	for v in party("other"):
		if view(v,skill):
			mark(v,"shelter")
		elif eat(v,"shelter") and delay(4.):
			keep("refuge",{"at":pos(v)})
			flag("refuge",2.)
			b._fx("ring",pos(v),pos(v),p.ink(m),cell,.45)


func rescue_aura() -> void:
	for v in party("",1.,local.refuge): aura(v,"guard",8.)


func light_care() -> void:
	for v in injured_allies():
		if hp(v)<.5: heal(v,10. if matches(v,"rhine") else 5.)


func copied_charge() -> void:
	var owner: Dictionary = p.actor(o.get("donor",-1))
	if not owner.is_empty(): p.grant(owner,1.)


func pet_armour() -> void:
	var key := "plate"+key_of(o)
	var saved: float = float(getv(key))
	if not marked(o,"water") or saved<=0.: return
	lower(saved)
	keep(key,maxf(0.,saved-raw))


func reload_crew() -> void:
	var count := mini(4,party("laterano other").size())
	if count<=0: return
	m.live["ammo"] = m.move.ammo+count
	m.ammo_left += count


func gift_coin() -> void:
	var center: Vector2 = p.safe_position(origin+face*cell,origin)
	local.get_or_add("gifts",[]).append({"at":center,"until":now+12.})
	b._fx("ring",center,center,p.ink(m),.5*cell,.3)


func open_gifts() -> void:
	for parcel in local.gifts.duplicate():
		if parcel.until<=now:
			local.gifts.erase(parcel)
			continue
		var rival := close_to(parcel,.65)
		if not has_target(rival): continue
		ph(rival,80.)
		halt(rival,1.)
		local.gifts.erase(parcel)


func coin_revive() -> void:
	var price := int(war.get("cost",2))
	if m.coins<price: return
	m.coins -= price
	war["cost"] = price*2
	m.hp = m.hp_max*.7
	x.val = 0.


func clean_cover(v: Dictionary, k: String, pct: float, duration := 99999.) -> void:
	if v.is_empty(): return
	mark(v,k,duration)
	keep(k+key_of(v),power()*pct*.01)


func save_element(k: String) -> void:
	var bank := k+key_of(a)
	var value := float(getv(bank))
	var absorbed := minf(float(x.val),value)
	x.val -= absorbed
	keep(bank,value-absorbed)
	if value<=absorbed: eat(a,k)


func cover_entry() -> void:
	for v in party():
		if not view(v,skill):
			if eat(v,"entered"): mark(v,"rest",3.)
			continue
		if marked(v,"entered"): continue
		mark(v,"entered")
		if not marked(v,"rest") and not marked(v,"film"): clean_cover(v,"film",40.)


func mobile_face(unit: Dictionary) -> Vector2:
	if unit.is_empty(): return face
	return unit.get("forward",face)


func shield_front() -> bool:
	var unit := pet("mobile")
	return not unit.is_empty() and not f.is_empty() and mobile_face(unit).dot(at-origin)>0.


func shield_fire() -> void:
	var unit := pet("mobile")
	var v := on_line(origin,origin+mobile_face(unit)*cell*3.,.55,"ground")
	dual(v,"ph",60.)


func end_sorrow() -> void:
	for v in foes(""):
		if view(v,skill): continue
		if eat(v,"decay"): p.element(m,v,"necro",getv("amount"+key_of(v)))


func linger() -> void:
	for v in foes(""):
		var k := "presence"+key_of(v)
		var duration := float(getv(k))+dt if view(v,skill) else 0.
		keep(k,duration)
		if duration>1.: mark(v,"inverse",.1)
		else: eat(v,"inverse")


func extra_crit(v: Dictionary) -> void:
	var strikes := roll(m.kit.crit)
	ph(v,80. if strikes else 50.)
	if strikes: stun(v,1.)


func build_focus() -> void:
	var layers := val("focus") if val("lock")==nfoe() else (1 if val("focus")==3 else 0)
	alter(100.+8.*layers)


func gain_focus() -> void:
	if val("lock")!=nfoe():
		put("lock",nfoe())
		put("focus",1 if val("focus")==3 else 0)
	inc("focus",3)


func still_tracked(label: String) -> bool:
	var v: Dictionary = p.enemy(getv(name_key(label),-1))
	return has_target(v) and (view(v,skill) or skill and v.id in m.get("tracks",[])) and p.eligible(m,v,p.profile(m))


func cost_shield(pct: float, seconds: float) -> void:
	var loss := minf(m.hp-1.,m.hp*pct*.01)
	if loss<=0.: return
	m.hp -= loss
	shield(m,loss,seconds)


func lighter() -> void:
	for v in foes("range"):
		if hp(v)>.8: status(v,"lighter",.075)


func rain_rescue(v: Dictionary) -> void:
	ph(v,60.)
	stun(v,.4)


func release_duel() -> void:
	for v in foes("@duel"):
		if not near(v,1.) or not alone(v): eat(v,"duel")


func garden_pair() -> void:
	if not has("pair"): return
	var other := patient(1.,u,u)
	if not other.is_empty():
		use("pair")
		heal(other,60.)
		set_x("val",power()*.6)


func ripe() -> void:
	for plot in pets("garden"):
		if party("heal",1.,plot).size()>=2: flag("pair",.1)


func diversity() -> void:
	var by_class := {}
	for unit in party():
		by_class.get_or_add(unit["class"],[]).append(unit)
	for job in by_class:
		var crew: Array = by_class[job]
		crew.sort_custom(func(first,second): return first.get("order",0)<second.get("order",0))
		if by_class.size()>=3 and battle("team"+job): shield(crew[0],power()*.4)
		if crew.size()>=3:
			for v in crew.slice(0,3):
				if battle(v): mark(v,"harvest")


func shock_wave() -> void:
	for rival in line_hits():
		mark(rival,"blind",1.)
		mark(rival,"stun",2.)


func inherit_poison() -> void:
	var target_ := close_to(f,1.,"ground")
	if not target_.is_empty(): p.poison(m,target_,m.kit,1.)


func by_post() -> void:
	for i in b.level.posts.size():
		var point: Vector2 = b.level.posts[i]
		if origin.distance_to(point)<=cell and delay(3.,i): flag("pursuit")


func finish_last() -> void:
	var remaining := float(f.hp)
	immediate(f,remaining*3.,false,true)
	if f.hp<=0.: immediate(close_to(f),remaining,true)


func send_ghosts() -> void:
	var seen := {}
	for obj in pets():
		for v in around(obj,3.):
			if seen.has(v.id): continue
			seen[v.id] = true
			ph(v,40.)
			if seen.size()==3: return


func toward_gate(v: Dictionary, length := 1.) -> void:
	if not p.real_foe(v) or p.boss(v) or p.flying(v) or p.weight(v)>3: return
	var point: Vector2 = b.level.gates[int(v.get("gate",0))%b.level.gates.size()]
	var distance_ := pos(v).distance_to(point)/cell
	p.move_enemy(v,point,minf(distance_,length),true)


func anchor_reel() -> void:
	var nearby := []
	for v in foes("ground"):
		if not is_same(v,f) and p.weight(v)<=3 and front_line(v,2.,1.5): nearby.append(v)
	toward_gate(select(nearby,"near",at))


func blood_stat(list: Array, scale := 1.) -> void:
	var stacks := float(war.get("blood",0))*scale
	share(list,"atk",stacks*2.)
	share(list,"hp",stacks*3.)


func choose_third() -> void:
	var list := foes("range")
	for previous in line_hits(): list.erase(previous)
	var v := select(list,"near")
	if not v.is_empty() and take("third",3): ar(v,50.)


func steal_pair() -> void:
	inc("trade",3)
	inc("taken"+key_of(f),3)
	f.attack -= 1.
	f.armor -= 1.


func restore_pair() -> void:
	for v in foes(""):
		var n := val("taken"+key_of(v))
		v.attack += n
		v.armor += n


func return_cut(start: Vector2, skip: int) -> void:
	for rival in foes(""):
		if rival.id==skip: continue
		if Geometry2D.get_closest_point_to_segment(pos(rival),start,origin).distance_to(pos(rival))<.45*cell: ph(rival,50.)


func hammer_wave() -> void:
	var seen := {}
	for v in party("other 近卫"):
		b._fx("ring",pos(v),pos(v),p.ink(m),cell,.23)
		for rival in around(v,1.):
			if seen.has(rival.id): continue
			seen[rival.id] = true
			ph(rival,40.)


func hungry() -> bool:
	if m.mana_left>0. or war.has("ration"): return false
	var recruits := {}
	for member: Dictionary in b.roster:
		if matches(member,"laios"): recruits[member.id] = true
	return recruits.size()==4


func familiar() -> void:
	var rival := select(around(m,3.),"near")
	if not rival.is_empty():
		ar(rival,50.)
		halt(rival,.4)


func smoke_bomb() -> void:
	var place := {"at":m.get("site",origin)}
	for rival in around(place,2.):
		if not marked(rival,"danger"): stun(rival,.5)
		ph(rival,80.)


func hunt_target() -> void:
	ar(f,60.)
	if f.hp<=0.: sp(lack("team"))


func still(v: Dictionary) -> bool:
	return v.get("motion","")=="warning" or p.blocked(v) or condition(v,"stun") or condition(v,"bind") or condition(v,"freeze") or condition(v,"down")


func prefer_idle() -> void:
	for v in x.list:
		if still(v):
			x.list.erase(v)
			x.list.push_front(v)
			return


func extra_wolf() -> void:
	if not prepared() or has_target(target("range")): return
	for v in foes(""):
		if not p.eligible(m,v,m.kit) or not still(v): continue
		ar(v,30.)
		m.next_basic = now+p.cycle(m,m.kit)
		if rank>=3 and delay(3.,"wolf"): status(v,"fear",.6)
		break


func heal_vials() -> void:
	for v in party("heal"):
		if hp(v)>=.5: continue
		for point: Vector2 in m.get("vials",[]):
			if point.distance_to(pos(v))<=cell:
				heal(v,15.)
				break


func hard_drug() -> void:
	for v in foes(""):
		var in_area: bool = skill and p.in_vials(m,pos(v))
		if in_area:
			mark(v,"drug")
			keep("drug"+key_of(v),pos(v))
			status(v,"heal_loss",.1,40.)
		elif eat(v,"drug"): area_mark(getv("drug"+key_of(v)),1.,1.,"heal_loss",.12,20.)
	fields()


func long_straight(v: Dictionary, location: Vector2) -> bool:
	var name := "path"+key_of(v)
	var route: Dictionary = local.get_or_add(name,{"at":location,"start":location,"heading":Vector2.ZERO})
	var heading: Vector2 = route.at.direction_to(location)
	if heading.length_squared()>.1:
		if heading.dot(route.heading)<.97: route.start = route.at
		route.heading = heading
		route.at = location
	elif v.get("motion","") in ["warning","rush"] and location.distance_to(v.target_goal)>=cell*6.: return true
	return location.distance_to(route.start)>=cell*6.


func travelling() -> void:
	for v in party():
		if long_straight(v,pos(v)): mark(v,"straight")
		if marked(v,"straight"): aura(v,"haste",10. if long_straight(v,pos(v)) else 5.)
	for v in foes(""):
		var test := long_straight(v,v.at)
		if test: mark(v,"straight")
		if marked(v,"straight"): status(v,"fatigue",.1,10. if test else 5.)


func halo(leader: Dictionary) -> void:
	if not p.present(leader): return
	for v in around(leader,1.,"ground"):
		var damage := ar(v,40.)
		if damage>0.: p.element(m,v,"burn",damage*.2)


func fiery_floor() -> void:
	var focus_: Dictionary = p.enemy(last_enemy)
	if focus_.is_empty(): focus_ = local.get("last_fire",{})
	if not focus_.is_empty(): after(1.,"pulse",{"at":pos(focus_)},20,"burn",1.,2)


func ash_fall() -> void:
	prevent()
	m["prostrate"] = true
	m.rest_until = now+6.
	shield(m,m.hp_max*.5,6.)
	flag("burning")
	keep("rise_time",now+1.)


func ash_return() -> void:
	if now+.00001<getv("rise_time"): return
	keep("rise_time",now+1.)
	m.hp = minf(m.hp_max,m.hp+m.hp_max*.2)
	if m.hp>=m.hp_max:
		use("burning")
		m["prostrate"] = false
		m.rest_until = now
		erase_barrier()
		inflict(around(m,1.),"stun",.7)


func pull_gate() -> void:
	var ground := foes("ground")
	ground.sort_custom(func(left,right): return range_to(left)<range_to(right))
	for rival in ground:
		if p.weight(rival)>3 or not near(rival,1.): continue
		var gate: Vector2 = b.level.gates[int(rival.get("gate",0))%b.level.gates.size()]
		var end: Vector2 = rival.get("target_goal",Vector2.INF)
		if not end.is_finite(): end = pos(rival)
		var pt := Geometry2D.get_closest_point_to_segment(origin,gate,end)
		if pt.distance_to(pos(rival))<.01: pt = origin
		p.move_enemy(rival,pt,pos(rival).distance_to(pt)/cell,true)
		break


func square_blind() -> void:
	for v in foes(""):
		var offset := (pos(v)-origin)/cell
		if maxf(absf(offset.x),absf(offset.y))<=1.5: aura(v,"blind",20.)


func inc_progress(gain: float) -> bool:
	var total := float(getv("walk_charge"))+gain
	keep("walk_charge",fmod(total,1.))
	return total>=1.


func distance_sp(distance_: float) -> bool:
	var total := float(getv("walked"))+float(x.get("walk",0.))
	keep("walked",fmod(total,distance_))
	return total>=distance_


func burn_ground() -> void:
	for v in around({"at":at},1.): element(v,"burn",20.)


func rescue_hp(pct: float) -> void:
	x.val = 0.
	m.hp = maxf(1.,m.hp_max*pct*.01)


func servant_call() -> void:
	# after_damage will still grant the innate servant or upgrade. A sleeping
	# casualty may fill one extra empty berth, never an extra upgrade.
	if pets().size()+1<m.kit.servants: p.place_pet(m,at,{"petDmg":50,"petArts":true},m.kit.servants)


func prefer_victim(v: Dictionary) -> void:
	if v.is_empty() or not x.list.has(v): return
	x.list.erase(v)
	x.list.push_front(v)


func chain_jump(center: Dictionary, r: float, strength: float) -> void:
	for candidate in party("heal",r,center):
		if line_hits().has(candidate): continue
		if heal(candidate,strength)>0. and rank>=4:
			boon("haste",15.,2.)
			buff(candidate,"haste",15.,2.)
		break


func reload_one() -> void:
	for v in party("other laterano active",1.):
		if v.get("live",{}).has("ammo") and v.ammo_left<v.live.ammo:
			v.ammo_left += 1
			break


func standby_guard() -> void:
	if has("shielded") or now-last_strike<3. or not delay(3.): return
	flag("shielded")
	shield(m,m.hp_max*.15)


func wanted() -> void:
	for v in foes(""):
		if not p.status(v,"wanted") or not view(v,skill):
			eat(v,"wanted")
			eat(v,"tracking")
			eat(v,"spent")
			continue
		if not marked(v,"tracking"):
			mark(v,"tracking")
			keep("watch"+key_of(v),now+1.)
		if now>=getv("watch"+key_of(v)) and not marked(v,"spent"): mark(v,"wanted")


func ready_barrage(extra: int) -> void:
	m.live["ammo"] = int(m.move.ammo)+extra
	m.ammo_left += extra


func fire_surplus() -> void:
	var air := foes("range flying")
	if air.is_empty(): return
	for i in mini(3,m.ammo_left): after(.03+.08*i,"ph",select(air,"random"),40.)


func shock_extra() -> void:
	for rival in foes("range"):
		if rival.get("elements",{}).get("nerve",0.)<=0. and not condition(rival,"nerve_burst"): continue
		set_x("skip")
		dual(rival,"ar",45.)
		status(rival,"bind",.6)
		return


func hit_cage() -> void:
	var v := select(around(o,1.,"ground"),"heavy")
	if has_target(v): p.move_enemy(v,pos(o),range_to(v,o),true)


func await_cast() -> void:
	for rival in foes("range"):
		if rival.get("locked",{}).is_empty() or not delay(1.,rival): continue
		element(rival,"nerve",20.)
		if condition(rival,"nerve_burst"): status(rival,"fatigue",time_left(rival,"nerve_burst"),12.)


func side_slash() -> void:
	for rival in around(f,1.,"ground",f):
		if absf((pos(rival)-at).dot(face))<=cell*.5: ph(rival,60.)


func call_thunder() -> void:
	for i in val("thunder"):
		after(.01+i*.08,"ar",target("","near"),30.)
	put("thunder",0)


func pet_boosts() -> void:
	var list := pets()
	for v in list:
		var boost_ := 0.
		var attack := 0.
		var defense := 0.
		for other in list:
			if is_same(other,v) or pos(v).x<=pos(other).x or not near(v,1.,other): continue
			boost_ = maxf(boost_,float(other.get("base_hp",other.max_hp))*.08)
			attack = maxf(attack,power()*.08*float(other.dmg)*.01)
			defense = maxf(defense,float(other.get("def",m.def*.5))*.08)
		if not v.has("base_hp"): v["base_hp"] = v.max_hp
		v["atk_bonus"] = attack
		v["def_bonus"] = defense
		var maximum := float(v.base_hp)+boost_
		if maximum!=float(v.max_hp):
			v.hp = v.hp*maximum/v.max_hp
			v.max_hp = maximum


func lend_bubble(v: Dictionary) -> void:
	for w in party("",1.,v,v):
		if w.has("bubble_guard"): continue
		var cfg: Dictionary = p.profile(m)
		w["bubble_guard"] = [serial,cfg.get("bubble",25),cfg.get("pop",0.),true]
		b._fx("ring",pos(w),pos(w),p.ink(m),cell*.55,.28)
		break


func turn_shield() -> void:
	var list := around(m,1.,"ground",f)
	hit_all(list,50.)
	inflict(list,"halt",.3)


func melody() -> void:
	var other := foes("range",f)
	if other.is_empty(): return
	ar(other.front(),35.)
	ar(other.back(),35.)


func pass_spark() -> void:
	var other := close_to(f,1.5)
	if not other.is_empty():
		ar(other,50.)
		p.element(m,other,"paralysis",1.)


func watch_gate() -> void:
	var gate := -1
	var best := INF
	for i in b.level.gates.size():
		var gap: float = origin.distance_to(b.level.gates[i])
		if best>gap:
			best = gap
			gate = i
	for v in foes(""):
		if not battle(v) or v.get("gate",-1)!=gate or v.get("travel",0.)>cell*.6: continue
		p.element(m,v,"paralysis",1.)


func two_hops() -> void:
	var next := close_to(f,1.)
	if next.is_empty(): return
	ar(next,30.)
	ar(f,30.)


func data_model() -> void:
	for v in foes(""):
		var key := "model"+key_of(v)
		var duration := float(getv(key))+dt if view(v,skill) else 0.
		keep(key,duration)


func model_aura() -> void:
	for v in foes("range"):
		var duration := float(getv("model"+key_of(v)))
		if duration>0.: aura(v,"weak",14. if duration>=2. else 10.)


func can_lend(v: Dictionary) -> bool:
	if not alive or not p.present(m) or not p.present(v) or is_same(v,m) or v.get("activation","")!="手动" or not Factions.matches(v,"rhodes"): return false
	if v.sp_cost<=0 or v.charge>=1. or v.sp_cost*(1.-v.charge)>1.00001 or m.sp_cost*m.charge<.99999: return false
	return not m.casting and not v.casting and b.clock>=m.active_until and b.clock>=v.active_until and b.clock>=v.rest_until and b.clock>=getv("lend",0.)


func lend(v: Dictionary) -> void:
	if not can_lend(v): return
	sp(v)
	if v.charge<1.: return
	take_charge(m)
	keep("lend",now+4.)


func snow_leave() -> void:
	var plots := pets("snow")
	for v in foes("ground"):
		var inside := false
		for obj in plots:
			if obj.depth<5 or not near(v,obj.radius,obj): continue
			mark(v,"snow")
			inside = true
			break
		if not inside and eat(v,"snow") and once(v):
			if p.weight(v)<=3: p.move_enemy(v,pos(v)-face*cell,.5)
			p.snow(m,pos(v)+face*cell)
			status(v,"cold",2.)


func move_to_snow() -> void:
	for v in around(o,1.,"ground"):
		if p.weight(v)>3: continue
		p.move_enemy(v,o.at,minf(.5,range_to(v,o)),true)
		break


func ice_rebirth() -> void:
	rescue_hp(100.)
	m.rest_until = now+1.
	p.apply(m,"freeze",1.)
	inflict(foes("range"),"freeze",2.)


func winter_eye() -> void:
	if b.recovering.is_empty(): return
	var nearest: Dictionary = b.recovering.front()
	var eye: Vector2 = m.get("site",origin)
	for item in b.recovering:
		if pos(item.member).distance_to(eye)<pos(nearest.member).distance_to(eye): nearest = item
	nearest.ready_at = maxf(now,nearest.ready_at-1.)
	b.recovering.sort_custom(func(left,right): return left.ready_at<right.ready_at)


func winter_protection() -> void:
	for person in party("kjerag"):
		if not condition(person,"freeze"): continue
		cleanse(person,"freeze stun")
		if delay(2.,person): life(person,3.)


func tower_staff() -> void:
	for unit in pets("platform"):
		for person in party("post"):
			if unit.post==person.post_id and once(unit):
				shield(person,power()*.6)
				break


func archers() -> void:
	if foes("ranged").is_empty():
		use("ranged")
		return
	if not has("ranged"):
		flag("ranged")
		keep("repay",now+6.)
	elif getv("repay")<=now:
		keep("repay",now+6.)
		trickle()
		for person in party("other post"): sp(person)


func sleep_recover() -> void:
	p.apply(a,"sleep",1.)
	a.rest_until = maxf(a.rest_until,now+1.)
	p.apply(a,"awaking",1.5)
	heal(a,100.)


func about_awake(v: Dictionary) -> bool:
	return (matches(a,"minos") or matches(a,"sargon")) and hp(a)>.5 and condition(v,"awaking") and not condition(v,"sleep") and delay(3.,a)


func turn_wave() -> void:
	var next := close_to(f)
	if has_target(next): m.wave_facing = Vector2(m.get("wave_at",origin)).direction_to(pos(next))


func chess_ray() -> void:
	for stone in pets("mine"):
		if not p.link_cels(o,stone): continue
		var tip := pos(stone)+pos(o).direction_to(pos(stone))*cell*2.
		for v in foes(""):
			if pos(v).distance_to(Geometry2D.get_closest_point_to_segment(pos(v),pos(o),tip))>cell*.48: continue
			ar(v,50.)
			slow(v,25.,1.)


func chess_res() -> void:
	var count := 0
	for stone in pets("mine"):
		if not p.link_cels(o,stone): continue
		var ray := pos(o).direction_to(pos(stone))
		var aligned := 0
		for next in pets("mine"):
			if is_same(o,next): continue
			if absf((pos(next)-pos(o)).cross(ray))<=cell*.23: aligned += 1
		count = maxi(count,aligned)
	if count>0: o.config["chess_pen"] = mini(27,count*9)


func follow_def() -> void:
	if not has_target(f): return
	ph(f,60.)
	status(f,"reduceArmor",3.,minf(25.,p.power_of(f,"reduceArmor")+5.))


func ripple() -> void:
	for v in line_hits(): mark(v,"wave",.7)


func bank_steps(n: int) -> void:
	if has("full"):
		ar(target("range","near",f),50.)
		use("full")
		put("token",0)
	if inc("token",3,n)>=3: flag("full")


func store_volts() -> void:
	var k := "shock"+key_of(f)
	if not marked(f,"shock"): put(k,0)
	var stacked := inc(k,3,3 if has("trans") else 1)
	mark(f,"shock",2.)
	dot(f,2,20.*stacked,"ar",1.,k)


func reinforce() -> void:
	for obj in pets():
		var list := around(obj,1.,"ground")
		if list.size()<2: continue
		var other := select(list,"near",pos(obj))
		if is_same(other,f): other = list[1] if not is_same(list[1],f) else list[0]
		ph(other,50.)
		break


func when_airborne() -> void:
	for unit in party("other"):
		if not p.profile(unit).has("fly") and not condition(unit,"lift"): continue
		if near(unit,2.):
			if not marked(unit,"in") and delay(4.,unit): mark(unit,"extra")
			mark(unit,"in")
		else: eat(unit,"in")


func first_guard() -> void:
	for member in party("range other"):
		if not battle(member): continue
		guard(member)
		dot(member,3,2. if matches(member,"rhodes") else 1.,"life")


func first_arrow() -> void:
	if m.charge<1. or m.casts>0 and not single("charged"): return
	m.charge -= 1.
	for rival in foes(""):
		var offset := pos(rival)-origin
		if offset.dot(face)<0. or absf(offset.cross(face))>cell*.6: continue
		after(1.06,"ph",rival,30.,"",.07,3)


func winter_reveal() -> void:
	for rival in foes("@snow"):
		if not view(rival,true):
			status(rival,"reveal",1.)
			eat(rival,"snow")


func medical_strike() -> void:
	for rival in around(u,1.): immediate(rival,raw*.4,false,true)


func intercepted(v: Dictionary) -> bool:
	if v.is_empty() or p.flying(v): return false
	for tower in pets("beacon"):
		if tower.get("held_target",-1)==v.id and near(v,tower.radius,tower) and tower.until>now: return true
	return false


func through_prism() -> bool:
	for item in pets("prism"):
		if pos(item).distance_to(Geometry2D.get_closest_point_to_segment(pos(item),pos(a),at))<=cell*.5: return true
	return false


func shock_shell(center: Dictionary) -> void:
	zone(center,1.,80.,"ar")
	inflict(around(center,1.),"tremble",.5)


func shell_pet() -> void:
	var left := float(getv("cap"+key_of(o)))
	if left<=0.: return
	keep("cap"+key_of(o),maxf(0.,left-raw))
	set_x("val",0.)
	if left<=raw: shock_shell(o)


func together() -> void:
	var other := prior("contact")
	if has_target(other) and not is_same(other,f):
		toward_gate(f,.4)
		toward_gate(other,.4)
		eat(other,"contact")
	else: unique(f,"contact",.025)


func liftoff() -> void:
	var tip: Vector2 = p.safe_position(origin+face*cell*2.,origin)
	var rival := on_line(origin,tip)
	m["glide_origin"] = origin
	m["glide_target"] = tip
	m["stand"] = origin
	b._fx("bolt",origin,tip,p.ink(m),cell*.22,.32)
	if rival.is_empty(): return
	if p.flying(rival): status(rival,"bind",1.)
	elif p.weight(rival)<=3: status(rival,"lift",.8)


func intercept_start() -> void:
	mark(a,"stop")
	keep("heal_at"+key_of(a),now+1.)
	keep("flight"+key_of(a),nfoe())
	ph(f,20.)


func intercept_heal() -> void:
	for v in party("@stop"):
		var rival: Dictionary = p.enemy(val("flight"+key_of(v)))
		if not p.flying(rival) or not near(rival,1.,v):
			eat(v,"stop")
		elif now+.00001>=float(getv("heal_at"+key_of(v))):
			keep("heal_at"+key_of(v),now+1.)
			life(v,5.)


func farewell() -> void:
	for member in party("sees"): zone(member,1.,100.,"pure")


func sea_enemy(v: Dictionary) -> bool:
	return v.get("sea",b.level.world=="sea_ship" and v.get("kind","") in ["heavy","boss","walker"])


func homeland() -> void:
	for v in foes("ground"):
		if p.on_land(m,pos(v)) and once(str(val("country"))+"."+key_of(v)): halt(v,.8)


func last_land() -> void:
	for v in foes("ground"):
		if not p.on_land(m,pos(v)): continue
		stun(v,1.)
		ar(v,180.)


func wake_fire() -> void:
	var spots: Array = local.get_or_add("spots",[])
	for area in spots.duplicate():
		if area.until<=now: spots.erase(area)
	for rival in foes("@burn"):
		if spots.size()>=25: break
		var at_ := pos(rival)
		if not b._launch_room(at_,Vector2.ZERO): continue
		if spots.any(func(s): return s.at.distance_to(at_)<=cell*.7): continue
		spots.append({"at":at_,"until":now+2.})
		b._fx("ring",at_,at_,p.ink(m),cell*.5,.45)
	for area in spots:
		for rival in around(area,.6):
			if delay(.5,rival): ar(rival,15.)


func ember_hurt() -> void:
	alter(50.)
	for rival in around(f,1.):
		var damage := ar(rival,50.)
		restore(m,damage*.05)


func servant_hit(v: Dictionary) -> void:
	if v.is_empty(): return
	for i in 5: after((i+1)*.1,"pulse",v,10.,"ram")


func ram_attack() -> void:
	var k := "ram"+key_of(f)
	if not marked(f,"ram"): put(k,0)
	inc(k,5)
	mark(f,"ram",3.)
	m["ignore_magic"] = val(k)
	ar(f,10.)
	m.erase("ignore_magic")
